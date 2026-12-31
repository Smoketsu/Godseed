class_name WorldMap
extends SimRecord
## The tiles: terrain, plants, floors, zones, rooms and paths, for all three layers of one map.
## Every grid is one flat array; index() turns a tile and layer into a position in it.

## Map size along x and y. Unit: tiles.
const SIZE := 96
## Tiles in one layer. Unit: tiles.
const AREA := SIZE * SIZE
## The most that soil can tire. Unit: share.
const TIRED_MOST := 0.6
## How fast soil without a crop recovers. Unit: share a day.
const RESTS := 0.04
## Kinds of ground. EARTH and ROCK are solid until dug; AIR is open space with nothing to stand on.
enum Terrain { GRASS, SOIL, ROCK, WATER, EARTH, CAVE, AIR, ASH, STONY }
## Things that grow or stand on a tile without being built.
enum Feature { NONE, TREE, BUSH, RUIN, CROP }
## Zones the player paints. STORE takes anything, LARDER takes food, FIELD grows turnips and HERBS herbs, CLEAN is swept.
enum Zone { NONE, STORE, LARDER, FIELD, CLEAN, DEN, FEEDING, PLAY, HERBS }
## Marks the player puts on tiles to ask for one job. PICK stays on a bush; the others clear when done.
enum Mark { NONE, CHOP, MINE, PICK }
## What floor_at holds where the ground is paved. A wooden floor is 1.
const PAVED := 2
## How fast everyone walks on paving. Unit: multiplier.
const PAVED_PACE := 1.3
## The largest space that counts as a room. Unit: tiles.
const ROOM_LIMIT := 160
## Distance at which an open fire is no longer felt. Unit: tiles.
const FIRE_REACH := 5.0
## Steps to the four sides.
const SIDES: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(-1, 0, 0)]
## Steps to all eight neighbours, in a ring starting north.
const RING: Array[Vector3i] = [Vector3i(0, -1, 0), Vector3i(1, -1, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0), Vector3i(-1, 1, 0), Vector3i(-1, 0, 0), Vector3i(-1, -1, 0)]

## Permanent ID of this map. Unit: none. Range: 0, the only map so far. Changed by: nothing yet.
var map_id: int = 0
## Kind of land this map is. Unit: none. Range: a key of data/biomes.json; forest in games from before there were others. Changed by: MapMaker.make(), once.
var biome: String = "forest"
## Kind of ground on each tile. Unit: Terrain value. Range: 0 to 8. Changed by: digging, stairs.
var terrain: PackedByteArray
## Plant or ruin on each tile. Unit: Feature value. Range: 0 to 4. Changed by: chopping, sowing, harvesting, salvage.
var feature: PackedByteArray
## Ripeness of the plant on each tile. Unit: share. Range: 0 to 1. Changed by: time, soil, season, picking.
var growth: PackedFloat32Array
## 1 where a wooden floor is laid. Unit: none. Range: 0 or 1. Changed by: building, removal.
var floor_at: PackedByteArray
## Zone painted on each tile. Unit: Zone value. Range: 0 to 8. Changed by: the zone tools.
var zone: PackedByteArray
## Job marked on each tile. Unit: Mark value. Range: 0 to 3. Changed by: the mark tools, finished work.
var mark: PackedByteArray
## Dirt on each tile. Unit: share. Range: 0 to 1. Changed by: feet, cleaning.
var dirt: PackedFloat32Array
## How tired the soil of a tile is, grid position -> share by which crops grow slower. Tiles that aren't tired are left out. Unit: share. Range: 0 to TIRED_MOST. Changed by: tire(), grow().
var tired: Dictionary = {}
## Building or plan on each tile. Unit: building ID. Range: 0 for none, or an ID. Changed by: planning, removal.
var building_at: PackedInt32Array
## Plan for a floor on each tile, apart from building_at so a bed can stand on a planned floor. Unit: building ID. Range: 0 for none, or an ID. Changed by: planning, building.
var floor_plan_at: PackedInt32Array
## Item stack on each tile. Unit: item ID. Range: 0 for none, or an ID. Changed by: hauling.
var item_at: PackedInt32Array
## Finished buildings that block walking, tile index -> 1. Unit: none. Range: 0 or 1. Changed by: building, removal.
var blocked: PackedByteArray
## Finished buildings and doors that close a room. Unit: none. Range: 0 or 1. Changed by: building, removal.
var sealed: PackedByteArray
## Stairs as pairs of tiles: the ground end and the other end. Unit: tiles. Range: any number of pairs. Changed by: building stairs.
var stairs: Array = []
## Room temperatures, first tile index of the room -> degrees. Unit: degrees C. Range: -60 to 60. Changed by: update_rooms().
var room_temp: Dictionary = {}


## Everything worked out from the saved grids. It is rebuilt on load and never saved.
class Cache:
	extends RefCounted
	## One path-finder per layer: below, ground, above. Unit: none. Range: three. Changed by: solid tiles changing.
	var astar: Array[AStarGrid2D] = []
	## What wide() has worked out, body width -> its answer. Unit: tiles for the width. Range: 3 and 5. Changed by: wide(); emptied when solid tiles or doors change.
	var wide: Dictionary = {}
	## Walkable area each tile belongs to. Unit: label. Range: -1 for solid, else 0 upward. Changed by: solid tiles changing.
	var region: PackedInt32Array
	## Group of areas joined by stairs, area label -> group label. Unit: label. Range: 0 upward. Changed by: solid tiles or stairs changing.
	var group: PackedInt32Array
	## Room each tile belongs to. Unit: tile index of the room's first tile. Range: -1 for outdoors, or an index. Changed by: walls, doors, floors, digging.
	var room: PackedInt32Array
	## Rooms, first tile index -> its tile indexes. Unit: none. Range: any number. Changed by: walls, doors, floors, digging.
	var rooms: Dictionary = {}
	## Zone and mark lookups: "zone1", "mark2" and so on -> {tile index: true}. Unit: none. Range: any number. Changed by: set_zone(), set_mark().
	var lists: Dictionary = {}
	## Tile indexes of bushes and crops, which grow. Unit: tile index. Range: any number. Changed by: set_feature().
	var plants: Dictionary = {}
	## True for each layer whose areas must be worked out again. Unit: none. Range: true or false. Changed by: solid tiles changing.
	var stale: Array[bool] = [true, true, true]
	## True when stairs or area labels changed. Unit: none. Range: true or false. Changed by: solid tiles or stairs changing.
	var stale_group: bool = true
	## True when rooms must be worked out again. Unit: none. Range: true or false. Changed by: walls, doors, floors, digging.
	var stale_rooms: bool = true
	## Next unused area label. Unit: label. Range: 0 upward. Changed by: working out areas.
	var next_label: int = 0
	## Tiles that look different since the view last drew them. Unit: tile index. Range: any number. Changed by: any grid change; the view clears it.
	var redraw: Dictionary = {}


## Worked-out data; see Cache. Unit: none. Range: one. Changed by: rebuild(), refresh().
var live := Cache.new()


## Leaves the worked-out data out of the save.
func to_dict() -> Dictionary:
	var out := super() # saved grids
	out.erase("live")
	return out


## Makes empty grids: grass on the ground, earth below, air above.
func create() -> void:
	for grid in ["terrain", "feature", "floor_at", "zone", "mark", "blocked", "sealed"]:
		var bytes := PackedByteArray() # one empty grid
		bytes.resize(AREA * 3)
		set(grid, bytes)
	for i in AREA:
		terrain[i] = Terrain.EARTH
		terrain[i + AREA * 2] = Terrain.AIR
	growth.resize(AREA * 3)
	dirt.resize(AREA * 3)
	building_at.resize(AREA * 3)
	floor_plan_at.resize(AREA * 3)
	item_at.resize(AREA * 3)


## What this map's land is like: its entry in data/biomes.json, explained at the top of sim/map_maker.gd.
func land() -> Dictionary:
	return Data.biomes[biome]


## The land a game made from `seed_value` gets when the player doesn't choose one.
static func chance_land(seed_value: int) -> String:
	return Data.biomes.keys()[posmod(hash([seed_value, "biome"]), Data.biomes.size())]


## Position of tile `c` in every grid.
static func index(c: Vector3i) -> int:
	return ((c.z + 1) * SIZE + c.y) * SIZE + c.x


## Tile at grid position `i`.
static func cell_of(i: int) -> Vector3i:
	@warning_ignore("integer_division")
	return Vector3i(i % SIZE, (i / SIZE) % SIZE, i / AREA - 1)


## True if tile `c` is inside the map.
static func inside(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE and c.y < SIZE and c.z >= -1 and c.z <= 1


## Walking distance between tiles `a` and `b` ignoring walls; each layer between them counts as 12 tiles.
static func distance(a: Vector3i, b: Vector3i) -> float:
	var dx := absi(a.x - b.x) # tiles apart along x
	var dy := absi(a.y - b.y) # tiles apart along y
	return maxi(dx, dy) + 0.41 * mini(dx, dy) + 12.0 * absi(a.z - b.z)


## True if nobody can stand at grid position `i`.
func is_solid(i: int) -> bool:
	var t := terrain[i] # ground here
	if t == Terrain.ROCK or t == Terrain.WATER or t == Terrain.EARTH or (t == Terrain.AIR and floor_at[i] == 0):
		return true
	return blocked[i] == 1 or feature[i] == Feature.TREE or feature[i] == Feature.RUIN


## True if someone can stand on tile `c`.
func can_stand(c: Vector3i) -> bool:
	return inside(c) and live.region[index(c)] >= 0


## Rebuilds everything worked out from the grids. Called after making or loading a map.
func rebuild() -> void:
	live = Cache.new()
	live.region.resize(AREA * 3)
	live.region.fill(-1)
	live.room.resize(AREA * 3)
	live.room.fill(-1)
	for layer in 3:
		var grid := AStarGrid2D.new() # this layer's path-finder
		grid.region = Rect2i(0, 0, SIZE, SIZE)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.update()
		live.astar.append(grid)
	for kind in Zone.size():
		live.lists["zone%d" % kind] = {}
		live.lists["mark%d" % kind] = {}
	for i in AREA * 3:
		if is_solid(i):
			live.astar[i / AREA].set_point_solid(Vector2i(i % SIZE, (i / SIZE) % SIZE))
		if zone[i]:
			live.lists["zone%d" % zone[i]][i] = true
		if mark[i]:
			live.lists["mark%d" % mark[i]][i] = true
		pave(i)
		if feature[i] == Feature.BUSH or feature[i] == Feature.CROP:
			live.plants[i] = true
	refresh()


## Tiles painted with zone `kind`, as {tile index: true}.
func zone_cells(kind: int) -> Dictionary:
	return live.lists["zone%d" % kind]


## Tiles marked with `kind`, as {tile index: true}.
func mark_cells(kind: int) -> Dictionary:
	return live.lists["mark%d" % kind]


## Paints zone `kind` at grid position `i`; 0 clears it.
func set_zone(i: int, kind: int) -> void:
	if zone[i]:
		live.lists["zone%d" % zone[i]].erase(i)
	zone[i] = kind
	if kind:
		live.lists["zone%d" % kind][i] = true
	live.redraw[i] = true


## Marks grid position `i` for job `kind`; 0 clears it.
func set_mark(i: int, kind: int) -> void:
	if mark[i]:
		live.lists["mark%d" % mark[i]].erase(i)
	mark[i] = kind
	if kind:
		live.lists["mark%d" % kind][i] = true
	live.redraw[i] = true


## Puts feature `kind` at grid position `i`, `ripe` from 0 to 1.
func set_feature(i: int, kind: int, ripe: float = 0.0) -> void:
	feature[i] = kind
	growth[i] = ripe
	if kind == Feature.BUSH or kind == Feature.CROP:
		live.plants[i] = true
	else:
		live.plants.erase(i)
	touch(i)


## Changes the ground at grid position `i` to `kind`.
func set_terrain(i: int, kind: int) -> void:
	terrain[i] = kind
	live.stale_rooms = true
	touch(i)


## Makes paths prefer grid position `i` if it is paved. The rest of the layer counts as slower ground from the first paving on, as the path-finder misses the best way when a tile costs less than its length.
func pave(i: int) -> void:
	if floor_at[i] != PAVED or live.astar.is_empty():
		return
	@warning_ignore("integer_division")
	var grid: AStarGrid2D = live.astar[i / AREA] # this layer's path-finder
	var c := cell_of(i) # the tile
	if grid.get_point_weight_scale(Vector2i(c.x, c.y)) == 1.0:
		grid.fill_weight_scale_region(grid.region, PAVED_PACE)
	grid.set_point_weight_scale(Vector2i(c.x, c.y), 1.0)


## Records that grid position `i` changed: redraws it and updates paths if it opened or closed.
func touch(i: int) -> void:
	live.redraw[i] = true
	if live.astar.is_empty():
		return
	var solid := is_solid(i) # whether it blocks walking now
	if solid == (live.region[i] < 0):
		return
	@warning_ignore("integer_division")
	var layer := i / AREA # layer number, 0 to 2
	var c := cell_of(i) # the tile
	live.astar[layer].set_point_solid(Vector2i(c.x, c.y), solid)
	if layer == 1:
		live.wide = {}
	if solid:
		live.region[i] = -1
		if _open_arcs(c) > 1:
			live.stale[layer] = true
		return
	var found := -1 # area label of the open neighbours; -2 when they differ
	for side in SIDES:
		if inside(c + side):
			var label := live.region[index(c + side)] # a neighbour's area
			if label >= 0:
				found = label if found == -1 or found == label else -2
	if found >= 0:
		live.region[i] = found
	elif found == -1:
		live.region[i] = live.next_label
		live.next_label += 1
		live.stale_group = true
	else:
		live.region[i] = 0
		live.stale[layer] = true


## Counts the separate open stretches touching tile `c`. More than one means closing it may cut an area in two.
func _open_arcs(c: Vector3i) -> int:
	var open: Array[bool] = [] # whether each ring neighbour can be walked on
	for step in RING:
		open.append(inside(c + step) and live.region[index(c + step)] >= 0)
	var arcs := 0 # stretches found
	for k in [0, 2, 4, 6]:
		# A side starts a new stretch unless the side before it connects through their shared corner.
		if open[k] and not (open[(k + 7) % 8] and open[(k + 6) % 8]):
			arcs += 1
	return arcs


## Brings areas, stair groups and rooms up to date. Called at the end of every tick.
func refresh() -> void:
	if live.next_label > 5000: # start the labels again before the list of them grows slow
		live.next_label = 0
		live.stale = [true, true, true]
	for layer in 3:
		if live.stale[layer]:
			live.stale[layer] = false
			live.stale_group = true
			_label_layer(layer)
	if live.stale_group:
		live.stale_group = false
		live.group.resize(live.next_label)
		for label in live.next_label:
			live.group[label] = label
		for pair in stairs:
			var a := _root(live.region[index(pair[0])]) # group at the ground end
			var b := _root(live.region[index(pair[1])]) # group at the other end
			if a >= 0 and b >= 0:
				live.group[a] = b
		for label in live.next_label:
			live.group[label] = _root(label)
	if live.stale_rooms:
		live.stale_rooms = false
		_find_rooms()


## Follows area `label` to the label that stands for its whole stair group.
func _root(label: int) -> int:
	while label >= 0 and live.group[label] != label:
		label = live.group[label]
	return label


## Gives every walkable tile in `layer` (0 to 2) a label shared by all tiles that can reach each other.
func _label_layer(layer: int) -> void:
	var region := live.region # the labels being written
	var start := layer * AREA # first index of the layer
	for i in range(start, start + AREA):
		region[i] = -1 if is_solid(i) else -2
	for i in range(start, start + AREA):
		if region[i] != -2:
			continue
		var label := live.next_label # label for this area
		live.next_label += 1
		region[i] = label
		var stack := PackedInt32Array([i]) # tiles still to spread from
		while not stack.is_empty():
			var at := stack[stack.size() - 1] # tile being spread from
			stack.remove_at(stack.size() - 1)
			var x := at % SIZE # its x
			if x > 0 and region[at - 1] == -2:
				region[at - 1] = label
				stack.append(at - 1)
			if x < SIZE - 1 and region[at + 1] == -2:
				region[at + 1] = label
				stack.append(at + 1)
			if at - SIZE >= start and region[at - SIZE] == -2:
				region[at - SIZE] = label
				stack.append(at - SIZE)
			if at + SIZE < start + AREA and region[at + SIZE] == -2:
				region[at + SIZE] = label
				stack.append(at + SIZE)
	live.region = region


## True if a person on tile `from` can walk to tile `to`, by stairs if needed.
func can_reach(from: Vector3i, to: Vector3i) -> bool:
	if not inside(to):
		return false
	var a := live.region[index(from)] # area they stand in
	var b := live.region[index(to)] # area they want
	return a >= 0 and b >= 0 and a < live.group.size() and b < live.group.size() and live.group[a] == live.group[b]


## The best tile to stand on to work on `target`, for someone at `from`: next to it, or on it if `on_it` allows.
## Returns Vector3i.MAX when there is none.
func spot_beside(from: Vector3i, target: Vector3i, on_it: bool = false) -> Vector3i:
	if on_it and can_reach(from, target):
		return target
	var best := Vector3i.MAX # best tile so far
	var best_distance := INF # its distance from `from`
	for step in RING:
		var c := target + step # tile being tried
		if can_reach(from, c) and distance(from, c) < best_distance:
			best = c
			best_distance = distance(from, c)
	return best


## Tiles to walk from `from` to `to`, without the first. Empty if there is no way or they are the same.
func find_path(from: Vector3i, to: Vector3i) -> Array:
	if from == to or not can_reach(from, to):
		return []
	var goal := live.region[index(to)] # area to arrive in
	var queue: Array = [[live.region[index(from)], from, []]] # areas to try: label, tile entered at, path so far
	var seen := {queue[0][0]: true} # areas already tried
	while not queue.is_empty():
		var state: Array = queue.pop_front() # area being tried
		if state[0] == goal:
			return state[2] + _walk(state[1], to)
		for pair in stairs:
			for way in 2:
				var near: Vector3i = pair[way] # end on this side
				var far: Vector3i = pair[1 - way] # end on the other layer
				var next := live.region[index(far)] # area it leads to
				if live.region[index(near)] == state[0] and next >= 0 and not seen.has(next):
					seen[next] = true
					queue.append([next, far, state[2] + _walk(state[1], near) + [far]])
	return []


## Path within one layer from `from` to `to`, without the first tile.
func _walk(from: Vector3i, to: Vector3i) -> Array:
	var out: Array = [] # path as tiles with a layer
	for p in live.astar[from.z + 1].get_id_path(Vector2i(from.x, from.y), Vector2i(to.x, to.y)):
		out.append(Vector3i(p.x, p.y, from.z))
	out.pop_front()
	return out


## What a body `width` tiles wide can do on the ground, worked out when first asked for and kept until something opens or closes. Its centre is where it stands, and doors stop it.
## Returns "grid" (a path-finder for its centre), "area" (the area each ground tile belongs to for its centre, -1 where it doesn't fit) and "size" (area -> tiles in it).
func wide(width: int) -> Dictionary:
	if live.wide.has(width):
		return live.wide[width]
	@warning_ignore("integer_division")
	var half := width / 2 # tiles each side of its centre
	var sums := PackedInt32Array() # blocked tiles above and left of each corner, for counting any square at once
	sums.resize((SIZE + 1) * (SIZE + 1))
	for y in SIZE:
		var row := 0 # blocked tiles so far in this row
		for x in SIZE:
			var at := AREA + y * SIZE + x # ground tile index
			row += int(live.region[at] < 0 or sealed[at] == 1)
			sums[(y + 1) * (SIZE + 1) + x + 1] = sums[y * (SIZE + 1) + x + 1] + row
	var grid := AStarGrid2D.new() # its path-finder
	grid.region = Rect2i(0, 0, SIZE, SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var area := PackedInt32Array() # -2 where it fits and no area is known yet
	area.resize(AREA)
	area.fill(-1)
	for y in SIZE:
		for x in SIZE:
			var fits := x >= half and y >= half and x < SIZE - half and y < SIZE - half # whether its square is on the map
			if fits:
				var top := (y - half) * (SIZE + 1) # row of corners above its square
				var bottom := (y + half + 1) * (SIZE + 1) # row of corners below it
				fits = sums[bottom + x + half + 1] - sums[top + x + half + 1] - sums[bottom + x - half] + sums[top + x - half] == 0
			if fits:
				area[y * SIZE + x] = -2
			else:
				grid.set_point_solid(Vector2i(x, y))
	var sizes := {} # area -> tiles in it
	for first in AREA:
		if area[first] != -2:
			continue
		var queue := PackedInt32Array([first]) # tiles to spread from
		var label := sizes.size() # this area
		area[first] = label
		var k := 0 # place in the queue
		while k < queue.size():
			for near in [queue[k] - SIZE, queue[k] + 1, queue[k] + SIZE, queue[k] - 1]: # the edge of the map never fits, so no row runs into the next
				if area[near] == -2:
					area[near] = label
					queue.append(near)
			k += 1
		sizes[label] = queue.size()
	live.wide[width] = {"grid": grid, "area": area, "size": sizes}
	return live.wide[width]


## Path on the ground for the centre of a body `width` tiles wide, from `from` to `to`, without the first tile. Empty if it can't get there.
func find_wide_path(from: Vector3i, to: Vector3i, width: int) -> Array:
	var grid: AStarGrid2D = wide(width).grid # its path-finder
	if from.z or to.z or not inside(from) or not inside(to) or grid.is_point_solid(Vector2i(from.x, from.y)):
		return []
	return Array(grid.get_id_path(Vector2i(from.x, from.y), Vector2i(to.x, to.y))).slice(1).map(func(c: Vector2i) -> Vector3i: return Vector3i(c.x, c.y, 0))


## First index of the room containing grid position `i`, or -1 outdoors.
func room_of(i: int) -> int:
	return live.room[i]


## Rooms as {first tile index: tile indexes}.
func all_rooms() -> Dictionary:
	return live.rooms


## Tiles changed since the last call, as {tile index: true}. Only the view calls this.
func take_redraw() -> Dictionary:
	var out := live.redraw # tiles to draw again
	live.redraw = {}
	return out


## Records that walls, doors or floors changed, so rooms are worked out again this tick.
func rooms_changed() -> void:
	live.wide = {}
	live.stale_rooms = true


## True if grid position `i` closes off a room.
func _seals(i: int) -> bool:
	var t := terrain[i] # ground here
	return sealed[i] == 1 or t == Terrain.ROCK or t == Terrain.EARTH


## Finds every closed space of up to ROOM_LIMIT tiles. New rooms take the average warmth of the rooms they came from.
func _find_rooms() -> void:
	var old_room := live.room # room of each tile before
	var old_temp := room_temp # their temperatures
	var room := PackedInt32Array() # room of each tile now; -2 is not looked at yet
	room.resize(AREA * 3)
	room.fill(-2)
	live.rooms = {}
	room_temp = {}
	var starts := PackedInt32Array() # tiles worth spreading from: beside a wall, or underground
	for i in AREA * 3:
		if i < AREA:
			if terrain[i] == Terrain.CAVE:
				starts.append(i)
		elif sealed[i]:
			for side in SIDES:
				if inside(cell_of(i) + side):
					starts.append(i + side.x + side.y * SIZE)
	starts.sort()
	for first in starts:
		if room[first] != -2 or _seals(first):
			continue
		var tiles := PackedInt32Array([first]) # tiles of this space
		var closed := true # false once it touches the open
		var at := 0 # position in tiles being spread from
		room[first] = first
		while at < tiles.size() and closed:
			var i := tiles[at] # tile being spread from
			at += 1
			var c := cell_of(i) # the same tile
			if c.x == 0 or c.y == 0 or c.x == SIZE - 1 or c.y == SIZE - 1 or tiles.size() > ROOM_LIMIT or (terrain[i] == Terrain.AIR and floor_at[i] == 0):
				closed = false
				break
			for next in [i - 1, i + 1, i - SIZE, i + SIZE]:
				if room[next] == -1:
					closed = false
				elif room[next] == -2 and not _seals(next):
					room[next] = first
					tiles.append(next)
		if not closed:
			for i in tiles:
				room[i] = -1
			continue
		live.rooms[first] = tiles
		var total := 0.0 # sum of old temperatures
		var known := 0 # tiles that had one
		for i in tiles:
			if old_temp.has(old_room[i]):
				total += old_temp[old_room[i]]
				known += 1
		if old_temp.has(first) and known == 0:
			room_temp[first] = old_temp[first]
		elif known:
			room_temp[first] = total / known
	for i in room.size():
		if room[i] != old_room[i] and not (room[i] < 0 and old_room[i] < 0):
			live.redraw[i] = true
	live.room = room


## The nearest tile to `c` on its layer for which `test` (tile -> bool) is true, searching `reach` tiles out.
## Returns Vector3i.MAX when there is none.
func nearest_where(c: Vector3i, reach: int, test: Callable) -> Vector3i:
	for r in reach + 1:
		var best := Vector3i.MAX # best tile in this square ring
		var best_distance := INF # its distance
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var tile := c + Vector3i(x, y, 0) # tile being tried
				var d := distance(c, tile) # how far it is
				if d < best_distance and inside(tile) and test.call(tile):
					best = tile
					best_distance = d
		if best != Vector3i.MAX:
			return best
	return Vector3i.MAX


## Grows bushes and crops for `days` of a day. `temp` is the outdoor temperature, `crop_days` and `bush_days` the times to ripen,
## and `help` (tile index -> multiplier) what speeds each plant up or slows it down.
func grow(days: float, temp: float, crop_days: float, bush_days: float, help: Callable) -> void:
	for i in tired.keys():
		if feature[i] != Feature.CROP:
			tired[i] -= days * RESTS
			if tired[i] <= 0.0:
				tired.erase(i)
	if temp < 4.0:
		return
	for i in live.plants:
		if growth[i] >= 1.0:
			continue
		var before := int(growth[i] * 3.99) # picture shown before
		if feature[i] == Feature.BUSH:
			growth[i] = minf(1.0, growth[i] + days / bush_days * help.call(i))
		elif live.room[i] < 0:
			growth[i] = minf(1.0, growth[i] + days / crop_days * (1.0 if terrain[i] == Terrain.SOIL else 0.6) * (1.0 - tired.get(i, 0.0)) * help.call(i))
		if int(growth[i] * 3.99) != before:
			live.redraw[i] = true


## A harvest at grid position `i` tires the soil by `amount`, a share.
func tire(i: int, amount: float) -> void:
	tired[i] = minf(TIRED_MOST, tired.get(i, 0.0) + amount)


## Kills every crop on the map. Returns how many were lost.
func frost() -> int:
	var lost: Array = live.plants.keys().filter(func(i: int) -> bool: return feature[i] == Feature.CROP) # crops
	for i in lost:
		set_feature(i, Feature.NONE)
	return lost.size()


## Adds `amount` of dirt at grid position `i`, from -1 to 1.
func add_dirt(i: int, amount: float) -> void:
	var before := int(dirt[i] * 3.0) # picture shown before
	dirt[i] = clampf(dirt[i] + amount, 0.0, 1.0)
	if int(dirt[i] * 3.0) != before:
		live.redraw[i] = true
