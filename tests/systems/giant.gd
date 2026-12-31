extends RefCounted
## Tests of a god too big for the village. `t` is the test runner, tests/run_tests.gd.

## The tests of miracles, for their world with a shrine, a hatchling, faith and ichor.
const Holy := preload("res://tests/systems/miracles.gd")


## An open field with a god of size `size`, `count` people and nothing lying about.
static func world(t: SceneTree, size: int, count: int = 1) -> Sim:
	var sim := Holy.holy(t, count) # the world
	sim.state.growing.size = size
	sim.state.giant.mild_until = 0
	for item in sim.items.values():
		sim.remove_item(item, item.count)
	Giant.update(sim)
	return sim


## Finished walls of `kind` in `sim`, in a ring around the tiles from `a` to `b`, with `gap` tiles left open in the middle of the south side.
static func ring(t: SceneTree, sim: Sim, a: Vector3i, b: Vector3i, gap: int, kind: String = "wall") -> void:
	@warning_ignore("integer_division")
	var middle := (a.x + b.x) / 2 # middle of the south side
	for y in range(a.y - 1, b.y + 2):
		for x in range(a.x - 1, b.x + 2):
			var c := Vector3i(x, y, 0) # a tile of the ring
			if (x in [a.x - 1, b.x + 1] or y in [a.y - 1, b.y + 1]) and not (y == b.y + 1 and gap > 0 and absi(x - middle) * 2 < gap):
				sim.finish_building(sim._add_building(kind, c), t.first(sim))
	sim.map.refresh()


func test_a_horse_needs_three_tiles_and_a_house_five(t: SceneTree) -> void:
	for size in [1, 2]:
		for gap in [1, 3, 5]:
			var sim := world(t, size) # one god and one way in
			ring(t, sim, t.at(20, -5), t.at(30, 5), gap)
			sim.god.cell = t.at(25, 25)
			t.check(sim.can_get(sim.god, t.at(25, 0)) == (gap >= Giant.WIDTHS[size]), "size %d and a gap of %d" % [size, gap])
			t.check(Giant.covers(sim).has(WorldMap.index(t.at(25, 0))) == (gap >= Giant.WIDTHS[size]), "the red ground disagrees for size %d and a gap of %d" % [size, gap])


func test_a_door_stops_it_until_it_is_taken_down(t: SceneTree) -> void:
	var sim := world(t, 1) # a ring with a door in a gap of three
	ring(t, sim, t.at(20, -5), t.at(30, 5), 3)
	sim.god.cell = t.at(25, 25)
	t.check(sim.can_get(sim.god, t.at(25, 0)), "it should fit")
	var door := sim._add_building("door", t.at(25, 6)) # in the middle of the gap
	sim.finish_building(door, t.first(sim))
	t.check(not sim.can_get(sim.god, t.at(25, 0)), "it went through a door")
	sim.remove_building(door)
	t.check(sim.can_get(sim.god, t.at(25, 0)), "the door is gone")


func test_a_big_god_eats_what_lies_in_reach(t: SceneTree) -> void:
	var sim := world(t, 2) # nobody to feed it
	t.first(sim).away = true
	sim.god.cell = t.at(20, 0)
	sim.god.hunger = 0.4
	sim.drop("turnip", 60, t.at(40, 0))
	t.check(t.until(sim, 1500, func() -> bool: return sim.god.hunger > 0.6), "it never ate: %s" % [sim.god.task])


func test_it_whines_then_pushes_through_the_weakest_side(t: SceneTree) -> void:
	var sim := world(t, 1, 1) # food behind stone, but for one side of wood
	ring(t, sim, t.at(20, -3), t.at(30, 3), 0, "stone_wall")
	for y in range(-3, 4):
		sim.remove_building(sim.buildings[sim.map.building_at[WorldMap.index(t.at(31, y))]])
		sim.finish_building(sim._add_building("wall", t.at(31, y)), t.first(sim))
	sim.map.refresh()
	sim.drop("turnip", 200, t.at(25, 0))
	t.first(sim).away = true
	sim.god.cell = t.at(12, 0)
	sim.god.hunger = 0.25
	Giant.update(sim)
	t.check(sim.state.giant.want.get("why", "") == "hungry" and not Giant.alerts(sim).is_empty(), "nobody was told: %s" % sim.state.giant)
	var began := sim.tick # when it began to whine
	var stone := sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "stone_wall" and b.built).size() # before
	t.check(t.until(sim, 2200, func() -> bool: return sim.god.hunger > 0.5), "it never got to the food: %s %s" % [sim.state.giant, sim.god.task])
	t.check(sim.tick - began >= sim.ticks(0.5), "it didn't whine first")
	t.check(sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "stone_wall" and b.built).size() == stone, "it broke stone, when wood was near")


func test_it_breaks_nothing_just_after_growing(t: SceneTree) -> void:
	var sim := world(t, 0, 1) # shut in as a dog
	var one: Person = t.first(sim) # who built it
	ring(t, sim, t.at(20, -2), t.at(24, 2), 0)
	sim.god.cell = t.at(22, 0)
	sim.state.growing.size = 1
	one.away = true
	Giant.grew(sim)
	var walls := sim.buildings.size() # before
	t.until(sim, sim.ticks(Giant.MILD) - 20, func() -> bool: return false)
	t.check(sim.buildings.size() == walls and sim.state.giant.want.get("why", "") == "shut in", "it should be shut in and gentle: %s" % sim.state.giant)
	t.check(t.until(sim, 1500, func() -> bool: return sim.state.giant.want.get("why", "") != "shut in"), "it never got out: %s %s %s %s at %s, home %d" % [sim.state.giant, sim.god.task, sim.god.doing, sim.god.hunger, sim.god.cell - t.at(0, 0), Giant.area(sim, sim.doorstep())])


func test_a_big_god_never_stands_in_a_wall(t: SceneTree) -> void:
	var sim := world(t, 1, 1) # a wall goes up where it lies
	sim.god.cell = t.at(20, 0)
	sim.finish_building(sim._add_building("wall", t.at(21, 0)), t.first(sim))
	Giant.update(sim)
	t.check(Giant.area(sim, sim.god.cell) >= 0, "it is inside the wall")


func test_a_save_with_a_big_god_gets_time_to_prepare(t: SceneTree) -> void:
	var sim := world(t, 2, 1) # as if from before
	sim.state.erase("giant")
	Systems.begin(sim)
	t.check(sim.state.giant.mild_until == sim.tick + sim.ticks(Giant.MILD), "no warning time")
