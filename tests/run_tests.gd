extends SceneTree
## Automatic tests of the rules. Run them all from the project folder with:
##   godot --headless --script tests/run_tests.gd
## Systems in Data.SYSTEMS have their tests in tests/systems, one file each.
## Add  -- name  to run only tests whose name contains that word. The exit code is the number of failures.

## Failed checks so far. Unit: checks. Range: 0 upward. Changed by: check().
var failures: int = 0
## Name of the running test. Unit: none. Range: any test method. Changed by: _initialize().
var current: String = ""


## Runs every method whose name starts with "test_".
func _initialize() -> void:
	await process_frame # the window only takes part in the scene from the first frame
	var only := OS.get_cmdline_user_args() # words that choose tests; empty runs all
	for method in get_method_list():
		if not method.name.begins_with("test_") or not (only.is_empty() or Array(only).any(func(word: String) -> bool: return word in method.name)):
			continue
		current = method.name
		var before := failures # failures before this test
		var began := Time.get_ticks_msec() # when it started
		await call(current) # some tests wait for the screen
		print("%s  %s  (%.1f s)" % ["ok  " if failures == before else "FAIL", current, (Time.get_ticks_msec() - began) / 1000.0])
	for name in Data.SYSTEMS: # each system's own tests
		if not ResourceLoader.exists("res://tests/systems/%s.gd" % name):
			continue
		var group: RefCounted = load("res://tests/systems/%s.gd" % name).new() # its tests
		for method in group.get_method_list():
			current = method.name
			if not current.begins_with("test_") or not (only.is_empty() or Array(only).any(func(word: String) -> bool: return word in current or word == name)):
				continue
			var before := failures # failures before this test
			await group.call(current, self)
			print("%s  %s: %s" % ["ok  " if failures == before else "FAIL", name, current])
	print("%d failed" % failures)
	quit(failures)


## Counts a failure and prints `message` unless `passed`.
func check(passed: bool, message: String) -> void:
	if not passed:
		failures += 1
		print("      %s: %s" % [current, message])


## A small quiet world: flat grass, `count` people, no starting goods and mild weather.
func flat(count: int = 1) -> Sim:
	var sim := Sim.start(1, count) # the world
	for i in range(WorldMap.AREA, WorldMap.AREA * 2):
		sim.map.terrain[i] = WorldMap.Terrain.GRASS
		sim.map.feature[i] = 0
	for p in sim.living():
		p.traits = [] # tests give people only the traits they are about
		p.trait_at = {}
	sim.items.clear()
	sim.map.item_at.fill(0)
	sim.map.rebuild()
	for key in ["spring_temp", "summer_temp", "autumn_temp", "winter_temp"]:
		sim.tune[key] = 18.0
	return sim


## Steps `sim` up to `most` times and returns true as soon as `done` (-> bool) is true.
func until(sim: Sim, most: int, done: Callable) -> bool:
	for k in most:
		sim.step()
		if done.call():
			return true
	return false


## The first person in `sim`.
func first(sim: Sim) -> Person:
	return sim.people.values()[0]


## A tile `x`, `y` steps from the egg on layer `z`.
func at(x: int, y: int, z: int = 0) -> Vector3i:
	return Vector3i(MapMaker.EGG.x + x, MapMaker.EGG.y + y, z)


func test_ids_are_unique() -> void:
	var sim := Sim.start(3) # a new game
	var seen := {} # IDs found
	for group in [sim.people, sim.items, sim.buildings]:
		for id in group:
			check(not seen.has(id) and id == group[id].id, "ID %d is used twice or doesn't match" % id)
			seen[id] = true
	check(sim.people.size() == 8, "eight people should start")


func test_every_start_is_playable() -> void:
	for seed_value in range(1, 21):
		var sim := Sim.start(seed_value) # one start
		for p in sim.living():
			check(sim.map.can_reach(p.cell, sim.doorstep()), "seed %d: %s starts cut off" % [seed_value, p.name])
		var trees := Bot.nearest(sim, WorldMap.Feature.TREE, 20).filter(func(c: Vector3i) -> bool: return sim.map.spot_beside(sim.doorstep(), c) != Vector3i.MAX) # trees in reach
		check(trees.size() >= 5, "seed %d: only %d of the nearest 20 trees can be reached" % [seed_value, trees.size()])


func test_every_land_is_playable() -> void:
	for biome in Data.biomes:
		for seed_value in range(1, 21):
			var sim := Sim.start(seed_value, 8, biome) # one start
			var where := "%s, seed %d: " % [biome, seed_value] # shown with each problem
			var door := sim.doorstep() # the middle of the settlement
			check(sim.living().all(func(p: Person) -> bool: return sim.map.can_reach(p.cell, door)), where + "someone starts cut off")
			for want in [[WorldMap.Feature.TREE, 20, 10], [WorldMap.Feature.BUSH, 25, 15], [WorldMap.Feature.RUIN, 10, 5]]: # what the first days need, how many to look at and how many must be in reach
				var near := Bot.nearest(sim, want[0], want[1]).filter(func(c: Vector3i) -> bool: return sim.map.spot_beside(door, c) != Vector3i.MAX) # those in reach
				check(near.size() >= want[2], where + "only %d of the nearest %d of feature %d can be reached" % [near.size(), want[1], want[0]])
			for test in [Bot.soil.bind(sim), Bot.open_tile.bind(sim)]: # a field, and a cabin
				var spot := Bot.clear_space(sim, 4, 5, test) if test.get_method() == &"soil" else Bot.clear_space(sim, 9, 7, test) # where it fits
				check(spot != Vector3i.MAX and sim.map.can_reach(door, spot), where + "no room in reach for a %s" % ("field" if test.get_method() == &"soil" else "cabin"))
			var ground := range(WorldMap.AREA, WorldMap.AREA * 2).map(WorldMap.cell_of).filter(sim.map.can_stand) # tiles to stand on
			var reached := ground.filter(func(c: Vector3i) -> bool: return sim.map.can_reach(door, c)).size() # those in reach
			check(reached > ground.size() * 0.7, where + "only %d of %d tiles can be reached" % [reached, ground.size()])


func test_lands_differ() -> void:
	var count := {} # land -> [trees, ruins, water, rock] on the ground
	for biome in Data.biomes:
		var sim := Sim.start(1, 8, biome) # one map of each, from the same seed
		var ground := sim.map.terrain.slice(WorldMap.AREA, WorldMap.AREA * 2) # its ground
		var grows := sim.map.feature.slice(WorldMap.AREA, WorldMap.AREA * 2) # what stands on it
		count[biome] = [grows.count(WorldMap.Feature.TREE), grows.count(WorldMap.Feature.RUIN), ground.count(WorldMap.Terrain.WATER), ground.count(WorldMap.Terrain.ROCK)]
		check(is_equal_approx(sim.outdoor - Sim.start(1).outdoor, Data.biomes[biome].degrees), "%s has the wrong weather" % biome)
		for trouble in Data.biomes[biome].troubles:
			check(Data.more.happenings.own.troubles.has(trouble), "%s names an unknown trouble, %s" % [biome, trouble])
	check(count.marsh[2] > count.forest[2] * 3, "the marsh isn't wet: %s" % count)
	check(count.hills[0] < count.forest[0] * 0.6 and count.hills[3] > count.forest[3], "the hills aren't bare: %s" % count)
	check(count.city[1] > count.forest[1] * 3, "the city has few ruins: %s" % count)
	check(count.heights[3] > count.city[3] * 2, "the heights have little rock: %s" % count)


func test_crops_in_dry_hills_need_water() -> void:
	var sim := flat() # grass, with a pool in one corner
	sim.map.biome = "hills"
	sim.map.set_terrain(WorldMap.index(at(-14, 6)), WorldMap.Terrain.WATER)
	for c in [at(-12, 6), at(12, 6)]:
		sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.CROP)
	check(Happenings.grows(sim, WorldMap.index(at(-12, 6))) == 1.0, "a crop beside water is slowed")
	check(Happenings.grows(sim, WorldMap.index(at(12, 6))) == Happenings.DRY, "a crop far from water isn't slowed")


func test_saves_from_before_lands_are_forests() -> void:
	var data := Sim.start(1).snapshot() # made to look like an older save
	data.map.erase("biome")
	var sim := Sim.restore(data) # the opened save
	check(sim.map.biome == "forest" and sim.fingerprint() == Sim.start(1).fingerprint(), "the older save changed")
	var marsh := Sim.start(1, 8, "marsh") # a save from another land
	check(Sim.restore(marsh.snapshot()).map.biome == "marsh", "a save forgot its land")


func test_same_seed_and_commands_give_same_result() -> void:
	var prints: Array = [] # one fingerprint from each run
	for run in 2:
		var sim := Sim.start(11) # the same game twice
		Bot.new().play(sim, 2)
		prints.append(sim.fingerprint())
	check(prints[0] == prints[1], "two runs differ")


func test_save_and_load_continue_identically() -> void:
	for seed_value in [5, 6, 7]:
		var sim := Sim.start(seed_value) # the original game
		Bot.new().play(sim, 2)
		var bytes := var_to_bytes(sim.snapshot()) # what a save file holds
		var loaded := Sim.restore(bytes_to_var(bytes)) # the loaded copy
		check(loaded.fingerprint() == sim.fingerprint(), "seed %d: the loaded game differs at once" % seed_value)
		for k in 6000:
			sim.step()
			loaded.step()
		check(loaded.fingerprint() == sim.fingerprint(), "seed %d: the loaded game drifts apart later" % seed_value)


func test_newer_save_is_refused() -> void:
	var data := Sim.start(1).snapshot() # a save
	data.version = Sim.SAVE_VERSION + 1
	check(Sim.restore(data) == null, "a save from a newer version was opened")


func test_saves_from_the_short_year_still_open() -> void:
	var data := Sim.start(1).snapshot() # made to look like a save from when seasons had two days
	data.version = 1
	data.day = 15 # year 2, winter, day 2
	data.tune.year_minutes = 20.0
	data.storm_start = 14.75
	data.events[0].day = 6 # the first winter day of year 1
	var sim := Sim.restore(data) # the opened save
	check(Sim.date(sim.day) == "Year 2, winter, day 2", "the date became " + Sim.date(sim.day))
	check(is_equal_approx(sim.storm_start, 35.75), "the storm moved to %f" % sim.storm_start)
	check(Sim.date(sim.events[0].day) == "Year 1, winter, day 1", "an event moved to " + Sim.date(sim.events[0].day))
	check(is_equal_approx(sim.day_ticks(), 1500.0), "days changed length")


func test_random_streams_are_separate() -> void:
	var a := Sim.start(4) # one game
	var b := Sim.start(4) # the same game
	for k in 50:
		a.rng("social").randf()
	check(a.rng("weather").randi() == b.rng("weather").randi(), "using one stream changed another")


func test_nobody_starves_beside_food() -> void:
	var sim := flat(8) # eight people with plenty
	sim.drop("turnip", 400, at(4, 4))
	for k in int(sim.day_ticks() * 3):
		sim.step()
		if sim.stock("turnip") > 20:
			for p in sim.living():
				check(p.hunger > 0.0, "%s went hungry with food nearby" % p.name)
		if failures:
			return
	check(sim.living().size() == 8, "someone died")


func test_low_wood_sends_farmers_to_the_trees() -> void:
	var sim := flat(1) # someone who would rather farm
	var p := first(sim) # them
	p.priorities = {"farm": 1, "chop": 3}
	sim.map.set_zone(WorldMap.index(at(4, 4)), WorldMap.Zone.FIELD)
	sim.map.set_feature(WorldMap.index(at(12, 12)), WorldMap.Feature.TREE)
	sim.map.set_mark(WorldMap.index(at(12, 12)), WorldMap.Mark.CHOP)
	var fire := sim._add_building("campfire", at(8, 8)) # it burns wood
	sim.finish_building(fire, p)
	fire.lit = true
	sim.map.refresh()
	check(sim._brain._work(sim, p).get("job") == "chop", "they farm while the fire goes out")
	sim.drop("wood", 200, at(9, 9))
	check(sim._brain._work(sim, p).get("job") != "chop", "they chop with plenty of wood in store")


func test_wood_comes_home_before_winter() -> void:
	var sim := flat(1) # someone who would rather farm
	var p := first(sim) # them
	p.priorities = {"farm": 1, "haul": 4}
	sim.drop("meal", 40, at(10, 9))
	sim.map.set_zone(WorldMap.index(at(4, 4)), WorldMap.Zone.FIELD)
	sim.map.set_zone(WorldMap.index(at(7, 7)), WorldMap.Zone.STORE)
	sim.finish_building(sim._add_building("campfire", at(8, 8)), p)
	sim.drop("wood", 60, at(30, 9)) # left where it was felled
	sim.map.refresh()
	check(sim._brain._work(sim, p).get("job") == "farm", "they haul wood in spring, with a field to dig")
	sim.day = Sim.DAYS_PER_SEASON * 2
	check("wood" in sim._brain._work(sim, p).get("label", ""), "the wood lies far away in autumn")


func test_a_dying_fire_is_fed_before_anyone_rests() -> void:
	var sim := flat(1) # someone tired and cold
	var p := first(sim) # them
	for x in range(-3, 4):
		for y in range(-3, 4):
			if absi(x) == 3 or absi(y) == 3:
				sim.finish_building(sim._add_building("door" if x == 0 and y == 3 else "wall", at(12 + x, 12 + y)), p)
	var fire := sim._add_building("campfire", at(12, 12)) # in a closed room
	sim.finish_building(fire, p)
	sim.drop("wood", 60, at(20, 20))
	sim.map.refresh()
	p.cell = at(13, 13)
	p.hunger = 1.0
	p.rest = 0.1
	p.warmth = 0.34
	sim.outdoor = -20.0
	fire.fuel = 1.0
	sim._brain.think(sim, p)
	check(p.task.label == "Feeding the fire", "%s while the fire goes out" % p.task.label)


func test_hungry_people_see_to_the_fields() -> void:
	var sim := flat(1) # someone who would rather chop
	var p := first(sim) # them
	p.priorities = {"farm": 3, "chop": 1}
	sim.drop("wood", 200, at(9, 9))
	sim.map.set_zone(WorldMap.index(at(4, 4)), WorldMap.Zone.FIELD)
	sim.map.set_feature(WorldMap.index(at(12, 12)), WorldMap.Feature.TREE)
	sim.map.set_mark(WorldMap.index(at(12, 12)), WorldMap.Mark.CHOP)
	check(sim._brain._work(sim, p).get("job") == "farm", "they chop while the fields lie bare and there is nothing to eat")
	sim.drop("meal", 40, at(10, 9))
	check(sim._brain._work(sim, p).get("job") == "chop", "they farm with plenty to eat")


func test_fields_are_sown_before_berries_are_picked() -> void:
	var sim := flat(1) # one farmer
	var field := WorldMap.index(at(9, 9)) # a bare field tile
	sim.map.set_zone(field, WorldMap.Zone.FIELD)
	sim.map.set_feature(WorldMap.index(at(3, 5)), WorldMap.Feature.BUSH, 1.0)
	sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": [at(3, 5)]})
	var plan := sim._brain._job_farm(sim, first(sim)) # what they would do
	check(plan.get("label", "") == "Sowing", "with berries nearer they start %s" % plan.get("label", "nothing"))
	sim.map.set_feature(field, WorldMap.Feature.CROP)
	check(sim._brain._job_farm(sim, first(sim)).get("label", "") == "Picking berries", "with the field sown they pick nothing")


func test_no_food_kills_and_leaves_a_grave() -> void:
	var sim := flat(2) # two people with nothing
	for p in sim.living():
		p.hunger = 0.0
	check(until(sim, int(sim.day_ticks() * 3), func() -> bool: return sim.living().is_empty()), "nobody died without food")
	check(sim.tally.get("death", 0) == 2, "deaths were not recorded")
	check(sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "grave").size() == 2, "graves are missing")
	check(sim.egg.feeling == "grief", "the egg did not notice")


func test_building_finishes_and_uses_materials() -> void:
	var sim := flat() # one person
	sim.drop("wood", 10, at(4, 4))
	sim.command({"do": "build", "kind": "wall", "cells": [at(6, 6), at(7, 6)]})
	check(until(sim, 1500, func() -> bool: return sim.map.sealed[WorldMap.index(at(6, 6))] == 1 and sim.map.sealed[WorldMap.index(at(7, 6))] == 1), "the walls were never built")
	check(sim.stock("wood") == 4, "10 wood less two walls should leave 4, not %d" % sim.stock("wood"))
	check(not sim.map.can_stand(at(6, 6)), "people can walk through the wall")


func test_all_eight_jobs_finish() -> void:
	var sim := flat(8) # everyone
	var map := sim.map # shorthand
	sim.drop("wood", 120, at(4, 4))
	sim.drop("turnip", 160, at(5, 4)) # enough that some stays in store until the harvest
	map.set_feature(WorldMap.index(at(8, 0)), WorldMap.Feature.TREE)
	map.set_feature(WorldMap.index(at(-8, 0)), WorldMap.Feature.RUIN)
	map.set_terrain(WorldMap.index(at(-9, 3)), WorldMap.Terrain.ROCK)
	map.set_feature(WorldMap.index(at(9, 5)), WorldMap.Feature.BUSH, 1.0)
	map.refresh()
	sim.egg.warmth = 0.3
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [at(8, 0)]})
	sim.command({"do": "mark", "mark": WorldMap.Mark.MINE, "cells": [at(-8, 0), at(-9, 3)]})
	sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": [at(9, 5)]})
	sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": Bot.area(at(4, 8), 3, 2)})
	sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": Bot.area(at(-6, 6), 3, 3)})
	sim.command({"do": "zone", "zone": WorldMap.Zone.CLEAN, "cells": [at(0, 6)]})
	map.dirt[WorldMap.index(at(0, 6))] = 1.0
	sim.command({"do": "build", "kind": "campfire", "cells": [at(0, 4)]})
	var done := func() -> bool: return map.feature[WorldMap.index(at(8, 0))] == 0 and map.feature[WorldMap.index(at(-8, 0))] == 0 and map.terrain[WorldMap.index(at(-9, 3))] == WorldMap.Terrain.STONY and map.growth[WorldMap.index(at(9, 5))] < 0.95 and sim.tally.has("harvest_first") and sim.tally.has("cooked") and map.dirt[WorldMap.index(at(0, 6))] < 0.4 and map.item_at[WorldMap.index(at(-5, 6))] > 0 and sim.egg.warmth > 0.7 # all eight have been done
	check(until(sim, int(sim.day_ticks() * 6), done), "a job was never finished: %s, %s" % [sim.egg.warmth, sim.tally])


func test_priority_zero_is_never_done() -> void:
	var sim := flat() # one person
	sim.map.set_feature(WorldMap.index(at(8, 0)), WorldMap.Feature.TREE)
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [at(8, 0)]})
	sim.command({"do": "priority", "person": first(sim).id, "job": "chop", "level": 0})
	check(not until(sim, 800, func() -> bool: return sim.stock("wood") > 0), "they chopped with the job turned off")
	sim.command({"do": "priority", "person": first(sim).id, "job": "chop", "level": 1})
	check(until(sim, 800, func() -> bool: return sim.stock("wood") > 0), "they never chopped with the job turned on")


func test_direct_order_comes_first() -> void:
	var sim := flat() # one person
	sim.map.set_feature(WorldMap.index(at(8, 0)), WorldMap.Feature.TREE)
	sim.command({"do": "priority", "person": first(sim).id, "job": "chop", "level": 0})
	sim.command({"do": "order", "person": first(sim).id, "cell": at(8, 0)})
	check(first(sim).task.get("job", "") == "chop", "the order was not taken up at once")
	check(until(sim, 300, func() -> bool: return sim.stock("wood") > 0), "the order was not finished")


func test_reservations_are_returned() -> void:
	var sim := Sim.start(9) # a busy game
	Bot.new().play(sim, 1)
	for p in sim.living():
		sim._doer.stop(sim, p)
	check(sim.held.is_empty(), "things are still held: %s" % [sim.held])
	for item in sim.items.values():
		check(item.reserved == 0, "%d %s are still promised" % [item.reserved, item.kind])
		check(sim.map.item_at[WorldMap.index(item.cell)] == item.id, "a stack of %s is lost" % item.kind)


func test_rooms_keep_warmth() -> void:
	var sim := flat() # one person
	for key in ["spring_temp", "summer_temp"]:
		sim.tune[key] = -10.0
	for c in Bot.outline(at(4, 4), 6, 6):
		sim.finish_building(sim._add_building("wall" if c != at(6, 9) else "door", c), first(sim))
	var fire := sim._add_building("campfire", at(6, 6)) # inside
	sim.finish_building(fire, first(sim))
	fire.fuel = 24
	for k in 300:
		sim.step()
	check(sim.temp_at(at(5, 5)) > 10.0, "the room is %.0f degrees" % sim.temp_at(at(5, 5)))
	check(sim.temp_at(at(20, 20)) < 0.0, "it is warm outdoors")
	check(sim.temp_at(at(5, 5)) > sim.temp_at(at(3, 5)) + 10.0, "the wall makes no difference")
	sim.remove_building(sim.buildings[sim.map.building_at[WorldMap.index(at(4, 6))]])
	sim.map.refresh()
	check(sim.map.room_of(WorldMap.index(at(5, 5))) == -1, "it still counts as a room with a hole in the wall")


func test_walled_in_people_get_out() -> void:
	var sim := flat() # one person
	for c in Bot.outline(first(sim).cell - Vector3i(2, 2, 0), 5, 5):
		sim.finish_building(sim._add_building("wall", c), first(sim))
	sim.map.refresh()
	check(not sim.map.can_reach(first(sim).cell, sim.doorstep()), "the walls don't close")
	check(until(sim, 600, func() -> bool: return sim.map.can_reach(first(sim).cell, sim.doorstep())), "they stayed shut in")
	check(sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "wall").size() == 16, "the wall they took down was forgotten")


func test_layers_connect_by_stairs() -> void:
	var sim := flat() # one person
	sim.drop("wood", 60, at(4, 4))
	sim.command({"do": "build", "kind": "wall", "cells": [at(9, 6)]})
	sim.command({"do": "build", "kind": "stairs_down", "cells": [at(6, 6)]})
	sim.command({"do": "build", "kind": "stairs_up", "cells": [at(8, 6)]})
	check(until(sim, 1500, func() -> bool: return sim.map.stairs.size() == 2), "the stairs were never built")
	check(sim.map.can_reach(first(sim).cell, at(6, 6, -1)) and sim.map.can_reach(first(sim).cell, at(8, 6, 1)), "the other layers can't be reached")
	sim.command({"do": "mark", "mark": WorldMap.Mark.MINE, "cells": [at(6, 7, -1), at(6, 8, -1)]})
	sim.command({"do": "build", "kind": "floor", "cells": [at(8, 7, 1)]})
	check(until(sim, 1500, func() -> bool: return sim.map.can_stand(at(6, 8, -1)) and sim.map.can_stand(at(8, 7, 1))), "nobody worked on the other layers")
	var path := sim.map.find_path(at(6, 8, -1), at(8, 7, 1)) # from below to above
	check(not path.is_empty() and path.back() == at(8, 7, 1), "no path from below to above")
	sim.command({"do": "order", "person": first(sim).id, "cell": at(6, 8, -1)})
	check(until(sim, 300, func() -> bool: return first(sim).cell == at(6, 8, -1)), "they didn't walk down")


func test_house_sized_paths_need_five_tiles() -> void:
	var sim := flat() # an open field
	check(not sim.map.find_wide_path(Vector3i(60, 30, 0), Vector3i(60, 70, 0), 5).is_empty(), "no way across open ground")
	for x in WorldMap.SIZE:
		if x < 58 or x > 61:
			sim.map.set_terrain(WorldMap.index(Vector3i(x, 50, 0)), WorldMap.Terrain.ROCK)
	sim.map.refresh()
	check(sim.map.find_wide_path(Vector3i(60, 30, 0), Vector3i(60, 70, 0), 5).is_empty(), "it fitted through a gap of four")
	check(not sim.map.find_path(Vector3i(60, 30, 0), Vector3i(60, 70, 0)).is_empty(), "people should fit through")
	sim.map.set_terrain(WorldMap.index(Vector3i(62, 50, 0)), WorldMap.Terrain.GRASS)
	sim.map.refresh()
	check(not sim.map.find_wide_path(Vector3i(60, 30, 0), Vector3i(60, 70, 0), 5).is_empty(), "it didn't fit through a gap of five")


func test_cold_keeps_food_and_warmth_spoils_it() -> void:
	var sim := flat() # one person
	for p in sim.living():
		p.priorities = {}
	sim.drop("meal", 5, at(20, 20))
	sim.map.set_terrain(WorldMap.index(at(20, 20, -1)), WorldMap.Terrain.CAVE)
	sim.map.refresh()
	sim.drop("meal", 5, at(20, 20, -1))
	for k in int(sim.day_ticks() * 0.6):
		sim.step()
		first(sim).hunger = 1.0
	var warm: Item = sim.items.values()[0] # left on the ground
	var cool: Item = sim.items.values()[1] # left in the cellar
	check(cool.fresh > warm.fresh + 0.1, "the cellar didn't help: %.2f and %.2f" % [cool.fresh, warm.fresh])


func test_egg_reacts() -> void:
	var sim := flat(4) # some people
	sim.egg.warmth = 0.21
	for key in ["spring_temp", "summer_temp"]:
		sim.tune[key] = 0.0
	for p in sim.living():
		p.priorities = {}
	check(until(sim, 800, func() -> bool: return sim.egg.cold), "it never felt the cold")
	check(sim.mood_parts(first(sim)).any(func(part: Array) -> bool: return part[0] == "The egg is cold"), "nobody minds")
	sim.command({"do": "priority", "person": first(sim).id, "job": "tend", "level": 1})
	check(until(sim, 1500, func() -> bool: return sim.egg.warmth > 0.5), "tending didn't warm it")


func test_news_spreads_by_talking() -> void:
	var sim := flat(3) # some people
	var p: Person = sim.living()[0] # the witness
	var q: Person = sim.living()[1] # someone who wasn't there
	q.cell = at(30, 30)
	var event := sim.note("break", p) # something worth telling
	check(p.id in event.saw and q.id not in event.saw, "witnesses are wrong")
	sim._chat(p, q)
	check(q.id in event.heard, "the news didn't spread")


func test_tuning_changes_the_rules() -> void:
	var sim := flat() # one person
	sim.command({"do": "tune", "name": "hunger_per_day", "value": 99.0})
	check(sim.tune.hunger_per_day == Data.tuning.hunger_per_day.max, "the value was not kept inside its limits")
	var before := first(sim).hunger # hunger before
	sim.step()
	check(absf(before - first(sim).hunger - sim.tune.hunger_per_day / sim.day_ticks()) < 0.00001, "hunger doesn't follow the tuning value")
	sim.command({"do": "tune", "name": "year_minutes", "value": 100})
	check(is_equal_approx(sim.day_ticks(), 3000.0), "a 100 minute year should have 3000 ticks a day")


func test_report_replays_exactly() -> void:
	var sim := Sim.start(21) # a game being played
	Bot.new().play(sim, 1)
	Reports.checkpoint(sim)
	var start := sim.tick # when the checkpoint was made
	for k in 900:
		if k == 200:
			sim.command({"do": "tune", "name": "walk_speed", "value": 6.0})
		if k == 400:
			sim.command({"do": "order", "person": first(sim).id, "cell": at(3, 6)})
		sim.step()
	var folder := Reports.write(sim, "It felt \"slow\" here.\nTest note", null) # the saved report
	var report := Reports.open(folder) # read back
	check(report.note == "It felt \"slow\" here.\nTest note", "the note changed")
	check(report.start.tick == start, "the replay starts at the wrong time")
	var replay := Reports.Replay.new(report) # plays it again
	while not replay.finished():
		replay.step()
	check(replay.sim.fingerprint() == sim.fingerprint(), "the replay ended differently")
	var zip := folder.path_join("test.zip") # the packed report, written out to read it
	FileAccess.open(zip, FileAccess.WRITE).store_buffer(Reports.pack(folder))
	var reader := ZIPReader.new() # opens it
	check(reader.open(zip) == OK and "replay.godseed" in reader.get_files() and "report.txt" in reader.get_files(), "the zip lacks its files")
	reader.close()
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func test_saves_from_older_versions_open() -> void:
	for file in DirAccess.get_files_at("res://tests/saves"):
		var data := Reports.fetch("res://tests/saves".path_join(file)) # a save made while that milestone was the newest
		var sim := Sim.restore(data) if data else null # the game in it
		check(sim != null, file + " doesn't open")
		if sim == null:
			continue
		var people := sim.living().size() # who lived there
		for k in 300:
			sim.step()
		check(people > 0 and sim.living().size() > 0 and sim.tick > data.tick, file + " doesn't play on")


func test_speed_is_measured() -> void:
	var pace := Pace.new() # nothing measured yet
	check(pace.text().contains("no frames"), "made up frames")
	for now in [1000, 21000, 41000, 241000]: # two frames of 20 ms and a freeze of 200
		pace.frame(now)
	pace.tick(4.0, 7)
	pace.tick(2.0, 8)
	check(Array(pace.frames) == [20.0, 20.0, 200.0] and pace.freezes == 1, "frames are %s" % pace.frames)
	check(pace.text().contains("2 ticks, 3.00 ms each, slowest 4.0 ms at tick 7"), pace.text())


func test_every_game_makes_new_people() -> void:
	var seen := {} # names and traits of each game's founders
	for seed_value in range(1, 41):
		var sim := Sim.start(seed_value) # one game
		var group := sim.living() # its founders
		seen[str(group.map(func(p: Person) -> Array: return [p.name, p.traits]))] = true
		var letters := {} # first letters of their names
		var pairs := {} # trait pairs
		var pasts := {} # what they did before
		var cards: Array = [] # every trait anyone has
		var family := 0 # people with family here
		var rivals := 0 # people who dislike someone
		for p in group:
			letters[p.name[0]] = true
			pairs[str(p.traits)] = true
			pasts[p.bio] = true
			cards.append_array(p.traits)
			family += p.kin.size()
			rivals += p.opinion.values().filter(func(points: int) -> bool: return points < 0).size()
			check(p.traits.size() == 2 and p.traits[0] != p.traits[1], "seed %d: %s has traits %s" % [seed_value, p.name, p.traits])
			check(p.age_years >= 18 and p.age_years <= 68, "seed %d: someone is %d" % [seed_value, p.age_years])
			check(p.urgent.size() == 3 and p.lines.size() >= 5 and p.opinion.size() == 7, "seed %d: %s lacks words or ties" % [seed_value, p.name])
			for id in p.kin:
				var gap := absi(p.age_years - sim.people[id].age_years) # years between them
				check(gap >= 20 if p.kin[id] in ["parent", "child"] else gap <= 12, "seed %d: a %s is %d years apart" % [seed_value, p.kin[id], gap])
		check(letters.size() == 8 and pairs.size() == 8 and pasts.size() == 8, "seed %d: founders are too alike" % seed_value)
		check(cards.all(func(key: String) -> bool: return cards.count(key) <= 2), "seed %d: a trait appears three times" % seed_value)
		check(family == 2 and rivals == 2, "seed %d: %d have family and %d a rival" % [seed_value, family, rivals])
	check(seen.size() == 40, "only %d of 40 games had different people" % seen.size())


func test_people_have_their_own_words_when_cold() -> void:
	var sim := flat(2) # two people
	var p := first(sim) # the cold one
	p.warmth = 0.1
	sim._chat(p, sim.living()[1])
	check(p.say == p.urgent.cold, "a cold person says " + p.say)


## A flat world with `count` people where only the first has a trait, `key`, ready to act on.
func one_trait(key: String, count: int) -> Sim:
	var sim := flat(count) # the world
	first(sim).traits = [key]
	return sim


## Lights a fire beside the egg in `sim` and sits everyone at it on the first evening.
func fireside(sim: Sim) -> void:
	var fire := sim._add_building("campfire", at(5, 5)) # the fire
	fire.built = true
	fire.fuel = 20.0
	fire.lit = true
	sim.day_time = 0.79
	for p in sim.living():
		p.hunger = 0.9
		p.rest = 0.7
		p.cell = at(5, 7)


func test_a_hoarder_hides_food_and_gives_it_up_in_a_famine() -> void:
	var sim := one_trait("hoarder", 3) # the world
	var p := first(sim) # the hoarder
	sim.drop("turnip", 30, at(6, 6))
	check(until(sim, 1500, func() -> bool: return sim.tally.has("hoard_first")), "nothing was hidden")
	var hidden: Array = sim.items.values().filter(func(item: Item) -> bool: return item.keeper == p.id) # what they hid
	check(hidden.size() == 1 and hidden[0].count == 10, "%d stacks are hidden" % hidden.size())
	for item in sim.items.values():
		if item.keeper == 0:
			sim.remove_item(item, item.count)
	for q in sim.living():
		q.hunger = 0.0
	var other: Person = sim.living()[1] # someone hungry
	check(sim.stock("turnip") == 0 and sim._brain.food_for(sim, other) == null, "others can see hidden food")
	until(sim, 20, func() -> bool: return false)
	check(sim._remembers(other, "hoard"), "nobody minds hidden food")
	check(until(sim, 6000, func() -> bool: return other.hunger > 0.1), "nobody was fed")
	check(sim.living().size() == 3, "someone died beside hidden food")


func test_a_wanderer_leaves_and_brings_something_back() -> void:
	var sim := one_trait("wanderer", 2) # the world
	var p := first(sim) # the wanderer
	sim.drop("meal", 20, at(4, 4))
	var far := [0.0] # furthest they got from the egg
	check(until(sim, 6000, func() -> bool:
		far[0] = maxf(far[0], WorldMap.distance(p.cell, sim.egg.cell))
		return sim.tally.has("roam_back")), "they never came back")
	check(far[0] > 25.0, "they only went %d tiles" % far[0])
	check(p.alive and p.hunger > 0.0, "the walk nearly killed them")


func test_sleeping_anywhere_takes_someones_bed() -> void:
	var sim := one_trait("sleeps_anywhere", 2) # the world
	var p := first(sim) # who sleeps anywhere
	var q: Person = sim.living()[1] # whose bed it is
	var bed := sim._add_building("bed", at(5, 5)) # the only bed
	bed.built = true
	bed.owner = q.id
	p.cell = at(5, 6)
	q.cell = at(9, 9)
	sim._brain.begin(sim, p, sim._brain._sleep(sim, p))
	check(p.task.steps[1][1] == bed.id and bed.owner == q.id, "they didn't take the nearest bed")
	sim._brain.begin(sim, q, sim._brain._sleep(sim, q))
	check(q.task.steps[1][1] == 0, "two people share one bed")
	check(sim._remembers(q, "bed") and sim.tally.has("bed_taken_first"), "nobody noticed")


func test_a_night_owl_works_late_and_starts_slowly() -> void:
	var sim := one_trait("night_owl", 2) # the world
	for k in 12:
		sim.map.terrain[WorldMap.index(at(6 + k % 4, 6 + floori(k / 4.0)))] = WorldMap.Terrain.ROCK
		sim.map.set_mark(WorldMap.index(at(6 + k % 4, 6 + floori(k / 4.0))), WorldMap.Mark.MINE)
	sim.map.rebuild()
	sim.day_time = 0.88
	for p in sim.living():
		p.rest = 0.6
	until(sim, 100, func() -> bool: return false)
	check(first(sim).task.get("job", "") == "mine", "the owl is " + first(sim).task.get("label", "idle"))
	check(sim.living()[1].task.get("job", "") == "sleep", "the other one is up too")
	sim.day_time = 0.3
	check(Traits.pace(sim, first(sim)) < 1.0, "the owl is quick in the morning")


func test_a_loner_is_quick_alone_and_leaves_company() -> void:
	var sim := one_trait("loner", 2) # the world
	var p := first(sim) # the loner
	var q: Person = sim.living()[1] # company
	for r in [p, q]:
		r.cell = at(6, 6) if r == p else at(20, 20)
		r.task = Brain.task("chop", "Chopping", [["wait", 1000]])
	check(Traits.pace(sim, p) == 2.0, "a loner alone is no quicker")
	q.cell = at(7, 6)
	check(Traits.pace(sim, p) == 1.0, "a loner in company is still quick")
	until(sim, 25, func() -> bool: return sim.tally.has("tools_down_first"))
	check(p.task.job == "idle", "the loner stayed")
	p.task = Brain.task("chop", "Chopping", [["wait", 1000]])
	p.task.ordered = true
	p.trait_at = {}
	until(sim, 25, func() -> bool: return false)
	check(p.task.job == "chop", "the loner walked off from a direct order")


func test_a_story_keeps_everyone_up() -> void:
	var sim := one_trait("storyteller", 4) # the world
	fireside(sim)
	var q: Person = sim.living()[1] # a listener
	var old := sim.note("built_first", first(sim), null, "door") # news the listener missed
	old.saw.erase(q.id)
	check(until(sim, 400, func() -> bool: return sim.tally.has("tale")), "no story was told")
	check(sim.knows(q, old), "the listener didn't hear the news")
	until(sim, 1000, func() -> bool: return sim.day_time > 0.93)
	check(q.task.get("job", "") == "gather", "the listener went to bed")
	until(sim, 200, func() -> bool: return sim.day_time > 0.98)
	check(q.task.get("job", "") == "sleep", "the listener never went to bed")


func test_a_worrier_fells_unmarked_trees_at_dusk() -> void:
	var sim := one_trait("worrier", 1) # the world
	sim.map.set_feature(WorldMap.index(at(8, 8)), WorldMap.Feature.TREE)
	sim.map.rebuild()
	sim.day_time = 0.75
	first(sim).hunger = 0.9
	check(until(sim, 300, func() -> bool: return sim.stock("wood") > 0), "the tree still stands")
	check(Traits.wants(sim, first(sim)) == "", "a worrier fells tree after tree and keeps a neglected village warm")
	first(sim).trait_at.clear()
	sim.map.set_feature(WorldMap.index(at(8, 8)), WorldMap.Feature.TREE)
	sim.map.rebuild()
	sim.drop("wood", 200, at(4, 4))
	sim.day_time = 0.75
	check(Traits.wants(sim, first(sim)) == "", "they worry with plenty of wood")


func test_low_wood_brings_a_warning() -> void:
	var sim := flat(1) # the world
	sim.day = 11 # autumn
	var fire := sim._add_building("campfire", at(6, 6)) # what burns the wood
	sim.finish_building(fire, first(sim))
	fire.lit = true
	var warned := func() -> bool: return sim.alerts().any(func(line: String) -> bool: return line.contains("wood")) # whether the player is told
	check(warned.call(), "no warning with a fire and no wood in autumn")
	sim.drop("wood", 60, at(3, 3))
	check(not warned.call(), "a warning with a week of wood")


func test_the_generous_share_their_meal() -> void:
	var sim := one_trait("generous", 2) # the world
	var p := first(sim) # who shares
	var q: Person = sim.living()[1] # who is hungrier
	sim.drop("meal", 1, p.cell)
	p.hunger = 0.4
	q.hunger = 0.1
	q.task = Brain.task("idle", "Resting", [["wait", 1000]])
	check(until(sim, 200, func() -> bool: return sim.tally.has("shared_first")), "nothing was shared")
	check(q.hunger > 0.35 and p.hunger > 0.6 and p.hunger < 0.75, "the halves are %.2f and %.2f" % [q.hunger, p.hunger])


func test_the_egg_drawn_sit_up_some_nights() -> void:
	var nights := 0 # nights spent with the egg
	for k in 20:
		var sim := one_trait("egg_drawn", 1) # one evening
		sim.rng("traits").seed = k
		sim.day_time = 0.88
		first(sim).rest = 0.5
		first(sim).hunger = 0.9
		if until(sim, 200, func() -> bool: return sim.tally.has("vigil_first")):
			nights += 1
	check(nights > 3 and nights < 17, "%d of 20 nights were spent with the egg" % nights)


func test_a_hot_temper_shouts_when_wronged() -> void:
	var sim := one_trait("hot_tempered", 3) # the world
	var near: Person = sim.living()[2] # in earshot
	near.cell = first(sim).cell
	Traits.wrong(sim, first(sim), sim.living()[1], "bed", "They took my bed")
	check(sim.tally.has("argument") and sim._remembers(near, "shouting"), "nobody heard a thing")
	Traits.wrong(sim, near, first(sim), "bed", "They took my bed")
	check(sim.tally.argument == 1, "someone calm argued too")


func test_wrongs_and_kindness_change_opinions_for_a_season() -> void:
	var sim := flat(3) # the world
	var p := first(sim) # who feels it
	var q: Person = sim.living()[1] # who did it
	Traits.wrong(sim, p, q, "bed", "They took my bed")
	Traits.wrong(sim, p, q, "bed", "They took my bed")
	check(p.opinion[q.id] == 0 and p.ties.size() == 1, "one night counts as %d" % (10 - p.opinion[q.id]))
	for k in 5:
		sim.tick += sim.ticks(0.6)
		Traits.wrong(sim, p, q, "bed", "They took my bed")
	check(p.opinion[q.id] == -30, "the same wrong adds up to %d" % p.opinion[q.id])
	check(Ties.strongest(sim, p, 3)[0][2] == "Took my bed 6 times", "the panel says " + str(Ties.strongest(sim, p, 3)))
	sim.tick += sim.ticks(5.1)
	Ties.fade(sim, p)
	check(p.opinion[q.id] == 10 and p.ties.is_empty(), "a season later it is %d" % p.opinion[q.id])
	p.opinion[q.id] = 95
	Ties.feel(sim, p, q, "fed")
	sim.tick += sim.ticks(5.1)
	Ties.fade(sim, p)
	check(p.opinion[q.id] == 95, "wearing off at the limit leaves %d" % p.opinion[q.id])
	var hot: Person = sim.living()[2] # forgives by morning
	hot.traits = ["hot_tempered"]
	sim.day_time = 0.6
	Traits.wrong(sim, hot, q, "bed", "They took my bed")
	sim.tick += sim.ticks(0.7)
	Ties.fade(sim, hot)
	check(hot.opinion[q.id] == 10, "a hot temper is still angry in the morning")


func test_people_who_dislike_each_other_sit_apart_and_argue() -> void:
	var sim := flat(4) # the world
	fireside(sim)
	var p := first(sim) # one of the two
	var q: Person = sim.living()[1] # the other
	Ties.feel(sim, p, q, "road_left", true)
	until(sim, 60, func() -> bool: return false)
	check(p.task.get("job", "") == "gather" and q.task.get("job", "") == "gather", "they aren't at the fire")
	check(WorldMap.distance(p.cell, q.cell) > 4.0, "they sit %.1f tiles apart" % WorldMap.distance(p.cell, q.cell))
	var before: int = p.opinion[q.id] # opinion before they talk
	sim._chat(q, p)
	check(p.say == Data.ties.road_left.accuse and q.say == Data.ties.road_left.deny, "they said %s and %s" % [p.say, q.say])
	check(p.opinion[q.id] == before and sim.tally.has("quarrel_first"), "arguing changed their minds")
	Ties.share_danger(sim, sim.living(), "storm")
	check(not Ties.sour(p, q) and sim.tally.has("mended"), "the storm mended nothing")


func test_friends_bring_food_and_fetch_each_other_from_the_cold() -> void:
	var sim := flat(2) # the world
	var p := first(sim) # who helps
	var q: Person = sim.living()[1] # who needs it
	p.opinion[q.id] = 50
	sim.drop("meal", 5, at(4, 4))
	q.hunger = 0.1
	q.task = Brain.task("chop", "Chopping", [["wait", 1000]])
	check(until(sim, 300, func() -> bool: return sim.tally.has("fed_first")), "no food was brought")
	check(q.hunger > 0.6 and q.opinion[p.id] >= 20, "help did nothing")
	var fire := sim._add_building("campfire", at(5, 5)) # somewhere warm
	fire.built = true
	fire.fuel = 20.0
	fire.lit = true
	for key in ["spring_temp", "summer_temp", "autumn_temp", "winter_temp"]:
		sim.tune[key] = -5.0
	sim._update_weather()
	p.cell = at(5, 6)
	p.warmth = 1.0
	q.cell = at(16, 16)
	q.warmth = 0.24
	p.help_at = 0
	sim._doer.stop(sim, p)
	q.task = Brain.task("sleep", "Sleeping", [["wait", 1000], ["sleep", 0]])
	check(until(sim, 200, func() -> bool: return sim.tally.has("fetched_first")), "nobody came")
	check(q.task.get("job", "") == "warm", "the friend is " + q.task.get("label", "idle"))


func test_saves_from_before_traits_still_open() -> void:
	var sim := Sim.start(1) # the game
	var data := sim.snapshot() # made to look like a save from before traits
	data.rng_state.erase("traits")
	for p in data.people:
		p.erase("traits")
		for key in ["trait_at", "ties", "help_at"]:
			p.erase(key)
	for item in data.items:
		item.erase("keeper")
	var loaded := Sim.restore(data) # the opened save
	check(loaded.living().size() == 8 and loaded.living().all(func(p: Person) -> bool: return p.traits.is_empty() and sim.people[p.id].name == p.name), "the people changed")
	Bot.new().play(loaded, 2)
	check(loaded.living().size() == 8, "people died in an opened save")


## A flat world with four people round a fire. The first has just died, late in the morning.
func bereaved() -> Sim:
	var sim := flat(4) # the world
	var fire := sim._add_building("campfire", at(0, 5)) # where they will gather
	fire.built = true
	fire.fuel = 40.0
	sim.map.touch(WorldMap.index(fire.cell))
	for p in sim.living():
		p.hunger = 1.0
		p.rest = 1.0
	sim._die(first(sim), "cold")
	return sim


func test_a_wake_halves_grief() -> void:
	var sim := bereaved() # the game
	var lost: Person = sim.people.values()[0] # who died
	var grief := func(p: Person) -> float: # mood points p's grief costs
		return p.memories.reduce(func(total: float, m: Dictionary) -> float: return total + (m.value if m.key == "grief%d" % lost.id else 0.0), 0.0)
	var all := func(p: Person) -> float: # mood points from every memory p has
		return p.memories.reduce(func(total: float, m: Dictionary) -> float: return total + m.value, 0.0)
	var before := {} # person ID -> [grief, all memories] just before the wake
	check(until(sim, int(sim.day_ticks()), func() -> bool:
		if not lost.mourned:
			for p in sim.living():
				before[p.id] = [grief.call(p), all.call(p)]
		return lost.mourned), "nobody held a wake")
	check(sim.is_evening(), "the wake was not in the evening")
	check(lost.eulogy.contains(lost.name), "nobody said anything about them: " + lost.eulogy)
	check(sim.singers.size() >= 2, "only %d came" % sim.singers.size())
	for id in sim.singers:
		var p: Person = sim.people[id] # a mourner
		check(before[id][0] < 0.0 and is_equal_approx(grief.call(p), before[id][0] * 0.5), "%s's grief went from %.1f to %.1f" % [p.name, before[id][0], grief.call(p)])
		check(is_equal_approx(all.call(p) - before[id][1], grief.call(p) - before[id][0]), "the wake gave %s some other good mood" % p.name)
	check(sim.tally.wake == 1, "there were %d wakes" % sim.tally.wake)
	for k in 100:
		sim.step()
	check(not sim.singers.is_empty() and sim.people[sim.singers[0]].say.contains("♪"), "nobody sang")


func test_deaths_of_one_day_weigh_less_each() -> void:
	var weights: Array = [] # what three griefs cost, all on one day and then on three days
	for apart in [false, true]:
		var sim := flat(5) # the game
		var q: Person = sim.living()[4] # who mourns
		for p in sim.living().slice(0, 3):
			q.traits = [] # so much loss may harden them, which isn't what this is about
			sim._die(p, "cold")
			sim.day += int(apart)
		weights.append(sim.mood_parts(q).reduce(func(sum: float, part: Array) -> float: return sum + (part[1] if part[0].ends_with(" died") else 0.0), 0.0))
	check(weights[0] / weights[1] > 0.5 and weights[0] / weights[1] < 0.7, "three deaths weigh %.1f on one day and %.1f on three" % weights)


func test_a_storm_delays_the_wake() -> void:
	var sim := bereaved() # the game
	sim.storm_start = 0.0
	sim.storm_end = 0.99
	while sim.day == 0:
		sim.step()
	check(not sim.people.values()[0].mourned, "the wake was held in the storm")
	check(until(sim, int(sim.day_ticks()), func() -> bool: return sim.people.values()[0].mourned), "the wake was never held")


func test_no_wake_when_nobody_is_left() -> void:
	var sim := bereaved() # the game
	for p in sim.living():
		sim._die(p, "cold")
	for k in int(sim.day_ticks()):
		sim.step()
	check(sim.tally.get("wake", 0) == 0, "the dead held a wake")


func test_eulogies_are_true() -> void:
	var sim := flat(3) # the game
	var lost := first(sim) # who will be spoken of
	var friend: Person = sim.living()[1] # saw it
	var absent: Person = sim.living()[2] # was far away
	sim.events.clear()
	absent.cell = at(20, 20)
	sim.note("built_first", lost, null, "door")
	check(sim._recall(friend, lost) == "%s built our first door. I was there." % lost.name, "the friend says " + sim._recall(friend, lost))
	check(sim._recall(absent, lost).begins_with("I wish"), "someone who wasn't there says " + sim._recall(absent, lost))


func test_only_three_can_be_pinned() -> void:
	var sim := Sim.start(1) # the game
	for p in sim.living().slice(0, 4):
		sim.command({"do": "pin", "person": p.id, "on": true})
	check(sim.pinned().size() == 3, "%d are pinned" % sim.pinned().size())
	check(Sim.restore(sim.snapshot()).pinned().size() == 3, "pins are not saved")
	sim.command({"do": "pin", "person": sim.pinned()[0].id, "on": false})
	check(sim.pinned().size() == 2, "nobody was unpinned")


func test_deaths_stay_on_screen() -> void:
	var world := WorldView.new() # the world on screen
	var hud := Hud.new() # the menus
	hud.world = world
	root.add_child(world)
	root.add_child(hud)
	var sim := Sim.start(1) # the game
	world.show_game(sim)
	hud.show_people()
	hud.skip_news()
	var speeds: Array = [] # speeds the menus asked for
	hud.speed_chosen.connect(func(value: int) -> void:
		speeds.append(value)
		world.speed = value)
	world.speed = 6.0
	var lost := first(sim) # the first to die
	sim._die(lost, "cold")
	hud.refresh()
	check(hud._news.visible and hud._obituaries == [lost.id], "the obituary is not shown")
	check(speeds == [1], "speeds asked for: %s" % [speeds])
	world.speed = 6.0
	sim._die(first(sim), "cold")
	hud.refresh()
	check(speeds == [1] and hud._obituaries.size() == 2, "a second death slowed the game again, or is not waiting")
	var button := hud._news.find_children("*", "Button", true, false)[0] as Button # closes the first one
	button.pressed.emit()
	check(hud._news.visible and hud._obituaries.size() == 1, "closing one obituary closed both")
	var friend := first(sim) # someone the player follows
	sim.command({"do": "pin", "person": friend.id, "on": true})
	sim.note("break", friend)
	hud.refresh()
	check(hud._pinned_news.size() == 1, "news of a pinned person is not kept")
	hud.free()
	world.free()


## Runs `check_it` with the player's settings at their start values, and puts the real ones back afterwards.
func with_settings(check_it: Callable) -> void:
	var kept := FileAccess.get_file_as_bytes(Sound.SETTINGS) if FileAccess.file_exists(Sound.SETTINGS) else PackedByteArray() # the file as it was
	DirAccess.remove_absolute(Sound.SETTINGS)
	Settings.load_all()
	await check_it.call()
	DirAccess.remove_absolute(Sound.SETTINGS)
	if not kept.is_empty():
		FileAccess.open(Sound.SETTINGS, FileAccess.WRITE).store_buffer(kept)
	Settings.load_all()


func test_settings_are_kept_and_reach_a_new_game() -> void:
	await with_settings(func() -> void:
		var sim := Sim.start(1) # a game with everything as designed
		var plain := sim.tune.duplicate() # its rules
		Settings.begin(sim)
		check(sim.tune == plain, "the rules changed without a choice")
		Settings.put("tune", "allow_vats", 0.0)
		Settings.put("play", "hard", "gentle")
		Sound.set_level("Music", 0.5)
		Settings.put("screen", "calm", true)
		Settings.load_all()
		Settings.begin(sim)
		check(sim.tune.allow_vats == 0.0 and sim.tune.raids < plain.raids and Settings.of("screen", "calm"), "a choice was lost")
		check(Sound.level("Music") == 0.5, "the sound level was lost")
		for key in Data.difficulties:
			for name in Data.difficulties[key].tune:
				check(Data.tuning.has(name), "%s changes %s, which doesn't exist" % [key, name])
		for name in Settings.ACTS:
			check(Data.tuning.has(name), "%s can't be turned off" % name))


func test_keys_can_be_changed() -> void:
	await with_settings(func() -> void:
		check(Settings.action(KEY_E) == "stroke" and Settings.words("Stroke it (E)") == "Stroke it (E)", "the first keys are wrong")
		Settings.bind("stroke", KEY_B)
		check(Settings.action(KEY_B) == "stroke" and Settings.action(KEY_E) == "build", "the two keys didn't change places")
		check(Settings.words("Stroke it (E), or F1: rules") == "Stroke it (B), or F1: rules", Settings.words("Stroke it (E), or F1: rules"))
		var used := Settings.KEYS.keys().map(func(name: String) -> int: return Settings.key(name)) # every key
		for code in used:
			check(used.count(code) == 1, "%s does two things" % OS.get_keycode_string(code)))


func test_a_serious_moment_slows_the_game_as_chosen() -> void:
	await with_settings(func() -> void:
		check(Settings.serious(6) == 1 and Settings.serious(0) == 0, "it doesn't slow down")
		Settings.put("play", "serious", "pause")
		check(Settings.serious(6) == 0, "it doesn't pause")
		Settings.put("play", "serious", "nothing")
		check(Settings.serious(6) == 6, "it slows down anyway"))


func test_an_easy_country_has_easy_years() -> void:
	var hard := [0, 0] # years with a trouble, when hard_years is 1 and when it is 0
	for k in 2:
		for seed_value in 6:
			var sim := Sim.start(seed_value + 1) # one country
			sim.tune.hard_years = 1.0 - k
			sim.day = Sim.DAYS_PER_YEAR
			Happenings.new_season(sim)
			hard[k] += int(sim.state.happenings.trouble != "")
	check(hard == [6, 0], "years with a trouble: %s" % [hard])


func test_someone_new_gets_through_the_winter_by_the_goals_alone() -> void:
	for land in Data.biomes:
		var sim := Sim.start(3, 8, land) # a first game in this land
		Bot.new().follow(sim, Sim.DAYS_PER_YEAR)
		check(sim.living().size() >= 5, "%s: %d of %d lived through the winter" % [land, sim.living().size(), sim.people.size()])
		check(sim.egg.lessons.has("winter"), "%s: the egg didn't" % land)


func test_goals_and_warnings_lead_somewhere() -> void:
	await with_settings(func() -> void:
		var screen := SubViewport.new() # where the menus are drawn
		screen.size = Vector2i(1280, 720)
		root.add_child(screen)
		var world := WorldView.new() # the world on screen
		var hud := Hud.new() # the menus
		hud.world = world
		screen.add_child(world)
		screen.add_child(hud)
		var sim := Sim.start(1) # the game
		world.show_game(sim)
		var asked: Array = [] # pages, windows and speeds asked for
		hud.page_asked.connect(func(page: String) -> void: asked.append(page))
		hud.window_asked.connect(func(name: String) -> void: asked.append(name))
		hud.speed_chosen.connect(func(value: int) -> void: asked.append(value))
		for step in Data.guide:
			world.set_tool({})
			asked.clear()
			hud._goal = step
			check(hud._pointed() != null, "%s points at nothing" % step.id)
			hud.go(step.way)
			check(not world.tool.is_empty() or not asked.is_empty(), "%s leads nowhere" % step.id)
			check(not step.way.has("page") or ResourceLoader.exists("res://ui/pages/%s.gd" % step.way.page), "%s has no page" % step.id)
		world.set_tool({})
		hud.refresh()
		check(hud._goal.id == "fire" and hud._near == sim.egg.cell, "the first goal is %s" % [hud._goal])
		Settings.put("play", "guide", false)
		hud.refresh()
		check(hud._goal.is_empty(), "the goals can't be turned off")
		for k in 12: # more warnings than fit
			sim.people.values()[k % 8].hunger = 0.0
		sim.outdoor = -5.0
		sim.egg.cold = true
		for p in sim.living():
			p.warmth = 0.0
			p.name = "Somebody with a long name"
		hud.refresh()
		await process_frame
		await process_frame
		hud.refresh()
		await process_frame
		check(not hud._lessons_frame.get_global_rect().intersects(hud._commands_box.get_global_rect()), "warnings run under the commands: %s" % hud._lessons_frame.get_global_rect())
		for one in sim.warnings():
			check(one[0] is String and not one[1].is_empty(), "%s leads nowhere" % [one])
			check(not one[1].has("page") or ResourceLoader.exists("res://ui/pages/%s.gd" % one[1].page), "%s has no page" % [one])
		screen.queue_free())


func test_every_system_warning_has_a_page_or_a_way() -> void:
	for pair in Systems.having("alerts"):
		if not ResourceLoader.exists("res://ui/pages/%s.gd" % pair[0]): # then each of its warnings must say where it leads
			var code := FileAccess.get_file_as_string("res://sim/systems/%s.gd" % pair[0]) # its rules
			check("{\"person\"" in code or "{\"group\"" in code or "{\"window\"" in code or "{\"page\"" in code or pair[0] == "growing", "%s warns without a way" % pair[0])


func test_village_pages_appear_when_they_matter() -> void:
	var sim := Sim.start(1) # a new game
	var pages := Data.SYSTEMS.filter(func(name: String) -> bool: return ResourceLoader.exists("res://ui/pages/%s.gd" % name)) # every page
	var count := func() -> int: return pages.filter(func(name: String) -> bool: return load("res://ui/pages/%s.gd" % name).matters(sim)).size() # pages shown now
	check(count.call() <= 2, "%d pages on the first day" % count.call())
	sim.day = Sim.DAYS_PER_SEASON * 2
	check(count.call() > 6 and count.call() < pages.size(), "%d pages in autumn" % count.call())
	sim.day = Sim.DAYS_PER_YEAR
	var hidden := pages.filter(func(name: String) -> bool: return not load("res://ui/pages/%s.gd" % name).matters(sim)) # those still hidden in year two
	check(hidden.size() <= 1, "still hidden in year two: %s" % [hidden])
	for name in pages:
		check(load("res://ui/pages/%s.gd" % name).ABOUT.length() < 100, "%s says too much about itself" % name)


func test_the_screen_is_laid_out_without_overlaps() -> void:
	var screen := SubViewport.new() # the smallest screen the game is drawn at
	screen.size = Vector2i(1280, 720)
	root.add_child(screen)
	var world := WorldView.new() # the world on screen
	var hud := Hud.new() # the menus
	hud.world = world
	screen.add_child(world)
	screen.add_child(hud)
	var sim := Sim.start(1) # the game
	world.show_game(sim)
	hud.show_people()
	hud.skip_news()
	var p := first(sim) # someone with as much to say as anyone has
	p.bio = "Sold cloth from a cart, and most of the truth with it."
	sim.day_time = 0.99
	sim.day = 39
	sim.storm = true
	for q in sim.living().slice(1, 5):
		for key in ["bed", "walked_off", "shouted"]:
			Ties.feel(sim, p, q, key)
		p.kin[q.id] = "sibling"
		p.remember("bed%d" % q.id, "%s walked off when I came to help" % q.name, -6, 99999)
	world.look_at_person(p.id)
	hud._open_tools("Build")
	hud.refresh()
	for k in 4: # the layout settles over a few frames
		await process_frame
	var parts := {"bar": hud._date.get_parent().get_parent(), "colonists": hud._people_scroll.get_parent(), "commands": hud._tools_frame.get_parent(), "pop-out": hud._inspector_frame, "lessons": hud._lessons_frame} # what must not overlap
	var names := parts.keys() # their names
	for a in names.size():
		var box: Rect2 = parts[names[a]].get_global_rect() # where this one is
		var least: Vector2 = parts[names[a]].get_combined_minimum_size() # room it needs
		check(Rect2(0, 0, 1280, 720).encloses(box) and box.size.x >= least.x and box.size.y >= least.y, "the %s is at %s and needs %s" % [names[a], box, least])
		for b in range(a + 1, names.size()):
			check(not box.intersects(parts[names[b]].get_global_rect()), "the %s covers the %s" % [names[a], names[b]])
	sim.state.research.known = Data.more.research.own.ideas.keys() # every building there is; the lessons are over by then
	hud._open_tools("")
	hud._open_tools("Build")
	for k in 4:
		await process_frame
	for name in ["bar", "colonists", "pop-out"]:
		check(not parts.commands.get_global_rect().intersects(parts[name].get_global_rect()), "with every idea known the commands cover the %s" % name)
	for k in 9: # a long story, and the longest farewell, must fit too
		sim.note("argument", p, sim.living()[1])
		sim.events[-1].text = "Somebody with a long name and another with a longer one argued about what really happened that night."
	for tab in Hud.TABS:
		hud._tab = tab
		hud.refresh()
		for k in 4:
			await process_frame
		var card := hud._inspector_frame.get_global_rect() # where the card is
		check(card.position.y >= 52 and card.size.x >= hud._inspector_frame.get_combined_minimum_size().x, "the %s tab is at %s" % [tab, card])
	for alive in [true, false]:
		if not alive:
			p.eulogy = "Somebody said: they were the one who sat with the egg when nobody else would, and it knew them by their step."
			sim._die(p, "cold")
			hud.skip_news()
		hud.refresh()
		for k in 4:
			await process_frame
		check(hud._inspector_frame.get_global_rect().position.y >= 52, "a long story covers the bar, at %s" % hud._inspector_frame.get_global_rect())
	hud._open_person(p.id)
	check(not hud._inspector_frame.visible, "a second click doesn't close the pop-out")
	var bare: Vector3i = sim.map.nearest_where(sim.egg.cell + Vector3i(6, 6, 0), 20, func(c: Vector3i) -> bool: return sim.map.building_at[WorldMap.index(c)] == 0) # ground with nothing on it
	hud.picked = {"tile": bare}
	hud.refresh()
	check(not hud._inspector_frame.visible, "a click on the ground opens a panel")
	for people in [2, 8, 30]: # with thirty the row has a scroll bar
		while hud._people_box.get_child_count() < people:
			var card := Control.new() # stands in for one more person
			card.custom_minimum_size.x = Hud.CARD
			hud._people_box.add_child(card)
		hud._show_ground(bare)
		for k in 4:
			await process_frame
			hud._show_ground(bare)
		var words: Rect2 = hud._ground.get_global_rect() # where the text is
		check(hud._ground.visible and words.end.y <= hud._people_scroll.get_parent().get_global_rect().position.y - Hud.GROUND_GAP and words.end.x <= 1280, "with %d people the text about the ground is at %s, and the row at %s" % [people, words, hud._people_scroll.get_parent().get_global_rect()])
	sim.state.worship.opened = true
	hud.refresh()
	await process_frame
	check(hud._more_button.get_global_rect().end.x <= 1280, "the bar runs off the screen, to %s" % hud._more_button.get_global_rect().end.x)
	hud.show_people()
	GodMind.hatch(sim) # the same again with a hatchling, for the longest pop-outs
	var g := sim.god # shorthand
	var long: Person = sim.living()[0] # someone with much to say
	long.god_reason = "went to sleep in %s's bed while they were still in it" % long.name
	for q in sim.living().slice(1, 5):
		for key in ["bed", "walked_off", "shouted"]:
			Ties.feel(sim, long, q, key)
		long.kin[q.id] = "sibling"
	for act in Data.god.acts:
		g.habits[GodMind.situation(act)] = {"value": 0.5, "count": 3, "by": "Somebody"}
	hud.skip_news()
	long.god_wrong = {"key": GodMind.situation("snatch"), "stop": Data.god.acts.snatch.stop, "tick": sim.tick}
	Prayers.open(sim, long, "manners")
	for step in ["", "hand_slap", "hand_throw"]: # the first steps of raising it, as they are done
		sim.tally[step] = 1
		hud.refresh()
		for k in 4:
			await process_frame
		check(hud._lessons_frame.size.y >= hud._lessons_frame.get_combined_minimum_size().y and hud._lessons_frame.get_global_rect().encloses(hud._lessons.get_global_rect()), "the lessons spill out of their panel, %s in %s" % [hud._lessons.size, hud._lessons_frame.size])
	g.trust_why = {"strokes": 0.02, "you ignored it when it asked to play": -0.02}
	g.trust_before = {"your first kind touch": 0.05, "two days or more without you": -0.02}
	sim.state.growing.size = 1
	for page in [[g.id, "hand"], [g.id, "body"], [g.id, "learned"], [long.id, "thoughts"], [long.id, "ties"]]:
		hud._tab = page[1]
		hud._god_page = page[1]
		world.look_at_person(page[0])
		hud.refresh()
		for k in 4:
			await process_frame
		var popped := hud._inspector_frame.get_global_rect() # where the pop-out is
		check(popped.position.y >= 52 and popped.size.y >= hud._inspector_frame.get_combined_minimum_size().y, "page %s covers the bar, at %s" % [page, popped])
		check(not popped.intersects(hud._people_scroll.get_parent().get_global_rect()), "page %s covers the colonists" % [page])
	check(not hud._people_scroll.get_parent().get_global_rect().intersects(hud._tools_frame.get_parent().get_global_rect()), "the row with the hatchling covers the commands")
	screen.free()


func test_speech_lasts_as_long_at_every_speed() -> void:
	for speed: float in [1.0, 3.0, 6.0]:
		var sim := flat() # one person
		var world := WorldView.new() # holds the game and its speed
		world.sim = sim
		world.speed = speed
		var overlay := Overlay.new() # shows speech
		overlay.world = world
		var p := first(sim) # who speaks
		p.speak("Hello", sim.tick + 45)
		var shown := 0.0 # seconds the words were up
		for k in 100:
			overlay.listen(0.1)
			shown += 0.1 if overlay.speech(p.id) == "Hello" else 0.0
			sim.tick += int(speed)
		check(absf(shown - 4.5) < 0.15, "at %d× the words lasted %.1f seconds" % [int(speed), shown])
		overlay.free()
		world.free()


func test_the_player_is_told_of_a_fire_nobody_can_reach() -> void:
	var sim := flat(2) # two people
	var c := sim.egg.cell + Vector3i(8, 0, 0) # where the fire is
	var blocked := func() -> bool: return sim.alerts().any(func(line: String) -> bool: return line.begins_with("Nobody can get to the campfire")) # whether the player is told
	sim.finish_building(sim._add_building("campfire", c), first(sim))
	check(not blocked.call(), "it can be reached")
	for wall in Bot.outline(c - Vector3i(2, 2, 0), 5, 5):
		sim.finish_building(sim._add_building("wall", wall), first(sim))
	sim.map.refresh()
	check(blocked.call(), "nobody said that it is walled in: %s" % [sim.alerts()])


func test_a_field_tires_and_rests() -> void:
	var sim := flat(1) # one farmer
	var i := WorldMap.index(at(6, 6)) # a field tile
	sim.map.terrain[i] = WorldMap.Terrain.SOIL
	var grown := func(tired: float) -> float: # how far a new crop gets in a day
		sim.map.set_feature(i, WorldMap.Feature.NONE)
		sim.map.set_feature(i, WorldMap.Feature.CROP, 0.0)
		sim.map.tired[i] = tired
		sim.map.grow(1.0, 15.0, 3.0, 6.0, func(_i: int) -> float: return 1.0)
		return sim.map.growth[i]
	check(is_equal_approx(grown.call(0.5), grown.call(0.0) * 0.5), "tired soil grows as fast as fresh")
	for k in 9:
		sim.map.tire(i, 0.1)
	check(is_equal_approx(sim.map.tired[i], WorldMap.TIRED_MOST), "it tired to %s" % sim.map.tired[i])
	sim.map.set_feature(i, WorldMap.Feature.NONE)
	sim.map.grow(20.0, -5.0, 3.0, 6.0, func(_i: int) -> float: return 1.0)
	check(not sim.map.tired.has(i), "it didn't rest over a winter year")


func test_talk_is_in_the_chronicle_and_not_over_their_heads() -> void:
	var sim := flat(2) # two people
	var p := first(sim) # who starts
	var q: Person = sim.living()[1] # who answers
	Ties.quarrel(sim, p, q)
	sim.step()
	check(sim.talk.size() == 2 and sim.talk[0].to == sim.talk[1].who and sim.talk[1].to == sim.talk[0].who, "the quarrel was written down as %s" % [sim.talk])
	p.speak("♪ la la ♪", sim.tick + 40)
	sim.step()
	check(sim.talk.size() == 2, "a song was written down as talk")
	var world := WorldView.new() # holds the game and its speed
	world.sim = sim
	world.speed = 1.0
	world.shown = {p.id: Vector2.ZERO, q.id: Vector2(16, 0)}
	var overlay := Overlay.new() # shows the bubbles
	overlay.world = world
	q.say_until = 0
	p.speak("Only thinking aloud", sim.tick + 40)
	overlay.listen(0.1)
	check(overlay.bubbles().is_empty(), "someone alone has a bubble")
	overlay._speech.clear()
	p.say_until = 0
	q.speak("Hello", sim.tick + 45, p.id)
	var over := {} # who has had the bubble
	for k in 40:
		overlay.listen(0.1)
		for id in overlay.bubbles():
			over[id] = true
	check(over.size() == 2, "the bubble was only over %s" % [over.keys()])
	overlay.free()
	world.free()


func test_every_village_page_is_listed_and_fits() -> void:
	var screen := SubViewport.new() # the smallest screen the game is drawn at
	screen.size = Vector2i(1280, 720)
	root.add_child(screen)
	var world := WorldView.new() # the game
	world.sim = Sim.start(1)
	var windows := Windows.new() # the windows
	windows.world = world
	screen.add_child(windows)
	for name in Data.SYSTEMS:
		if not ResourceLoader.exists("res://ui/pages/%s.gd" % name):
			continue
		var page: Dictionary = load("res://ui/pages/%s.gd" % name).get_script_constant_map() # its constants
		check(page.get("AREA", "") in Windows.AREAS, "ui/pages/%s.gd has no AREA from Windows.AREAS" % name)
		windows.open_page(name)
		await process_frame
		await process_frame
		var lit := windows._frame.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.button_pressed and b.text == page.TITLE) # its button in the list
		check(lit.size() == 1, "%s is not lit in the list" % page.TITLE)
		check(Rect2(0, 50, 1280, 670).encloses(windows._frame.get_global_rect()), "the %s page takes %s" % [page.TITLE, windows._frame.get_global_rect()])
		for area: ScrollContainer in windows._frame.find_children("*", "ScrollContainer", true, false):
			check(area.get_child_count() == 0 or area.get_child(0).size.x <= area.size.x, "%s is cut off at the side" % page.TITLE)
		for button in lit:
			var list: ScrollContainer = button.get_parent().get_parent() # the list
			check(not list.get_v_scroll_bar().visible, "the list of pages needs scrolling")
	screen.free()
	world.free()


func test_a_warning_opens_its_page() -> void:
	var world := WorldView.new() # the game
	var hud := Hud.new() # the menus
	hud.world = world
	root.add_child(world)
	root.add_child(hud)
	world.show_game(flat(2))
	world.sim.state.trade.trader = "sealed"
	var asked: Array = [] # pages asked for
	hud.page_asked.connect(func(page: String) -> void: asked.append(page))
	hud._show_lessons()
	for button: Button in hud._lessons.find_children("*", "Button", true, false):
		button.pressed.emit()
	check(asked == ["trade"], "the trader's warning opened %s" % [asked])
	hud.free()
	world.free()


func test_a_choice_lights_up_at_once() -> void:
	var world := WorldView.new() # the game
	world.sim = flat(2)
	var windows := Windows.new() # the windows
	windows.world = world
	windows.commanded.connect(func(order: Dictionary) -> void: world.sim.command(order))
	root.add_child(windows)
	windows._page = "research"
	windows.open("village")
	var lit := func() -> Array: return windows._frame.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.button_pressed).map(func(b: Button) -> String: return b.text) # texts of the buttons that are lit
	check(lit.call() == ["Study"], "before choosing, these are lit: %s" % [lit.call()])
	for button: Button in windows._frame.find_children("*", "Button", true, false):
		if button.text == "Study" and not button.button_pressed:
			button.pressed.emit()
			break
	await process_frame
	check(lit.call() == ["Study", "Studying"], "after choosing, these are lit: %s" % [lit.call()])
	windows.free()
	world.free()


func test_words_at_a_wake_are_seen_at_full_speed() -> void:
	var sim := bereaved() # the game
	var world := WorldView.new() # holds the game and its speed
	world.sim = sim
	world.speed = 6.0
	var overlay := Overlay.new() # shows speech
	overlay.world = world
	var shown := 0.0 # seconds the friend's words were up
	var song := false # whether they sang after
	var lost: Person = sim.people.values()[0] # who died
	for k in 1500:
		overlay.listen(0.1)
		for p in sim.living():
			if lost.mourned and lost.eulogy.contains(p.name + " said") and overlay.speech(p.id):
				shown += 0.1 if lost.eulogy.contains(overlay.speech(p.id)) else 0.0
				song = song or (shown > 0.0 and overlay.speech(p.id).contains("♪"))
		for step in 6:
			sim.step()
	check(shown > 5.0, "the words were up for %.1f seconds" % shown)
	check(song, "the song never showed")
	overlay.free()
	world.free()


func test_every_symbol_can_be_drawn() -> void:
	var fonts: Array = [Look.theme().default_font.base_font] + Look.theme().default_font.fallbacks # everything a browser has to draw with
	for folder in ["sim", "view", "ui", "data"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.get_extension() not in ["gd", "json"]:
				continue
			for letter in FileAccess.get_file_as_string("res://%s/%s" % [folder, file]):
				if letter.unicode_at(0) > 126:
					check(fonts.any(func(font: Font) -> bool: return font.has_char(letter.unicode_at(0))), "%s in %s is in no font" % [letter, file])


## The highlight, names and counts are drawn with to_screen(), so it must agree with the mouse at every window size.
func test_highlight_matches_the_mouse_at_any_window_size() -> void:
	var old_size := root.size # window size to put back
	var world := WorldView.new() # the world on screen
	root.add_child(world)
	world.show_game(Sim.start(1))
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1500, 900), Vector2i(2560, 1300), Vector2i(1000, 640)]:
		root.size = window
		world._camera.force_update_scroll()
		for point: Vector2 in [Vector2(200, 150), Vector2(640, 360), Vector2(1100, 600)]:
			var on_map := world.get_canvas_transform().affine_inverse() * point # map position the mouse would have there
			check(world.to_screen(on_map).distance_to(point) < 0.1, "in a %s window, %s is drawn at %s" % [window, point, world.to_screen(on_map)])
	root.size = old_size
	world.free()


## A quiet world with `count` people, food in the open and a hatchling that is well and has no temperament.
func hatched(count: int = 1) -> Sim:
	var sim := flat(count) # the world
	sim.drop("turnip", 60, at(4, 4))
	GodMind.hatch(sim)
	for axis in sim.god.temper:
		sim.god.temper[axis] = 0.0
	for need in ["hunger", "rest", "warmth", "company", "play"]:
		sim.god.set(need, 1.0)
	return sim


func test_every_action_of_the_hatchling_is_complete() -> void:
	var mind: GDScript = GodMind # to look its functions up by name
	var names := mind.get_script_method_list().map(func(m: Dictionary) -> String: return m.name) # its functions
	for act in Data.god.acts:
		var info: Dictionary = Data.god.acts[act] # the action
		check("_try_" + act in names or act == "come", "%s has no function" % act)
		check(info.tags.size() == 4 and info.thought != "" and info.rest >= 0.0, "%s lacks a part" % act)
		check(not info.has("feel") or not info.react.is_empty(), "nobody has words for %s" % act)
		check(info.get("pose", "") in Art.POSES, "%s has no picture" % act)


func test_the_hatchling_learns_like_the_design_example() -> void:
	var sim := hatched() # the world
	var g := sim.god # shorthand
	var key := GodMind.situation("dig") # what it is taught
	for k in 5:
		GodMind.lesson(sim, g, key, 1.0, 1.0, "you")
	check(absf(GodMind.habit(g, key) - 0.62) < 0.05, "five praises made %.2f" % GodMind.habit(g, key))
	for k in 8:
		GodMind.lesson(sim, g, key, -1.0, 1.0, "you")
	check(GodMind.habit(g, key) < 0.0, "eight scoldings left %.2f" % GodMind.habit(g, key))
	GodMind.lesson(sim, g, "play|p1|self|work", 1.0, 1.0, "you")
	check(is_equal_approx(GodMind.habit(g, "play|p2|self|work"), 0.15), "a similar person starts at %.2f" % GodMind.habit(g, "play|p2|self|work"))
	check(GodMind.habit(g, "give|food|person|store") == 0.0, "a lesson spread to something else")


func test_one_lesson_for_each_deed() -> void:
	var sim := hatched() # the world
	var g := sim.god # shorthand
	GodMind.did(sim, g, "dig", GodMind.situation("dig"))
	sim.command({"do": "hand", "act": "slap"})
	var once := GodMind.habit(g, GodMind.situation("dig")) # after one slap
	check(once < -0.2, "a slap taught only %.2f" % once)
	var trust := g.trust # trust before a slap for nothing
	sim.command({"do": "hand", "act": "slap"})
	check(GodMind.habit(g, GodMind.situation("dig")) == once, "the same deed was judged twice")
	check(g.trust < trust - 0.03 and g.safety < 0.5, "a slap for nothing cost nothing")
	for k in 40:
		sim.command({"do": "hand", "act": "stroke"})
	check(g.trust <= trust - 0.03 + GodMind.TRUST_A_DAY, "trust was bought in an afternoon")


func test_a_touch_a_day_wins_its_trust() -> void:
	var sim := hatched() # the world
	var g := sim.god # shorthand
	g.trust = 0.23
	GodMind.morning(sim)
	for day in 12:
		if day % 2 == 0:
			sim.command({"do": "hand", "act": "stroke"})
		GodMind.morning(sim)
	check(g.trust > 0.5, "a stroke every second day only got it to %.2f" % g.trust)
	for day in 60:
		GodMind.morning(sim)
	check(is_equal_approx(g.trust, GodMind.LOW), "neglect alone took it to %.2f" % g.trust)


func test_its_panel_says_why_trust_changed() -> void:
	var sim := hatched() # the world
	var g := sim.god # shorthand
	GodMind.morning(sim)
	var text := func() -> String: return str(GodMind.trust_lines(g)) # the panel's lines
	check("adds +5" in text.call(), "it doesn't say how to raise trust")
	sim.command({"do": "hand", "act": "stroke"})
	check("Today: your first kind touch +5, strokes +1" in text.call() and "+2 more today" in text.call(), "after a stroke it says %s" % text.call())
	GodMind.morning(sim)
	check("Yesterday: your first kind touch +5, strokes +1" in text.call(), "it forgot yesterday")
	for day in 2:
		GodMind.morning(sim)
	check("two days or more without you -2" in text.call(), "it hides neglect: %s" % text.call())


func test_no_lesson_starves_the_hatchling() -> void:
	var sim := hatched() # the world
	var g := sim.god # shorthand
	for act in ["eat_store", "snatch"]:
		g.habits[GodMind.situation(act)] = {"value": -1.0, "count": 50.0, "by": "you"}
	sim.living()[0].priorities.tend = 0 # nobody brings it food
	var least := [1.0] # hungriest it got
	until(sim, int(sim.day_ticks() * 4), func() -> bool:
		least[0] = minf(least[0], g.hunger)
		return false)
	check(least[0] > 0.02, "it got down to %.2f" % least[0])


func test_the_hatchling_copies_what_it_sees() -> void:
	var sim := hatched(2) # its caretaker and one more
	var g := sim.god # shorthand
	var keeper := sim.being(g.caretaker) # who it copies most
	var other: Person = sim.living().filter(func(p: Person) -> bool: return p != keeper)[0] # the other one
	for p in sim.living():
		p.cell = g.cell + Vector3i(1, 0, 0)
	sim.note("hoard", other)
	var little := GodMind.habit(g, GodMind.situation("bury")) # learned from the other
	sim.note("roam_out", keeper)
	check(little > 0.0 and GodMind.habit(g, GodMind.situation("roam")) > little * 2.0, "it learned %.2f and %.2f" % [little, GodMind.habit(g, GodMind.situation("roam"))])
	keeper.cell = g.cell + Vector3i(20, 0, 0)
	var before := GodMind.habit(g, GodMind.situation("sing")) # before it could see
	sim.note("song", keeper)
	check(GodMind.habit(g, GodMind.situation("sing")) == before, "it copied what it could not see")


func test_the_egg_hatches_after_the_first_winter() -> void:
	for winter in [true, false]:
		var sim := flat(2) # the world
		sim.egg.sitters = {sim.living()[1].id: 500}
		if winter:
			sim.egg.lessons.winter = 1
		sim.egg.warmth = 0.2
		sim.day = Sim.DAYS_PER_YEAR - 1
		sim.day_time = 0.9
		until(sim, int(sim.day_ticks() * 0.8), func() -> bool:
			sim.egg.warmth = 0.2
			return sim.god != null)
		check((sim.god != null) == winter, "with winter lesson %s, hatched %s" % [winter, sim.god != null])
		if winter and sim.god:
			check(sim.god.caretaker == sim.living()[1].id, "it did not follow the one who sat with it")
		else:
			sim.day_time = 0.2
			until(sim, 400, func() -> bool:
				sim.egg.warmth = 0.8
				return sim.god != null)
			check(sim.god != null, "a warmed egg never hatched")


func test_older_saves_hatch() -> void:
	var data := Sim.start(4).snapshot() # a save from before the hatchling
	data.erase("god")
	data.egg.erase("sitters")
	data.egg.lessons = {"warm": 1, "winter": 1}
	data.day = Sim.DAYS_PER_YEAR * 2
	var sim := Sim.restore(data) # the game it opens as
	check(sim != null and sim.god == null, "it did not open")
	check(until(sim, int(sim.day_ticks()), func() -> bool: return sim.god != null), "it never hatched")


func test_saving_keeps_the_hatchling() -> void:
	var sim := Sim.start(6) # a whole colony
	sim.command({"do": "hatch"})
	Bot.new().play(sim, 3)
	var copy := Sim.restore(sim.snapshot()) # saved and opened again
	check(copy.god != null and copy.god.name == sim.god.name, "the hatchling was lost")
	for game in [sim, copy]:
		for k in 3000:
			if k == 700:
				game.command({"do": "hand", "act": "slap"})
			if k == 1500:
				game.command({"do": "hand", "act": "point", "cell": game.doorstep()})
			game.step()
	check(sim.fingerprint() == copy.fingerprint(), "a loaded game went differently")


func test_pointing_sends_it_to_work() -> void:
	var waits := [] # ticks until it obeyed, trusting then not
	for trust in [1.0, 0.0]:
		var sim := hatched() # the world
		sim.god.trust = trust
		sim.map.set_zone(WorldMap.index(at(9, 0)), WorldMap.Zone.STORE)
		first(sim).priorities.haul = 0 # nobody else takes the log
		sim.drop("wood", 4, at(6, 0))
		sim.command({"do": "hand", "act": "point", "cell": at(6, 0)})
		until(sim, 400, func() -> bool: return sim.god.order.is_empty())
		waits.append(sim.tick)
		check(sim.god.doing.act == "haul", "it chose to %s" % sim.god.doing.act)
		check(until(sim, 600, func() -> bool: return sim.god.deeds.any(func(d: Dictionary) -> bool: return d.act == "haul")), "it never carried the log")
		check(GodMind.habit(sim.god, GodMind.situation("haul")) > 0.0, "it learned nothing from doing it")
	check(waits[1] > waits[0] * 3, "trust made no difference: %s" % [waits])


func test_a_guilty_hatchling_owns_up_or_hides() -> void:
	for trust in [0.9, 0.1]:
		var sim := hatched() # the world
		var g := sim.god # shorthand
		g.trust = trust
		g.habits[GodMind.situation("dig")] = {"value": -0.6, "count": 4.0, "by": "you"}
		GodMind.did(sim, g, "dig", GodMind.situation("dig"))
		check(GodMind.pose(sim) == "guilty", "it looks %s" % GodMind.pose(sim))
		var wanted := "own_up" if trust > 0.5 else "slink" # what it should do
		check(until(sim, 300, func() -> bool: return g.deeds.any(func(d: Dictionary) -> bool: return d.act == wanted)), "with trust %.1f it never did %s" % [trust, wanted])


func test_a_stick_is_fetched() -> void:
	var sim := hatched() # the world
	sim.god.play = 0.3
	sim.command({"do": "hand", "act": "throw", "cell": at(8, 5)})
	check(until(sim, 600, func() -> bool: return sim.god.deeds.any(func(d: Dictionary) -> bool: return d.act == "fetch")), "it never brought the stick back")
	check(sim.god.play > 0.6 and sim.god.stick == Vector3i.MAX, "it had no fun")


func test_the_hatchling_grieves() -> void:
	var sim := hatched(3) # the world
	var g := sim.god # shorthand
	var keeper := sim.being(g.caretaker) # who dies
	g.opinion[keeper.id] = 60
	sim._die(keeper, "cold")
	check(g.mourns.has(keeper.id) and g.safety < 0.3, "it did not care")
	check(until(sim, 60, func() -> bool: return g.caretaker != keeper.id and g.caretaker != 0), "nobody took it in")
	check(until(sim, int(sim.day_ticks() * 4), func() -> bool: return g.deeds.any(func(d: Dictionary) -> bool: return d.act == "grave") or sim.events.any(func(e: Dictionary) -> bool: return e.kind == "god_wake")), "it never went to the grave or the wake")


func test_walls_never_trap_the_hatchling() -> void:
	var sim := hatched() # the world
	sim.god.cell = at(9, 0)
	for x in range(-2, 3):
		for y in range(-2, 3):
			if maxi(absi(x), absi(y)) == 2 or (x == 0 and y == 0): # a ring, and one on top of it
				var wall := sim._add_building("wall", at(9 + x, y)) # one wall
				sim.finish_building(wall, first(sim))
	check(until(sim, 60, func() -> bool: return sim.map.can_reach(sim.god.cell, sim.doorstep())), "it is stuck at %s" % sim.god.cell)


func test_a_small_prayer_is_asked_and_granted() -> void:
	var sim := hatched(3) # nobody has a bed, a stove or a table
	until(sim, int(sim.day_ticks() * 1.7), func() -> bool: return not sim.small_prayer.is_empty())
	check(sim.small_prayer.is_empty(), "somebody prayed before two days were up")
	check(until(sim, int(sim.day_ticks() * 2), func() -> bool: return not sim.small_prayer.is_empty()), "nobody ever prayed")
	var p: Person = sim.people[sim.small_prayer.who] # who asked
	check(p.say == sim.small_prayer.words, "it wasn't said aloud")
	for q in sim.living():
		check(q == p or not Prayers.open(sim, q, "bed"), "two prayers were open at once")
	var kind: String = sim.small_prayer.kind # what they asked for
	sim.small_prayer = {}
	sim.next_prayer = 0
	p.asked = []
	Prayers.open(sim, p, "bed")
	var bed := sim._add_building("bed", at(-5, 5)) # what they want
	bed.built = true
	bed.owner = p.id
	sim.day_time = 0.4
	sim._doer.stop(sim, p)
	Prayers.update(sim)
	check(sim.small_prayer.is_empty() and p.memories.any(func(m: Dictionary) -> bool: return m.key == "prayer_bed"), "granting %s after %s left no memory" % ["bed", kind])


func test_an_ignored_prayer_costs_nothing_and_is_not_repeated() -> void:
	var sim := hatched(1) # one person with nothing
	var p := first(sim) # who asks
	Prayers.open(sim, p, "table")
	var before := p.memories.size() # what they remember
	sim.day += Sim.DAYS_PER_SEASON
	Prayers.update(sim)
	check(sim.small_prayer.is_empty() and p.memories.size() == before, "being ignored hurt")
	sim.next_prayer = 0
	until(sim, int(sim.day_ticks() * 4), func() -> bool: return not sim.small_prayer.is_empty())
	check(not sim.small_prayer.is_empty() and sim.small_prayer.kind != "table", "asked for %s" % sim.small_prayer.get("kind", "nothing"))


func test_every_prayer_has_its_words() -> void:
	for kind in Data.prayers:
		for part in ["want", "ask", "thanks", "memory"]:
			check(not Data.prayers[kind][part].is_empty(), "%s has no %s" % [kind, part])


func test_a_careful_player_survives_the_year() -> void:
	var alive: Array = [] # survivors in each game
	for seed_value in [1, 2, 3]:
		var sim := Sim.start(seed_value) # one whole year
		Bot.new().play(sim, Sim.DAYS_PER_YEAR)
		sim.step()
		alive.append(sim.living().size())
		check(sim.living().size() >= 7, "seed %d: only %d of 8 lived" % [seed_value, sim.living().size()])
		check(sim.egg.lessons.size() == Data.lessons.size(), "seed %d: the egg learned only %s" % [seed_value, sim.egg.lessons.keys()])


func test_a_careful_player_survives_the_year_in_every_land() -> void:
	for biome in Data.biomes.keys().slice(1): # the test above plays the forest
		var sim := Sim.start(6, 8, biome) # one whole year; in the hills, rock lies close to the crater here
		Bot.new().play(sim, Sim.DAYS_PER_YEAR)
		check(sim.living().size() >= 6, "%s: only %d of 8 lived" % [biome, sim.living().size()])


func test_winter_without_walls_is_dangerous() -> void:
	var lost := 0 # deaths over three games
	for seed_value in [1, 2, 3]:
		var sim := Sim.start(seed_value) # a year with food and fires but no walls
		var bot := Bot.new() # the player
		bot.shelter = false
		bot.extras = false # coats keep the cold off too, and this is about walls
		bot.play(sim, Sim.DAYS_PER_YEAR)
		check(sim.tally.get("storm_near", 0) == 1, "nobody was warned of the storm")
		lost += 8 - sim.living().size()
	check(lost >= 6, "only %d of 24 died, so walls hardly matter" % lost)


func test_doing_nothing_goes_badly() -> void:
	var sim := Sim.start(1) # a year without a player
	while sim.day < Sim.DAYS_PER_YEAR and not sim.living().is_empty():
		sim.step()
	check(sim.living().size() < 8, "everyone survived with no help at all, so winter isn't hard")


func test_every_variable_is_documented() -> void:
	var problems := DocCheck.problems() # undocumented things
	for line in problems:
		check(false, line)


func test_every_system_has_its_files() -> void:
	for name in Data.SYSTEMS:
		for path in ["res://sim/systems/%s.gd", "res://data/more/%s.json"]:
			check(FileAccess.file_exists(path % name), "%s is missing" % (path % name))
		for section in Data.more[name]:
			check(section in ["own", "events", "tuning", "items", "buildings", "creatures", "jobs", "ties", "lessons", "traits", "prayers"], "data/more/%s.json has an unknown section, %s" % [name, section])


func test_people_can_join_go_away_and_leave() -> void:
	var sim := Sim.start(5) # a normal game
	var p := Founding.newcomer(sim) # someone new
	sim.add_person(p, at(6, 6))
	check(sim.living().size() == 9 and p.opinion.size() == 8 and first(sim).opinion.has(p.id), "the newcomer didn't join properly")
	for k in 500:
		sim.step()
	sim.go_away(p)
	var hunger := p.hunger # before the trip
	for k in 500:
		sim.step()
	check(p.hunger == hunger and p not in sim.living() and p in sim.residents(), "someone away still lives by the clock")
	sim.state.missions.trips.append({"who": p.id, "kind": "", "tick": sim.tick + sim.ticks(24.0)}) # someone away for no reason is brought home
	var loaded := Sim.restore(sim.snapshot()) # the same, saved and loaded
	check(loaded.fingerprint() == sim.fingerprint() and loaded.people[p.id].away, "a save forgot who is away")
	sim.come_back(p, at(6, 6))
	check(p in sim.living() and sim.map.can_reach(p.cell, sim.doorstep()), "they came back somewhere shut in")
	sim.leave(p)
	check(p not in sim.residents() and p.alive, "someone who left still lives here")
	for k in 500:
		sim.step()


func test_twenty_people_fit_the_screen() -> void:
	var screen := SubViewport.new() # the smallest screen the game is drawn at
	screen.size = Vector2i(1280, 720)
	root.add_child(screen)
	var world := WorldView.new() # the world on screen
	var hud := Hud.new() # the menus
	hud.world = world
	screen.add_child(world)
	screen.add_child(hud)
	var sim := Sim.start(1) # the game
	for k in 12:
		sim.add_person(Founding.newcomer(sim), at(5, 5))
	GodMind.hatch(sim)
	world.show_game(sim)
	hud.show_people()
	for k in 4:
		await process_frame
	var row: Rect2 = hud._people_scroll.get_parent().get_global_rect() # the row of colonists
	check(hud._people.size() == 21, "the row has %d of 21" % hud._people.size())
	check(Rect2(0, 0, 1280, 720).encloses(row) and not row.intersects(hud._tools_frame.get_parent().get_global_rect()), "the row is at %s" % row)
	screen.free()


func test_every_sound_has_a_file_and_a_moment() -> void:
	var book: Dictionary = Sound.book # what is heard when
	var used: Array = ["click", "swing", "hit", "arrow", "hum", "bird_a", "bird_b", "owl"] + book.events.values() + book.work.values().map(func(work: Dictionary) -> String: return work.sound) # those view/sound.gd or the book play
	for form in book.voices:
		check(book.voices[form].size() == book.voices.canine.size(), "%s lacks a voice for something" % form)
		used += book.voices[form].values()
	for name in used:
		check(book.sounds.has(name), "nothing says how loud %s is" % name)
	for name in book.sounds:
		check(name in used, "%s is never heard" % name)
	for kind in book.events:
		check(Data.events.has(kind), "no event is called %s" % kind)
	for act in Data.god.acts:
		check(book.voices.canine.has(Data.god.acts[act].pose) or Data.god.acts[act].pose == "asleep", "no voice for %s" % Data.god.acts[act].pose)
	var size := 0 # bytes of all files
	for name in book.sounds.keys() + book.loops.keys() + book.music.map(func(piece: String) -> String: return "music_" + piece) + book.music.map(func(piece: String) -> String: return "music_%s_thin" % piece):
		check(load("res://sound/%s.ogg" % name) is AudioStreamOggVorbis, "there is no sound/%s.ogg" % name)
		size += FileAccess.get_file_as_bytes("res://sound/%s.ogg" % name).size()
	check(size < 2000000, "the sounds make the download %d bytes larger" % size)


func test_sound_listens_and_changes_nothing() -> void:
	var world := WorldView.new() # the world on screen
	var sound := Sound.new() # what listens to it
	sound.world = world
	root.add_child(world)
	root.add_child(sound)
	var sim := Sim.start(3) # the game heard
	var silent := Sim.start(3) # the same, unheard
	world.show_game(sim)
	world.speed = 1.0
	for game in [sim, silent]:
		game.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": Bot.nearest(game, WorldMap.Feature.TREE, 16)})
	await process_frame # the camera takes its place
	var heard := sound.played # every sound played
	for k in 1500:
		sim.step()
		silent.step()
		if k == 700:
			for game in [sim, silent]:
				game.note("raid", game.living()[0])
				game.command({"do": "hatch"})
		if k % 3 == 0:
			sound._process(0.1)
	check(sim.fingerprint() == silent.fingerprint(), "listening changed the game")
	check(heard.has("horn") and heard.keys().any(func(name: String) -> bool: return name.begins_with("canine_")) and heard.keys().any(func(name: String) -> bool: return name in ["chop", "mine", "hammer", "dig", "rustle", "drop"]), "hardly anything is heard: %s" % [heard.keys()])
	check(sound._music.stream != null and not sound._thin, "no music plays, or it is thin for no reason")
	while not Overlay.rains(sim):
		sim.day += 1
	for k in 30:
		sound._process(0.1)
	check(sound._loops.rain.volume_linear > 0.1, "rain falls in silence")
	sim._die(sim.living()[0], "a test")
	for k in 1000:
		sound._process(0.1)
	check(heard.has("toll") and sound._death == sim.day, "a death isn't noticed")
	check(sound._thin and "_thin" in sound._music.stream.resource_path, "music goes on as before after a death")
	var button := Button.new() # one added to the menus later
	root.add_child(button)
	button.pressed.emit()
	check(heard.has("click"), "a button makes no sound")
	for node in [button, sound, world]:
		node.queue_free()


func test_sound_levels_are_kept() -> void:
	var before := FileAccess.get_file_as_string(Sound.SETTINGS) # the settings of whoever runs this
	var file := ConfigFile.new() # settings with something of another page
	file.set_value("screen", "full", true)
	file.save(Sound.SETTINGS)
	Sound._levels = {}
	Sound.set_level("Music", 0.3)
	Sound.turn_off(true)
	Sound._levels = {} # as after a restart
	check(is_equal_approx(Sound.level("Music"), 0.3) and Sound.is_off() and is_equal_approx(Sound.level("Weather"), 0.8), "levels are forgotten")
	file = ConfigFile.new()
	file.load(Sound.SETTINGS)
	check(file.get_value("screen", "full", false), "others' settings are lost")
	Sound.turn_off(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sound.SETTINGS))
	if before:
		FileAccess.open(Sound.SETTINGS, FileAccess.WRITE).store_string(before)
	Sound._levels = {}
