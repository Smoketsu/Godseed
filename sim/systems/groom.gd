class_name Groom
extends RefCounted
## Looking after a big body: two people at once can groom a horse-sized god, and three with a ladder a house-sized one. Whoever comes first waits for the rest.
## They see to its wounds as well. Without them its coat mats, it gets sores, and sores make it short-tempered.
##
## sim.state.groom holds
##   coat   how well kept it is, 1 just after grooming to 0
##   sores  how sore it is, 0 to 1
##   work   seconds of grooming done this time, by everyone together
## In every function here `sim` is the game, `g` is the god and `p` is a person.

## People it takes at once, for each size of body. Unit: people.
const CREW: Array[int] = [0, 2, 3]
## How fast its coat mats. Unit: share a day.
const MATS := 0.25
## Coat below which people groom it. Unit: share.
const SHABBY := 0.5
## Coat below which sores come, and above which they heal. Unit: share.
const SORE_BELOW := 0.15
## Sores gained in a day below that, and healed in a day above SHABBY. Unit: share a day.
const SORES := 0.3
## Sores that it minds. Unit: share.
const HURTS := 0.3
## Work in one grooming, for each person it takes. Unit: seconds.
const WORK := 8.0
## How long someone waits beside it for the others. Unit: seconds.
const WAITS := 30.0


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"coat": 1.0, "sores": 0.0, "work": 0.0}


## People it takes now, or 0 while it licks itself clean.
static func crew(sim: Sim) -> int:
	return CREW[Growing.size(sim)]


## Its coat mats, and sores come or heal.
static func update(sim: Sim) -> void:
	if sim.god == null or crew(sim) == 0:
		return
	var own: Dictionary = sim.state.groom # shorthand
	var days := Sim.SLOW / sim.day_ticks() # share of a day since the last update
	var before: float = own.sores # sores until now
	own.coat = maxf(0.0, own.coat - MATS * days)
	if own.coat < SORE_BELOW:
		own.sores = minf(1.0, own.sores + SORES * days)
	elif own.coat > SHABBY:
		own.sores = maxf(0.0, own.sores - SORES * days)
	if before < HURTS and own.sores >= HURTS:
		sim.note("god_sores")


## True if it needs a crew: its coat is matted, or it has a wound nobody has seen to.
static func due(sim: Sim) -> bool:
	return crew(sim) > 0 and (sim.state.groom.coat < SHABBY or Body.untreated(sim.god))


## True if people have what it takes to reach its back.
static func ladder(sim: Sim) -> bool:
	return Growing.size(sim) < 2 or sim.stock("ladder") > 0


## Task for `p`: join the crew. Empty if it isn't due, the crew is full, or there is no ladder.
static func join(sim: Sim, p: Person) -> Dictionary:
	if not due(sim) or not ladder(sim) or Temper.raging(sim) or not sim.map.can_reach(p.cell, sim.god.cell):
		return {}
	for k in crew(sim):
		if not sim.held.has("groom%d" % k):
			return Brain.task("tend", Forms.say(sim, "Grooming %s") % sim.god.name, [["groom"]], ["groom%d" % k])
	return {}


## People beside it with a brush in hand.
static func here(sim: Sim) -> Array:
	return sim.living().filter(func(p: Person) -> bool: return not p.task.is_empty() and p.task.steps[p.task.at][0] == "groom" and beside(sim, p))


## True if `p` stands at its side.
static func beside(sim: Sim, p: Person) -> bool:
	return p.cell.z == sim.god.cell.z and WorldMap.distance(p.cell, sim.god.cell) <= Giant.half(sim) + 2.0


## Step ["groom"]: goes to its side, waits for the others, and works with them until it is done.
static func do_groom(sim: Sim, p: Person, _step: Array) -> int:
	if not due(sim):
		return Doer.DONE
	if Temper.raging(sim):
		return Doer.FAILED
	if not beside(sim, p):
		if not p.path.is_empty() and WorldMap.distance(p.path.back(), sim.god.cell) > Giant.half(sim) + 2.0:
			p.path = [] # it has moved
		return Doer.FAILED if sim._doer._walk(sim, p, ["near", sim.god.cell]) == Doer.FAILED else Doer.RUNNING
	p.path = []
	p.task.work += Doer.TICK
	var own: Dictionary = sim.state.groom # shorthand
	if here(sim).size() < crew(sim):
		return Doer.FAILED if p.task.work > WAITS else Doer.RUNNING
	own.work += Doer.TICK
	if own.work < WORK * crew(sim):
		return Doer.RUNNING
	own.work = 0.0
	own.coat = 1.0
	if Body.untreated(sim.god):
		Body.treat(sim, p, sim.god)
	sim.note_first("groomed", p)
	for q in here(sim):
		sim.god.opinion[q.id] = mini(100, sim.god.opinion.get(q.id, 0) + 3)
		GodMind.feels(q, 3, Forms.say(sim, "it leans into the brush"))
	sim.god.company = minf(1.0, sim.god.company + 0.3)
	return Doer.DONE


## A chance to stand still for people who are grooming it.
static func stands(sim: Sim, _g: God) -> Dictionary:
	return {} if crew(sim) == 0 or here(sim).is_empty() else {"urge": 1.1, "steps": [["stay", 4]]}


## Warnings: sores, or a back nobody can reach.
static func alerts(sim: Sim) -> Array:
	if sim.god == null or crew(sim) == 0:
		return []
	if due(sim) and not ladder(sim):
		return [[Forms.say(sim, "Nobody can reach %s's back to groom it. Keep a ladder in store, on the Crafting page") % sim.god.name, {"page": "craft"}]]
	return [[Forms.say(sim, "%s has sores. It takes %d people at once to groom it: raise Egg in their work") % [sim.god.name, crew(sim)], {"window": "work"}]] if sim.state.groom.sores >= HURTS else []


## Its coat, for its panel. `_g` is the god.
static func god_lines(sim: Sim, _g: God) -> Array:
	if crew(sim) == 0:
		return []
	var own: Dictionary = sim.state.groom # shorthand
	return [[Forms.say(sim, "Its coat is %s. It takes %d people at once to groom it%s") % [Forms.say(sim, "well kept" if own.coat > SHABBY else ("matted" if own.sores < HURTS else "matted, and it has sores")), crew(sim), " and a ladder" if Growing.size(sim) == 2 else ""], "bad" if own.sores >= HURTS else "plain"]]
