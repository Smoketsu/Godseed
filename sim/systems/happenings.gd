class_name Happenings
extends RefCounted
## Random events, about one a season, and one larger trouble a year from the second year. data/more/happenings.json holds both lists.
##
## An event there has text, seasons (0 to 3, when it can come), good, and effects, each done by do_effect():
##   drop     item -> pieces found at the edge of the map
##   mood     [words, points, days] for everyone
##   weather  [degrees, days] added to the air
##   ripen    true: every berry bush is ripe
##   study    seconds of work on the idea being studied
##   mould    share of the raw food that goes bad
##   crows    share of the crops eaten
##   fall     walls that come down, to be built again; someone near is hurt
##   burn     trees lost around one of them
## sim.state.happenings holds
##   due      day the next event comes, -1 for none this season
##   last     keys of the last three events, which don't come again yet
##   weather  [degrees, tick until which they last]
##   trouble  key of this year's trouble, "" for none
##   before   key of last year's
##   blight   tile indexes where crops are rotting
## In every function here `sim` is the game.

## Events that must pass before one can come again. Unit: events.
const REST := 3
## Days after a death in which nothing bad comes. Unit: days.
const MERCY := 3
## How fast crops far from water grow in a dry summer. Unit: multiplier.
const DRY := 0.4
## How near water must be to keep a field from drying out. Unit: tiles.
const NEAR_WATER := 6
## Chance each day that blight passes from a rotting tile to a crop close by. Unit: share.
const SPREADS := 0.6
## How far blight can pass. Unit: tiles.
const BLIGHT_REACH := 2.3
## Food above which rats come and which they leave alone. Unit: days for everyone.
const RAT_DAYS := 20.0
## Share of the food above RAT_DAYS that rats eat each day, half as much on a shelf or below ground. Unit: share.
const RATS_EAT := 0.05
## How much colder a long winter is. Unit: degrees C.
const LONG_WINTER := -4.0


## Nothing has happened, and the first season stays quiet.
static func start(_sim: Sim) -> Dictionary:
	return {"due": -1, "last": [], "weather": [0.0, 0], "trouble": "", "before": "", "blight": []}


## Season in which trouble `key` strikes, 0 for spring to 3 for winter.
static func strikes(key: String) -> int:
	return int(Data.more.happenings.own.troubles[key].season)


## True while trouble `key` is under way.
static func troubled(sim: Sim, key: String) -> bool:
	return sim.state.happenings.trouble == key and sim.season() == strikes(key)


## Picks the day of this season's event and, each spring from the second year, the year's trouble. Trouble is announced the season before.
static func new_season(sim: Sim) -> void:
	var mine: Dictionary = sim.state.happenings # shorthand
	var stream := sim.rng("happenings") # random numbers for events
	mine.due = sim.day + stream.randi_range(1, Sim.DAYS_PER_SEASON - 1) if stream.randf() < sim.tune.event_rate else -1
	mine.blight = []
	if sim.day < Sim.DAYS_PER_YEAR:
		return
	if sim.season() == 0:
		var choices: Array = Data.more.happenings.own.troubles.keys().filter(func(key: String) -> bool: return key != mine.before and sim.map.land().troubles.get(key, 1) > 0 and (key != "rats" or Government.food_days(sim) > RAT_DAYS)) # what may come
		for key in choices.duplicate(): # the land makes some likelier than others
			for k in int(sim.map.land().troubles.get(key, 1)) - 1:
				choices.append(key)
		mine.trouble = choices[stream.randi() % choices.size()]
		mine.before = mine.trouble
	if mine.trouble and sim.season() == strikes(mine.trouble) - 1:
		sim.note("omen", null, null, Data.more.happenings.own.troubles[mine.trouble].omen)
	elif mine.trouble and troubled(sim, mine.trouble):
		sim.note("trouble", null, null, Data.more.happenings.own.troubles[mine.trouble].comes)


## Brings an event that is due, and a day of the year's trouble.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.happenings # shorthand
	if mine.due == sim.day:
		mine.due = -1
		var key := pick(sim) # what happens
		if key:
			happen(sim, key)
	if troubled(sim, "long_winter") and sim.day % Sim.DAYS_PER_SEASON == Sim.DAYS_PER_SEASON - 1:
		sim.storm_start = sim.day + 0.35 # the second storm
		sim.storm_end = sim.day + 0.85
		sim.storm_warned = false
	if troubled(sim, "blight"):
		_rot(sim)
	if troubled(sim, "rats"):
		_gnaw(sim)


## An event that can come now, or "" if none can.
static func pick(sim: Sim) -> String:
	var mourning := sim.events.any(func(event: Dictionary) -> bool: return event.kind == "death" and event.day > sim.day - MERCY) # whether they have had enough
	var list: Dictionary = Data.more.happenings.own.events # every event
	var choices := list.keys().filter(func(key: String) -> bool: return float(sim.season()) in list[key].seasons and key not in sim.state.happenings.last and (list[key].good or not mourning) and _fits(sim, list[key].effects)) # what can come
	return "" if choices.is_empty() else choices[sim.rng("happenings").randi() % choices.size()]


## True if everything in `effects` has something to act on.
static func _fits(sim: Sim, effects: Dictionary) -> bool:
	return not (effects.has("fall") and _walls(sim).is_empty()) and not (effects.has("crows") and _crops(sim).size() < 6) and not (effects.has("mould") and sim.stock("turnip") + sim.stock("berries") < 20) and not (effects.has("study") and sim.state.research.idea == "")


## Event `key` happens now.
static func happen(sim: Sim, key: String) -> void:
	var info: Dictionary = Data.more.happenings.own.events[key] # what it is
	sim.state.happenings.last = (sim.state.happenings.last + [key]).slice(-REST)
	sim.note("happening", null, null, info.text)
	for effect in info.effects:
		do_effect(sim, effect, info.effects[effect])


## Carries out `effect` of an event, with `size` as described at the top.
static func do_effect(sim: Sim, effect: String, size: Variant) -> void:
	var stream := sim.rng("happenings") # random numbers for events
	match effect:
		"drop":
			var spot := Migrants.edge(sim) # where it lies
			for kind in size:
				sim.drop(kind, int(size[kind]), spot)
		"mood":
			for p in sim.living():
				p.remember("happening", size[0], size[1], sim.tick + sim.ticks(size[2]))
		"weather":
			sim.state.happenings.weather = [size[0], sim.tick + sim.ticks(size[1])]
		"ripen":
			for i in sim.map.live.plants.keys():
				if sim.map.feature[i] == WorldMap.Feature.BUSH:
					sim.map.set_feature(i, WorldMap.Feature.BUSH, 1.0)
		"study":
			if not sim.living().is_empty():
				Research.add(sim, sim.living()[stream.randi() % sim.living().size()], size)
		"mould":
			for item in sim.items.values():
				if Data.items[item.kind].has("cook") and item.reserved == 0 and item.keeper == 0:
					sim.remove_item(item, ceili(item.count * size))
		"crows":
			for i in _crops(sim):
				if stream.randf() < size:
					sim.map.set_feature(i, WorldMap.Feature.NONE)
		"fall":
			var walls := Founding.shuffled(stream, _walls(sim)).slice(0, int(size)) # which come down
			for b in walls:
				b.rebuild = true
				sim.remove_building(b)
			var near := sim.living().filter(func(p: Person) -> bool: return p.condition > 0.6) # who might be under one
			if not near.is_empty() and not walls.is_empty():
				near.sort_custom(func(a: Person, b: Person) -> bool: return WorldMap.distance(a.cell, walls[0].cell) < WorldMap.distance(b.cell, walls[0].cell))
				Body.hurt(sim, near[0], "crush", Body.pick_part(sim, ["arms", "legs", "torso"]), 0.25, "a falling wall caught their {part}")
		"burn":
			var trees := Woods._trees(sim) # where they stand
			if trees.is_empty():
				return
			var struck := WorldMap.cell_of(trees[stream.randi() % trees.size()]) # the first to burn
			trees.sort_custom(func(a: int, b: int) -> bool: return WorldMap.distance(WorldMap.cell_of(a), struck) < WorldMap.distance(WorldMap.cell_of(b), struck) or (WorldMap.distance(WorldMap.cell_of(a), struck) == WorldMap.distance(WorldMap.cell_of(b), struck) and a < b))
			for i in trees.slice(0, int(size)):
				sim.map.set_feature(i, WorldMap.Feature.NONE)
				sim.map.set_mark(i, 0)
				sim.map.set_terrain(i, WorldMap.Terrain.ASH)


## Finished wooden, stone and brick walls.
static func _walls(sim: Sim) -> Array:
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.built and not b.removing and Data.buildings[b.kind].has("solid") and Data.buildings[b.kind].has("seals"))


## Tile indexes with a crop on them, in order.
static func _crops(sim: Sim) -> Array:
	var out: Array = sim.map.live.plants.keys().filter(func(i: int) -> bool: return sim.map.feature[i] == WorldMap.Feature.CROP) # the tiles
	out.sort()
	return out


## A day of blight: rotting crops die, and it passes to those close by. When it has died out it may start again.
static func _rot(sim: Sim) -> void:
	var stream := sim.rng("happenings") # random numbers for events
	var mine: Dictionary = sim.state.happenings # shorthand
	var crops := _crops(sim) # what can rot
	var next: Array = [] # tiles rotting tomorrow
	for i in crops:
		if i not in mine.blight and mine.blight.any(func(j: int) -> bool: return WorldMap.distance(WorldMap.cell_of(i), WorldMap.cell_of(j)) < BLIGHT_REACH) and stream.randf() < SPREADS:
			next.append(i)
	for i in mine.blight:
		if sim.map.feature[i] == WorldMap.Feature.CROP:
			sim.map.set_feature(i, WorldMap.Feature.NONE)
	if next.is_empty() and mine.blight.is_empty() and not crops.is_empty():
		next.append(crops[stream.randi() % crops.size()])
	mine.blight = next


## A day of rats: they eat part of what is stored beyond RAT_DAYS, and less from shelves and cellars.
static func _gnaw(sim: Sim) -> void:
	var days := Government.food_days(sim) # what is stored
	if days <= RAT_DAYS:
		return
	var share := (days - RAT_DAYS) / days * RATS_EAT # of each stack
	for item in sim.items.values():
		if Data.items[item.kind].food > 0 and item.keeper == 0:
			sim.remove_item(item, mini(item.count - item.reserved, ceili(item.count * share * (0.5 if sim.on_shelf(item.cell) or item.cell.z < 0 else 1.0))))


## Degrees added to the air: the land, a warm or cold spell, and a long winter.
static func weather(sim: Sim) -> float:
	if not sim.state.has("happenings"): # a new game asks before anything has begun
		return sim.map.land().degrees
	var spell: Array = sim.state.happenings.weather # the last one
	return sim.map.land().degrees + (spell[0] if sim.tick < spell[1] else 0.0) + (LONG_WINTER if troubled(sim, "long_winter") else 0.0)


## A dry summer, or a dry land, slows the crop on tile `i`.
static func grows(sim: Sim, i: int) -> float:
	return DRY if (troubled(sim, "dry_summer") or sim.map.feature[i] == WorldMap.Feature.CROP) and parched(sim, i) else 1.0


## True if a crop on tile `i` would lack water now: a dry summer or a dry land, with no water near, and nobody who knows irrigation.
static func parched(sim: Sim, i: int) -> bool:
	if not (troubled(sim, "dry_summer") or sim.map.land().dry) or Research.knows(sim, "irrigation"):
		return false
	var c := WorldMap.cell_of(i) # the tile
	for y in range(-NEAR_WATER, NEAR_WATER + 1):
		for x in range(-NEAR_WATER, NEAR_WATER + 1):
			var near := c + Vector3i(x, y, 0) # a tile close by
			if WorldMap.inside(near) and sim.map.terrain[WorldMap.index(near)] == WorldMap.Terrain.WATER:
				return false
	return true


## Keeps the year's trouble in sight from its announcement to its end.
static func alerts(sim: Sim) -> Array:
	var key: String = sim.state.happenings.trouble # what it is
	if key == "" or sim.season() not in [strikes(key) - 1, strikes(key)]:
		return []
	return ["%s%s" % [Data.more.happenings.own.troubles[key].name, "" if troubled(sim, key) else ", next season"]]
