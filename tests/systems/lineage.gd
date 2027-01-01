extends RefCounted
## Tests of what is passed on. `t` is the test runner, tests/run_tests.gd.


## A village of six: two founders with a child of 30, who has a partner and a child of 8, and a stranger. `t` is the test runner.
func family(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(6) # the game
	var people: Array = sim.living() # everyone
	for p in people:
		p.age_years = 30
		p.kin = {}
		for id in p.opinion:
			p.opinion[id] = 0
	people[0].age_years = 60
	people[1].age_years = 58
	people[4].age_years = 8
	for pair in [[0, 2], [1, 2], [2, 4], [3, 4]]:
		people[pair[0]].kin[people[pair[1]].id] = "parent"
		people[pair[1]].kin[people[pair[0]].id] = "child"
	return sim


func test_the_tree_lists_everyone_once(t: SceneTree) -> void:
	var sim := family(t) # a village
	var p: Array = sim.living() # everyone
	var lines := Lineage.tree(sim) # the page
	t.check(lines == [[0, p[0], p[1]], [1, p[2], p[3]], [2, p[4], null]], "it lists %s" % str(lines.map(func(line: Array) -> Array: return [line[0], line[1].name])))
	t.check(Lineage.grandparents(sim, p[4]) == [p[0].id, p[1].id] and Lineage.descendants(sim, p[0]).size() == 2, "the grandparents are wrong")


func test_a_bed_goes_to_a_child(t: SceneTree) -> void:
	var sim := family(t) # a village
	var p: Array = sim.living() # everyone
	var b := sim._add_building("bed", t.at(6, 6)) # the bed
	b.built = true
	b.owner = p[0].id
	sim._die(p[0], "old age")
	t.check(b.owner == p[2].id and sim.tally.has("home_kept"), "%d has the bed" % b.owner)


func test_the_god_knows_a_grandchild(t: SceneTree) -> void:
	var sim := family(t) # a village
	var p: Array = sim.living() # everyone
	GodMind.hatch(sim)
	sim.god.opinion[p[2].id] = 40
	sim.god.opinion[p[3].id] = 20
	sim.god.opinion[p[0].id] = 50
	Families.mine(p[2])["with"] = p[3].id
	Families._born(sim, p[2])
	t.check(sim.god.opinion[sim.living()[-1].id] == 15, "a newborn starts at %d" % sim.god.opinion[sim.living()[-1].id])
	p[4].cell = sim.god.cell
	Lineage.update(sim)
	t.check(sim.tally.get("god_knew", 0) == 1 and sim.god.opinion[p[4].id] >= 25, "it doesn't know them")
	Lineage.update(sim)
	t.check(sim.tally.god_knew == 1, "it meets them for the first time twice")


func test_the_last_founder_is_marked(t: SceneTree) -> void:
	var sim := family(t) # a village
	var p: Array = sim.living() # everyone
	sim.events.filter(func(event: Dictionary) -> bool: return event.kind == "arrive")[0].saw = [p[0].id, p[1].id]
	sim._die(p[0], "old age")
	t.check(sim.state.lineage.pages.is_empty(), "one founder is left")
	sim.day = 45
	sim._die(p[1], "a long winter")
	var page: Array = sim.state.lineage.pages[0] # the story
	t.check(sim.tally.last_founder == 1 and p[0].name in page[2][0] and "Year 3" in str(page[2]) and "a long winter at 58, and 2 people descend" in page[2][-1], "the story is %s" % str(page))
	sim._die(p[2], "cold")
	t.check(sim.state.lineage.pages.size() == 1, "it was marked twice")
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # saved and loaded
	t.check(loaded.fingerprint() == sim.fingerprint(), "the page isn't saved")


func test_old_news_fades(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # a small village
	var p: Person = sim.living()[0] # who dies
	sim.living()[1].opinion[p.id] = 50
	p.opinion[sim.living()[1].id] = 50
	sim.note("song", sim.living()[1], null, "x")
	sim.note("masterwork", sim.living()[1], null, "x")
	sim._die(p, "cold")
	sim.day = Sim.FADES * Sim.DAYS_PER_YEAR
	sim._fade()
	t.check(sim.events.any(func(e: Dictionary) -> bool: return e.kind == "song"), "it faded too soon")
	sim.day += Sim.DAYS_PER_YEAR
	sim._fade()
	t.check(not sim.events.any(func(e: Dictionary) -> bool: return e.kind == "song"), "an everyday event stayed")
	t.check(sim.events.any(func(e: Dictionary) -> bool: return e.kind == "masterwork") and sim.obituary(p) != "" and Lineage.founders(sim).size() == 4, "something that matters is gone")
	t.check(p.opinion.is_empty() and sim.living()[0].opinion[p.id] == 50, "the wrong one forgot")
	t.check(sim.events.all(func(e: Dictionary) -> bool: return e.kind == "arrive" or p.id not in e.saw), "the dead still count as witnesses")
