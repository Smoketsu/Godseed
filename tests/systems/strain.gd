extends RefCounted
## Tests of breakdowns. `t` is the test runner, tests/run_tests.gd.


## A world with two people, the first of whom is low and has only the traits `traits`.
static func low(t: SceneTree, traits: Array) -> Sim:
	var sim: Sim = t.flat(1) # the world
	var p: Person = t.first(sim) # who is low
	var q := Founding.newcomer(sim) # someone else
	sim.add_person(q, t.at(8, 5))
	for one in [p, q]:
		one.traits = []
		one.age_years = 30
		one.hunger = 0.9
		one.rest = 1.0
		one.warmth = 1.0
	p.traits.assign(traits)
	p.mood = 5.0
	Strain.watch(sim, p)
	return sim


## Brings what `p` in `sim` carries inside to a head now.
static func snap(sim: Sim, p: Person) -> void:
	p.more.strain.due = sim.tick
	p.mood = 5.0
	Strain.watch(sim, p)


func test_a_breakdown_shows_a_day_before(t: SceneTree) -> void:
	var sim := low(t, ["hot_tempered"]) # the world
	var p: Person = t.first(sim) # who is low
	t.check(p.more.has("strain") and p.more.strain.form == "brawl" and p.more.strain.due - sim.tick == sim.ticks(1.0), "no day's warning")
	t.check(Strain.alerts(sim).size() == 1 and Strain.person_lines(sim, p, "thoughts")[0][0].contains(p.more.strain.why), "nothing says so, or why")
	t.check(not Strain.broken(sim, p), "too early")
	p.mood = 60.0
	Strain.watch(sim, p)
	t.check(not p.more.has("strain"), "a better mood should end it")


## Meals lying in `sim`.
static func meals(sim: Sim) -> int:
	var sum := 0 # how many
	for item in sim.items.values():
		sum += item.count if item.kind == "meal" else 0
	return sum


func test_the_form_fits_the_person(t: SceneTree) -> void:
	var want := {"loner": "hide", "wanderer": "wander", "hoarder": "binge", "hot_tempered": "brawl"} # trait -> form
	for key in want:
		var sim := low(t, [key]) # the world
		t.check(t.first(sim).more.strain.form == want[key], "%s led to %s" % [key, t.first(sim).more.strain.form])
	var sim := low(t, []) # one with a child
	var p: Person = t.first(sim) # who is low
	p.more.erase("strain")
	p.age_years = 9
	p.traits.assign(["hot_tempered"])
	Strain.watch(sim, p)
	t.check(p.more.strain.form == "hide", "a child should only hide")


func test_each_form_does_what_it_says(t: SceneTree) -> void:
	for form in ["hide", "wander", "binge", "smash", "brawl"]:
		var sim := low(t, []) # the world
		var p: Person = t.first(sim) # who breaks
		var q: Person = sim.living()[1] # who may get hit
		sim.drop("meal", 10, t.at(7, 7))
		sim.finish_building(sim._add_building("table", t.at(10, 10)), q)
		sim.map.refresh()
		p.opinion[q.id] = -50
		var from := p.cell # where they were
		p.more.strain.form = form
		snap(sim, p)
		t.check(Strain.broken(sim, p) and Strain.person_lines(sim, p, "thoughts")[0][0].contains(p.more.strain.why), "%s: no reason on the card" % form)
		var ok := func() -> bool: # whether it has happened
			match form:
				"hide", "wander":
					return WorldMap.distance(p.cell, from) > 7.0
				"binge":
					return meals(sim) <= 4
				"smash":
					return not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "table" and b.built)
			return q.wounds.size() > 0 and p.wounds.size() > 0
		t.until(sim, 370, ok)
		t.check(ok.call(), form + " didn't happen: " + p.task.get("label", "") + str(meals(sim)))
		t.check(p.alive and q.alive, "it killed someone")


func test_a_friend_talks_them_down(t: SceneTree) -> void:
	var sim := low(t, ["hot_tempered"]) # the world
	var p: Person = t.first(sim) # who is low
	var q: Person = sim.living()[1] # their friend
	q.opinion[p.id] = 40
	q.more.get_or_add("skills", {})
	var ok := false # whether it worked in one of a few tries
	for k in 6:
		if p.more.has("strain"):
			p.more.strain.tried = 0
			p.more.strain.due = sim.tick + 2000
			p.mood = 5.0
		t.until(sim, 300, func() -> bool:
			p.mood = minf(p.mood, 10.0) if p.more.has("strain") else p.mood
			return not p.more.has("strain"))
		ok = ok or p.ties.any(func(tie: Dictionary) -> bool: return tie.key == "heard")
	t.check(ok, "nobody listened: " + q.task.get("label", ""))
