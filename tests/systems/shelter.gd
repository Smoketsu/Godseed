extends RefCounted
## Tests of sheltering against a big god. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## Someone cold in a storm, far from any fire, near a god of size `size`.
static func caught(t: SceneTree, size: int) -> Sim:
	var sim := Big.world(t, size) # the world
	for b in sim.buildings.values():
		sim.remove_building(b)
	sim.god.cell = t.at(30, 0)
	sim.god.hunger = 1.0
	t.first(sim).cell = t.at(20, 0)
	t.first(sim).warmth = 0.3
	sim.storm = true
	sim.outdoor = -12.0
	return sim


func test_its_side_keeps_them_alive(t: SceneTree) -> void:
	var warmth: Array = [] # after a while, for each size
	for size in 3:
		var sim := caught(t, size) # one storm
		var p: Person = t.first(sim) # who is out in it
		for k in 300:
			sim.storm = true
			sim.outdoor = -12.0
			sim.god.hunger = 1.0
			p.hunger = 1.0
			sim.step()
		warmth.append(p.warmth)
		t.check(Shelter.at_side(sim, p) == (size > 0), "size %d: at %s, god at %s, doing %s" % [size, p.cell, sim.god.cell, p.task])
	t.check(warmth[0] < warmth[1] and warmth[1] < warmth[2] and warmth[1] > 0.1, "%s" % [warmth])


func test_not_indoors_nor_in_fair_weather(t: SceneTree) -> void:
	var sim := caught(t, 1) # a storm that ends
	var p: Person = t.first(sim) # who is out in it
	t.check(not Shelter.first(sim, p, sim._brain).is_empty(), "they should make for it")
	sim.storm = false
	t.check(Shelter.first(sim, p, sim._brain).is_empty(), "no need in fair weather")
	sim.storm = true
	p.fallen = true
	t.check(Shelter.first(sim, p, sim._brain).is_empty(), "they can't walk")
