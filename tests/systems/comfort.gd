extends RefCounted
## Tests of comfort, wealth and what people expect. `t` is the test runner, tests/run_tests.gd.

## The tests of rooms, for a closed room with furniture.
const Rooms_ := preload("res://tests/systems/rooms.gd")


## Wood the scripted player keeps back before it spends any on comfort. Unit: wood.
const SPARE := 90
## Food each person must have before it spends work on comfort. Unit: days.
const FED := 4.0
## What the scripted player puts in a hut to make it a type of room, room type -> building kinds.
const HUTS := {"dining": ["table", "campfire"], "kitchen": ["stove"], "workshop": ["workbench"], "study": ["desk"], "storeroom": ["shelf"]}


## From the second year the scripted player `bot` makes life better in `sim`, one job at a time and only in summer, between planting and harvest: floors and rugs where people sleep and eat, then a hut for each type of room.
func play(sim: Sim, bot: Bot) -> void:
	if not bot.shelter or sim.day < Sim.DAYS_PER_YEAR or sim.season() != 1 or sim.stock("wood") < SPARE or Government.food_days(sim) < FED:
		return
	var kinds := {} # first tile of a room -> kinds of building in it
	for b in sim.buildings.values():
		if not b.built and b.kind in ["wall", "door", "rug", "table", "campfire", "stove", "workbench", "desk", "shelf", "floor"]:
			return # one job at a time
		var room := sim.map.room_of(WorldMap.index(b.cell)) # where it is
		if room >= 0:
			kinds[room] = kinds.get(room, []) + [b.kind]
	var types: Array = sim.state.rooms.types.values() # types of room there are
	for room in kinds:
		if "bed" not in kinds[room] and Rooms.kind(sim, room) != "dining":
			continue
		var bare := Array(sim.map.all_rooms()[room]).filter(func(i: int) -> bool: return sim.map.floor_at[i] == 0).map(WorldMap.cell_of) # tiles without a floor
		if not bare.is_empty():
			sim.command({"do": "build", "kind": "floor", "cells": bare})
			return
		if kinds[room].count("rug") < 2 and sim.stock("hide") >= 6:
			var free := Array(sim.map.all_rooms()[room]).map(WorldMap.cell_of).filter(func(c: Vector3i) -> bool: return sim.why_not_build("rug", c) == "") # tiles for a rug
			sim.command({"do": "build", "kind": "rug", "cells": free.slice(0, 1)})
			return
		for spare in ["table", "desk"]: # one that has a hut of its own now, so the room can be for sleeping only
			if spare in kinds[room] and "bed" in kinds[room] and ("dining" if spare == "table" else "study") in types:
				sim.command({"do": "remove", "cells": sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == spare and sim.map.room_of(WorldMap.index(b.cell)) == room).map(func(b: Building) -> Vector3i: return b.cell)})
	for type in HUTS:
		if type not in types:
			_hut(sim, HUTS[type])
			return


## Orders a hut of 4 by 3 tiles inside for `sim` with `kinds` of furniture along the back wall.
func _hut(sim: Sim, kinds: Array) -> void:
	var at := Bot.clear_space(sim, 8, 7, func(c: Vector3i) -> bool: return Bot.open_tile(c, sim) and sim.map.terrain[WorldMap.index(c)] != WorldMap.Terrain.SOIL) # a space off the good soil, with a way around so that it blocks no door
	if at == Vector3i.MAX:
		return
	at += Vector3i(1, 1, 0)
	var door := at + Vector3i(2, 4, 0) # gap in the south wall
	sim.command({"do": "build", "kind": "wall", "cells": Bot.outline(at, 6, 5).filter(func(c: Vector3i) -> bool: return c != door)})
	sim.command({"do": "build", "kind": "door", "cells": [door]})
	for k in kinds.size():
		sim.command({"do": "build", "kind": kinds[k], "cells": [at + Vector3i(1 + k * 3, 1, 0)]})


## One person with a bed in a closed room that also holds `kinds` of furniture, in a mild world.
func _home(t: SceneTree, kinds: Array) -> Sim:
	var sim: Sim = t.flat() # the world
	Rooms_.new()._room(t, sim, 4, ["bed"] + kinds)
	sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "bed")[0].owner = t.first(sim).id
	return sim


func test_a_better_room_is_more_comfortable(t: SceneTree) -> void:
	var sim := _home(t, []) # a bare bedroom
	var room := sim.map.room_of(WorldMap.index(t.at(5, 5))) # it
	var bare := Comfort.of_room(sim, room) # its comfort
	t.check(bare > 30.0 and bare < 70.0, "a bare bedroom has %.0f" % bare)
	for i in sim.map.all_rooms()[room]:
		sim.map.floor_at[i] = 1
	var floored := Comfort.of_room(sim, room) # the same with a floor
	t.check(is_equal_approx(floored, bare + 15.0), "a floor made it %.0f" % floored)
	sim.finish_building(sim._add_building("rug", t.at(8, 8)), t.first(sim))
	sim.finish_building(sim._add_building("armchair", t.at(7, 8)), t.first(sim))
	for b in sim.buildings.values():
		b.more.erase("mark") # all of it plainly made
	t.check(is_equal_approx(Comfort.of_room(sim, room), floored + 20.0) and Rooms.kind(sim, room) == "bedroom", "a rug and a chair made it %.0f" % Comfort.of_room(sim, room))
	sim.finish_building(sim._add_building("workbench", t.at(6, 8)), t.first(sim))
	t.check(Comfort.of_room(sim, room) < floored, "a workbench in the bedroom changed nothing")


func test_expectations_follow_wealth_slowly_and_fall_faster(t: SceneTree) -> void:
	var sim: Sim = t.flat() # nothing in store
	t.check(Comfort.wealth(sim) == 0.0, "nothing is worth %.0f" % Comfort.wealth(sim))
	sim.drop("coat", 100, t.at(5, 5))
	t.check(is_equal_approx(Comfort.wealth(sim), 100 * Factions.worth("coat")), "the coats are worth %.0f" % Comfort.wealth(sim))
	Comfort.new_day(sim)
	t.check(sim.state.comfort.step == 0, "one good day changed what they expect")
	var up := 1 # days until they expect more
	while sim.state.comfort.step == 0 and up < 100:
		Comfort.new_day(sim)
		up += 1
	t.check(up > 3 and up < 20 and sim.tally.get("expect_more", 0) == 1, "it took %d days" % up)
	sim.items.clear()
	var down := 0 # days until they make do
	while sim.state.comfort.step > 0 and down < 100:
		Comfort.new_day(sim)
		down += 1
	t.check(down < up and sim.tally.get("expect_less", 0) == 1, "it took %d days to make do" % down)


func test_falling_short_wears_on_people_but_breaks_nobody(t: SceneTree) -> void:
	var sim: Sim = t.flat() # someone with no bed in a rich colony
	var p: Person = t.first(sim) # them
	t.check(Comfort.feels(sim, p) == 0.0, "they start with a grudge")
	sim.state.comfort.step = 4
	var days := func(count: int) -> void: # lets time pass for comfort alone
		for k in int(count * sim.day_ticks() / Comfort.EVERY):
			sim.tick += Comfort.EVERY - sim.tick % Comfort.EVERY
			Comfort.update(sim)
	days.call(1)
	t.check(Comfort.feels(sim, p) > -1.0, "it hit them at once: %.1f" % Comfort.feels(sim, p))
	days.call(10)
	var early := Comfort.feels(sim, p) # after ten days
	days.call(60)
	t.check(early < -1.0 and Comfort.feels(sim, p) < early and Comfort.feels(sim, p) >= Comfort.WORST, "it went from %.1f to %.1f" % [early, Comfort.feels(sim, p)])
	t.check(Rooms.alerts(sim).size() == 1 and Comfort.mood(sim, p)[0][0] == "Expects to live better", "nobody says so")
	t.check(Comfort.wish(sim, p) == "a bed", "they would like %s" % Comfort.wish(sim, p))
	p.mood = 14.0
	t.check(Comfort.feels(sim, p) == 0.0, "it pushes someone who is already near breaking")
	p.traits = ["sleeps_anywhere"]
	days.call(20)
	t.check(p.more.comfort.expects < 50.0, "someone who sleeps anywhere expects %.0f" % p.more.comfort.expects)


func test_a_good_room_cheers_until_they_are_used_to_it(t: SceneTree) -> void:
	var sim := _home(t, []) # a bedroom in a poor colony
	var p: Person = t.first(sim) # whose it is
	var best := 0.0 # the most it cheered them
	for k in 600:
		sim.tick += Comfort.EVERY - sim.tick % Comfort.EVERY
		Comfort.update(sim)
		best = maxf(best, Comfort.feels(sim, p))
	t.check(best > 2.0 and p.more.comfort.has > 20.0, "it cheered them by %.1f" % best)
	t.check(Comfort.wish(sim, p) == "a rug or an armchair where they sleep", "they would like %s" % Comfort.wish(sim, p))
	t.check(Comfort.person_lines(sim, p, "thoughts").size() == 2 and Comfort.person_lines(sim, p, "work").is_empty(), "their card doesn't say so")


func test_a_save_from_before_comfort_opens_gently(t: SceneTree) -> void:
	var sim := Sim.start(4) # a game
	Bot.new().play(sim, 2)
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.snapshot())) # its save
	data.state.erase("comfort")
	var old := Sim.restore(data) # opened again, as if from before
	for k in 300:
		old.step()
	t.check(old.state.comfort.step == 0 and Comfort.average(old) > -1.0, "an old save took %.1f" % Comfort.average(old))


func test_the_scripted_player_builds_each_type_of_room(t: SceneTree) -> void:
	for type in HUTS:
		var sim: Sim = t.flat() # a fresh world
		_hut(sim, HUTS[type])
		for b in sim.buildings.values():
			sim.finish_building(b, t.first(sim))
		sim.map.refresh()
		var found := sim.map.all_rooms().keys().map(func(room: int) -> String: return Rooms.kind(sim, room)) # types of the rooms there
		t.check(type in found, "a hut for a %s became %s" % [type, found])
