class_name Temper
extends RefCounted
## What a big god breaks: things its tail knocks over while it is happy, and what it smashes when it loses its temper.
## Anger builds while its needs go unmet. Before a tantrum it stands and growls for a few seconds, in which the player can comfort it, hold it back or point it elsewhere.
## Self-control makes both rarer. It grows with practice and with a calm caretaker, and drops when its body grows.
##
## sim.state.temper holds
##   control  its self-control, 0 to 1
##   anger    0 to 1; at 1 it is about to lose its temper
##   rage_at  tick at which it does, or -1
##   broke    things it has broken by accident or in anger, ever
## In every function here `sim` is the game, `g` is the god and `p` is a being.

## Self-control it hatches with, and never falls below. Unit: share.
const LEAST := 0.15
## Self-control lost when its body grows. Unit: share.
const GROWS := 0.15
## Self-control gained each time it is talked down. Unit: share.
const LEARNS := 0.06
## Self-control gained each day with a caretaker who is neither harsh nor hot-tempered. Unit: share a day.
const EASY := 0.006
## Anger gained in a day from each unmet need. Unit: share a day.
const RISES := {"hungry": 3.0, "cut off from what it needs": 1.5, "lonely": 1.2, "frightened": 1.0, "bored": 0.8, "sore": 0.8}
## Anger lost in a day when nothing is wrong, and once more after a night in its den. Unit: share a day.
const COOLS := 1.5
## How long it growls before a tantrum. Unit: seconds.
const WARNS := 6.0
## Anger that a stroke, a meal and being held back take away, and that a slap adds. Unit: share.
const HAND := {"stroke": -0.3, "feed": -0.35, "hold": -0.12, "slap": 0.25}
## Anger below which it gives up on a tantrum. Unit: share.
const LETS_GO := 0.6
## Things it smashes in a tantrum, for each size of body. Unit: things.
const SMASHES: Array[int] = [0, 3, 8]
## How long a tantrum can last. Unit: seconds.
const LASTS := 20.0
## How far it looks for something to smash. Unit: tiles.
const LOOKS := 14
## Size of the wound of someone its tail hits. Unit: share, as in Body.hurt().
const KNOCK := 0.12


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"control": LEAST, "anger": 0.0, "rage_at": -1, "broke": 0}


## Its body has grown, and it has to learn where it ends all over again.
static func grew(sim: Sim) -> void:
	sim.state.temper.control = maxf(LEAST, sim.state.temper.control - GROWS)


## A day with a calm caretaker teaches it a little.
static func new_day(sim: Sim) -> void:
	var keeper := sim.being(sim.god.caretaker) if sim.god else null # who it lives with
	if keeper == null:
		return
	var kind := 1.0 # how good an example they are
	for key in keeper.traits:
		kind += Data.god.trait_tempers[key].get("gentle", 0.0)
	_learn(sim, EASY * clampf(kind, 0.0, 2.0))


## Adds `by` to its self-control.
static func _learn(sim: Sim, by: float) -> void:
	sim.state.temper.control = clampf(sim.state.temper.control + by, LEAST, 1.0)


## What is making it angry, as keys of RISES.
static func reasons(sim: Sim, g: God) -> Array:
	var wrong := {"hungry": g.hunger < 0.12, "cut off from what it needs": not sim.state.giant.want.is_empty(), "lonely": g.company < 0.1, "frightened": g.safety < 0.3, "bored": g.play < 0.08, "sore": sim.state.groom.sores >= Groom.HURTS or sim.state.slime.sick >= Slime.SOUR} # each of them, and whether it is so
	return RISES.keys().filter(func(key: String) -> bool: return wrong[key])


## Its anger rises or cools, and its tail does its work.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null or Growing.size(sim) == 0:
		return
	var own: Dictionary = sim.state.temper # shorthand
	var days := Sim.SLOW / sim.day_ticks() # share of a day since the last update
	if Ruins.empty(sim): # it grieves
		own.anger = 0.0
		return
	var wrong := reasons(sim, g) # what it is angry about
	if wrong.is_empty():
		own.anger = maxf(0.0, own.anger - COOLS * (2.0 if Den.calm(sim) else 1.0) * days)
	else:
		for key in wrong:
			own.anger = minf(1.0, own.anger + RISES[key] * Forms.of(sim).anger * (1.3 - own.control) * sim.tune.god_anger * Vows.anger(sim) * days)
	if own.anger >= 1.0 and own.rage_at < 0 and g.awake() and not g.task.get("job", "").begins_with("sleep_") and sim.tick >= sim.state.giant.mild_until:
		own.rage_at = sim.tick + int(WARNS * Sim.TICKS_PER_SECOND)
		sim._god_doer.stop(sim, g)
		g.think_at = sim.tick
		sim.note("god_fumes", null, null, " and ".join(wrong.map(func(key: String) -> String: return Forms.say(sim, key))) if not wrong.is_empty() else "angry")
	if Forms.of(sim).get("tail", false):
		_wag(sim, g)


## A happy god's tail may knock over something beside it, and whoever stands there. Self-control and open space prevent it.
static func _wag(sim: Sim, g: God) -> void:
	if g.play < 0.5 or g.company < 0.4 or g.path.is_empty() or sim.tick < sim.state.giant.mild_until or sim.rng("temper").randf() > sim.tune.god_clumsy * Growing.size(sim) * (1.0 - sim.state.temper.control):
		return
	var side := Giant.half(sim) + 1 # how far its tail goes
	var near: Array = [] # grid positions with something to knock over
	for y in range(-side, side + 1):
		for x in range(-side, side + 1):
			var c := g.cell + Vector3i(x, y, 0) # a tile beside it
			if WorldMap.inside(c) and light(sim, WorldMap.index(c)):
				near.append(WorldMap.index(c))
	if near.is_empty():
		return
	var i: int = near[sim.rng("temper").randi() % near.size()] # what it hits
	var name: String = Data.buildings[sim.buildings[sim.map.building_at[i]].kind].name.to_lower() # its name
	Giant.smash(sim, i)
	sim.map.refresh()
	sim.state.temper.broke += 1
	sim.note("god_knocks", null, null, name)
	for p in sim.living():
		if p.cell.z == 0 and WorldMap.distance(p.cell, WorldMap.cell_of(i)) < 1.5 and p.condition > 0.5:
			Body.hurt(sim, p, "bruise", Body.pick_part(sim, Data.more.body.own.parts.keys()), KNOCK, "")
			GodMind.feels(p, -3, "its tail hit me")


## True if a tail can knock over what stands on grid position `i`: furniture, doors and fences, and for a house-sized god wooden walls too.
static func light(sim: Sim, i: int) -> bool:
	var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
	if b == null or not b.built or b.kind in ["grave", "campfire"] or Data.buildings[b.kind].has("stairs") or Data.buildings[b.kind].has("shrine"):
		return false
	return Raids.holds(b.kind) <= (10.0 if Growing.size(sim) == 2 else 8.0)


## The hand did `act`: comfort takes anger away, and a slap adds to it. Talking it down when it was about to break something teaches it self-control.
static func hand(sim: Sim, act: String) -> void:
	var own: Dictionary = sim.state.temper # shorthand
	if Growing.size(sim) == 0 or not HAND.has(act):
		return
	own.anger = clampf(own.anger + HAND[act], 0.0, 1.0)
	if own.rage_at < 0:
		return
	if act == "hold":
		own.rage_at = maxi(own.rage_at, sim.god.held_until + 10)
	if own.anger < LETS_GO:
		own.rage_at = -1
		own.anger = 0.3
		_learn(sim, LEARNS)
		sim._god_doer.stop(sim, sim.god)
		sim.note("god_calmed")


## A chance to stand and growl while there is still time to stop it.
static func fume(sim: Sim, _g: God) -> Dictionary:
	var left: float = (sim.state.temper.rage_at - sim.tick) / float(Sim.TICKS_PER_SECOND) # seconds until it loses its temper
	return {} if sim.state.temper.rage_at < 0 or left <= 0.0 else {"urge": 9.0, "steps": [["stay", left]]}


## A chance to smash things, once its patience has run out.
static func tantrum(sim: Sim, _g: God) -> Dictionary:
	return {} if sim.state.temper.rage_at < 0 or sim.tick < sim.state.temper.rage_at else {"urge": 9.0, "steps": [["rampage", 0], ["deed"]]}


## True while it is about to lose its temper, or has.
static func raging(sim: Sim) -> bool:
	return sim.state.temper.rage_at >= 0


## Step ["rampage", things smashed so far]: `p` smashes what is nearest, one thing after another, until its anger is spent. `step` is the step.
static func do_rampage(sim: Sim, p: Person, step: Array) -> int:
	var own: Dictionary = sim.state.temper # shorthand
	p.task.work += Doer.TICK
	var i := _target(sim, p.cell) # what is next
	if i < 0 or step[1] >= SMASHES[Growing.size(sim)] or p.task.work > LASTS:
		own.rage_at = -1
		own.anger = 0.0
		if step[1] == 0:
			return Doer.FAILED # there was nothing to break, so it only roared
		return Doer.DONE
	var c := WorldMap.cell_of(i) # where that is
	if not Giant.at(sim, p, c):
		return Doer.FAILED if sim._god_doer._walk(sim, p, ["near", c]) == Doer.FAILED else Doer.RUNNING
	if sim.tick < p.strike_at:
		return Doer.RUNNING
	p.path = []
	p.strike_at = sim.tick + Sim.TICKS_PER_SECOND
	Giant.smash(sim, i)
	sim.map.refresh()
	step[1] += 1
	own.broke += 1
	for q in sim.living():
		if q.cell.z == 0 and WorldMap.distance(q.cell, c) < 1.5 and q.condition > 0.5:
			Body.hurt(sim, q, "bruise", Body.pick_part(sim, Data.more.body.own.parts.keys()), KNOCK * 2.0, "")
			GodMind.feels(q, -10, "it hurt me when it was angry")
	return Doer.RUNNING


## Grid position of the nearest thing to `from` that it can get to and smash, a building or a tree, or -1.
static func _target(sim: Sim, from: Vector3i) -> int:
	var c := sim.map.nearest_where(from, LOOKS, func(t: Vector3i) -> bool: return _breaks(sim, WorldMap.index(t)) and sim.spot_by(sim.god, t, true) != Vector3i.MAX) # the tile
	return -1 if c == Vector3i.MAX else WorldMap.index(c)


## True if it can smash what stands on grid position `i`. It leaves graves, fires and the shrine alone.
static func _breaks(sim: Sim, i: int) -> bool:
	var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
	if b:
		return b.built and b.kind not in ["grave", "campfire"] and not Data.buildings[b.kind].has("stairs") and not Data.buildings[b.kind].has("shrine")
	return sim.map.feature[i] == WorldMap.Feature.TREE


## A warning while there is time to stop it.
static func alerts(sim: Sim) -> Array:
	if sim.god == null or not raging(sim):
		return []
	return [["%s is about to lose its temper! Hold it (R) for time, stroke it (E) or feed it (F), or point it away from the houses (G)" % sim.god.name if sim.tick < sim.state.temper.rage_at else "%s has lost its temper. Hold it (R)!" % sim.god.name, {"person": sim.god.id}]]


## Its self-control and anger, for its panel.
static func god_lines(sim: Sim, g: God) -> Array:
	if Growing.size(sim) == 0:
		return []
	var own: Dictionary = sim.state.temper # shorthand
	var wrong := reasons(sim, g).map(func(key: String) -> String: return Forms.say(sim, key)) # what it is angry about
	if Forms.hidden(sim):
		return [["Self-control %d of 100. It has broken %d things. You can't tell how angry it is" % [roundi(own.control * 100), own.broke], "plain"]]
	return [["Self-control %d of 100. It grows when you talk it down. It has broken %d things" % [roundi(own.control * 100), own.broke], "plain"], ["Anger %d of 100%s" % [roundi(own.anger * 100), ": " + ", ".join(wrong) if not wrong.is_empty() else ""], "bad" if own.anger > 0.6 else "quiet"]]
