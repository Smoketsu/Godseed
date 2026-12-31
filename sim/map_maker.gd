class_name MapMaker
extends RefCounted
## Makes the starting map from a random stream: a crater with the egg, and around it woods, rock, soil, water and ruins,
## with old tunnels below. How much of each, and in what shape, comes from the land's entry in data/biomes.json:
##   name, about, plenty, hard   words for the player; "plenty" and "hard" finish the sentences "Plenty of" and "Hard:"
##   color                       its colour on a map of the world
##   grass, trees                tints for grass and trees, except in winter; white leaves them as drawn
##   degrees                     degrees C added to the air all year
##   illness, husk, raiders      multiply the chance of flu, wound fever and lung rot, that of husk sickness from ruins, and how many raiders come
##   dry                         true if crops far from water grow slowly every summer, not only in a dry one
##   troubles                    trouble of the year -> how many times as likely it is, a whole number; 1 if left out, 0 for never
##   water                       "lake" (one), "pools" (many) or "river" (one across the map, with fords)
##   water_near, water_far       least and most tiles from the egg to the middle of the lake or river
##   rock                        "lumps", or "ridges" for long walls with gaps
##   rock_level                  lumps: noise above which there is rock, so higher is less; ridges: half their width in noise, so higher is more
##   soil_level                  noise above which grass becomes soil, so higher is less
##   tree_base, tree_most        added to the noise that gives the chance of a tree on a tile, and the most that chance can be
##   bushes                      chance of a berry bush on a tile without a tree
##   clay, herbs                 places beside water with clay to dig, and places where herbs grow wild
##   ruins                       broken buildings scattered around the crater
##   blocks                      tiles from one city block to the next, or 0 for no city
##   tunnels                     old tunnels below ground

## Tile of the egg's top-left corner; the egg covers 2 by 2 tiles. Unit: tiles.
const EGG := Vector3i(47, 47, 0)
## Radius of clear ground around the egg. Unit: tiles.
const CRATER := 8.0
## Half the width of a river. Unit: tiles.
const RIVER := 2.6
## Tiles along a river from one ford to the next, and how long a ford is. A big god needs five tiles. Unit: tiles.
const FORDS := 26.0
## See FORDS. Unit: tiles.
const FORD := 6.0
## Width of the bank without rock on each side of a river, so that the fords can be reached. Unit: tiles.
const BANK := 5.0
## How far from water a dry land always has soil. Unit: tiles.
const DAMP := 6.0
## Noise above which a marsh has a pool. Unit: noise, -1 to 1.
const POOLS := 0.16
## Share of city blocks with a building still on them. Unit: share.
const STANDING := 0.8


## Fills `map` with the land `biome`, a key of data/biomes.json, using `rng`, so the same stream and land always give the same map.
static func make(map: WorldMap, rng: RandomNumberGenerator, biome: String) -> void:
	map.create()
	map.biome = biome
	var land := map.land() # what this land is like
	var noises: Array[FastNoiseLite] = [] # one smooth pattern each for rock, trees, soil and water
	for k in 4:
		var noise := FastNoiseLite.new() # one pattern
		noise.seed = rng.randi()
		noise.frequency = [0.045, 0.06, 0.05, 0.03][k]
		noises.append(noise)
	var middle := Vector2(EGG.x + 0.5, EGG.y + 0.5) # centre of the crater
	var toward := Vector2.from_angle(rng.randf() * TAU) # direction of the water
	var lake := middle + toward * rng.randf_range(land.water_near, land.water_far) # centre of the lake, or the nearest point of the river
	for y in WorldMap.SIZE:
		for x in WorldMap.SIZE:
			var i := WorldMap.index(Vector3i(x, y, 0)) # ground tile
			var from_egg := middle.distance_to(Vector2(x, y)) # tiles from the egg
			var open := clampf((from_egg - CRATER) / 12.0, 0.0, 1.0) # 0 in the crater, 1 well outside
			var wet := _wet(land.water, Vector2(x, y), lake, toward, noises[3], open) # tiles to the water's edge, below 0 in it
			if from_egg < CRATER:
				map.terrain[i] = WorldMap.Terrain.ASH
			elif wet < 0.0:
				map.terrain[i] = WorldMap.Terrain.WATER
			elif (land.water != "river" or wet > BANK) and _rocky(land, noises[0], x, y, open):
				map.terrain[i] = WorldMap.Terrain.ROCK
			elif noises[2].get_noise_2d(x, y) > land.soil_level or (land.dry and wet < DAMP):
				map.terrain[i] = WorldMap.Terrain.SOIL
			if map.terrain[i] == WorldMap.Terrain.GRASS or map.terrain[i] == WorldMap.Terrain.SOIL:
				var density := clampf(noises[1].get_noise_2d(x, y) * 1.6 + land.tree_base, 0.02, land.tree_most) * open # chance of a tree
				if rng.randf() < density:
					map.feature[i] = WorldMap.Feature.TREE
					map.growth[i] = rng.randf()
				elif rng.randf() < land.bushes * open + (0.01 if from_egg > CRATER + 2 else 0.0):
					map.feature[i] = WorldMap.Feature.BUSH
					map.growth[i] = rng.randf_range(0.6, 1.0)
			var under := i - WorldMap.AREA # tile below this one
			if noises[0].get_noise_2d(x + 300, y) > 0.16:
				map.terrain[under] = WorldMap.Terrain.ROCK
	for k in int(land.ruins):
		var at := Vector2i(middle + Vector2.from_angle(TAU * k / land.ruins + rng.randf() * 0.5) * rng.randf_range(14, 36)) # its corner
		_ruin(map, rng, at, Vector2i(rng.randi_range(5, 9), rng.randi_range(4, 7)))
	if land.blocks:
		_city(map, rng, middle, int(land.blocks))
	for k in int(land.tunnels):
		_tunnel(map, rng)


## Tiles from a tile to the edge of the water, below 0 in it. `kind` is "lake", "pools" or "river", `at` the tile, `lake` the middle
## of the water, `toward` the direction from the egg to that middle, `noise` what makes the edge uneven, and `open` 0 in the crater and 1 well outside.
static func _wet(kind: String, at: Vector2, lake: Vector2, toward: Vector2, noise: FastNoiseLite, open: float) -> float:
	var from := at - lake # way from the middle of the water
	var uneven := noise.get_noise_2d(at.x * 3, at.y * 3) # what the noise is here
	match kind:
		"pools":
			return (POOLS - uneven * open) * 20.0
		"river":
			var along := from.dot(toward.orthogonal()) # tiles along the river
			var across := absf(from.dot(toward) + noise.get_noise_1d(along * 2.0) * 12.0 * open) - RIVER # tiles from its edge
			return maxf(across, 0.0) if fposmod(along, FORDS) < FORD else across
	return lake.distance_to(at) - 6.5 - uneven * 4.0


## True if tile `x`, `y` is rock in `land`, given the pattern `noise` and `open`, 0 in the crater and 1 well outside.
static func _rocky(land: Dictionary, noise: FastNoiseLite, x: int, y: int, open: float) -> bool:
	if land.rock == "ridges":
		return absf(noise.get_noise_2d(x, y)) < land.rock_level * open and noise.get_noise_2d(x + 500, y) > 0.0
	return noise.get_noise_2d(x, y) * open > land.rock_level


## Leaves the streets of a city on `map`, chosen by `rng`: a building on most blocks, `step` tiles apart, except near `middle`.
static func _city(map: WorldMap, rng: RandomNumberGenerator, middle: Vector2, step: int) -> void:
	for y in range(rng.randi_range(2, 6), WorldMap.SIZE - 6, step):
		for x in range(rng.randi_range(2, 6), WorldMap.SIZE - 6, step):
			var size := Vector2i(rng.randi_range(6, step - 5), rng.randi_range(6, step - 5)) # leaves a street at least five tiles wide for a big god
			if rng.randf() < STANDING and middle.distance_to(Vector2(x, y) + size / 2.0) > CRATER + 8.0:
				_ruin(map, rng, Vector2i(x, y), size)


## Leaves one broken building on `map` with its corner at `at`, `size` tiles wide and high, chosen by `rng`.
static func _ruin(map: WorldMap, rng: RandomNumberGenerator, at: Vector2i, size: Vector2i) -> void:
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
