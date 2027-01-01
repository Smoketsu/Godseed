class_name Den
extends RefCounted
## The god's own places: a den to sleep in, a feeding ground and a play space, marked out like any zone. The bigger its body, the more room each needs.
## A den calms it and keeps it warm. Without one, a big god sleeps where it likes, often on the crops.
## People keep a day of its food on the feeding ground and leave that food alone. In a play space it plays by itself, and bothers nobody.
##
## sim.state.den holds
##   slept  the last day it slept in its den, or -9
## In every function here `sim` is the game, `g` is the god and `zone` is one of the zones in ROOM.

## Tiles each place needs for a dog-, horse- and house-sized god. Unit: tiles.
const ROOM := {WorldMap.Zone.DEN: [4, 16, 36], WorldMap.Zone.FEEDING: [2, 6, 12], WorldMap.Zone.PLAY: [9, 25, 49]}
## What each place is called.
const NAMES := {WorldMap.Zone.DEN: "den", WorldMap.Zone.FEEDING: "feeding ground", WorldMap.Zone.PLAY: "play space"}
## Degrees warmer it feels in its den. Unit: degrees C.
const SNUG := 8.0
## How long a night in its den keeps it calm. Unit: days.
const CALM := 2
## Food for each person that must be in store before any is put out for the god. Unit: days.
const SPARE := 4.0


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"slept": -9}


## Tiles that `zone` needs now.
static func needs(sim: Sim, zone: int) -> int:
	return ROOM[zone][Growing.size(sim)]


## The middle of `zone` if it is large enough and the god can get there, else Vector3i.MAX.
static func place(sim: Sim, zone: int) -> Vector3i:
	var cells := sim.map.zone_cells(zone) # its tiles
	if sim.god == null or cells.size() < needs(sim, zone):
		return Vector3i.MAX
	var middle := Vector2.ZERO # the average of its tiles
	for i in cells:
		middle += Vector2(WorldMap.cell_of(i).x, WorldMap.cell_of(i).y) / cells.size()
	var best := Vector3i.MAX # the tile nearest to that, so far
	var away := INF # its distance
	for i in cells:
		var c := WorldMap.cell_of(i) # a tile of it
		var d := middle.distance_to(Vector2(c.x, c.y)) # how far from the middle
		if (d < away or (d == away and i < WorldMap.index(best))) and sim.can_get(sim.god, c):
			best = c
			away = d
	return best


## True if it slept in its den lately, which makes it slower to anger.
static func calm(sim: Sim) -> bool:
	return sim.day - sim.state.den.slept <= CALM


## Degrees its den adds where it lies.
static func warmth(sim: Sim, g: God) -> float:
	return SNUG if sim.map.zone[WorldMap.index(g.cell)] == WorldMap.Zone.DEN else 0.0


## Its den settles it while it sleeps there.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g and g.task.get("job", "") == "sleep_den" and g.path.is_empty():
		g.safety = minf(1.0, g.safety + 0.01)
		sim.state.den.slept = sim.day


## True if `p` should leave stack `item` alone, because it is the god's: only the god and the starving eat from its feeding ground.
static func keeps(sim: Sim, p: Person, item: Item) -> bool:
	return sim.map.zone[WorldMap.index(item.cell)] == WorldMap.Zone.FEEDING and p is not God and p.hunger > 0.1


## Food restored by eating all the food on its feeding ground. Unit: need points for one person.
static func laid_out(sim: Sim) -> float:
	var total := 0.0 # the sum
	for i in sim.map.zone_cells(WorldMap.Zone.FEEDING):
		var item: Item = sim.items.get(sim.map.item_at[i]) # what lies there
		if item:
			total += item.count * Data.items[item.kind].food
	return total


## Task for `p`, planned with `brain`: carry raw food to the feeding ground until a day of the god's food lies there. Empty if there is enough, or little to spare.
static func stock(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var cells := sim.map.zone_cells(WorldMap.Zone.FEEDING) # its tiles
	var short: float = Growing.appetite(sim) * sim.tune.hunger_per_day - laid_out(sim) # food still to bring
	if cells.is_empty() or short <= 0.0 or sim.held.has("feeding"):
		return {}
	var spare := Data.items.keys().reduce(func(sum: float, kind: String) -> float: return sum + sim.stock(kind) * Data.items[kind].food, 0.0) as float # all the food there is
	if spare < sim.living().size() * SPARE:
		return {}
	var food := brain._nearest_item(sim, p, func(kind: String) -> bool: return Data.items[kind].food > 0 and kind != "meal") # what to bring
	if food == null:
		return {}
	var i := brain._nearest_cell(sim, p, cells, false, func(k: int) -> bool: return sim.space_for(food.kind, WorldMap.cell_of(k)) > 0) # where to put it
	if i < 0:
		return {}
	var amount := mini(mini(ceili(short / Data.items[food.kind].food), food.count - food.reserved), mini(Brain.CARRY, sim.space_for(food.kind, WorldMap.cell_of(i)))) # pieces to bring
	return Brain.task("tend", "Filling the feeding ground", [["go", food.cell], ["take", food.id, amount], ["go", WorldMap.cell_of(i)], ["put"]], ["feeding", "c%d" % i], [[food.id, amount]])


## Step ["frolic"]: `p`, the god, plays by itself.
static func do_frolic(_sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	if p.task.work < 6.0:
		return Doer.RUNNING
	(p as God).play = minf(1.0, (p as God).play + 0.5)
	return Doer.DONE


## Step ["flatten"]: the crops under the body of `p`, the god, are ruined.
static func do_flatten(sim: Sim, p: Person, _step: Array) -> int:
	var side := Giant.half(sim) # tiles from its middle to its side
	var ruined := 0 # plants lost
	for y in range(-side, side + 1):
		for x in range(-side, side + 1):
			var i := WorldMap.index(p.cell + Vector3i(x, y, 0)) # a tile under it
			if sim.map.feature[i] == WorldMap.Feature.CROP:
				sim.map.set_feature(i, WorldMap.Feature.NONE)
				ruined += 1
	p.task.steps.append_array([["deed", str(ruined)], ["doze"]])
	return Doer.DONE


## Warnings about places that are missing or too small. A dog-sized god does without.
static func alerts(sim: Sim) -> Array:
	var out: Array = [] # the lines
	if sim.god == null:
		return out
	for zone in ROOM:
		var has := sim.map.zone_cells(zone).size() # tiles marked
		if has and has < needs(sim, zone):
			out.append(["%s has outgrown its %s: %d of %d tiles. Mark more under Zones" % [sim.god.name, NAMES[zone], has, needs(sim, zone)], {"group": "Zones", "tool": NAMES[zone].capitalize()}])
		elif has and place(sim, zone) == Vector3i.MAX:
			out.append(["%s can't get to its %s. Clear a wider way, or mark another" % [sim.god.name, NAMES[zone]], {"person": sim.god.id}])
		elif has == 0 and zone == WorldMap.Zone.DEN and Growing.size(sim) > 0:
			out.append(["%s has no den, so it sleeps where it likes. Mark one of %d tiles under Zones" % [sim.god.name, needs(sim, zone)], {"group": "Zones", "tool": "Den"}])
	return out


## Its places, for its panel. `_g` is the god.
static func god_lines(sim: Sim, _g: God) -> Array:
	return ROOM.keys().map(func(zone: int) -> Array: return ["%s: %s" % [NAMES[zone].capitalize(), "ready" if place(sim, zone) != Vector3i.MAX else "needs %d tiles it can get to, under Zones" % needs(sim, zone)], "good" if place(sim, zone) != Vector3i.MAX else "quiet"])
