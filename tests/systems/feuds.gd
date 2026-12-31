extends RefCounted
## Tests of feuds. `t` is the test runner, tests/run_tests.gd.


## A world with six people, of whom the first and second are at feud. The third is the first one's sibling.
static func feud(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(6) # the world
	var all := sim.living() # the six
	for p in all:
		p.kin = {}
		p.age_years = 30
	all[0].kin[all[2].id] = "sibling"
	all[2].kin[all[0].id] = "sibling"
	Feuds.begin(sim, all[0], all[1], "stole a coat")
	return sim


func test_a_feud_draws_in_the_family_and_says_why(t: SceneTree) -> void:
	var sim := feud(t) # the world
	var all := sim.living() # the six
	t.check(sim.state.feuds.list.size() == 1 and not Feuds.between(sim, all[2], all[1]).is_empty(), "the sibling should join")
	t.check(all[2].opinion[all[1].id] < 0 and Feuds.between(sim, all[3], all[1]).is_empty(), "wrong sides")
	t.check(Feuds.person_lines(sim, all[2], "ties")[0][0].contains("stole a coat") and Feuds.alerts(sim).size() == 1, "no reason on the card")


func test_a_child_inherits_half(t: SceneTree) -> void:
	var sim := feud(t) # the world
	var all := sim.living() # the six
	var baby := Founding.newcomer(sim) # a child of the first
	baby.age_years = 0
	sim.add_person(baby, t.at(5, 5))
	baby.kin = {all[0].id: "child"}
	var before: int = all[0].opinion[all[1].id] # what the parent thinks
	Feuds.event(sim, {"kind": "born", "who": baby.id})
	@warning_ignore("integer_division")
	t.check(baby.opinion[all[1].id] == before / 2 and not Feuds.between(sim, baby, all[1]).is_empty(), "the child should inherit half")


func test_a_shared_danger_or_a_leader_can_end_it(t: SceneTree) -> void:
	var sim := feud(t) # the world
	var all := sim.living() # the six
	for k in 30:
		Feuds.together(sim, [all[0], all[1]], "storm")
	t.check(sim.state.feuds.list.is_empty() and all[0].opinion[all[1].id] >= Feuds.TRUCE, "it should end")
	t.check(not all[0].ties.any(func(tie: Dictionary) -> bool: return tie.key == "feud"), "the reason should go")
	sim = feud(t)
	sim.state.government.leader = sim.living()[4].id
	for k in 400:
		Feuds.new_day(sim)
	t.check(sim.events.any(func(event: Dictionary) -> bool: return event.kind == "feud_over"), "the leader never settled it")


func test_a_wrong_can_start_one(t: SceneTree) -> void:
	var began := {-30: 0, 40: 0} # opinion before -> feuds in thirty wrongs
	var sim: Sim = t.flat(4) # the world
	var all := sim.living() # the four
	for p in all:
		p.kin = {}
	for before in began:
		for k in 30:
			sim.state.feuds.list = []
			all[0].ties = []
			all[0].opinion[all[1].id] = before
			Ties.feel(sim, all[0], all[1], "hoard")
			began[before] += sim.state.feuds.list.size()
	t.check(began[-30] > 3 and began[-30] < 20 and began[40] == 0, "feuds: %s" % began)


func test_bad_blood_becomes_a_feud(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # the world
	var all := sim.living() # the four
	for p in all:
		p.kin = {}
	for k in 4:
		Ties.feel(sim, all[0], all[1], "struck", true)
	all[0].opinion[all[1].id] = -60
	for k in 40:
		if sim.state.feuds.list.is_empty():
			Feuds.new_day(sim)
	t.check(sim.state.feuds.list.size() == 1 and sim.state.feuds.list[0].why != "", "no feud")
