extends RefCounted
## Tests of rooms and what their furniture makes them. `t` is the test runner, tests/run_tests.gd.


## Builds a closed room of 4 by 4 tiles in `sim` with its corner wall `x` steps east of the egg, holding `kinds` of furniture. Returns the first tile inside.
func _room(t: SceneTree, sim: Sim, x: int, kinds: Array) -> Vector3i:
	var corner: Vector3i = t.at(x, 4) # its top-left wall
	for c in Bot.outline(corner, 6, 6):
		sim.finish_building(sim._add_building("wall" if c != corner + Vector3i(2, 5, 0) else "door", c), t.first(sim))
	for k in kinds.size():
		sim.finish_building(sim._add_building(kinds[k], corner + Vector3i(1 + k % 4, 1 + k / 4 * 2, 0)), t.first(sim))
	sim.map.refresh()
	Rooms.update(sim)
	return corner + Vector3i(1, 1, 0)


## What the room around tile `c` in `sim` is.
func _kind(sim: Sim, c: Vector3i) -> String:
	return Rooms.kind(sim, sim.map.room_of(WorldMap.index(c)))


func test_furniture_decides_what_a_room_is(t: SceneTree) -> void:
	var cases := [[[], ""], [["campfire"], ""], [["bed"], "bedroom"], [["bed", "bed", "stove", "shelf"], "bedroom"], [["bed", "bed", "bed"], "barracks"], [["stove", "shelf"], "kitchen"], [["table", "stove"], "dining"], [["workbench"], "workshop"], [["desk"], "study"], [["shelf"], "storeroom"], [["bed", "table"], "mixed"], [["bed", "bed", "bed", "desk", "stove"], "mixed"]] # furniture, and what it should make
	for case in cases:
		var sim: Sim = t.flat() # a world for this room alone
		var inside := _room(t, sim, 4, case[0]) # a tile in it
		t.check(_kind(sim, inside) == case[1], "%s made \"%s\"" % [case[0], _kind(sim, inside)])


func test_a_room_needs_walls_and_finished_furniture(t: SceneTree) -> void:
	var sim: Sim = t.flat() # one person
	var inside := _room(t, sim, 4, []) # an empty room
	var plan := sim._add_building("table", inside) # a table nobody has built yet
	t.check(_kind(sim, inside) == "", "a planned table counts")
	sim.finish_building(plan, t.first(sim))
	Rooms.update(sim)
	t.check(sim.state.rooms.types.values() == ["dining"], "a table made %s" % sim.state.rooms.types)
	sim.remove_building(sim.buildings[sim.map.building_at[WorldMap.index(inside + Vector3i(-1, 0, 0))]])
	sim.map.refresh()
	Rooms.update(sim)
	t.check(sim.state.rooms.types.is_empty() and Rooms.around(sim, plan, "eat", 0) is int, "it is still a dining room with a hole in the wall")


func test_the_right_room_makes_work_faster_and_food_last(t: SceneTree) -> void:
	var sim: Sim = t.flat() # one person
	var p: Person = t.first(sim) # them
	var kitchen := _room(t, sim, 4, ["stove"]) # a kitchen
	var mixed := _room(t, sim, 12, ["stove", "bed", "table"]) # a cabin for everything
	for case in [[kitchen, 1.25, 0.8], [mixed, 1.0, 1.0]]:
		var stove: int = sim.map.building_at[WorldMap.index(case[0])] # its stove
		p.task = Brain.task("cook", "Cooking", [["cook", stove]])
		t.check(Rooms.pace(sim, p) == case[1], "cooking went at %.2f" % Rooms.pace(sim, p))
		sim.drop("meal", 5, case[0] + Vector3i(3, 3, 0))
		t.check(Rooms.spoils(sim, sim.items.values()[-1]) == case[2], "food spoiled at %.2f" % Rooms.spoils(sim, sim.items.values()[-1]))
	p.task = {}


func test_sleep_and_meals_feel_better_in_the_right_room(t: SceneTree) -> void:
	for case in [[["bed"], "Slept in a bedroom", 7], [["bed", "bed", "bed"], "Slept in the barracks", 4], [["bed", "desk"], "Slept in a bed", 4]]:
		var sim: Sim = t.flat() # one person
		var p: Person = t.first(sim) # them
		var bed: int = sim.map.building_at[WorldMap.index(_room(t, sim, 4, case[0]))] # where they sleep
		p.rest = 1.0
		sim._doer._do_sleep(sim, p, ["sleep", bed])
		t.check(p.memories.any(func(m: Dictionary) -> bool: return m.text == case[1] and m.value == case[2]), "%s left %s" % [case[0], p.memories])
		sim.buildings[bed].owner = p.id
		t.check(Rooms.hits(sim, p) == (1.15 if case[0].size() == 3 else 1.0), "%s changed how they fight" % [case[0]])
	var sim: Sim = t.flat() # someone hungry
	var p: Person = t.first(sim) # them
	_room(t, sim, 4, ["table"])
	sim.drop("meal", 5, t.at(3, 7))
	p.hunger = 0.2
	t.check(t.until(sim, 3000, func() -> bool: return p.memories.any(func(m: Dictionary) -> bool: return m.text == "Ate in a dining room" and m.value == 6)), "nobody ate in the dining room: %s" % [p.memories])


func test_the_page_and_the_ground_say_what_a_room_is(t: SceneTree) -> void:
	var sim: Sim = t.flat() # one person
	var room := sim.map.room_of(WorldMap.index(_room(t, sim, 4, ["stove"]))) # a kitchen
	t.check(Rooms.title(sim, room) == "Kitchen" and "cooked" in Rooms.about(sim, room), "it is called %s" % Rooms.title(sim, room))
	var box := VBoxContainer.new() # the page
	load("res://ui/pages/rooms.gd").fill(box, sim, Callable())
	t.check(box.get_children().any(func(line: Label) -> bool: return line.text.begins_with("Kitchen: 1")), "the page doesn't count the kitchen")
	box.free()
