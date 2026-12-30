extends SceneTree
## Automatic tests of the rules. Run them all from the project folder with:
##   godot --headless --script tests/run_tests.gd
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
		call(current)
		print("%s  %s  (%.1f s)" % ["ok  " if failures == before else "FAIL", current, (Time.get_ticks_msec() - began) / 1000.0])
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
	sim.drop("turnip", 60, at(5, 4))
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
	var done := func() -> bool: return map.feature[WorldMap.index(at(8, 0))] == 0 and map.feature[WorldMap.index(at(-8, 0))] == 0 and map.terrain[WorldMap.index(at(-9, 3))] == WorldMap.Terrain.STONY and map.growth[WorldMap.index(at(9, 5))] < 0.5 and sim.tally.has("harvest_first") and sim.tally.has("cooked") and map.dirt[WorldMap.index(at(0, 6))] < 0.4 and map.item_at[WorldMap.index(at(-5, 6))] > 0 and sim.egg.warmth > 0.7 # all eight have been done
	check(until(sim, int(sim.day_ticks() * 6), done), "a job was never finished: %s" % [sim.tally])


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
	check(not sim.map.find_big_path(Vector2i(60, 30), Vector2i(60, 70)).is_empty(), "no way across open ground")
	for x in WorldMap.SIZE:
		if x < 58 or x > 61:
			sim.map.set_terrain(WorldMap.index(Vector3i(x, 50, 0)), WorldMap.Terrain.ROCK)
	sim.map.refresh()
	check(sim.map.find_big_path(Vector2i(60, 30), Vector2i(60, 70)).is_empty(), "it fitted through a gap of four")
	check(not sim.map.find_path(Vector3i(60, 30, 0), Vector3i(60, 70, 0)).is_empty(), "people should fit through")
	sim.map.set_terrain(WorldMap.index(Vector3i(62, 50, 0)), WorldMap.Terrain.GRASS)
	sim.map.refresh()
	check(not sim.map.find_big_path(Vector2i(60, 30), Vector2i(60, 70)).is_empty(), "it didn't fit through a gap of five")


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


func test_founders_know_each_other() -> void:
	var sim := Sim.start(1) # a new game
	var sister: Person = sim.people.values().filter(func(p: Person) -> bool: return p.name == "Iva")[0] # one of the pair
	var brother: Person = sim.people.values().filter(func(p: Person) -> bool: return p.name == "Joren")[0] # the other
	check(sim.kin_line(sister) == "Joren's sister" and sim.kin_line(brother) == "Iva's brother", "the siblings are strangers")
	check(sister.opinion[brother.id] == Sim.KIN_OPINION, "the sister is not fond of her brother")
	for p in sim.living():
		check(p.opinion.size() == 7, "%s doesn't know everyone" % p.name)
		check(p.urgent.size() == 3, "%s has no words of their own for cold, hunger or tiredness" % p.name)
	sister.warmth = 0.1
	sim._chat(sister, brother)
	check(sister.say == sister.urgent.cold, "a cold person says " + sister.say)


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


func test_a_careful_player_survives_the_year() -> void:
	var alive: Array = [] # survivors in each game
	for seed_value in [1, 2, 3]:
		var sim := Sim.start(seed_value) # one whole year
		Bot.new().play(sim, Sim.DAYS_PER_YEAR)
		sim.step()
		alive.append(sim.living().size())
		check(sim.living().size() >= 7, "seed %d: only %d of 8 lived" % [seed_value, sim.living().size()])
		check(sim.egg.lessons.size() == 4, "seed %d: the egg learned only %s" % [seed_value, sim.egg.lessons.keys()])


func test_winter_without_walls_is_dangerous() -> void:
	var lost := 0 # deaths over three games
	for seed_value in [1, 2, 3]:
		var sim := Sim.start(seed_value) # a year with food and fires but no walls
		var bot := Bot.new() # the player
		bot.shelter = false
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
