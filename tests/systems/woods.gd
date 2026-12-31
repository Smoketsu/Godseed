extends RefCounted
## Tests of forests. `t` is the test runner, tests/run_tests.gd.


func test_forests_grow_back_but_never_over_what_people_made(t: SceneTree) -> void:
	var sim: Sim = Sim.start(2) # a normal map
	var began := Woods._trees(sim).size() # trees at the start
	for i in Woods._trees(sim).slice(0, floori(began / 2.0)):
		sim.map.set_feature(i, WorldMap.Feature.NONE)
	var yard := Bot.area(t.at(-20, -20), 6, 6) # somewhere people have painted
	for c in yard:
		sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.NONE)
	sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": yard})
	var left := Woods._trees(sim).size() # trees after felling
	sim.tune.tree_reseed = 0.04
	for k in 40:
		Woods.new_day(sim)
	var now := Woods._trees(sim).size() # trees two years later
	t.check(now > left * 1.2 and now <= began * 1.1, "%d trees at the start, %d after felling, %d later" % [began, left, now])
	t.check(yard.all(func(c: Vector3i) -> bool: return sim.map.feature[WorldMap.index(c)] != WorldMap.Feature.TREE or sim.map.zone[WorldMap.index(c)] == 0), "a tree grew in the store")


func test_a_thin_wood_grows_back_as_fast_as_a_thick_one(t: SceneTree) -> void:
	var sim: Sim = Sim.start(2) # a normal map
	for i in Woods._trees(sim).slice(100):
		sim.map.set_feature(i, WorldMap.Feature.NONE)
	for k in 40:
		Woods.new_day(sim)
	t.check(Woods._trees(sim).size() > 300, "only %d trees two years later" % Woods._trees(sim).size())
