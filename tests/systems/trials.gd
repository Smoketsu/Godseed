extends RefCounted
## Tests of the traits that change numbers. `t` is the test runner, tests/run_tests.gd.


func test_life_leaves_its_mark(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # the world
	var all := sim.living() # the three
	for p in all:
		p.traits = []
		p.kin = {}
		p.opinion = {}
	all[0].hunger = 0.0
	for k in 60:
		Trials.update(sim)
	all[0].hunger = 0.9
	Trials.update(sim)
	t.check(all[0].traits == ["survivor"], "hunger makes a survivor")
	all[1].wounds.append({"part": "arms", "by": "wolf"})
	Trials.event(sim, {"kind": "fell", "who": all[1].id})
	all[1].fallen = false
	Trials.update(sim)
	t.check(all[1].traits == ["battle_scarred"], "falling in a fight should scar")
	Trials.saved(sim, all[2])
	t.check(all[2].traits == ["godtouched"], "a miracle should mark")
	Worship.move(all[2], -1.0)
	Trials.new_day(sim)
	t.check(Worship.devotion(all[2]) >= 0.5, "the godtouched keep their faith")
	Trials.dark(sim, all[2])
	t.check(not Traits.has(all[2], "butcher"), "one act shouldn't do it")
	Trials.dark(sim, all[2])
	t.check(Traits.has(all[2], "butcher") and all[0].opinion[all[2].id] < 0, "two should, and they are feared")
	for p in all:
		t.check(Trials.person_lines(sim, p, "thoughts").size() == p.traits.size(), "the card should say why")
	all[0].traits.assign(["a", "b", "c", "d", "e", "f"])
	Trials.gain(sim, all[0], "hollow", "x")
	t.check(all[0].traits.size() == 6, "nobody has more than six")


func test_friends_help_people_bear_a_loss(t: SceneTree) -> void:
	var hollow := [0, 0] # how many of forty lost heart: alone, and with five friends
	var sim: Sim = t.flat(7) # the world
	var all := sim.living() # the seven
	for k in 80:
		var friends := k % 2 # whether they have friends
		all[0].traits = []
		all[0].opinion = {}
		all[0].kin = {all[1].id: "partner"}
		all[1].kin = {all[0].id: "partner"}
		for j in range(2, 7):
			all[0].opinion[all[j].id] = 60 * friends
		Trials.event(sim, {"kind": "death", "who": all[1].id})
		hollow[friends] += int(Traits.has(all[0], "hollow"))
	t.check(hollow[0] > 12 and hollow[1] <= 2, "hollow: %s" % [hollow])


func test_the_numbers_change(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # the world
	var p: Person = t.first(sim) # who has them
	var q: Person = sim.living()[1] # who has none
	q.traits = []
	p.traits = ["survivor"]
	p.hunger = 1.0
	q.hunger = 1.0
	for k in 40:
		sim.step()
	t.check(is_equal_approx((1.0 - p.hunger) / (1.0 - q.hunger), 0.8), "a survivor needs a fifth less")
	p.traits = ["frail"]
	for one in [p, q]:
		one.wounds.clear()
		Body.hurt(sim, one, "cut", "arms", 0.2, "x")
	t.check(p.wounds[0].size > q.wounds[0].size, "the frail are hurt worse")
	p.traits = ["quick_study"]
	Trials.mine(p).job = "haul"
	for k in 5:
		Trials.mine(p).did = {"haul": 3}
		Trials.new_day(sim)
	t.check(Trials.mood(sim, p).size() == 1, "the same work should bore a quick study")
	Trials.mine(p).did = {"build": 3}
	Trials.new_day(sim)
	t.check(Trials.mood(sim, p).is_empty(), "other work should help")
	p.traits = ["warm_hearted"]
	p.opinion[q.id] = 0
	q.opinion[p.id] = 0
	Ties.warm_to(p, q, 2)
	Ties.warm_to(q, p, 2)
	t.check(p.opinion[q.id] == 2 * q.opinion[p.id], "the warm-hearted make friends faster")
	for k in 200:
		t.check(not Founding.newcomer(sim).traits.any(func(key: String) -> bool: return Data.traits[key].get("kind", "") == "event"), "nobody is born with what only life gives")


func test_the_hatchling_learns_from_every_trait(t: SceneTree) -> void:
	for key in Data.traits:
		t.check(Data.god.trait_tempers.has(key), "%s teaches the hatchling nothing, and would stop the game when its keeper has it" % key)
