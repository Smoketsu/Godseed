class_name MapMaker
extends RefCounted
## Makes the starting map from a random stream: a crater with the egg, forest, rock, soil, a lake and ruins,
## with old tunnels below.

## Tile of the egg's top-left corner; the egg covers 2 by 2 tiles. Unit: tiles.
const EGG := Vector3i(47, 47, 0)
## Radius of clear ground around the egg. Unit: tiles.
const CRATER := 8.0


## Fills `map` using `rng`, so the same stream always gives the same map.
static func make(map: WorldMap, rng: RandomNumberGenerator) -> void:
	map.create()
	var noises: Array[FastNoiseLite] = [] # one smooth pattern each for rock, trees, soil and water
	for k in 4:
		var noise := FastNoiseLite.new() # one pattern
		noise.seed = rng.randi()
		noise.frequency = [0.045, 0.06, 0.05, 0.03][k]
		noises.append(noise)
	var middle := Vector2(EGG.x + 0.5, EGG.y + 0.5) # centre of the crater
	var lake := middle + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24, 30) # centre of the lake
	for y in WorldMap.SIZE:
		for x in WorldMap.SIZE:
			var i := WorldMap.index(Vector3i(x, y, 0)) # ground tile
			var from_egg := middle.distance_to(Vector2(x, y)) # tiles from the egg
			var open := clampf((from_egg - CRATER) / 12.0, 0.0, 1.0) # 0 in the crater, 1 well outside
			var lake_edge := 6.5 + noises[3].get_noise_2d(x * 3, y * 3) * 4.0 # lake radius here
			if from_egg < CRATER:
				map.terrain[i] = WorldMap.Terrain.ASH
			elif lake.distance_to(Vector2(x, y)) < lake_edge:
				map.terrain[i] = WorldMap.Terrain.WATER
			elif noises[0].get_noise_2d(x, y) * open > 0.24:
				map.terrain[i] = WorldMap.Terrain.ROCK
			elif noises[2].get_noise_2d(x, y) > 0.12:
				map.terrain[i] = WorldMap.Terrain.SOIL
			if map.terrain[i] == WorldMap.Terrain.GRASS or map.terrain[i] == WorldMap.Terrain.SOIL:
				var density := clampf(noises[1].get_noise_2d(x, y) * 1.6 + 0.1, 0.02, 0.5) * open # chance of a tree
				if rng.randf() < density:
					map.feature[i] = WorldMap.Feature.TREE
					map.growth[i] = rng.randf()
				elif rng.randf() < 0.022 * open + (0.01 if from_egg > CRATER + 2 else 0.0):
					map.feature[i] = WorldMap.Feature.BUSH
					map.growth[i] = rng.randf_range(0.6, 1.0)
			var under := i - WorldMap.AREA # tile below this one
			if noises[0].get_noise_2d(x + 300, y) > 0.16:
				map.terrain[under] = WorldMap.Terrain.ROCK
	for k in 7:
		_ruin(map, rng, middle, TAU * k / 7.0)
	_tunnel(map, rng)


## Leaves one broken building on `map`, chosen by `rng`, in direction `angle` (radians) from `middle`.
static func _ruin(map: WorldMap, rng: RandomNumberGenerator, middle: Vector2, angle: float) -> void:
	var at := Vector2i(middle + Vector2.from_angle(angle + rng.randf() * 0.5) * rng.randf_range(14, 36)) # its corner
	var size := Vector2i(rng.randi_range(5, 9), rng.randi_range(4, 7)) # its width and height in tiles
	for y in size.y:
		for x in size.x:
			var c := Vector3i(at.x + x, at.y + y, 0) # one tile of it
			if not WorldMap.inside(c):
				continue
			var i := WorldMap.index(c) # its grid position
			if map.terrain[i] == WorldMap.Terrain.WATER:
				continue
			map.terrain[i] = WorldMap.Terrain.STONY
			var edge := x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1 # true along its walls
			map.feature[i] = WorldMap.Feature.RUIN if edge and rng.randf() < 0.55 else WorldMap.Feature.NONE


## Leaves an old-world tunnel below ground on `map`, chosen by `rng`, with things worth salvaging in it.
static func _tunnel(map: WorldMap, rng: RandomNumberGenerator) -> void:
	var y := EGG.y + rng.randi_range(8, 16) * (1 if rng.randf() < 0.5 else -1) # the row it runs along
	for x in range(10, WorldMap.SIZE - 10):
		if x % 6 == 0:
			y += rng.randi_range(-1, 1)
		if rng.randf() < 0.05:
			continue # a cave-in
		for wide in 3:
			var i := WorldMap.index(Vector3i(x, y + wide, -1)) # one tile of it
			map.terrain[i] = WorldMap.Terrain.CAVE
			if wide != 1 and rng.randf() < 0.13:
				map.feature[i] = WorldMap.Feature.RUIN
