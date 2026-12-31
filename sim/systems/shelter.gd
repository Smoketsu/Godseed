class_name Shelter
extends RefCounted
## People caught outdoors in the cold can keep warm against the side of a big god.
## In every function here `sim` is the game, `p` is a person and `g` is the god.

## Degrees warmer it is at its side, for each size of body. Unit: degrees C.
const SIDE: Array[float] = [0.0, 21.0, 30.0]
## Air colder than this makes its side worth it. Unit: degrees C.
const COLD := 8.0
## Warmth below which someone caught in a storm looks for it. Unit: need points.
const SEEKS := 0.45
## How far they would go. Unit: tiles.
const FAR := 25.0


## True if `p` is outdoors at its side.
static func at_side(sim: Sim, p: Person) -> bool:
	return sim.god != null and p != sim.god and Growing.size(sim) > 0 and p.cell.z == sim.god.cell.z and sim.map.room_of(WorldMap.index(p.cell)) < 0 and WorldMap.distance(p.cell, sim.god.cell) <= Giant.half(sim) + 2.0


## Degrees its side adds to the air `p` feels.
static func warm(sim: Sim, p: Person) -> float:
	return SIDE[Growing.size(sim)] if at_side(sim, p) and sim.outdoor < COLD else 0.0


## In a storm, someone cold and outdoors goes to its side when that is nearer than any fire. `brain` plans it.
static func first(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if not sim.storm or sim.god == null or Growing.size(sim) == 0 or p.warmth > SEEKS or p.fallen or p.drafted or p.hunger < 0.1 or Temper.raging(sim) or sim.map.room_of(WorldMap.index(p.cell)) >= 0:
		return {}
	var away := WorldMap.distance(p.cell, sim.god.cell) # how far it is
	var fire := brain._best_fire(sim, p) # the other way to get warm
	if away > FAR or (fire and WorldMap.distance(p.cell, fire.cell) < away):
		return {}
	var spot := brain.side_of_god(sim, p) # where to stand
	return {} if spot == Vector3i.MAX else Brain.task("warm", "Sheltering against %s" % sim.god.name, [["go", spot], ["warm"]])


## A chance to lie still in a storm for whoever is sheltering against it.
static func lies(sim: Sim, _g: God) -> Dictionary:
	if not sim.storm or Growing.size(sim) == 0:
		return {}
	for p in sim.living():
		if p.task.get("job", "") == "warm" and p.path.is_empty() and at_side(sim, p):
			return {"urge": 1.4, "who": p, "steps": [["stay", 10], ["deed"]]}
	return {}
