class_name Squads
extends RefCounted
## Fighting: weapons and blows, for people, the hatchling and creatures.
## In every function here `sim` is the game and `p` is whoever acts.

## What someone fights with when they have no weapon.
const FISTS := {"hit": 0.5, "harm": 0.08, "reach": 1.6, "pause": 1.4, "wound": "bruise"}
## What one blow teaches, as if it were this much work. Unit: seconds.
const PRACTICE := 6.0
## Health lost at once to a blow, beside what bleeding costs later. Unit: share of the wound's size.
const SHOCK := 0.35


## What `p` fights with: hit (chance), harm (size of the wound), reach (tiles), pause (seconds between blows) and wound (its kind).
static func weapon(p: Person) -> Dictionary:
	if p is Creature and Data.creatures[p.kind].has("weapon"):
		return Data.creatures[p.kind].weapon
	return Data.items[p.gear.weapon.kind] if p.gear.has("weapon") else FISTS


## `p` strikes at `q`. Returns true if that killed a creature. A coat softens the blow, and weapons wear.
static func strike(sim: Sim, p: Person, q: Person) -> bool:
	var stream := sim.rng("squads") # random numbers for fights
	var arm := weapon(p) # what they strike with
	p.strike_at = sim.tick + int(arm.pause * Sim.TICKS_PER_SECOND / Body.work_pace(p))
	if p.gear.has("weapon"):
		Craft.wear(sim, p, "weapon", arm.get("wears", 0.0))
	Skills.practise(sim, p, "fighting", PRACTICE)
	if stream.randf() > arm.hit * (0.8 + Skills.level(p, "fighting") * 0.03):
		return false
	return hit(sim, q, arm.harm * stream.randf_range(0.6, 1.4), arm.wound, "")


## Wounds `q` by `size` (a share, as Body.hurt) with a wound of kind `wound`, unless a miracle shields them; `cause` is what it says in the chronicle.
## Returns true if that killed a creature.
static func hit(sim: Sim, q: Person, size: float, wound: String, cause: String) -> bool:
	if Miracles.shielded(sim, q.cell):
		return false
	if q.gear.has("coat"):
		size *= 1.0 - Data.items[q.gear.coat.kind].get("soften", 0.0)
		Craft.wear(sim, q, "coat", 0.05)
	if q is Creature:
		q.condition -= size / Data.creatures[q.kind].get("tough", 1.0)
		if q.condition <= 0.0:
			fell(sim, q)
			return true
		return false
	q.condition -= size * SHOCK
	Body.hurt(sim, q, wound, Body.pick_part(sim, Data.more.body.own.parts.keys()), size, cause)
	return false


## Creature `c` dies and leaves what it had.
static func fell(sim: Sim, c: Creature) -> void:
	sim._doer.stop(sim, c)
	sim.creatures.erase(c.id)
	var drops: Dictionary = Data.creatures[c.kind].get("drops", {}) # item kind -> pieces
	for kind in drops:
		sim.drop(kind, int(drops[kind]), c.cell)
