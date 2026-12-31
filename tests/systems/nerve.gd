extends RefCounted
## Tests of cover, height, light and panic. `t` is the test runner, tests/run_tests.gd.


func test_cover_height_and_light_change_the_aim(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # the world
	var p: Person = t.first(sim) # who shoots
	var q: Person = sim.living()[1] # who is shot at
	p.cell = t.at(5, 5)
	q.cell = t.at(13, 5)
	sim.day_time = 0.5
	t.check(not sim.is_night() and is_equal_approx(Nerve.aim(sim, p, q), 1.0), "open ground by day should change nothing")
	sim.finish_building(sim._add_building("wall", t.at(12, 5)), p)
	sim.map.refresh()
	t.check(is_equal_approx(Nerve.aim(sim, p, q), Nerve.COVER), "a wall should help whoever stands behind it")
	t.check(is_equal_approx(Nerve.aim(sim, q, p), 1.0), "the wall doesn't cover the other one")
	sim.finish_building(sim._add_building("watchtower", t.at(5, 6)), p)
	t.check(is_equal_approx(Nerve.aim(sim, q, p), 1.0) and Nerve.aim(sim, p, q) > Nerve.COVER, "a tower should help")
	sim.day_time = 0.95
	t.check(Nerve.aim(sim, q, p) < 1.0, "the dark should make it harder")


func test_people_run_when_someone_falls_unless_they_trust_whoever_is_beside_them(t: SceneTree) -> void:
	var ran := {"alone": 0, "friend": 0, "scarred": 0} # how many ran, of twenty
	for how in ran:
		var sim: Sim = t.flat(3) # the world
		var all := sim.living() # the three
		sim.add_creature("wolf", t.at(9, 5)).more.until = 99.0
		for k in 20:
			for j in 3:
				all[j].cell = t.at(5 + j, 5)
				all[j].traits = []
				all[j].more.erase("nerve")
			if how == "friend":
				all[0].opinion[all[2].id] = 60
				all[2].opinion[all[0].id] = 60
			elif how == "scarred":
				all[0].traits = ["battle_scarred"]
				all[2].traits = ["battle_scarred"]
			all[1].fallen = true
			Nerve.event(sim, {"kind": "fell", "who": all[1].id, "cell": all[1].cell})
			ran[how] += int(Nerve.running(sim, all[0]))
			if k == 19 and how == "alone":
				all[0].more.nerve = sim.tick + 100
				all[0].drafted = true
				sim.step()
				sim.step()
				t.check(all[0].task.get("job", "") == "flee", "they should run whatever the orders: %s" % all[0].task.get("label", ""))
	t.check(ran.alone > 3 and ran.friend == 0 and ran.scarred == 0, "who ran: %s" % ran)
