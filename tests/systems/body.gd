extends RefCounted
## Tests of wounds, illness and treatment. `t` is the test runner, tests/run_tests.gd.


func test_wounds_bleed_heal_and_are_treated(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # someone hurt, and someone to help
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 40, t.at(3, 3))
	var p: Person = t.first(sim) # who is hurt
	var q: Person = sim.living()[1] # who helps
	Body.hurt(sim, p, "bite", "legs", 0.4, "a test bit their {part}")
	t.check(Body.walk_pace(p) < 0.8 and Body.work_pace(p) == 1.0, "a hurt leg should slow walking and nothing else")
	t.check(t.until(sim, 600, func() -> bool: return not Body.untreated(p)), "nobody treated them")
	t.check(p.condition < 1.0, "the wound didn't bleed")
	t.check(q.id in p.ties.map(func(tie: Dictionary) -> int: return tie.who), "they don't remember who treated them")
	t.check(sim.held.is_empty() or not sim.held.has("t%d" % p.id), "the treatment is still reserved")
	t.check(t.until(sim, int(sim.day_ticks() * 8), func() -> bool: return p.wounds.is_empty()), "the wound never healed: %s" % [p.wounds])
	t.check(p.condition > 0.9, "their health never came back: %s" % p.condition)


func test_untreated_bites_kill(t: SceneTree) -> void:
	for priority in [0, 3]:
		var sim: Sim = t.flat(2) # the same wounds, without and with someone who treats people
		sim.tune.spoil_days = 500.0
		sim.drop("meal", 40, t.at(3, 3))
		for p in sim.living():
			p.priorities.heal = priority
		for key in ["legs", "arms", "torso"]:
			Body.hurt(sim, t.first(sim), "bite", key, 0.3, "")
		t.until(sim, int(sim.day_ticks() * 4), func() -> bool: return not t.first(sim).alive)
		t.check(t.first(sim).alive == (priority > 0), "with Treat at %d, alive is %s" % [priority, t.first(sim).alive])
	var alone: Sim = t.flat(1) # nobody else to help
	Body.hurt(alone, t.first(alone), "cut", "arms", 0.3, "")
	t.check(t.until(alone, 200, func() -> bool: return not Body.untreated(t.first(alone))), "someone alone never bound their own wound")


func test_the_fallen_are_carried_to_bed_and_fed(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # someone who can't get up, and a friend
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 40, t.at(3, 3))
	sim.finish_building(sim._add_building("bed", t.at(8, 3)), sim.living()[1])
	var p: Person = t.first(sim) # who falls
	p.condition = 0.2
	p.hunger = 0.4
	t.check(t.until(sim, 1000, func() -> bool: return Body.in_bed(p)), "nobody carried them to bed")
	t.check(p.cell == t.at(8, 3) and p.fallen, "they are at %s" % p.cell)
	sim.command({"do": "order", "person": p.id, "cell": t.at(0, 8)})
	t.check(t.until(sim, 3000, func() -> bool: return p.hunger > 0.5), "nobody fed them")
	t.check(p.cell == t.at(8, 3), "someone who had collapsed walked off")
	var loaded := Sim.restore(sim.snapshot()) # the same, saved and loaded
	for k in 500:
		sim.step()
		loaded.step()
	t.check(loaded.fingerprint() == sim.fingerprint(), "a game with someone in bed goes differently once loaded")
	t.check(t.until(sim, int(sim.day_ticks() * 3), func() -> bool: return not p.fallen), "they never got up")


func test_flu_spreads_and_passes(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # people living close together
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 60, t.at(3, 3))
	var p: Person = t.first(sim) # who falls ill
	sim.tune.flu_rate = 20.0
	Body.sicken(sim, p)
	t.check(t.until(sim, int(sim.day_ticks() * 6), func() -> bool: return p.illness.is_empty()), "the flu never passed: %s" % [p.illness])
	t.check(sim.tally.ill >= 2, "nobody else caught it")
	t.check(sim.living().size() == 3, "someone fed and warm died of flu")


func test_other_illnesses_each_need_their_own_care(t: SceneTree) -> void:
	for case in [["fever", false], ["lungs", true], ["husk", false]]: # an illness, and whether it can pass with nobody's care
		for care in [0.0, 1.0]:
			var sim: Sim = t.flat(1) # someone ill
			var p: Person = t.first(sim) # who
			Body.sicken(sim, p, case[0])
			p.illness.care = care
			if case[0] == "fever":
				Body.hurt(sim, p, "cut", "arms", 0.3, "")
				p.wounds[0].bad = care == 0.0
				p.wounds[0].care = care
			for k in 300: # fifteen days, as lung rot takes thirteen on its own
				p.warmth = 1.0
				p.hunger = 1.0
				Body._sicken(sim, p, 0.05)
			t.check(p.illness.is_empty() == (care > 0.0 or case[1]), "%s with care %.0f: %s" % [case[0], care, p.illness])


func test_cold_settles_in_the_lungs_and_bad_wounds_bring_fever(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # one frozen, one with a bad wound
	var p: Person = t.first(sim) # who is cold
	var q: Person = sim.living()[1] # who is hurt
	q.cell = t.at(20, 20)
	Body.hurt(sim, q, "cut", "torso", 0.3, "")
	q.wounds[0].bad = true
	for k in 200:
		p.warmth = 0.1
		if p.illness.is_empty():
			Body._sicken(sim, p, 0.05)
		if q.illness.is_empty():
			Body.harm(sim, q, 0.05)
	t.check(p.illness.get("kind", "") == "lungs" and q.illness.get("kind", "") == "fever", "%s and %s" % [p.illness, q.illness])


func test_the_ill_sleep_apart_when_they_can(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # two beds side by side and one far off
	var p: Person = t.first(sim) # who falls ill
	var beds: Array = [] # the three beds
	for c in [t.at(5, 3), t.at(6, 3), t.at(14, 3)]:
		var b: Building = sim._add_building("bed", c) # one bed
		sim.finish_building(b, p)
		beds.append(b)
	beds[0].owner = p.id
	beds[1].owner = sim.living()[1].id
	t.check(Body.free_bed(sim, p) == beds[0], "their own bed while they are well")
	Body.sicken(sim, p)
	t.check(Body.free_bed(sim, p) == beds[2], "apart once they are ill")


func test_lung_rot_passes_in_a_warm_bed_with_plain_care(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # mild weather
	var p: Person = t.first(sim) # who is ill
	var bed := sim._add_building("bed", t.at(5, 5)) # where they rest
	sim.finish_building(bed, p)
	for care in [0.45, 0.0]: # how well they are treated; 0 for not at all
		p.cell = bed.cell
		p.condition = 1.0
		p.illness = {"kind": "lungs", "sick": 0.3, "fight": 0.0, "care": care}
		sim._brain.begin(sim, p, Brain.task("rest", "Resting in bed", [["lie", bed.id]]))
		for k in 1000: # ten days at most, in hundredths of a day
			p.condition -= Body._sicken(sim, p, 0.01) * 0.01
			if p.illness.is_empty() or p.condition <= 0.0:
				break
		t.check((p.condition > 0.0) == (care > 0.0), "health %.2f with care %.2f" % [p.condition, care])
