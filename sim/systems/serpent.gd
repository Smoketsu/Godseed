class_name Serpent
extends RefCounted
## What only a serpent does. Its body lies behind it wherever it has been: people climb over it slowly, so a big one asleep in a lane blocks the lane.
## It coils up in a den, and round the shrine or a building the player points at, where no enemy gets past. It eats seldom, and then until it is full.
##
## sim.state.serpent holds
##   trail   the tiles its body lies on, nearest its head first
##   keeps   ID of the building the player showed it, or 0 for the shrine
##   until   tick until which it stays coiled there
##   feasts  true from when it goes to eat until it is full
## In every function here `sim` is the game, `g` is the god, `p` is a being, `b` is a building, `c` is a tile and `step` is a step of a task.

## Tiles of body behind its head, for each size. Unit: tiles.
const LENGTH: Array[int] = [2, 6, 12]
## How far from what it guards its coils lie, for each size. Unit: tiles.
const RING: Array[int] = [1, 1, 2]
## How fast people climb over it. Unit: multiplier.
const CLIMB := 0.35
## How long it keeps watch. Unit: days.
const WATCH := 0.25
## How full it eats itself. Unit: need points.
const FULL := 0.85


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"trail": [], "keeps": 0, "until": 0, "feasts": false}


## True if this game's god is a serpent.
static func here(sim: Sim) -> bool:
	return sim.god != null and sim.god_form == "serpent"


## Its body follows its head, and is drawn in where it coils up.
static func tick(sim: Sim) -> void:
	if not here(sim):
		return
	var trail: Array = sim.state.serpent.trail # shorthand
	var c := sim.god.cell # where its head is
	if curled(sim):
		trail.clear()
	elif trail.is_empty() or trail[0] != c:
		if not trail.is_empty() and trail[0].z == c.z and WorldMap.distance(trail[0], c) > 2.0: # it was moved, so its body is there too
			trail.clear()
		trail.push_front(c)
		if trail.size() > LENGTH[Growing.size(sim)] + 1:
			trail.resize(LENGTH[Growing.size(sim)] + 1)


## It begins to eat when it is hungry and stops when it is full.
static func update(sim: Sim) -> void:
	if here(sim):
		sim.state.serpent.feasts = sim.god.hunger < (FULL if sim.state.serpent.feasts else Forms.of(sim).eats_at)


## Hunger level below which the god of this game goes to the stores. Unit: need points.
static func eats_at(sim: Sim) -> float:
	return FULL if here(sim) and sim.state.serpent.feasts else Forms.of(sim).eats_at


## True while it lies coiled up: in its den, or round something it guards.
static func curled(sim: Sim) -> bool:
	return sim.god.path.is_empty() and (coiled(sim) or sim.map.zone[WorldMap.index(sim.god.cell)] == WorldMap.Zone.DEN)


## True while it lies coiled round something.
static func coiled(sim: Sim) -> bool:
	return here(sim) and sim.god.task.get("job", "") == "coil" and sim.god.task.steps[sim.god.task.at][0] == "coil"


## The building it is coiled round, or null.
static func _inside(sim: Sim) -> Building:
	return sim.buildings.get(sim.god.task.steps[sim.god.task.at][1]) if coiled(sim) else null


## True if its coils lie on `c`, so that an enemy can't pass.
static func bars(sim: Sim, c: Vector3i) -> bool:
	var b := _inside(sim) # what it guards
	return b != null and b.cell.z == c.z and maxi(absi(b.cell.x - c.x), absi(b.cell.y - c.y)) <= RING[Growing.size(sim)]


## How fast `p` walks where they are, as a multiplier: slower on top of a big one's body.
static func slows(sim: Sim, p: Person) -> float:
	return CLIMB if p is not God and here(sim) and Growing.size(sim) > 0 and p.cell in sim.state.serpent.trail else 1.0


## What it guards by itself: what it was shown while that stands, else the nearest shrine. Null if there is neither.
static func _charge(sim: Sim, g: God) -> Building:
	var shown: Building = sim.buildings.get(sim.state.serpent.keeps) # what the player showed it
	if shown and shown.built:
		return shown
	var best: Building = null # the nearest shrine so far
	for b in Worship.shrines(sim):
		if best == null or WorldMap.distance(b.cell, g.cell) < WorldMap.distance(best.cell, g.cell):
			best = b
	return best


## The player points at building `b`: it coils round it now, and again by itself whenever enemies come.
static func show(sim: Sim, g: God, b: Building) -> Dictionary:
	if sim.spot_by(g, b.cell, true) == Vector3i.MAX:
		return {}
	sim.state.serpent.keeps = b.id
	sim.state.serpent.until = sim.tick + sim.ticks(WATCH)
	return _round(b, 1.0)


## The chance to coil round `b`, which `urge` calls for.
static func _round(b: Building, urge: float) -> Dictionary:
	return {"act": "coil", "urge": urge, "steps": [["near", b.cell], ["coil", b.id], ["deed", Data.buildings[b.kind].name.to_lower()]]}


## A chance to keep watch: at once when enemies come, and some evenings without them.
static func coil(sim: Sim, g: God) -> Dictionary:
	var foes := not Squads.enemies(sim).is_empty() # whether anyone is about
	if g.condition < Squads.SHAKEN or not (foes or sim.is_evening() or sim.tick < sim.state.serpent.until):
		return {}
	var b := _charge(sim, g) # what to guard
	return {} if b == null or sim.spot_by(g, b.cell, true) == Vector3i.MAX else _round(b, 1.0 if foes else 0.4)


## Step ["coil", building ID]: `p` lies round it and bites whoever comes near, until its time is up and no enemy is left, or it is badly hurt or starving.
static func do_coil(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # what it guards
	var foes := Squads.enemies(sim) # who is about
	if b == null:
		return Doer.FAILED
	if p.task.work == 0.0:
		sim.state.serpent.until = maxi(sim.state.serpent.until, sim.tick + sim.ticks(WATCH))
	p.task.work += Doer.TICK
	if p.condition < Squads.SHAKEN or p.hunger < 0.08 or (foes.is_empty() and sim.tick >= sim.state.serpent.until):
		return Doer.DONE
	for c in foes:
		if sim.tick >= p.strike_at and c.cell.z == b.cell.z and WorldMap.distance(c.cell, b.cell) <= RING[Growing.size(sim)] + Giant.REACH:
			p.foe = c.id
			c.foe = p.id
			Squads.strike(sim, p, c)
	return Doer.RUNNING


## The tiles its body lies on, head first, for drawing: the trail behind it, or its coils round what it guards.
static func body(sim: Sim) -> Array:
	var b := _inside(sim) # what it guards
	if b == null:
		return sim.state.serpent.trail
	var ring := RING[Growing.size(sim)] # how far out its coils lie
	var out: Array = [] # the tiles, once round
	for k in ring * 8:
		@warning_ignore("integer_division")
		var side := k / (ring * 2) # which side of the square: 0 is the far one
		var along := k % (ring * 2) - ring # place along it
		out.append(b.cell + [Vector3i(along, ring, 0), Vector3i(ring, -along, 0), Vector3i(-along, -ring, 0), Vector3i(-ring, along, 0)][side])
	return out


## Where it lies and what it guards, for its panel.
static func god_lines(sim: Sim, g: God) -> Array:
	if not here(sim):
		return []
	var b := _charge(sim, g) # what it guards
	return [["It eats about every %d days. It guards %s: point at a building (G) to show it another" % [Forms.of(sim).gulp, "the " + Data.buildings[b.kind].name.to_lower() if b else "nothing yet"], "plain"]]
