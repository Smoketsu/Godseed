class_name Chunk
extends Node2D
## Draws one 16 by 16 block of tiles on one layer. It draws again only when one of its tiles changes.

## Tiles along one side of a chunk. Unit: tiles.
const WIDTH := 16

## Game being drawn. Unit: none. Range: one. Changed by: set once by WorldView.
var sim: Sim
## Its top-left tile and layer. Unit: tiles. Range: inside the map. Changed by: set once by WorldView.
var origin: Vector3i
## Tint for zones, or clear when they are hidden. Unit: none. Range: 0 or 1. Changed by: WorldView, when a tool is chosen.
static var show_zones: bool = true


## Draws every tile, row by row so nearer things cover farther ones.
func _draw() -> void:
	for y in WIDTH:
		for x in WIDTH:
			_draw_ground(origin + Vector3i(x, y, 0), Vector2(x, y) * Art.TILE)
	for y in WIDTH:
		for x in WIDTH:
			_draw_things(origin + Vector3i(x, y, 0), Vector2(x, y) * Art.TILE)


## Draws the ground, floor, dirt and zone of tile `c` at `at` (pixels).
func _draw_ground(c: Vector3i, at: Vector2) -> void:
	var map := sim.map # shorthand
	var i := WorldMap.index(c) # the tile
	var odd := (c.x * 7 + c.y * 13 + c.x * c.y) % 5 % 2 # which of two similar pictures to use
	if map.floor_at[i]:
		Art.draw(self, Art.painted.paving if map.floor_at[i] == WorldMap.PAVED else Art.FLOOR, at, Color(0.72, 0.7, 0.72) if map.floor_at[i] == WorldMap.PAVED else Color.WHITE)
	else:
		match map.terrain[i]:
			WorldMap.Terrain.GRASS: Art.draw(self, Art.GRASS + mini(sim.season(), 2 if map.room_of(i) >= 0 else 3) * 2 + odd, at, Color(map.land().grass) if sim.season() < 3 else Color.WHITE)
			WorldMap.Terrain.SOIL: Art.draw(self, Art.SOIL + odd, at)
			WorldMap.Terrain.ASH: Art.draw(self, Art.ASH + odd, at)
			WorldMap.Terrain.STONY: Art.draw(self, Art.STONY, at, Color(0.85, 0.85, 0.88))
			WorldMap.Terrain.WATER: Art.draw(self, Art.WATER + odd, at)
			WorldMap.Terrain.CAVE: Art.draw(self, Art.CAVE, at, Color(1.5, 1.45, 1.4))
			WorldMap.Terrain.EARTH: Art.draw(self, Art.EARTH, at)
			WorldMap.Terrain.ROCK: Art.draw(self, Art.ROCK if c.z == 0 else Art.ROCK_DARK, at)
			WorldMap.Terrain.AIR: _draw_roof(c, at)
	if sim.season() == 3 and c.z == 0 and map.floor_at[i] == 0 and map.room_of(i) < 0 and map.terrain[i] in [WorldMap.Terrain.SOIL, WorldMap.Terrain.ASH, WorldMap.Terrain.STONY, WorldMap.Terrain.ROCK]:
		Art.fill(self, Rect2(at, Vector2(16, 16)), Color(0.81, 0.84, 0.88, 0.55))
	_draw_edges(c, i, at)
	var dirty := int(map.dirt[i] * 3.0) # 0 clean to 3 filthy
	if dirty:
		Art.draw(self, Art.DIRT + dirty - 1, at)
	if show_zones and map.zone[i]:
		var tint: Color = [Art.SLATE, Art.GOLD, Art.EMBER, Art.LEAF, Art.FROST, Color("c07adf"), Color("e08a4a"), Color("7fd6e8"), Color("b79adf")][map.zone[i]] # colour of this zone
		Art.fill(self, Rect2(at, Vector2(16, 16)), Color(tint, 0.16))
		for side in WorldMap.SIDES:
			if not WorldMap.inside(c + side) or map.zone[WorldMap.index(c + side)] != map.zone[i]:
				_edge(at, side, 1, Color(tint, 0.65))


## Shades the borders of water, rock and earth at tile `c`, grid position `i`, drawn at `at` (pixels).
func _draw_edges(c: Vector3i, i: int, at: Vector2) -> void:
	var ground := sim.map.terrain[i] # ground here
	if ground not in [WorldMap.Terrain.ROCK, WorldMap.Terrain.WATER, WorldMap.Terrain.EARTH]:
		return
	for side in WorldMap.SIDES:
		if not WorldMap.inside(c + side) or sim.map.terrain[WorldMap.index(c + side)] in [ground, WorldMap.Terrain.ROCK if ground == WorldMap.Terrain.EARTH else ground]:
			continue
		if ground == WorldMap.Terrain.WATER:
			_edge(at, side, 2, Color("6e9aaa"))
		elif side.y == 1:
			_edge(at, side, 7, Color(0.09, 0.08, 0.13, 0.55)) # the face of the cliff
		else:
			_edge(at, side, 1, Color(0.85, 0.85, 0.9, 0.5))


## Draws a strip `wide` pixels wide in `colour` along the `side` of the tile at `at` (pixels).
func _edge(at: Vector2, side: Vector3i, wide: int, colour: Color) -> void:
	var start := Vector2(16 - wide if side.x == 1 else 0, 16 - wide if side.y == 1 else 0) # corner of the strip
	Art.fill(self, Rect2(at + start, Vector2(wide if side.x else 16, wide if side.y else 16)), colour)


## Draws a roof at `at` (pixels) over the room or wall below upper tile `c`.
func _draw_roof(c: Vector3i, at: Vector2) -> void:
	var under := WorldMap.index(c) - WorldMap.AREA # the ground tile below
	if sim.map.room_of(under) >= 0 or sim.map.sealed[under]:
		Art.draw(self, Art.ROOF, at, Color(0.8, 0.85, 1.0) if sim.season() == 3 else Color.WHITE)


## Draws the plants, buildings, goods and marks on tile `c` at `at` (pixels).
func _draw_things(c: Vector3i, at: Vector2) -> void:
	var map := sim.map # shorthand
	var i := WorldMap.index(c) # the tile
	match map.feature[i]:
		WorldMap.Feature.TREE:
			draw_texture_rect_region(Art.ATLAS, Rect2(at + Vector2(0, -8), Vector2(16, 24)), Rect2(sim.season() * 16, 112, 16, 24), Color(map.land().trees) if sim.season() < 3 else Color.WHITE)
		WorldMap.Feature.BUSH:
			Art.draw(self, Art.BUSH_RIPE if map.growth[i] >= 1.0 else Art.BUSH, at)
		WorldMap.Feature.RUIN:
			Art.draw(self, Art.RUIN + (c.x + c.y) % 2, at)
		WorldMap.Feature.CROP:
			Art.draw(self, Art.CROP + int(map.growth[i] * 3.0), at, Color(0.85, 0.8, 1.5) if map.zone[i] == WorldMap.Zone.HERBS else Color.WHITE)
	var wild := Workplaces.ready(sim, i) if c.z == 0 and sim.state.workplaces.spots.has(i) else "" # clay or herbs to gather here
	if wild:
		draw_texture_rect_region(Art.ATLAS, Rect2(at + Vector2(3, 5), Vector2(10, 10)), Art.region(Art.item_place(wild)))
	var floor_plan: Building = sim.buildings.get(map.floor_plan_at[i]) # planned floor, if any
	if floor_plan:
		Art.draw(self, Art.FLOOR, at, Color(0.6, 0.8, 1.0, 0.45))
	var b: Building = sim.buildings.get(map.building_at[i]) # building or plan, if any
	if b:
		_draw_building(b, c, at)
	if map.item_at[i]:
		var item: Item = sim.items[map.item_at[i]] # stack lying here
		Art.draw(self, Art.item_place(item.kind), at)
	if map.mark[i]:
		var colour: Color = [Art.BONE, Art.EMBER, Art.FROST, Art.LEAF][map.mark[i]] # colour of this mark
		for side in WorldMap.SIDES: # a frame just inside the tile
			Art.fill(self, Rect2(at + Vector2(14 if side.x == 1 else 1, 14 if side.y == 1 else 1), Vector2(1 if side.x else 14, 1 if side.y else 14)), colour)
	if b and b.removing:
		draw_line(at + Vector2(3, 3), at + Vector2(13, 13), Art.EMBER, 2.0)
		draw_line(at + Vector2(13, 3), at + Vector2(3, 13), Art.EMBER, 2.0)


## Draws building or plan `b` on tile `c` at `at` (pixels). Plans are pale; the bar shows materials brought.
func _draw_building(b: Building, c: Vector3i, at: Vector2) -> void:
	var place: int = Art.building_place(b.kind) # its picture
	if b.kind in ["wall", "stone_wall"]:
		var south := c + Vector3i(0, 1, 0) # tile in front of it
		if not WorldMap.inside(south) or sim.map.sealed[WorldMap.index(south)] == 0:
			place += 1
	elif b.lit:
		place += 1
	Art.draw(self, place, at, Color.WHITE if b.built else Color(0.6, 0.8, 1.0, 0.5))
	if not b.built:
		var need := 0 # pieces the plan costs
		var have := 0 # pieces brought
		for kind in Data.buildings[b.kind].cost:
			need += int(Data.buildings[b.kind].cost[kind])
			have += b.delivered.get(kind, 0)
		if need:
			Art.fill(self, Rect2(at + Vector2(2, 13), Vector2(12, 2)), Art.INK)
			Art.fill(self, Rect2(at + Vector2(2, 13), Vector2(12.0 * have / need, 2)), Art.GOLD)
