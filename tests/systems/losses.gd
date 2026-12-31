extends RefCounted
## Tests of injuries that last. `t` is the test runner, tests/run_tests.gd.


## The scripted player's orders each morning in `sim`: an aid in store for whoever needs one. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	for aid in ["hook", "wooden_foot"]:
		var need: bool = sim.living().any(func(p: Person) -> bool: return Losses.of(p).any(func(lost: Dictionary) -> bool: return lost.aid == "" and Data.more.losses.own.kinds[lost.key].get("aid", "") == aid)) # whether someone waits for one
		sim.command({"do": "keep", "kind": aid, "count": 1 if need else 0})


func test_only_bad_wounds_cost_a_part_and_the_card_says_why(t: SceneTree) -> void:
	for size in [0.1, 0.6]:
		var gone := 0 # people who lost a hand
		for k in 30:
			var sim: Sim = t.flat(1) # a crushed hand
			sim.rng("losses").seed = k
			var p: Person = t.first(sim) # whose it is
			Body.hurt(sim, p, "crush", "hands", size, "loose rock fell on their {part}")
			Losses.risk(sim, p, p.wounds[0], 0.01)
			Losses.risk(sim, p, p.wounds[0], 0.01)
			gone += Losses.of(p).size()
			if not Losses.of(p).is_empty():
				t.check(Losses.person_lines(sim, p, "health")[0][0].contains("a hand when loose rock fell on their hand"), "%s" % [Losses.person_lines(sim, p, "health")])
		t.check(gone == 0 if size < 0.3 else (gone > 4 and gone < 18), "a wound of %.1f cost %d of 30 a hand" % [size, gone])


func test_a_wound_left_to_go_bad_costs_a_finger_and_the_setting_turns_it_off(t: SceneTree) -> void:
	for rate in [1.0, 0.0]:
		var sim: Sim = t.flat(1) # a bad wound
		sim.tune.lasting_injuries = rate
		var p: Person = t.first(sim) # who has it
		Body.hurt(sim, p, "cut", "hands", 0.3, "")
		p.wounds[0].bad = true
		for k in 400:
			Losses.risk(sim, p, p.wounds[0], 0.05)
		t.check(Losses.of(p).size() == int(rate) and p.wounds[0].bad == (rate == 0.0), "%s" % [Losses.of(p)])


func test_a_foot_is_missed_less_with_practice_and_a_wooden_one(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # someone who lost a foot
	var p: Person = t.first(sim) # who
	Losses.lose(sim, p, {"why": "", "bad": false}, "foot")
	var pace := [Body.walk_pace(p)] # how fast they walk: at first, a year on, with a wooden foot, mended
	for k in Sim.DAYS_PER_YEAR:
		Losses.new_day(sim)
	pace.append(Body.walk_pace(p))
	sim.drop("wooden_foot", 1, t.at(4, 0))
	t.check(t.until(sim, 600, func() -> bool: return Losses.of(p)[0].aid == "wooden_foot"), "they never took it: %s" % p.task)
	pace.append(Body.walk_pace(p))
	t.check(Miracles.needs(p, "mend"), "Mend could restore it")
	Losses.restore(sim, p)
	pace.append(Body.walk_pace(p))
	t.check(pace[0] < 0.6 and pace[0] < pace[1] and pace[1] < pace[2] and pace[2] < pace[3] and pace[3] == 1.0, "%s" % [pace])
