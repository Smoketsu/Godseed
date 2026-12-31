extends RefCounted
## Tests of the people the game follows closely. `t` is the test runner, tests/run_tests.gd.


func test_a_big_village_follows_those_with_a_reason(t: SceneTree) -> void:
	var sim: Sim = t.flat(40) # more people than it can follow
	var all := sim.living() # them
	for p in all:
		p.kin = {}
	sim.state.government.leader = all[30].id
	all[35].pinned = true
	all[20].squad = 1
	all[10].kin = {all[11].id: "parent", all[12].id: "parent"}
	all[10].age_years = 60
	Cast.new_day(sim)
	var cast: Dictionary = sim.state.cast["in"] # who is followed
	for k in [30, 35, 20, 10]:
		t.check(cast.has(all[k].id) and Cast.person_lines(sim, all[k], "work").size() == 1, "person %d isn't followed: %s" % [k, cast])
	t.check(cast.size() == 4 and not Cast.follows(sim, all[0].id), "%d are followed" % cast.size())
	var plain := sim.note("skilled", all[0], null, "a master at farming") # news of someone else
	var full := sim.note("skilled", all[30], null, "a master at farming") # news of the leader
	t.check(Cast.tells(sim, full) and not Cast.tells(sim, plain), "the wrong news is told in full")
	t.check(Cast.tells(sim, sim.note("death", all[0], null, "the cold")), "a death isn't told")


func test_nobody_leaves_the_cast_at_once(t: SceneTree) -> void:
	var sim: Sim = t.flat(30) # a village with a leader
	var all := sim.living() # them
	sim.state.cast["in"] = {}
	for p in all:
		p.kin = {}
	for k in 28:
		sim.state.government.leader = all[k].id
		Cast.new_day(sim)
		sim.day += 1
	var cast: Dictionary = sim.state.cast["in"] # who is followed
	t.check(cast.has(all[27].id) and cast.has(all[24].id) and not cast.has(all[10].id) and cast.size() <= Cast.MOST, "after 28 leaders: %s" % [cast.keys()])


func test_a_small_village_follows_everyone(t: SceneTree) -> void:
	var sim: Sim = t.flat(5) # few people
	t.check(sim.living().all(func(p: Person) -> bool: return Cast.follows(sim, p.id)), "someone in a village of five isn't followed")
