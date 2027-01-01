extends RefCounted
## Tests of expeditions. `t` is the test runner, tests/run_tests.gd.


## The scripted player sends two people out in the middle of spring, summer and autumn when there is food to spare, and takes the likelier risks. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	if trip.get("meet", "") and trip.chosen < 0:
		var best := 0 # the option to take
		for k in Expeditions.meeting(trip).options.size():
			var option: Dictionary = Expeditions.meeting(trip).options[k] # one of them
			if Expeditions.chooser(sim, option) and Expeditions.chance(sim, option) >= 0.6:
				best = k
		sim.command({"do": "choose", "option": best})
	if trip.is_empty() and sim.day > Sim.DAYS_PER_SEASON and sim.season() != 3 and sim.day % Sim.DAYS_PER_SEASON == 1 and Government.food_days(sim) > 12.0:
		var able := sim.living().filter(func(p: Person) -> bool: return Expeditions.fit(sim, p)) # who could go
		var places := Expeditions.places(sim).keys() # where to
		if able.size() >= 5:
			sim.command({"do": "expedition", "place": places[floori(sim.day / float(Sim.DAYS_PER_SEASON)) % places.size()], "people": able.slice(-2).map(func(p: Person) -> int: return p.id)})


## A mild village of five with food. `t` is the test runner.
func fed(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(5) # the game
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 200, t.at(3, 3))
	return sim


func test_a_party_leaves_and_comes_back(t: SceneTree) -> void:
	for place in Data.more.expeditions.own.places:
		var sim := fed(t) # a fresh village
		sim.tune.rumours = 0.0
		var ids: Array = sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id) # who goes
		sim.command({"do": "expedition", "place": place, "people": ids})
		t.check(sim.living().size() == 3 and sim.stock("meal") < 200, "%s: nobody left, or without food" % place)
		sim.command({"do": "expedition", "place": place, "people": ids})
		t.check(t.until(sim, int(sim.day_ticks() * 1.5), func() -> bool: return sim.state.expeditions.trip.meet != ""), "%s: they met nothing" % place)
		sim.command({"do": "choose", "option": 7})
		sim.command({"do": "choose", "option": 1})
		t.check(sim.state.expeditions.trip.chosen == 1, "%s: the choice wasn't taken" % place)
		var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # saved while they are out
		for game in [sim, loaded]:
			t.until(game, int(sim.day_ticks() * 6), func() -> bool: return game.state.expeditions.trip.is_empty())
		t.check(sim.fingerprint() == loaded.fingerprint(), "%s: the loaded game goes differently" % place)
		t.check(sim.living().size() + sim.tally.get("death", 0) >= 5 and sim.state.expeditions.visited == {place: 1}, "%s: %d people after" % [place, sim.living().size()])


func test_every_option_works_out(t: SceneTree) -> void:
	for key in Data.more.expeditions.own.meets:
		for k in Data.more.expeditions.own.meets[key].options.size():
			for good in [true, false]:
				var sim := fed(t) # a fresh village
				t.first(sim).traits = ["generous"]
				for p in sim.living():
					p.skills = {} # everyone middling, so the first of them is chosen and nothing is certain
				sim.command({"do": "expedition", "place": "town", "people": sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id)})
				var trip: Dictionary = sim.state.expeditions.trip # the party away
				trip.meet = key
				while trip.chosen < 0 or (not good and k > 0 and trip.said != Data.more.expeditions.own.meets[key].options[k].bad.said.format({"who": t.first(sim).name})):
					trip.chosen = -1
					trip.said = ""
					trip.hurt = []
					trip.recruits = 0
					Expeditions._choose(sim, k)
				Expeditions._return(sim)
				t.check(sim.living().size() + sim.tally.get("death", 0) >= 5 and "{" not in sim.events[-1].text, "%s, option %d went wrong" % [key, k])
				for step in 100:
					sim.step()


func test_silence_takes_the_safe_choice(t: SceneTree) -> void:
	var sim := fed(t) # a village
	t.check(Expeditions.refusal(sim, "town", [t.first(sim).id]) != "", "one person went alone")
	t.check(Expeditions.refusal(sim, "town", sim.living().slice(0, 4).map(func(p: Person) -> int: return p.id)) != "", "nearly everyone left")
	sim.command({"do": "expedition", "place": "field", "people": sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id)})
	t.check(t.until(sim, int(sim.day_ticks() * 6), func() -> bool: return sim.state.expeditions.trip.is_empty()), "they never came back")
	t.check(sim.living().all(func(p: Person) -> bool: return p.wounds.is_empty()), "the safe choice hurt someone")


## A game saved while a party couldn't come home, as the place they went to was gone, is repaired when it is opened.
func test_a_lost_party_is_home_when_the_game_opens(t: SceneTree) -> void:
	for stuck in [true, false]: # with the trip still on record, and without
		var sim: Sim = t.flat(5) # the game
		var ids := [sim.living()[1].id, sim.living()[2].id] # who went
		for id in ids:
			sim.go_away(sim.people[id])
		if stuck:
			sim.state.expeditions.trip = {"place": "lost_77", "people": ids, "back": 3, "asks": 1, "meet": "guarded", "chosen": 0, "items": {}, "study": 0.0, "hurt": [], "recruits": 0, "hungry": false, "said": "", "keeps": 1.0}
		var after := Sim.restore(sim.snapshot()) # the same game, opened again
		t.check(after.living().size() == 5 and after.state.expeditions.trip.is_empty(), "they are still away")
		t.check(after.tally.get("trip_found", 0) == 1, "the Chronicle doesn't say so")
	var fine: Sim = t.flat(5) # one with a party that will come home by itself
	fine.go_away(fine.living()[1])
	var gone: Person = fine.residents().filter(func(p: Person) -> bool: return p.away)[0] # who went
	fine.state.expeditions.trip = {"place": Data.more.expeditions.own.places.keys()[0], "people": [gone.id], "back": 3}
	t.check(Sim.restore(fine.snapshot()).living().size() == 4, "a party is fetched home too soon")
