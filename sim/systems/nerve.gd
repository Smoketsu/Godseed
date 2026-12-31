class_name Nerve
extends RefCounted
## What decides a fight beside weapons and skill: cover, height, light, and who keeps their nerve.
## Someone who sees a friend fall may run, and that spreads. They hold when somebody they trust stands near.
##
## p.more.nerve is the tick until which they run.
## In every function here `sim` is the game, `p` is who strikes or may run, and `q` is who is struck at.

## Chance to hit someone behind cover, from farther than arm's reach. Unit: multiplier.
const COVER := 0.6
## Chance to hit from beside a watchtower. Unit: multiplier.
const HEIGHT := 1.25
## Chance to hit someone in the dark. Unit: multiplier.
const DARK := 0.75
## How far the light of a fire reaches. Unit: tiles.
const LIGHT := 6.0
## Distance beyond which cover counts. Unit: tiles.
const CLOSE := 2.5
## How far off someone sees a friend fall. Unit: tiles.
const SEES := 9.0
## Chance to run when someone falls near, and what each level of fighting takes off it. Unit: share.
const SHAKES := 0.4
## See SHAKES. Unit: share.
const STEADY := 0.02
## Opinion that makes someone worth standing by. Unit: opinion points.
const TRUSTED := 20
## How near they must stand. Unit: tiles.
const BESIDE := 5.0
## How long someone runs. Unit: days.
const RUNS := 0.06


## How much easier or harder it is for `p` to hit `q` where they stand, as a multiplier.
static func aim(sim: Sim, p: Person, q: Person) -> float:
	var out := 1.0 # the multiplier
	if WorldMap.distance(p.cell, q.cell) > CLOSE and covered(sim, p.cell, q.cell):
		out *= COVER
	if _any(sim, "watchtower", p.cell, 1.6):
		out *= HEIGHT
	if dark(sim, q.cell):
		out *= DARK
	return out


## True if it is night at tile `c` of `sim` and no fire burns near.
static func dark(sim: Sim, c: Vector3i) -> bool:
	return sim.is_night() and c.z >= 0 and not sim.buildings.values().any(func(b: Building) -> bool: return b.lit and b.cell.z == c.z and WorldMap.distance(b.cell, c) < LIGHT)


## True if something stands beside tile `to` on the side that faces tile `from`: a wall, a tree or furniture.
static func covered(sim: Sim, from: Vector3i, to: Vector3i) -> bool:
	var way := Vector3i(signi(from.x - to.x), signi(from.y - to.y), 0) # toward whoever strikes
	for c in [to + way, to + Vector3i(way.x, 0, 0), to + Vector3i(0, way.y, 0)]:
		if c != to and WorldMap.inside(c) and (sim.map.is_solid(WorldMap.index(c)) or sim.map.building_at[WorldMap.index(c)] > 0):
			return true
	return false


## True if a finished building of `kind` stands within `reach` tiles of `c`.
static func _any(sim: Sim, kind: String, c: Vector3i, reach: float) -> bool:
	return sim.buildings.values().any(func(b: Building) -> bool: return b.kind == kind and b.built and b.cell.z == c.z and WorldMap.distance(b.cell, c) <= reach)


## When someone falls or dies in a fight, everyone near who sees it is tested. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind not in ["fell", "death"] or Squads.threat(sim, event.cell, SEES * 2.0) == null:
		return
	for p in sim.living():
		if p.id != event.who and p.cell.z == event.cell.z and WorldMap.distance(p.cell, event.cell) < SEES:
			test(sim, p, 1.0)


## `p` may lose their nerve. `how` scales the chance: seeing someone run is half as bad as seeing them fall.
static func test(sim: Sim, p: Person, how: float) -> void:
	if p.fallen or not p.awake() or running(sim, p) or Trials.steady(p) or friend(sim, p):
		return
	if sim.rng("nerve").randf() >= (SHAKES - Skills.level(p, "fighting") * STEADY) * how:
		return
	p.more.nerve = sim.tick + sim.ticks(RUNS)
	sim._doer.stop(sim, p)
	p.think_at = sim.tick
	sim.note_first("panic", p, "%d_%d" % [p.id, sim.day])
	if how >= 1.0:
		for q in sim.living():
			if q != p and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < BESIDE:
				test(sim, q, 0.5)


## True if somebody `p` trusts stands by them.
static func friend(sim: Sim, p: Person) -> bool:
	return sim.living().any(func(q: Person) -> bool: return q != p and not q.fallen and not running(sim, q) and p.opinion.get(q.id, 0) >= TRUSTED and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < BESIDE)


## True while `p` runs.
static func running(sim: Sim, p: Person) -> bool:
	return sim.tick < p.more.get("nerve", 0)


## Task: someone who has lost their nerve runs from the nearest enemy, whatever their orders. `_brain` is unused.
static func first(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	if p.fallen or not running(sim, p):
		return {}
	var c := Squads.threat(sim, p.cell, SEES * 3.0) # whom they run from
	return {} if c == null else Brain.task("flee", "Running for their life", [["go", Squads.refuge(sim, p, c)], ["wait", 3]])


## Says that they ran, on the Thoughts tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	return [["Lost their nerve when somebody fell near them", "bad"]] if tab == "thoughts" and running(sim, p) else []
