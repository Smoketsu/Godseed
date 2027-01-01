extends RefCounted
## Tests of growing up and growing old. `t` is the test runner, tests/run_tests.gd.


## A mild village of four with food, and no talk or quarrels to get in the way. `t` is the test runner.
func fed(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(4) # the game
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 400, t.at(3, 3))
	for p in sim.living():
		p.age_years = 30
		p.kin = {}
		p.traits = []
		for id in p.opinion:
			p.opinion[id] = 0
	return sim


func test_a_child_takes_up_what_they_watched(t: SceneTree) -> void:
	var sim := fed(t) # a village
	var child: Person = sim.living()[0] # who grows up
	var q: Person = sim.living()[1] # who they like
	child.age_years = 9
	child.bio = "Born at the crater."
	child.opinion[q.id] = 60
	child.skills.study.level = 0.0
	q.traits = ["worrier"]
	q.task = Brain.task("study", "Studying", [["study", 0]])
	q.cell = child.cell + Vector3i(2, 0, 0)
	var plan := Lives.urgent(sim, child, null) # what the child wants
	t.check(plan.get("steps", [[]])[-1] == ["copy", q.id], "they follow nobody: %s" % plan)
	child.task = plan
	child.task.at = 1
	for k in 100:
		Lives.do_copy(sim, child, ["copy", q.id])
		Lives.update(sim)
	t.check(child.skills.study.level > 0.0 and Lives.mine(child).seen[q.id].study > 0.0, "they learned nothing")
	t.check(not Lives.person_lines(sim, child, "work").is_empty(), "the card doesn't say whom they watch")
	child.age_years = 15
	for season in 2:
		Families.new_season(sim)
	t.check(Lives.mine(child).from == q.id and Lives.mine(child).trade == "study" and Skills.level(child, "study") >= Lives.KNOWS, "they took up nothing")
	t.check("worrier" in child.traits and child.priorities.study <= 2 and q.name in child.bio and child.bio.begins_with("Born at the crater."), "they aren't like %s: %s" % [q.name, child.bio])
	t.check(q.name in str(Lives.person_lines(sim, child, "work")) and q.name in str(Lives.person_lines(sim, child, "thoughts")), "the card doesn't say from whom")


func test_the_old_slow_down_and_settle(t: SceneTree) -> void:
	var sim := fed(t) # a village
	var p: Person = sim.living()[0] # an old one
	var q: Person = sim.living()[1] # whom they fell out with
	var r: Person = sim.living()[2] # their friend
	t.check(Lives.spry(p) == 1.0 and Lives.wise(p) == 1.0, "thirty is old")
	p.age_years = 65
	t.check(is_equal_approx(Lives.spry(p), 0.85) and is_equal_approx(Body.walk_pace(p), 0.85) and is_equal_approx(Lives.wise(p), 1.3), "65 is young")
	p.opinion[r.id] = 50
	p.opinion[q.id] = -30
	q.opinion[p.id] = -30
	Feuds.begin(sim, p, q, "hid food")
	var id := Heirlooms.name_it(sim, "spear", "raid", {"owner": p.name}, 0, p.id, "told") # their heirloom
	Lives.new_season(sim)
	t.check(Heirlooms.named(sim, Heirlooms.list(sim)[id]) == r and Lives.mine(p).peace == q.id, "their affairs aren't in order")
	var plan := Lives.urgent(sim, p, null) # what they do about it
	t.check(plan.get("steps", [[]])[-1] == ["settle", q.id], "they don't go: %s" % plan)
	for k in 30:
		if Lives.mine(p).peace:
			Lives.do_settle(sim, p, ["settle", q.id])
	t.check(Feuds.between(sim, p, q).is_empty() and not Ties.sour(q, p) and sim.tally.has("made_peace"), "the feud goes on")
	p.opinion[sim.living()[3].id] = 90 # a new friend, but the word was given
	sim._die(p, "old age")
	Heirlooms._pass(sim, id)
	t.check(Heirlooms.list(sim)[id].owner == r.id and not Heirlooms.list(sim)[id].has("heir"), "someone else got it")


func test_a_newborn_neither_hides_food_nor_shouts(t: SceneTree) -> void:
	var sim: Sim = Sim.start(2) # a normal map
	var p: Person = sim.living()[0] # made young
	var q: Person = sim.living()[1] # who wrongs them
	p.traits = ["egg_drawn", "hot_tempered"]
	sim.day_time = 0.95 # night, when the egg-drawn walk to it
	p.hunger = 1.0
	p.warmth = 1.0
	p.rest = 1.0
	p.trait_at = {}
	t.check(Traits.wants(sim, p) == "egg_drawn", "a grown person did not follow their trait")
	p.age_years = 0
	p.trait_at = {}
	t.check(Traits.wants(sim, p) == "", "a newborn followed a trait")
	Traits.wrong(sim, p, q, "shouted", "Someone was unkind")
	t.check(not p.trait_at.has("hot_tempered"), "a newborn shouted")
