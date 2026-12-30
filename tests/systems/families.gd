extends RefCounted
## Tests of couples, children and old age. `t` is the test runner, tests/run_tests.gd.


## A mild village of four people of 30 with food. `t` is the test runner.
func fed(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(4) # the game
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 400, t.at(3, 3))
	for p in sim.living():
		p.age_years = 30
		p.kin = {}
		for id in p.opinion:
			p.opinion[id] = 0
	return sim


func test_a_couple_has_a_child_who_grows_up(t: SceneTree) -> void:
	var sim := fed(t) # a village
	var p: Person = sim.living()[0] # one parent
	var q: Person = sim.living()[1] # the other
	p.opinion[q.id] = 60
	q.opinion[p.id] = 60
	sim.tune.courtship_rate = 1.0
	sim.tune.birth_rate = 1.0
	Families.new_day(sim)
	t.check(Families.partner(sim, p) == q and Families.partner(sim, q) == p, "they aren't a couple")
	Miracles.touched(p).mark = 40.0
	Families.new_season(sim)
	t.check(Families.mine(p).due == sim.day + Families.CARRIED, "no child is coming")
	sim._die(q, "cold")
	sim.day += Families.CARRIED
	Families.new_day(sim)
	var child: Person = sim.living()[-1] # the newborn
	t.check(sim.living().size() == 4 and child.age_years == 0 and child.kin.get(p.id, "") == "child" and p.kin.get(child.id, "") == "parent", "no child was born")
	t.check(is_equal_approx(Miracles.mark(child), 5.0), "it inherited a Mark of %.1f" % Miracles.mark(child))
	t.check(child.look.skin in [p.look.skin, q.look.skin] and child.traits.size() in [1, 2], "the child takes after nobody")
	t.check(not Families.can_work(sim, child, "haul") and Families.mine(child).size < 0.5, "a baby works")
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # saved with a baby
	for game in [sim, loaded]:
		for k in 2000:
			game.step()
	t.check(sim.fingerprint() == loaded.fingerprint(), "the loaded game goes differently")
	sim.tune.birth_rate = 0.0
	sim.tune.ageing = 4.0
	for year in 7:
		Families.new_season(sim)
	t.check(child.age_years == 7 and Families.can_work(sim, child, "haul") and not Families.can_work(sim, child, "mine"), "at %d they do the wrong work" % child.age_years)
	for year in 9:
		Families.new_season(sim)
	t.check(Families.can_work(sim, child, "mine") and Families.mine(child).size == 1.0 and sim.tally.has("of_age"), "they never came of age")


func test_family_dont_pair_and_the_sour_part(t: SceneTree) -> void:
	var sim := fed(t) # a village
	var p: Person = sim.living()[0] # one of two
	var q: Person = sim.living()[1] # the other
	sim.tune.courtship_rate = 1.0
	p.opinion[q.id] = 60
	q.opinion[p.id] = 60
	p.kin[q.id] = "sibling"
	q.kin[p.id] = "sibling"
	Families.new_day(sim)
	t.check(Families.partner(sim, p) == null, "siblings became a couple")
	p.kin = {}
	q.kin = {}
	Families.new_day(sim)
	p.opinion[q.id] = -50
	Families.new_day(sim)
	t.check(Families.partner(sim, p) == null and Families.partner(sim, q) == null and p.kin.is_empty() and sim.tally.has("parted"), "they are still together")


func test_the_old_die(t: SceneTree) -> void:
	var sim := fed(t) # a village
	for p in sim.living():
		p.age_years = 70
	t.first(sim).age_years = 40
	Families.new_season(sim)
	t.check(sim.living().size() == 4, "old age kills in the first year")
	sim.day = 20
	for season in 40:
		Families.new_season(sim)
	t.check(sim.living() == [t.first(sim)] and sim.obituary(sim.people.values()[1]).contains("old age"), "%d are left" % sim.living().size())
