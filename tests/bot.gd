class_name Bot
extends RefCounted
## A scripted player. It gives the same commands a sensible person would, so tests can play whole years.

## Top-left tile of the cabin. Unit: tiles. Range: inside the map, or Vector3i.MAX before it is chosen. Changed by: open().
var cabin := Vector3i.MAX
## Cabin width and height, walls included. Unit: tiles. Range: fixed. Changed by: never.
var size := Vector2i(9, 7)
## Cabins built after the first. Unit: cabins. Range: 0 to 5. Changed by: annex().
var annexes := 0
## False for a player who never builds walls or beds. Unit: none. Range: true or false. Changed by: tests.
var shelter: bool = true
## False for a player who gives no orders for the systems in Data.SYSTEMS, such as making coats. Unit: none. Range: true or false. Changed by: tests.
var extras: bool = true
## Last day it gave orders. Unit: days. Range: -1 before its first, then 0 and up. Changed by: play().
var day: int = -1


## Tiles of a filled rectangle at `at`, `w` by `h`.
static func area(at: Vector3i, w: int, h: int) -> Array:
	var out: Array = [] # the tiles
	for y in h:
		for x in w:
			out.append(at + Vector3i(x, y, 0))
	return out


## Tiles around the edge of a rectangle at `at`, `w` by `h`.
static func outline(at: Vector3i, w: int, h: int) -> Array:
	return area(at, w, h).filter(func(c: Vector3i) -> bool: return c.x == at.x or c.y == at.y or c.x == at.x + w - 1 or c.y == at.y + h - 1)


## The `count` ground tiles nearest the egg in `sim` that hold `feature` and that people can get to.
static func nearest(sim: Sim, feature: int, count: int) -> Array:
	var found: Array = [] # tiles holding it
	for i in range(WorldMap.AREA, WorldMap.AREA * 2):
		if sim.map.feature[i] == feature and sim.map.mark[i] == 0:
			found.append(WorldMap.cell_of(i))
	found.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return WorldMap.distance(a, sim.egg.cell) < WorldMap.distance(b, sim.egg.cell))
	var out: Array = [] # those in reach
	var from := sim.doorstep() # where people come from
	for c in found:
		if out.size() < count and sim.map.spot_beside(from, c) != Vector3i.MAX:
			out.append(c)
	return out


## Top-left tile of the clear `w` by `h` space nearest the egg in `sim` that passes `test` (tile -> bool).
static func clear_space(sim: Sim, w: int, h: int, test: Callable) -> Vector3i:
	return sim.map.nearest_where(sim.egg.cell, 30, func(at: Vector3i) -> bool: return area(at, w, h).all(test))


## True if tile `c` in `sim` has nothing on it, no zone and no tree, and isn't beside the egg.
static func open_tile(c: Vector3i, sim: Sim) -> bool:
	return sim.why_not_build("wall", c) == "" and sim.map.zone[WorldMap.index(c)] == 0 and sim.map.feature[WorldMap.index(c)] != WorldMap.Feature.TREE and WorldMap.distance(c, sim.egg.cell) > 3.0


## True if tile `c` in `sim` is free and good for a field, has rested and isn't short of water.
static func soil(c: Vector3i, sim: Sim) -> bool:
	return open_tile(c, sim) and sim.map.terrain[WorldMap.index(c)] == WorldMap.Terrain.SOIL and sim.map.tired.get(WorldMap.index(c), 0.0) < 0.2 and not Happenings.parched(sim, WorldMap.index(c))


## One more cabin with eight beds and a fire in `sim`, and a store, for a village that grew.
func annex(sim: Sim) -> void:
	var at := clear_space(sim, size.x + 2, size.y + 2, open_tile.bind(sim)) # a space with a way around, so that it blocks no door
	if at == Vector3i.MAX:
		return
	at += Vector3i(1, 1, 0)
	annexes += 1
	var door := at + Vector3i(4, size.y - 1, 0) # gap in the south wall
	sim.command({"do": "build", "kind": "wall", "cells": outline(at, size.x, size.y).filter(func(c: Vector3i) -> bool: return c != door)})
	sim.command({"do": "build", "kind": "door", "cells": [door]})
	sim.command({"do": "build", "kind": "campfire", "cells": [at + Vector3i(4, 3, 0)]})
	for x in [1, 3, 5, 7]:
		sim.command({"do": "build", "kind": "bed", "cells": [at + Vector3i(x, 1, 0), at + Vector3i(x, 5, 0)]})
	var store := clear_space(sim, 5, 5, open_tile.bind(sim)) # room for what more people own
	if store != Vector3i.MAX:
		sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": area(store, 5, 5)})
	if annexes % 2 == 0:
		sim.command({"do": "build", "kind": "stove", "cells": [at + Vector3i(1, 3, 0)]})


## First orders of the game in `sim`: fire, stores, wood, berries, a field and a cabin.
func open(sim: Sim) -> void:
	sim.command({"do": "build", "kind": "campfire", "cells": [sim.egg.cell + Vector3i(0, 3, 0)]})
	cabin = sim.map.nearest_where(sim.egg.cell, 30, func(at: Vector3i) -> bool: return area(at, size.x, size.y).all(open_tile.bind(sim)) and area(at - Vector3i(1, 0, 0), size.x + 2, size.y + 1).all(sim.map.can_stand)) # with a way round to its door
	var door := cabin + Vector3i(4, size.y - 1, 0) # gap in the south wall
	if shelter:
		sim.command({"do": "build", "kind": "wall", "cells": outline(cabin, size.x, size.y).filter(func(c: Vector3i) -> bool: return c != door)})
		sim.command({"do": "build", "kind": "door", "cells": [door]})
	sim.command({"do": "build", "kind": "campfire", "cells": [cabin + Vector3i(4, 3, 0)]})
	sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": area(clear_space(sim, 6, 5, open_tile.bind(sim)), 6, 5)})
	for k in 3:
		var field := clear_space(sim, 4, 5, soil.bind(sim)) # one field
		if field != Vector3i.MAX:
			sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": area(field, 4, 5)})
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": nearest(sim, WorldMap.Feature.TREE, 16)})
	sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": nearest(sim, WorldMap.Feature.BUSH, 25)})


## Orders for each new day in `sim`: furniture, a stove, and more wood when the pile is low.
func morning(sim: Sim) -> void:
	if sim.day == 1 and shelter:
		var beds: Array = [] # one bed each along the north and south walls
		for x in [1, 3, 5, 7]:
			beds.append(cabin + Vector3i(x, 1, 0))
			beds.append(cabin + Vector3i(x, 5, 0))
		sim.command({"do": "build", "kind": "bed", "cells": beds})
		sim.command({"do": "mark", "mark": WorldMap.Mark.MINE, "cells": nearest(sim, WorldMap.Feature.RUIN, 10)})
	if sim.day == 2:
		sim.command({"do": "build", "kind": "table", "cells": [cabin + Vector3i(7, 3, 0)]})
		sim.command({"do": "build", "kind": "stove", "cells": [cabin + Vector3i(1, 3, 0)]})
		sim.command({"do": "meals", "count": 40})
	var mouths := sim.living().size() + (int(Growing.appetite(sim)) if sim.god else 0) # portions to have each day
	if mouths > 10 and sim.day % Sim.DAYS_PER_SEASON == 0:
		sim.command({"do": "meals", "count": mouths * 4})
	if sim.stock("meal") + sim.stock("turnip") + sim.stock("berries") < mouths * 10:
		sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": nearest(sim, WorldMap.Feature.BUSH, 8)})
	var fields := sim.map.zone_cells(WorldMap.Zone.FIELD) # field tiles
	if sim.season() == 0 and sim.day % Sim.DAYS_PER_SEASON == 0: # let the worst of them rest
		sim.command({"do": "zone", "zone": 0, "cells": fields.keys().filter(func(i: int) -> bool: return sim.map.tired.get(i, 0.0) > 0.4).map(WorldMap.cell_of)})
	if sim.season() == 0 and sim.map.zone_cells(WorldMap.Zone.FIELD).size() < mouths * 10: # a village that grew needs more land
		for k in 2: # one or two more a day
			for shape in [Vector2i(4, 5), Vector2i(3, 3), Vector2i(2, 2)]: # smaller ones where good soil is scarce
				var field := clear_space(sim, shape.x, shape.y, soil.bind(sim)) # one more field
				if field != Vector3i.MAX:
					if sim.map.zone_cells(WorldMap.Zone.FIELD).size() < mouths * 10:
						sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": area(field, shape.x, shape.y)})
					break
	var standing := sim.reachable(WorldMap.Mark.CHOP).size() * Doer.TREE_WOOD # wood already asked for
	var want := (150 if sim.season() < 2 else 260) + 80 * annexes # wood to have in store
	if sim.stock("wood") + standing < want:
		sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": nearest(sim, WorldMap.Feature.TREE, ceili((want - sim.stock("wood") - standing) / 12.0))})


## Gives each system's orders for the day in `sim`, from play() in its test file.
func systems(sim: Sim) -> void:
	for name in Data.SYSTEMS:
		if ResourceLoader.exists("res://tests/systems/%s.gd" % name):
			var group: Object = load("res://tests/systems/%s.gd" % name).new() # its tests
			if group.has_method("play"):
				group.play(sim, self)


## Gives each system's orders for this moment in `sim`, from react() in its test file, as a player who watches would.
func react(sim: Sim) -> void:
	for name in Data.SYSTEMS:
		if ResourceLoader.exists("res://tests/systems/%s.gd" % name):
			var group: Object = load("res://tests/systems/%s.gd" % name).new() # its tests
			if group.has_method("react"):
				group.react(sim, self)


## Plays `sim` until day `until`. `watch` (sim -> void) is called once each slow update.
func play(sim: Sim, until: int, watch: Callable = Callable()) -> void:
	while sim.day < until:
		if sim.day != day:
			if day < 0:
				open(sim)
			else:
				morning(sim)
			if extras:
				systems(sim)
			day = sim.day
		sim.step()
		if sim.tick % (Sim.SLOW * 5) == 0:
			react(sim)
		if watch.is_valid() and sim.tick % Sim.SLOW == 0:
			watch.call(sim)


## Plays `sim` until day `until` as someone new would, who does only what the goals on screen and the warnings say.
func follow(sim: Sim, until: int) -> void:
	while sim.day < until and not sim.living().is_empty():
		if sim.tick % (Sim.SLOW * 5) == 0:
			for k in 12: # one goal after another, as long as there is a new one
				var goal: String = Guide.now(sim).id if not Guide.now(sim).is_empty() else "" # what the screen says
				if goal == "begin" or not Data.guide.any(func(step: Dictionary) -> bool: return step.id == goal):
					break
				_obey(sim, goal)
			if sim.alerts().any(func(line: String) -> bool: return "trees to chop" in line):
				_obey(sim, "wood")
			if sim.alerts().any(func(line: String) -> bool: return "erries" in line):
				sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": nearest(sim, WorldMap.Feature.BUSH, 20)})
			load("res://tests/systems/squads.gd").new().react(sim, self)
		sim.step()


## Does what goal `id` of data/guide.json asks for in `sim`.
func _obey(sim: Sim, id: String) -> void:
	match id:
		"fire":
			sim.command({"do": "build", "kind": "campfire", "cells": [sim.egg.cell + Vector3i(0, 3, 0)]})
		"wood":
			sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": nearest(sim, WorldMap.Feature.TREE, 10)})
		"store":
			sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": area(clear_space(sim, 5, 5, open_tile.bind(sim)), 5, 5)})
		"berries":
			sim.command({"do": "mark", "mark": WorldMap.Mark.PICK, "cells": nearest(sim, WorldMap.Feature.BUSH, 20)})
		"field":
			for shape in [Vector2i(5, 4), Vector2i(3, 3), Vector2i(2, 2)]: # smaller where there is little room
				var at := clear_space(sim, shape.x, shape.y, soil.bind(sim)) # the field
				if at != Vector3i.MAX:
					sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": area(at, shape.x, shape.y)})
					break
		"walls":
			cabin = sim.map.nearest_where(sim.egg.cell, 30, func(at: Vector3i) -> bool: return area(at, size.x, size.y).all(open_tile.bind(sim)) and area(at - Vector3i(1, 0, 0), size.x + 2, size.y + 1).all(sim.map.can_stand))
			if cabin == Vector3i.MAX: # no such place, so some trees have to go first
				cabin = sim.map.nearest_where(sim.egg.cell, 30, func(at: Vector3i) -> bool: return area(at, size.x, size.y + 1).all(func(c: Vector3i) -> bool: return WorldMap.distance(c, sim.egg.cell) > 3.0 and sim.why_not_build("wall", c) == ""))
			if cabin == Vector3i.MAX:
				return
			var door := cabin + Vector3i(4, size.y - 1, 0) # gap in the south wall
			sim.command({"do": "build", "kind": "wall", "cells": outline(cabin, size.x, size.y).filter(func(c: Vector3i) -> bool: return c != door)})
			sim.command({"do": "build", "kind": "door", "cells": [door]})
		"hearth":
			sim.command({"do": "build", "kind": "campfire", "cells": [cabin + Vector3i(4, 3, 0)]})
		"beds":
			for x in [1, 3, 5, 7]:
				sim.command({"do": "build", "kind": "bed", "cells": [cabin + Vector3i(x, 1, 0), cabin + Vector3i(x, 5, 0)]})
		"ruins":
			sim.command({"do": "mark", "mark": WorldMap.Mark.MINE, "cells": nearest(sim, WorldMap.Feature.RUIN, 8)})
		"stove":
			sim.command({"do": "build", "kind": "stove", "cells": [cabin + Vector3i(1, 3, 0)]})
		"bench":
			sim.command({"do": "build", "kind": "workbench", "cells": [clear_space(sim, 1, 1, open_tile.bind(sim))]})
		"keep":
			for kind in {"bandage": 6, "spear": 2, "coat": 1}:
				sim.command({"do": "keep", "kind": kind, "count": {"bandage": 6, "spear": 2, "coat": 1}[kind]})
		"squad":
			for p in sim.living():
				if p.gear.has("weapon") and p.age_years >= Squads.ADULT:
					sim.command({"do": "squad", "person": p.id, "squad": 1})
