class_name Strength
extends RefCounted
## What a big god's strength is good for: carrying whole trees, ploughing fields and lying across a gap to keep enemies out.
## It takes up the first two by itself, more so once praised. The player shows it the gap to block, and it goes back there by itself when enemies come.
##
## sim.state.strength holds
##   ploughed  tiles it has ploughed, tile index -> true; the harvest uses that up
##   gate      the gap it was last shown, or Vector3i.MAX
##   until     tick until which it stays there
##   wood, food, ate  what it brought in and ate this season: pieces of wood, portions grown by its ploughing, and portions eaten
## In every function here `sim` is the game, `g` is the god, `p` is a being and `step` is a step of a task.

## Trees it carries at once, for each size. Unit: trees.
const TREES: Array[int] = [0, 1, 3]
## Wood in store below which it takes trees nobody marked, for each size, and how far from itself it looks for them. Unit: pieces of wood, tiles.
const WOODPILE: Array[int] = [0, 120, 320]
## See WOODPILE. Unit: tiles.
const ROAMS := 40
## Time to pull a tree out of the ground. Unit: seconds.
const PULLS := 3.0
## Time to plough everything within its reach. Unit: seconds.
const PLOUGHS := 5.0
## How much faster a ploughed field ripens. Unit: multiplier.
const FASTER := 1.5
## How long it lies in a gap it was shown. Unit: days.
const WATCH := 0.5
## Time between bites while it blocks the way. The wounds are those of bare hands, larger with its size. Unit: multiplier.
const BITE: Array[float] = [1.0, 3.0, 6.0]
## A gap is a tile with something solid this near on two opposite sides. Unit: tiles.
const GAP := 5


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"ploughed": {}, "gate": Vector3i.MAX, "until": 0, "wood": 0, "food": 0.0, "ate": 0.0}


## What it brought and ate is counted afresh each season.
static func new_season(sim: Sim) -> void:
	sim.state.strength.wood = 0
	sim.state.strength.food = 0.0
	sim.state.strength.ate = 0.0


## Ploughed ground makes the plant on the tile with index `i` grow faster.
static func grows(sim: Sim, i: int) -> float:
	return FASTER if sim.state.strength.ploughed.has(i) else 1.0


## Someone harvested grid position `i`: what its ploughing was worth is counted, and the ground has to be ploughed again.
static func harvested(sim: Sim, i: int) -> void:
	if sim.state.strength.ploughed.erase(i):
		sim.state.strength.food += sim.tune.crop_yield * Data.items.turnip.food * (1.0 - 1.0 / FASTER) / sim.tune.hunger_per_day


## The god ate `count` pieces of `kind`.
static func fed(sim: Sim, kind: String, count: int) -> void:
	Slime.ate(sim, kind, Data.items[kind].food * count / sim.tune.hunger_per_day)
	sim.state.strength.ate += Data.items[kind].food * count / sim.tune.hunger_per_day


## A chance to carry trees: those marked to chop, nearest first, any when wood is short, or the one at tile `c` if the player pointed at one. Empty when there is none, or nowhere to put the wood.
static func haul_tree(sim: Sim, g: God, c: Vector3i = Vector3i.MAX) -> Dictionary:
	if Growing.size(sim) == 0:
		return {}
	var i := WorldMap.index(c) if c != Vector3i.MAX else sim._brain._nearest_cell(sim, g, sim.map.mark_cells(WorldMap.Mark.CHOP), true, func(k: int) -> bool: return sim.map.feature[k] == WorldMap.Feature.TREE) # the tree
	if i < 0 and g.cell.z == 0 and sim.stock("wood") < WOODPILE[Growing.size(sim)]:
		var wild := sim.map.nearest_where(g.cell, ROAMS, func(k: Vector3i) -> bool: return sim.map.feature[WorldMap.index(k)] == WorldMap.Feature.TREE and sim.spot_by(g, k, true) != Vector3i.MAX) # the nearest tree nobody marked
		i = WorldMap.index(wild) if wild != Vector3i.MAX else -1
	if i < 0 or sim.spot_by(g, WorldMap.cell_of(i), true) == Vector3i.MAX:
		return {}
	var to := sim._brain._store_for(sim, g, "wood", WorldMap.cell_of(i), 2) # where the wood goes
	return {} if to == Vector3i.MAX else {"act": "haul_tree", "urge": 0.55, "steps": [["near", WorldMap.cell_of(i)], ["uproot", WorldMap.cell_of(i)], ["go", to], ["put"], ["deed"]], "keys": ["c%d" % i, "c%d" % WorldMap.index(to)]}


## Step ["uproot", tile]: `p` pulls that tree out of the ground, and as many trees beside it as it can carry, marked ones first.
static func do_uproot(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the tree's tile
	if sim.map.feature[i] != WorldMap.Feature.TREE:
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < PULLS:
		return Doer.RUNNING
	var taken := 0 # trees pulled out
	var near := range(-4, 5) # how far the trees beside it can be
	var beside := [] # every tile near it
	for y in near:
		for x in near:
			if WorldMap.inside(p.cell + Vector3i(x, y, 0)):
				beside.append(WorldMap.index(p.cell + Vector3i(x, y, 0)))
	for tree in [i] + sim.map.mark_cells(WorldMap.Mark.CHOP).keys() + beside:
		if taken < TREES[Growing.size(sim)] and sim.map.feature[tree] == WorldMap.Feature.TREE and Giant.at(sim, p, WorldMap.cell_of(tree)):
			sim.map.set_feature(tree, WorldMap.Feature.NONE)
			sim.map.set_mark(tree, WorldMap.Mark.NONE)
			taken += 1
	p.carry_kind = "wood"
	p.carry_mark = {}
	p.carry_count = taken * Doer.TREE_WOOD
	sim.state.strength.wood += p.carry_count
	sim.map.refresh()
	return Doer.DONE


## A chance to plough: the nearest field not ploughed since its last harvest, or the one at tile `c` if the player pointed at one.
static func plough(sim: Sim, g: God, c: Vector3i = Vector3i.MAX) -> Dictionary:
	if Growing.size(sim) == 0 or sim.season() == 3:
		return {}
	var i := WorldMap.index(c) if c != Vector3i.MAX else sim._brain._nearest_cell(sim, g, sim.map.zone_cells(WorldMap.Zone.FIELD), false, func(k: int) -> bool: return _rough(sim, k)) # where
	return {} if i < 0 or not sim.can_get(g, WorldMap.cell_of(i)) else {"act": "plough", "urge": 0.6, "steps": [["go", WorldMap.cell_of(i)], ["plough"], ["deed"]], "keys": ["c%d" % i]}


## True if grid position `i` is a field worth ploughing: not ploughed yet, and not nearly ripe.
static func _rough(sim: Sim, i: int) -> bool:
	return not sim.state.strength.ploughed.has(i) and sim.map.zone[i] == WorldMap.Zone.FIELD and sim.map.building_at[i] == 0 and (sim.map.feature[i] == WorldMap.Feature.NONE or (sim.map.feature[i] == WorldMap.Feature.CROP and sim.map.growth[i] < 0.5))


## Step ["plough"]: `p` drags its claws through every field tile in reach. What grows there is left standing.
static func do_plough(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	if p.task.work < PLOUGHS:
		return Doer.RUNNING
	var far := Giant.half(sim) + 1 # tiles it reaches each way
	for y in range(-far, far + 1):
		for x in range(-far, far + 1):
			var c := p.cell + Vector3i(x, y, 0) # a tile near it
			if WorldMap.inside(c) and _rough(sim, WorldMap.index(c)):
				sim.state.strength.ploughed[WorldMap.index(c)] = true
	return Doer.DONE


## True if tile `c` is a gap: something people can't walk through stands near on two opposite sides, but not on it.
static func gap(sim: Sim, c: Vector3i) -> bool:
	for side in [Vector3i(1, 0, 0), Vector3i(0, 1, 0)]:
		var closed := [1, -1].all(func(way: int) -> bool: return range(1, GAP + 1).any(func(k: int) -> bool: return not sim.map.can_stand(c + side * way * k) or sim.map.sealed[WorldMap.index(c + side * way * k)])) # whether both ends are shut
		if closed:
			return true
	return false


## The player shows it the gap at tile `c`: it lies there for a while, and will come back when enemies are about.
static func show(sim: Sim, c: Vector3i) -> Dictionary:
	sim.state.strength.gate = c
	sim.state.strength.until = sim.tick + sim.ticks(WATCH)
	return _to_gate(c)


## A chance to go and lie in the gap at `c`.
static func _to_gate(c: Vector3i) -> Dictionary:
	return {"act": "block", "urge": 1.0, "steps": [["go", c], ["block"], ["deed"]]}


## The same by itself, when enemies are about or its time there isn't over. Some forms fill a broken wall before any gap they were shown.
static func watch(sim: Sim, g: God) -> Dictionary:
	var own: Dictionary = sim.state.strength # shorthand
	if not can_block(sim) or g.condition < Squads.SHAKEN or not (sim.tick < own.until or not Squads.enemies(sim).is_empty()):
		return {}
	var hole := Slime.breach(sim, g) if Forms.of(sim).get("plugs", false) else Vector3i.MAX # a broken wall
	var c: Vector3i = own.gate if hole == Vector3i.MAX else hole # where to lie
	return {} if c == Vector3i.MAX or not sim.can_get(g, c) else _to_gate(c)


## True if its body can fill a gap: a big one, or one that flows.
static func can_block(sim: Sim) -> bool:
	return Growing.size(sim) > 0 or Forms.of(sim).get("plugs", false)


## Step ["block"]: `p` lies across the gap and bites whoever comes near, until its time is up and no enemy is left, or it is badly hurt or starving.
static func do_block(sim: Sim, p: Person, _step: Array) -> int:
	var foes := Squads.enemies(sim) # who is about
	if p.condition < Squads.SHAKEN or p.hunger < 0.08 or (foes.is_empty() and sim.tick >= sim.state.strength.until):
		return Doer.DONE
	for c in foes:
		if sim.tick >= p.strike_at and c.cell.z == p.cell.z and WorldMap.distance(c.cell, p.cell) <= Giant.half(sim) + Giant.REACH:
			p.foe = c.id
			c.foe = p.id
			Squads.strike(sim, p, c)
	return Doer.RUNNING


## True if the god lies across the way, or coiled round something, at tile `c`, so that an enemy can't pass.
static func blocks(sim: Sim, c: Vector3i) -> bool:
	var g := sim.god # shorthand
	return Serpent.bars(sim, c) or lying(sim) and c.z == g.cell.z and maxi(absi(c.x - g.cell.x), absi(c.y - g.cell.y)) <= Giant.half(sim)


## True while it lies in the gap it was shown.
static func lying(sim: Sim) -> bool:
	return sim.god != null and sim.god.task.get("job", "") == "block" and sim.god.path.is_empty() and sim.god.task.at > 0


## What it brought and ate this season, for its panel. `_g` is the god.
static func god_lines(sim: Sim, _g: God) -> Array:
	var own: Dictionary = sim.state.strength # shorthand
	return [["This season it brought %d wood, its ploughing grew %d portions of food, and it ate %d" % [own.wood, roundi(own.food), roundi(own.ate)], "plain"]] if Growing.size(sim) > 0 else []
