extends RefCounted
## Tests of raids and defences. `t` is the test runner, tests/run_tests.gd. `sim` is the game and `bot` the scripted player.


## What a sensible player does about raiders: spikes before the door and a watchtower, from the second spring.
func play(sim: Sim, bot: Bot) -> void:
	if sim.day != 21 or bot.cabin == Vector3i.MAX:
		return
	var free := func(c: Vector3i) -> bool: return sim.why_not_build("watchtower", c) == "" # a place for it
	sim.command({"do": "build", "kind": "watchtower", "cells": [Bot.clear_space(sim, 1, 1, free)]})
	sim.command({"do": "build", "kind": "spikes", "cells": Bot.area(bot.cabin + Vector3i(2, bot.size.y + 1, 0), 5, 1)})


## A closed hut around tile `c` in `sim` with food in it. `kind` is what its walls are made of and `door` whether it has one.
func _hut(t: SceneTree, sim: Sim, c: Vector3i, kind: String, door: bool) -> void:
	for one in Bot.outline(c - Vector3i(2, 2, 0), 5, 5):
		sim.finish_building(sim._add_building("door" if door and one == c + Vector3i(0, 2, 0) else kind, one), t.first(sim))
	sim.drop("turnip", 40, c)
	sim.map.refresh()


func test_raiders_break_in_take_food_and_leave(t: SceneTree) -> void:
	var took: Array = [] # ticks until the way was broken, for each kind of wall
	for way in [["wall", true], ["wall", false], ["stone_wall", false]]:
		var sim: Sim = t.flat(1) # one person far off, asleep to it all
		sim.step()
		sim.creatures.clear()
		var hut: Vector3i = sim.egg.cell + Vector3i(15, 12, 0) # where the food is
		_hut(t, sim, hut, way[0], way[1])
		sim.state.raids.party = 1
		Raids.arrive(sim, "food", "")
		t.check(Squads.enemies(sim).size() == 3, "%d raiders came" % Squads.enemies(sim).size())
		for c in Squads.enemies(sim):
			c.cell = hut + Vector3i(6, 6, 0)
		var from := sim.tick # when they started
		t.check(t.until(sim, 1500, func() -> bool: return sim.tally.has("broken_in")), "they never broke through a %s" % way[0])
		took.append(sim.tick - from)
		t.check(t.until(sim, 3000, func() -> bool: return sim.tally.has("raid_lost") or sim.tally.has("raid_won")), "they never left")
		t.check(sim.tally.has("raid_lost") and sim.stock("turnip") <= 30, "they left with nothing: %d turnips" % sim.stock("turnip"))
	t.check(took[0] < took[1] and took[1] < took[2], "door, wood and stone took %s ticks" % [took])


func test_raiders_run_when_a_third_are_down(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one person
	sim.step()
	sim.creatures.clear()
	var group := Raids.arrive(sim, "food", "") # three raiders
	group[0].more.loot = {"kind": "turnip", "count": 7, "fresh": 1.0}
	Squads.hit(sim, group[0], 5.0, "stab", "")
	t.check(sim.stock("turnip") == 7, "the dead kept their loot")
	t.check(t.until(sim, 1500, func() -> bool: return sim.tally.has("raid_won")), "the rest stayed")


func test_spikes_hurt_raiders_and_not_people(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one person and spikes
	sim.step()
	sim.creatures.clear()
	var c: Vector3i = t.at(10, 6) # where the spikes are
	sim.finish_building(sim._add_building("spikes", c), t.first(sim))
	var raider: Creature = Raids.arrive(sim, "food", "")[0] # who treads on them
	raider.cell = c
	Raids.trod(sim, raider)
	t.check(raider.condition < 1.0, "the spikes did nothing")
	sim.creatures.clear()
	sim.command({"do": "order", "person": t.first(sim).id, "cell": c})
	for k in 200:
		sim.step()
	t.check(t.first(sim).wounds.is_empty(), "someone trod on their own spikes")


func test_raids_begin_in_the_second_spring_with_a_warning(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one person
	sim.tune.raids = 1.0
	sim.tune.wolves = 0.0
	sim.day = 15
	Raids.new_season(sim)
	t.check(sim.state.raids.next < 0.0, "a raid was planned in the first year")
	sim.day = 20
	Raids.new_season(sim)
	var due: float = sim.state.raids.next # when they come
	t.check(due > 20.0 and due < 25.0, "the first raid comes on day %s" % due)
	sim.finish_building(sim._add_building("watchtower", t.at(6, 6)), t.first(sim))
	sim.day = int(due) - 1
	sim.day_time = due - int(due) + 0.02
	Raids.update(sim)
	t.check(sim.tally.has("raid_seen") and not sim.alerts().filter(func(line: String) -> bool: return line.contains("coming")).is_empty(), "the watchtower saw nothing")
	sim.day += 1
	Raids.update(sim)
	t.check(Squads.enemies(sim).size() == 3 and sim.tally.has("raid"), "nobody came")
	var loaded := Sim.restore(sim.snapshot()) # the same, saved and loaded
	for k in 400:
		sim.step()
		loaded.step()
	t.check(loaded.fingerprint() == sim.fingerprint(), "a raid goes differently once loaded")


func test_archers_shoot_from_afar(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # someone with a bow
	sim.step()
	sim.creatures.clear()
	var p: Person = t.first(sim) # the archer
	p.gear.weapon = {"kind": "bow", "wear": 0.0}
	var wolf := sim.add_creature("wolf", p.cell + Vector3i(7, 0, 0)) # the target
	t.check(Squads.chase(sim, p, wolf) != Doer.FAILED and p.strike_at > sim.tick and p.path.is_empty(), "they didn't shoot from seven tiles")


func test_a_broken_wall_is_mended_first_in_the_cold(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # two people in a deep winter
	for key in ["spring_temp", "summer_temp", "autumn_temp", "winter_temp"]:
		sim.tune[key] = -10.0
	sim.drop("wood", 40, t.at(3, 3))
	var wall := sim._add_building("wall", t.at(8, 8)) # what breaks
	sim.finish_building(wall, t.first(sim))
	for x in 4:
		sim._add_building("table", t.at(3 + x, 5)) # other plans, closer by
	wall.rebuild = true
	sim.remove_building(wall)
	t.check(t.until(sim, 600, func() -> bool: return sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "wall" and b.built)), "the hole is still there")
	t.check(not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "table" and b.built), "tables came before the wall")


func test_the_freezing_mend_the_only_shelter(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # three people, chilled through, whose only room has a hole
	for key in ["spring_temp", "summer_temp", "autumn_temp", "winter_temp"]:
		sim.tune[key] = -20.0
	sim.drop("wood", 40, t.at(7, 7))
	for c in Bot.outline(t.at(5, 5), 6, 6):
		sim.finish_building(sim._add_building("wall", c), t.first(sim))
	var fire := sim._add_building("campfire", t.at(8, 8)) # in the middle of it
	sim.finish_building(fire, t.first(sim))
	fire.fuel = 24.0
	for p in sim.living():
		p.cell = t.at(8, 7)
		p.warmth = 0.1
	var hole: Building = sim.buildings[sim.map.building_at[WorldMap.index(t.at(10, 8))]] # the wall that falls
	hole.rebuild = true
	sim.remove_building(hole)
	t.check(t.until(sim, 250, func() -> bool: return sim.map.building_at[WorldMap.index(t.at(10, 8))] != 0 and sim.buildings[sim.map.building_at[WorldMap.index(t.at(10, 8))]].built), "they froze beside the hole")
