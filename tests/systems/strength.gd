extends RefCounted
## Tests of what a big god's strength is good for. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


func test_it_carries_trees(t: SceneTree) -> void:
	for size in [1, 2]:
		var sim := Big.world(t, size) # one god and four trees in a row
		sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": Bot.area(t.at(8, 8), 3, 3)})
		for x in 4:
			sim.map.set_feature(WorldMap.index(t.at(20 + x, 0)), WorldMap.Feature.TREE)
		sim.map.refresh()
		sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": Bot.area(t.at(20, 0), 4, 1)})
		sim.command({"do": "priority", "person": t.first(sim).id, "job": "chop", "level": 0})
		sim.god.hunger = 1.0
		sim.command({"do": "hand", "act": "point", "cell": t.at(20, 0)})
		t.check(t.until(sim, 900, func() -> bool: return sim.stock("wood") > 0), "size %d brought nothing: %s" % [size, sim.god.task])
		t.check(sim.stock("wood") >= size * Doer.TREE_WOOD, "size %d brought %d wood" % [size, sim.stock("wood")])


func test_a_ploughed_field_ripens_faster(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a field, half of it far from the plough
	for at in [t.at(10, 0), t.at(40, 0)]:
		sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": Bot.area(at, 3, 3)})
		for c in Bot.area(at, 3, 3):
			sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.CROP)
	sim.god.cell = t.at(11, 1)
	sim.god.task = Brain.task("plough", "Ploughing", [["plough"]])
	for k in 60:
		Strength.do_plough(sim, sim.god, [])
	t.check(sim.state.strength.ploughed.size() == 9, "it ploughed %d tiles" % sim.state.strength.ploughed.size())
	t.check(is_equal_approx(Strength.grows(sim, WorldMap.index(t.at(10, 0))), Strength.FASTER) and Strength.grows(sim, WorldMap.index(t.at(40, 0))) == 1.0, "the wrong field grows faster")
	Strength.harvested(sim, WorldMap.index(t.at(10, 0)))
	t.check(sim.state.strength.ploughed.size() == 8 and sim.state.strength.food > 0.0, "the harvest should use it up")


func test_it_ploughs_and_carries_by_itself(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # work of both kinds
	sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": Bot.area(t.at(8, 8), 3, 3)})
	sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": Bot.area(t.at(15, 0), 4, 4)})
	sim.map.set_feature(WorldMap.index(t.at(25, 5)), WorldMap.Feature.TREE)
	sim.map.refresh()
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [t.at(25, 5)]})
	sim.command({"do": "priority", "person": t.first(sim).id, "job": "chop", "level": 0})
	sim.god.hunger = 1.0
	sim.god.company = 1.0
	t.check(t.until(sim, 3000, func() -> bool: return ["plough", "haul_tree"].all(func(act: String) -> bool: return sim.god.act_at.has(act))), "it never did both: %s" % sim.god.act_at)


func test_it_lies_across_a_gap_and_nobody_gets_past(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a yard with one way in
	Big.ring(t, sim, t.at(20, -5), t.at(30, 5), 3)
	t.check(Strength.gap(sim, t.at(25, 6)) and not Strength.gap(sim, t.at(25, 25)), "it doesn't know a gap")
	sim.god.cell = t.at(25, 15)
	sim.god.trust = 1.0
	sim.god.hunger = 1.0
	sim.command({"do": "hand", "act": "point", "cell": t.at(25, 6)})
	t.check(t.until(sim, 400, func() -> bool: return Strength.lying(sim)), "it never lay down: %s" % [sim.god.task])
	t.check(Strength.blocks(sim, t.at(24, 6)) and Strength.blocks(sim, t.at(26, 6)) and not Strength.blocks(sim, t.at(25, 10)), "it doesn't fill the gap")
	var foe: Creature = Squads.pack(sim, "raider", 1, 1)[0] # someone who wants in
	foe.cell = t.at(25, 9)
	foe.task = Brain.task("loot", "Looting", [["go", t.at(25, 0)], ["wait", 5]])
	for k in 60:
		if sim.creatures.has(foe.id) and not foe.task.is_empty():
			sim._doer.run(sim, foe)
	t.check(foe.cell.y > 6, "they walked through it, to %s" % (foe.cell - t.at(0, 0)))
	sim.state.raids.groups[1] = {"want": "food", "size": 1, "down": 0, "took": {}, "thief": false, "from": "", "done": false}
	foe.more.until = sim.day + 5.0
	foe.cell = t.at(25, 8)
	t.check(Raids.plan(sim, foe).get("job", "") == "fight", "they should have to fight it")
	var well := foe.condition # before
	t.until(sim, 400, func() -> bool: return not sim.creatures.has(foe.id) or foe.condition < well)
	t.check(not sim.creatures.has(foe.id) or foe.condition < well, "it never bit them")
