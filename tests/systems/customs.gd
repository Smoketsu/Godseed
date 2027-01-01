extends RefCounted
## Tests of customs. `t` is the test runner, tests/run_tests.gd.


## The scripted player's orders each morning in `sim`: a feast every year from the second. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	if sim.day == Sim.DAYS_PER_YEAR and not sim.state.customs.on.has("feast"):
		sim.command({"do": "custom", "key": "feast", "on": true})


## Lets `count` springs come in `sim`, doing `each` (day -> void) on every day, without running the village.
static func years(sim: Sim, count: int, each: Callable = Callable()) -> void:
	for _k in count * Sim.DAYS_PER_YEAR:
		sim.day += 1
		if each:
			each.call(sim.day)
		Customs.new_day(sim)
		if sim.day % Sim.DAYS_PER_SEASON == 0:
			Customs.new_season(sim)


func test_a_law_kept_for_years_becomes_a_custom(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # the game
	sim.command({"do": "law", "law": "crime", "setting": "banish"})
	years(sim, 5)
	t.check(not Customs.is_custom(sim, "crime_banish"), "five years are enough")
	years(sim, 2)
	t.check(Customs.is_custom(sim, "crime_banish") and not Customs.is_custom(sim, "crime_forgive"), "%s" % sim.state.customs.list)
	t.check("decided in Year 1" in Customs.entry(sim, "crime_banish").why and sim.tally.get("custom_named", 0) >= 2, "it doesn't say where it came from: %s" % Customs.entry(sim, "crime_banish"))
	var people := sim.living() # a child of the village, a newcomer and two who were always here
	people[0].age_years = 17
	people[0].more.customs.came = sim.day - 100
	sim.tune.ageing = 3.0
	people[1].age_years = 40
	people[1].more.customs.came = sim.day - 5
	people[2].age_years = 60
	people[3].age_years = 60
	t.check([0, 1, 2].map(func(k: int) -> int: return Customs.stand(sim, people[k], "crime_banish")) == [1, -1, 0], "the wrong people mind")
	t.check(Customs.mood(sim, people[1])[0][1] < 0.0 and Customs.mood(sim, people[0])[0][1] > 0.0, "nobody feels anything about it")
	t.check(Government.reasons(sim).any(func(pair: Array) -> bool: return pair[0] == "Law: banish" and pair[1] > -6.0 and pair[1] < 0.0), "those who grew up with the law mind it as much: %s" % [Government.reasons(sim)])
	sim.command({"do": "law", "law": "crime", "setting": "forgive"})
	sim.day += 1
	Customs.new_day(sim)
	t.check(not Customs.is_custom(sim, "crime_banish") and sim.state.customs.split.size() == 1, "it goes on without the law")
	t.check(sim._remembers(people[0], "custom_crime_banish") and sim._remembers(people[1], "custom_crime_banish") and not sim._remembers(people[2], "custom_crime_banish"), "the wrong people are moved")
	Customs._words(sim, sim.state.customs.split[0])
	t.check(people[0].ties.any(func(tie: Dictionary) -> bool: return tie.key == "custom_split"), "nobody quarrels about it")
	years(sim, 1)
	t.check(sim.state.customs.split.is_empty(), "they never stop quarrelling")


func test_deeds_and_strangers_make_customs_and_break_them(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # the game
	var each := func(day: int) -> void: # one act a year, and strangers turned away in every second one
		if day % Sim.DAYS_PER_YEAR == 7:
			sim.note("deed_eat", sim.living()[0])
			if day % (Sim.DAYS_PER_YEAR * 2) == 7:
				sim.note("newcomers_refused", null, null, "Somebody")
	years(sim, 12, each)
	t.check(Customs.is_custom(sim, "eat") and Customs.is_custom(sim, "closed_door"), "%s" % sim.state.customs.list)
	sim.living()[0].age_years = 18
	sim.living()[0].more.customs.came = sim.day - 60
	sim.tune.ageing = 3.0
	sim.note("joined", sim.living()[1])
	t.check(sim._remembers(sim.living()[0], "custom_closed_door"), "nobody minds a stranger being let in")
	years(sim, 1)
	t.check(Customs.strength(sim, "closed_door") < 1.0 and Customs.is_custom(sim, "closed_door"), "breaking it once should only weaken it")
	t.check(Customs.used_to(sim, sim.living()[0], "eat") > 0.0, "they aren't used to it")
	years(sim, 3)
	t.check(not Customs.is_custom(sim, "eat") and sim.tally.get("custom_forgotten", 0) == 1, "it is never forgotten: %s" % sim.state.customs.list)


func test_a_feast_needs_plenty(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # the game
	sim.command({"do": "custom", "key": "feast", "on": true})
	sim.drop("turnip", 200, t.at(3, 3))
	var before := sim.stock("turnip") # food before it
	years(sim, 1)
	t.check(sim.tally.get("feast", 0) == 1 and sim.stock("turnip") < before and sim._remembers(sim.living()[0], "yearly_feast"), "there was no feast")
	for item in sim.items.values():
		sim.remove_item(item, item.count)
	years(sim, 1)
	t.check(sim.tally.get("feast", 0) == 1 and sim.tally.get("feast_missed", 0) == 1, "they feasted on nothing")
	sim.command({"do": "custom", "key": "feast", "on": false})
	t.check(sim.state.customs.on.is_empty() and not sim.state.customs.list.has("feast"), "it can't be stopped")


func test_a_god_that_eats_first(t: SceneTree) -> void:
	var sim: Sim = t.hatched(3) # the game
	sim.god.hunger = 0.3
	t.check(Customs.hungry_at(sim, sim.living()[0]) == 1.0, "they wait without being told to")
	sim.command({"do": "custom", "key": "god_first", "on": true})
	t.check(Customs.hungry_at(sim, sim.living()[0]) < 1.0 and Customs.sooner(sim) > 0.0, "nobody waits for it")
	sim.living()[0].age_years = 8
	t.check(Customs.hungry_at(sim, sim.living()[0]) == 1.0, "children wait too")
