class_name Woods
extends RefCounted
## Forests seed new trees slowly, so felling one is a cost and not the end of it. A grown tree appears at once.
## `sim` is the game.

## Most trees on the ground, as a share of how many there were at the start. Unit: share.
const FULL := 1.0
## Tiles kept clear around anything built or painted. Unit: tiles.
const CLEAR := 2
## Trees that seed each day at least, however few stand, so that a thin wood grows back as fast as a thick one. Unit: trees.
const SEEDING := 1500


## How many trees the map began with, so that forests don't outgrow it.
static func start(sim: Sim) -> Dictionary:
	return {"trees": maxi(_trees(sim).size(), 200)}


## Ground tiles with a tree, as tile indexes.
static func _trees(sim: Sim) -> Array:
	return range(WorldMap.AREA, WorldMap.AREA * 2).filter(func(i: int) -> bool: return sim.map.feature[i] == WorldMap.Feature.TREE)


## Trees seed others beside them, except in winter and close to anything people have made. In a thin wood each seeds more often.
static func new_day(sim: Sim) -> void:
	var trees := _trees(sim) # where they are now
	var stream := sim.rng("woods") # random numbers for forests
	if sim.season() == 3 or trees.is_empty() or trees.size() >= sim.state.woods.trees * FULL:
		return
	for k in maxi(trees.size(), SEEDING):
		if stream.randf() >= sim.tune.tree_reseed:
			continue
		var c := WorldMap.cell_of(trees[k % trees.size()]) + Vector3i(stream.randi_range(-2, 2), stream.randi_range(-2, 2), 0) # where the seed lands
		if _open(sim, c):
			sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.TREE)


## True if a tree may grow on tile `c`: bare natural ground, with nobody on it and nothing made near it.
static func _open(sim: Sim, c: Vector3i) -> bool:
	if not WorldMap.inside(c) or WorldMap.distance(c, sim.egg.cell) < 8.0:
		return false
	var i := WorldMap.index(c) # the tile
	if sim.map.terrain[i] not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL] or sim.map.feature[i] != WorldMap.Feature.NONE or sim.map.item_at[i] or sim.beings().any(func(p: Person) -> bool: return p.cell == c):
		return false
	for y in range(-CLEAR, CLEAR + 1):
		for x in range(-CLEAR, CLEAR + 1):
			var near := c + Vector3i(x, y, 0) # a tile close by
			if WorldMap.inside(near) and (sim.map.building_at[WorldMap.index(near)] or sim.map.floor_plan_at[WorldMap.index(near)] or sim.map.floor_at[WorldMap.index(near)] or sim.map.zone[WorldMap.index(near)]):
				return false
	return true
