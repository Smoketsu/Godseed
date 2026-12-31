extends RefCounted
## Tests of apprentices and lessons, and of the other three ideas that came with them: joinery, paved roads and tiled stoves.
## `t` is the test runner, tests/run_tests.gd. `sim` is the game and `bot` the scripted player.

## The tests of rooms, for a closed room with furniture.
const Rooms_ := preload("res://tests/systems/rooms.gd")
## How many apprentices the scripted player keeps.
const APPRENTICES := 3


## A sensible player keeps a few apprentices, and builds a school bench once there are two children for it.
func play(sim: Sim, bot: Bot) -> void:
	if not Research.knows(sim, "teaching") or not bot.shelter:
		return
	if Teaching.pupils(sim).size() > 1 and not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "school_bench"):
		var spot := Bot.clear_space(sim, 3, 3, func(c: Vector3i) -> bool: return sim.why_not_build("school_bench", c) == "" and sim.map.zone[WorldMap.index(c)] == 0 and sim.map.room_of(WorldMap.index(c)) < 0) # out in the open, so that it blocks no door
		if spot != Vector3i.MAX:
			sim.command({"do": "build", "kind": "school_bench", "cells": [spot + Vector3i(1, 1, 0)]})
	if sim.living().filter(func(p: Person) -> bool: return Teaching.master(sim, p) != null).size() >= APPRENTICES:
		return
	for p in sim.living():
		var best := Teaching.offers(sim, p) if Teaching.master(sim, p) == null and p.age_years < 40 else [] # who could teach them
		if not best.is_empty():
			sim.command({"do": "apprentice", "person": p.id, "master": best[0][0].id, "skill": best[0][1]})
			return


## A flat village of `count` in `t` that knows `ideas`, with food, wood and nothing to fear.
func _with(t: SceneTree, count: int, ideas: Array) -> Sim:
	var sim: Sim = t.flat(count) # the village
	sim.state.research.known = ideas
	sim.drop("meal", 60, t.at(3, 3))
	sim.drop("wood", 60, t.at(4, 3))
	return sim


func test_an_apprentice_learns_from_the_master(t: SceneTree) -> void:
	var gained: Array = [] # crafting learned without and with a master
	for taught in [false, true]:
		var sim := _with(t, 2, ["teaching", "joinery"]) # one who knows, one who doesn't
		var q: Person = sim.living()[0] # the master
		var p: Person = sim.living()[1] # the apprentice
		q.skills.crafting.level = 14.0
		p.skills.crafting.level = 1.0
		p.priorities = {}
		sim.drop("cloth", 40, t.at(5, 3))
		sim.finish_building(sim._add_building("workbench", t.at(6, 6)), q)
		sim.command({"do": "keep", "kind": "bandage", "count": 40})
		if taught:
			sim.command({"do": "apprentice", "person": p.id, "master": q.id, "skill": "crafting"})
			t.check(Teaching.master(sim, p) == q, "they were not taken on")
		var liked: int = p.opinion.get(q.id, 0) # what they thought of the master
		for k in int(sim.day_ticks()):
			sim.step()
		gained.append(p.skills.crafting.level - 1.0)
		t.check(not taught or p.opinion.get(q.id, 0) > liked, "they grew no closer")
	t.check(gained[1] > gained[0] + 0.05, "learned %s" % [gained])


func test_an_apprentice_needs_someone_better(t: SceneTree) -> void:
	var sim := _with(t, 2, []) # two who know as much
	var p: Person = sim.living()[0] # one
	var q: Person = sim.living()[1] # the other
	q.skills.cooking.level = 12.0
	p.skills.cooking.level = 2.0
	sim.command({"do": "apprentice", "person": p.id, "master": q.id, "skill": "cooking"})
	t.check(Teaching.master(sim, p) == null, "it needs no idea")
	sim.state.research.known = ["teaching"]
	t.check(Teaching.offers(sim, p)[0] == [q, "cooking"], "the card offers %s" % [Teaching.offers(sim, p)])
	sim.command({"do": "apprentice", "person": q.id, "master": p.id, "skill": "cooking"})
	t.check(Teaching.master(sim, q) == null, "someone learns from who knows less")
	sim.command({"do": "apprentice", "person": p.id, "master": q.id, "skill": "cooking"})
	p.skills.cooking.level = 11.5
	Teaching.new_day(sim)
	t.check(Teaching.master(sim, p) == null, "they never finish")


func test_a_lesson_teaches_several_children(t: SceneTree) -> void:
	var sim := _with(t, 4, ["teaching"]) # a teacher, two children and one too small
	var all := sim.living() # them
	for k in [1, 2, 3]:
		all[k].age_years = [0, 7, 12, 3][k]
	for p in all:
		p.priorities = {"study": 1}
	all[0].skills.farming.level = 15.0
	var before: Array = all.map(func(p: Person) -> float: return p.skills.farming.level) # what they knew
	sim.finish_building(sim._add_building("school_bench", t.at(6, 6)), all[0])
	sim.day_time = 0.3
	t.check(t.until(sim, int(sim.day_ticks() * 0.6), func() -> bool: return sim.state.teaching.day == sim.day), "there was no lesson")
	for k in [1, 2]:
		t.check(all[k].skills.farming.level > before[k] and all[k].more.has("schooled"), "child %d learned nothing" % k)
	t.check(not all[3].more.has("schooled"), "a three-year-old went to school")


func test_joined_furniture_does_what_plain_does(t: SceneTree) -> void:
	var comfort: Array = [] # of the same room with a plain and with a joined bed
	for kind in ["bed", "joined_bed"]:
		var sim := _with(t, 1, ["joinery"]) # one person
		Rooms_.new()._room(t, sim, 4, [kind])
		var b: Building = sim.buildings.values().filter(func(one: Building) -> bool: return one.is_a("bed"))[0] # the bed
		var room := sim.map.room_of(WorldMap.index(b.cell)) # where it stands
		t.check(Rooms.kind(sim, room) == "bedroom", "a %s makes a room %s" % [kind, Rooms.kind(sim, room)])
		comfort.append(Comfort.of_room(sim, room))
		t.first(sim).rest = 0.02
		t.check(t.until(sim, 400, func() -> bool: return b.owner == t.first(sim).id), "nobody sleeps in a %s" % kind)
	t.check(comfort[1] > comfort[0] + 3.0, "comfort %s" % [comfort])


func test_paving_is_faster_and_people_take_it(t: SceneTree) -> void:
	var sim := _with(t, 1, []) # one walker
	var p: Person = t.first(sim) # them
	var road := range(0, 21).map(func(x: int) -> Vector3i: return t.at(-10 + x, 9)) # a straight road, one tile south of the way
	for c in road:
		sim.finish_building(sim._add_building("paving", c), p)
	t.check(sim.map.floor_at[WorldMap.index(road[0])] == WorldMap.PAVED, "the road is not paved")
	var path := sim.map.find_path(t.at(-10, 8), t.at(10, 8)) # their way
	t.check(path.filter(func(c: Vector3i) -> bool: return c.y == road[0].y).size() > 15, "they walk beside the road: %s" % [path])
	var took: Array = [] # ticks for the same distance, on grass and on the road
	for y in [12, 9]:
		p.cell = t.at(-10, y)
		p.path = []
		p.move = 0.0
		p.task = Brain.task("idle", "", [["go", t.at(10, y)]])
		var n := 0 # ticks so far
		while sim._doer._walk(sim, p, ["go", t.at(10, y)]) == Doer.RUNNING and n < 1000:
			n += 1
		took.append(n)
	t.check(absf(took[0] / float(took[1]) - WorldMap.PAVED_PACE) < 0.1, "ticks %s" % [took])
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # the saved village
	t.check(loaded.map.find_path(t.at(-10, 8), t.at(10, 8)) == path, "a loaded village walks another way")


func test_a_tiled_stove_warms_the_room_behind(t: SceneTree) -> void:
	var warm: Array = [] # degrees in the far room with each stove
	for kind in ["stove", "tiled_stove"]:
		var sim := _with(t, 1, []) # an empty world
		for c in Bot.outline(t.at(5, 5), 9, 5) + [t.at(9, 6), t.at(9, 7), t.at(9, 8)]:
			if sim.map.building_at[WorldMap.index(c)] == 0:
				sim.finish_building(sim._add_building("wall", c), t.first(sim))
		var b := sim._add_building(kind, t.at(8, 7)) # beside the wall between the two rooms
		sim.finish_building(b, t.first(sim))
		b.lit = true
		sim.map.refresh()
		for k in 200:
			sim._update_rooms()
		warm.append(sim.temp_at(t.at(11, 7)))
	t.check(warm[1] > warm[0] + 5.0, "degrees behind the wall %s" % [warm])
