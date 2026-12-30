extends RefCounted
## Tests of what people believe and how it changes the god. `t` is the test runner, tests/run_tests.gd.


## A world of `count` people with a shrine and a hatchling, all sure of belief `key`. `t` is the test runner.
func sure(t: SceneTree, count: int, key: String) -> Sim:
	var sim: Sim = load("res://tests/systems/worship.gd").blessed(t, count) # the world
	sim.command({"do": "hatch"})
	for p in sim.living():
		Belief.add(p, key, 50.0)
	return sim


func test_four_in_ten_make_a_belief_lead(t: SceneTree) -> void:
	var sim: Sim = t.flat(5) # five people
	Belief.add(sim.living()[0], "healer", 5.0)
	t.check(Belief.leading(sim) == "", "one in five shouldn't lead")
	Belief.add(sim.living()[1], "healer", 5.0)
	t.check(Belief.leading(sim) == "healer", "two in five should lead")
	Belief.add(sim.living()[2], "judge", 5.0)
	Belief.add(sim.living()[3], "judge", 5.0)
	t.check(Belief.leading(sim) == "", "two equal beliefs can't both lead")


func test_the_idol_shows_what_people_think(t: SceneTree) -> void:
	var sim := sure(t, 3, "devourer") # everyone agrees
	Belief.new_season(sim)
	t.check(Worship.shrines(sim)[0].kind == "shrine_devourer" and "teeth" in Belief.idol_line(sim), "the idol: %s" % Belief.idol_line(sim))
	for p in sim.living():
		p.more.belief = {"scores": {}, "holds": ""}
	Belief.new_season(sim)
	t.check(Worship.shrines(sim)[0].kind == "shrine", "the idol should lose its face when nobody agrees")


func test_a_year_of_belief_changes_the_god_and_losing_it_changes_it_back(t: SceneTree) -> void:
	var sim := sure(t, 3, "guardian") # everyone agrees, for long
	for k in 20:
		Belief.new_day(sim)
	t.check(Belief.power(sim, "guardian") == 0.0, "it changed before a year was up")
	for k in 21:
		Belief.new_day(sim)
	t.check(is_equal_approx(Belief.power(sim, "guardian"), 1.0) and Belief.looks(sim) == "guardian" and sim.tally.get("god_changed", 0) == 1, "after two years: %s" % sim.state.belief)
	for p in sim.living():
		p.more.belief = {"scores": {}, "holds": ""}
	for k in 21:
		Belief.new_day(sim)
	t.check(Belief.looks(sim) == "" and sim.state.belief.turning == "", "the change should fade: %s" % sim.state.belief)
	for p in sim.living():
		Belief.add(p, "healer", 50.0)
	for k in 45:
		Belief.new_day(sim)
	Belief.settle(sim)
	for p in sim.living():
		p.more.belief = {"scores": {}, "holds": ""}
	for k in 45:
		Belief.new_day(sim)
	t.check(Belief.looks(sim) == "healer", "growing should make it permanent: %s" % sim.state.belief)


func test_deeds_and_talk_spread_belief(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # one who has seen something, one who hasn't
	var p: Person = sim.living()[0] # saw it
	var q: Person = sim.living()[1] # hears of it
	Belief.add(p, "judge", 10.0)
	for k in 20:
		sim.note("chat", p, q)
	t.check(Belief.held(q) == "judge", "talk didn't spread it: %s" % q.more)
	sim.note("prayer_granted", q, null, "a test")
	t.check(q.more.belief.scores.guardian == 2.0, "a granted prayer should speak for a guardian")
