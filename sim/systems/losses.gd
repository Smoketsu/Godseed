class_name Losses
extends RefCounted
## Injuries that last. A bad enough wound, or one left to go bad, can cost a finger, a hand, an eye or a foot for good.
## People learn to live with it: the penalty halves over a year. A hook or a wooden foot from the workbench halves it again, and the miracle Mend undoes it.
##
## p.more.losses is a list, each with
##   key   what was lost, a key of "kinds" in data/more/losses.json
##   why   how it happened, in words
##   day   when
##   used  how far they have got used to it, 0 to 1 after a year
##   aid   what they wear in its place, an item kind, or ""
## In every function here `sim` is the game, `p` is a person and `lost` is one entry of that list.

## Chance that a wound large enough costs the part at once. Unit: share.
const AT_ONCE := 0.35
## Chance that a wound gone bad costs a finger, or a foot, in a day. Unit: share a day.
const ROTS := 0.35
## Smallest wound that can cost a part by going bad. Unit: share.
const ROT_SIZE := 0.08
## What a year of practice leaves of the penalty. Unit: multiplier.
const USED := 0.5
## What a hook or wooden foot leaves of it. Unit: multiplier.
const AIDED := 0.5
## How long it weighs on them. Unit: days.
const GRIEF := 10.0


## What `p` has lost.
static func of(p: Person) -> Array:
	return p.more.get("losses", [])


## How much of ability `what` ("work", "walk" or "aim") is left to `p`, as a multiplier. Practice and aids are counted.
static func left(p: Person, what: String) -> float:
	var out := 1.0 # what is left
	for lost in of(p):
		out *= 1.0 - Data.more.losses.own.kinds[lost.key][what] * lerpf(1.0, USED, lost.used) * (1.0 - (1.0 - AIDED) * Quality.effect(lost) if lost.aid else 1.0)
	return out


## Wound `w` of `p` may cost them the part it is on. It is asked once for the blow itself, and again while the wound is bad. `days` is the time since the last update.
static func risk(sim: Sim, p: Person, w: Dictionary, days: float) -> void:
	if p is God or p is Creature or sim.tune.lasting_injuries <= 0.0 or w.get("gone", false):
		return
	var kinds: Dictionary = Data.more.losses.own.kinds # what can be lost
	var could := kinds.keys().filter(func(key: String) -> bool: return kinds[key].part == w.part and _has(p, key)) # what this wound could cost
	if could.is_empty():
		return
	if not w.has("tested"): # the blow itself
		w.tested = true
		could = could.filter(func(key: String) -> bool: return w.size >= kinds[key].size)
		if not could.is_empty() and sim.rng("losses").randf() < AT_ONCE * sim.tune.lasting_injuries:
			lose(sim, p, w, could.back())
	elif w.bad and w.size >= ROT_SIZE and "eye" not in could and sim.rng("losses").randf() < ROTS * sim.tune.lasting_injuries * days:
		lose(sim, p, w, could[0])


## True if `p` still has part `key` to lose. Fingers run out after two, and with the hand.
static func _has(p: Person, key: String) -> bool:
	var gone := of(p).map(func(lost: Dictionary) -> String: return lost.key) # what they have lost
	return gone.count(key) < (2 if key == "finger" else 1) and not (key == "finger" and "hand" in gone)


## `p` loses `key` to wound `w`, which is clean after it.
static func lose(sim: Sim, p: Person, w: Dictionary, key: String) -> void:
	var name: String = Data.more.losses.own.kinds[key].name # what it is
	var why: String = w.get("why", "") # how it happened
	if why == "":
		why = "from " + w.by if w.has("by") else "in a fight"
	else:
		why = "when " + why
	if w.bad:
		why = "to a wound that went bad, " + why
	if not p.more.has("losses"):
		p.more.losses = []
	p.more.losses.append({"key": key, "why": why, "day": sim.day, "used": 0.0, "aid": ""})
	w.gone = true
	w.bad = false
	sim.note("lost_part", p, null, "%s %s" % [name, why])
	p.remember("lost_" + key, "Lost " + name, -14, sim.tick + sim.ticks(GRIEF))


## Gives `p` back everything they lost.
static func restore(sim: Sim, p: Person) -> void:
	for lost in of(p):
		sim.note("regrown", p, null, Data.more.losses.own.kinds[lost.key].name)
	p.more.erase("losses")


## One of `lost` in words.
static func words(lost: Dictionary) -> String:
	return "Lost %s %s, %s%s" % [Data.more.losses.own.kinds[lost.key].name, lost.why, Sim.date(lost.day).to_lower(), ". Uses a " + Data.items[lost.aid].one if lost.aid else (". Used to it now" if lost.used >= 1.0 else "")]


## People get used to what they lost.
static func new_day(sim: Sim) -> void:
	for p in sim.residents():
		for lost in of(p):
			lost.used = minf(1.0, lost.used + 1.0 / Sim.DAYS_PER_YEAR)


## Task: fetch a hook or a wooden foot from the store for someone who needs one. `brain` plans it.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if p.fallen or Body.needs_bed(p):
		return {}
	for lost in of(p):
		var aid: String = Data.more.losses.own.kinds[lost.key].get("aid", "") # what would help
		var found := brain._nearest_item(sim, p, func(kind: String) -> bool: return kind == aid) if aid and lost.aid == "" and not sim.is_night() else null # where one is
		if found:
			return Brain.task("gear", "Fetching a " + Data.items[aid].one, [["go", found.cell], ["take", found.id, 1], ["fit", lost.key]], [], [[found.id, 1]])
	return {}


## Step ["fit", what was lost]: puts on what they carry in its place. `step` is the step.
static func do_fit(sim: Sim, p: Person, step: Array) -> int:
	for lost in of(p):
		if lost.key == step[1] and lost.aid == "" and p.carry_count > 0:
			lost.aid = p.carry_kind
			lost.merge(p.carry_mark)
			p.carry_kind = ""
			p.carry_count = 0
			sim.note("aided", p, null, "a " + Data.items[lost.aid].one)
			return Doer.DONE
	return Doer.FAILED


## Says when a hook or a wooden foot would help and there is none.
static func alerts(sim: Sim) -> Array:
	for p in sim.living():
		for lost in of(p):
			var aid: String = Data.more.losses.own.kinds[lost.key].get("aid", "") # what would help
			if aid and lost.aid == "" and sim.stock(aid) == 0 and Craft.keep(sim, aid) == 0:
				return [["%s lost %s. Make a %s, on the Crafting page" % [p.name, Data.more.losses.own.kinds[lost.key].name, Data.items[aid].one], {"page": "craft"}]]
	return []


## What `p` has lost and why, on the Health tab of their card. `tab` is the open tab.
static func person_lines(_sim: Sim, p: Person, tab: String) -> Array:
	return of(p).map(func(lost: Dictionary) -> Array: return [words(lost), "bad"]) if tab == "health" else []
