class_name Mortal
extends RefCounted
## The god's life: how it is hurt and nursed, how it dies, and the egg that is left. Its health is God.condition.
## Blows can bring it to BLED. Only raiders who come to kill it go further; so can hunger, wounds left alone and being bled too often.
## After its death the body lies in the crater for a few days and turns into an egg. With ichor and a warm winter it hatches again, if the village wants that.
## Belief.fixed and what belief made permanent stay as they are. Everything else about it starts afresh.
##
## sim.state.mortal holds
##   warned   how bad it has been said to be: 0 for well, 1 for below half health, 2 for below a quarter
##   drained  health it can't get back for now, because its blood was drawn
##   phase    "" while there is a god or its first egg, "body" while the body lies there, then "egg"
##   until    day the body turns into an egg
##   fed      ichor the egg has had
##   choice   what the village wants: "hatch", "leave", or "" while nobody has said
##   temper   the nature of the one that died, which the next one gets
##   size     how large its body was, for drawing it
##   dead     every god that died here: [ID, name, day, how]
##   mourn    tick until which everyone works slowly
## In every function here `sim` is the game, `g` is the god and `p` is a person.

## Health at which it is said to be hurt, and in danger. Unit: share.
const WARNS := [0.5, 0.25]
## Health it must be back at before it counts as well. Unit: share.
const WELL := 0.65
## Health that blows not meant to kill can't take. Unit: share.
const BLED := 0.25
## Health it gets back in a day while it isn't starving. Unit: share.
const HEALS := 0.3
## Health it loses in a day with an empty belly. Unit: share.
const STARVES := 0.22
## Most health its wounds cost in a day, however many they are, so that there is time to nurse it. Unit: share.
const BLEEDS := 0.4
## Health that drawing its blood takes for a long time; a bigger body gives it more easily. Unit: share.
const DRAINS := 0.3
## How much of that comes back each season. Unit: share.
const REFILLS := 0.1
## Drained by this much, it dies. Unit: share.
const EMPTY := 0.95
## Health below which people nurse it. Unit: share.
const NURSED := 0.6
## Most nurses at once. Unit: people.
const NURSES := 4
## Health it gets back in a day for each nurse. Unit: share.
const NURSE := 0.5
## How long one sits with it. Unit: seconds.
const SITS := 25.0
## What someone must think of it to stand in front of it. Unit: opinion points.
const LOVES := 25
## Most who do at once. Unit: people.
const SHIELDS := 6
## How far they come from. Unit: tiles.
const RUNS := 40.0
## Raiders with ropes that it takes to slow it, how near, and what is left of its pace. Unit: raiders, tiles, share.
const ROPES := [3, 5.0, 0.4]
## Share of such raiders' blows that are torches. Unit: share.
const TORCHES := 0.3
## Days the body lies there. Unit: days.
const LIES := 3
## Ichor the egg needs before it hatches. Unit: ichor.
const PRICE := 50.0
## Most of it that the egg takes in a day. Unit: ichor.
const DRINKS := 10.0
## Faith it takes instead of each ichor that the shrine doesn't have, as no god is there to make more. Unit: faith.
const FAITH := 3.0
## How its death weighs on everyone at least, and what each point of fondness adds. Unit: mood points.
const GRIEF := [-5.0, -0.15]
## How long it weighs. Unit: days.
const WEIGHS := 8.0
## How long everyone mourns, and how fast they work meanwhile. Unit: days, multiplier.
const MOURNS := [1.0, 0.6]
## What a village that wants no god thinks of every day. Unit: mood points.
const WITHOUT := -3.0


## A god that is well, or still an egg.
static func start(_sim: Sim) -> Dictionary:
	return {"warned": 0, "drained": 0.0, "phase": "", "until": 0, "fed": 0.0, "choice": "", "temper": {}, "size": 0, "dead": [], "mourn": 0}


## True from a god's death until the next one hatches.
static func gone(sim: Sim) -> bool:
	return sim.state.has("mortal") and sim.state.mortal.phase != ""


## True if nobody is to warm the egg, or there is only a body yet.
static func cold(sim: Sim) -> bool:
	return gone(sim) and (sim.state.mortal.phase == "body" or sim.state.mortal.choice == "leave")


## A dead god with ID `id`, or null, so that what was said about it can still name it.
static func ghost(sim: Sim, id: int) -> God:
	if sim.state.has("mortal"):
		for one in sim.state.mortal.dead:
			if one[0] == id:
				var g := God.new() # only its name
				g.id = id
				g.name = one[1]
				g.alive = false
				g.cell = sim.egg.cell
				return g
	return null


## True if whoever struck last, `foe`, came to kill the god.
static func kills(sim: Sim, foe: int) -> bool:
	var c: Creature = sim.creatures.get(foe) # who struck
	return c != null and sim.state.raids.groups.get(c.party, {}).get("kill", false)


## How far a blow by `foe` can bring down a god at health `now`. Unit: share.
static func floor_for(sim: Sim, foe: int, now: float) -> float:
	return 0.0 if kills(sim, foe) else minf(now, BLED)


## How fast it walks, as a multiplier: ropes slow it.
static func pace_of(sim: Sim, g: God) -> float:
	if sim.creatures.is_empty() or g.condition > Squads.SHAKEN:
		return 1.0
	return ROPES[2] if sim.creatures.values().filter(func(c: Creature) -> bool: return kills(sim, c.id) and c.condition > Squads.BEATEN and WorldMap.distance(c.cell, g.cell) < ROPES[1]).size() >= ROPES[0] else 1.0


## Drawing its blood weakens it for a long time.
static func drain(sim: Sim) -> void:
	sim.state.mortal.drained += DRAINS / (1.0 + Growing.size(sim))


## It heals or gets worse, says so, and dies. People who love it come to stand in front of it.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null:
		return
	var own: Dictionary = sim.state.mortal # shorthand
	var days := Sim.SLOW / sim.day_ticks() # time since the last update
	var starving: bool = g.hunger <= 0.0 # whether its belly is empty
	if not g.wounds.is_empty() or g.condition < 1.0 or starving or own.drained > 0.0:
		var harm := minf(BLEEDS, Body.harm(sim, g, days)) # health it loses, per day
		g.condition = clampf(g.condition + ((-STARVES if starving else HEALS) - harm) * days, 0.0, 1.0 - minf(own.drained, 1.0))
		if g.condition <= 0.0 or own.drained >= EMPTY:
			die(sim, _cause(sim, g, harm))
			return
	var bad := 2 if g.condition < WARNS[1] else (1 if g.condition < WARNS[0] else 0) # how bad it is now
	if bad > own.warned:
		own.warned = bad
		sim.note("god_quarter" if bad == 2 else "god_half")
	elif own.warned and g.condition > WELL:
		own.warned = 0
		sim.note("god_better")
	if own.warned and Squads.threat(sim, g.cell, Squads.NOTICE):
		_call(sim, g)


## Why it dies, in words, when it loses `harm` a day to its wounds.
static func _cause(sim: Sim, g: God, harm: float) -> String:
	if kills(sim, g.foe):
		return "the spears, ropes and torches of people who came to kill it"
	if sim.state.mortal.drained >= EMPTY:
		return "having too much of its blood drawn"
	return "hunger" if g.hunger <= 0.0 and harm < STARVES else "wounds nobody looked after"


## True if `p` loves the god, it is badly hurt, and they are near enough to stand in front of it.
static func shields(sim: Sim, p: Person) -> bool:
	return sim.god != null and sim.state.mortal.warned > 0 and p.god_opinion >= LOVES and p.cell.z == sim.god.cell.z and WorldMap.distance(p.cell, sim.god.cell) < Squads.NOTICE


## Those who love it and can fight run to stand in front of it.
static func _call(sim: Sim, g: God) -> void:
	var there := sim.living().filter(func(p: Person) -> bool: return p.task.get("job", "") == "fight").size() # how many are fighting already
	for p in sim.living():
		if there >= SHIELDS:
			return
		if p.god_opinion < LOVES or p.age_years < Squads.ADULT or p.drafted or p.fallen or not p.awake() or p.condition < Squads.SHAKEN or p.cell.z != g.cell.z or p.task.get("job", "") in ["fight", "heal"] or p.task.get("ordered", false) or WorldMap.distance(p.cell, g.cell) > RUNS or not sim.map.can_reach(p.cell, g.cell):
			continue
		sim._doer.stop(sim, p)
		sim._brain.begin(sim, p, Brain.task("fight", "Standing in front of %s" % g.name, [["guard", g.id]]))
		there += 1


## True if `p` would nurse it: whoever loves it or has Egg work high, and once it is close to death everyone who does Egg work and doesn't hate it.
static func _cares(sim: Sim, p: Person) -> bool:
	var work: int = p.priorities.get("tend", 0) # how high Egg work is for them, 0 for never
	return p.god_opinion >= LOVES or work in [1, 2] or (sim.state.mortal.warned == 2 and work > 0 and p.god_opinion > Ties.SOUR)


## Task: nurse the god while it is badly hurt and no enemy is near. Empty if there is nothing to do. `brain` plans it.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var g := sim.god # shorthand
	if g == null or p is God or sim.state.mortal.warned == 0 or g.condition > NURSED or p.fallen or p.drafted or p.age_years < Government.ADULT or Body.needs_bed(p) or p.rest < 0.15 or not _cares(sim, p) or Squads.threat(sim, g.cell, Squads.NOTICE):
		return {}
	for k in NURSES:
		if not sim.held.has("nurse%d" % k):
			var spot := brain.side_of_god(sim, p) # where to sit
			return {} if spot == Vector3i.MAX else Brain.task("heal", "Nursing %s" % g.name, [["go", spot], ["nurse"]], ["nurse%d" % k])
	return {}


## Step ["nurse"]: sits with the god, which lies still and gets better faster, and binds its wounds. `_step` is the step.
static func do_nurse(sim: Sim, p: Person, _step: Array) -> int:
	var g := sim.god # shorthand
	if g == null or g.cell.z != p.cell.z or WorldMap.distance(p.cell, g.cell) > Giant.half(sim) + 3.0:
		return Doer.DONE
	p.task.work += Doer.TICK
	if g.hunger > 0.3 and not Squads.threat(sim, g.cell, Squads.NOTICE):
		g.held_until = maxi(g.held_until, sim.tick + 2)
	g.condition = minf(1.0 - minf(sim.state.mortal.drained, 1.0), g.condition + NURSE / sim.day_ticks())
	if p.task.work < SITS:
		return Doer.RUNNING
	if Body.untreated(g):
		Body.treat(sim, p, g)
	return Doer.DONE


## The god dies of `cause`. Everyone mourns, miracles stop, the others outside have their say, and the body is brought back to the crater.
static func die(sim: Sim, cause: String) -> void:
	var g := sim.god # shorthand
	var own: Dictionary = sim.state.mortal # shorthand
	sim.note("god_died", null, null, "%s died of %s. It was %d years old." % [g.name, cause, int(Growing.age(sim))])
	sim._god_doer.stop(sim, g)
	for group in sim.state.raids.groups.values():
		if group.want == "god":
			group.done = true # they have what they came for
	own.merge({"warned": 0, "drained": 0.0, "phase": "body", "until": sim.day + LIES, "fed": 0.0, "choice": "", "temper": g.temper.duplicate(), "size": Growing.size(sim), "mourn": sim.tick + sim.ticks(MOURNS[0])}, true)
	own.dead.append([g.id, g.name, sim.day, cause])
	sim.god = null
	sim.egg.lessons.erase("winter")
	_forget(sim)
	for p in sim.residents():
		p.remember("god_dead", "%s is dead" % g.name, 4.0 if p.god_opinion < Ties.SOUR else GRIEF[0] + GRIEF[1] * maxi(0, p.god_opinion), sim.tick + sim.ticks(WEIGHS))
		p.god_wrong = {}
	var said: Dictionary = Data.more.mortal.own # what the others say and do
	for key in said.words:
		sim.note("god_word", null, null, said.words[key])
		Factions.please(sim, key, said.relations[key])
	sim.drop("meal", int(said.gift), sim.doorstep())


## What only the dead god knew or was is over: lessons, vows, anger, its size and what it wanted.
static func _forget(sim: Sim) -> void:
	sim.state.growing.merge({"size": 0, "lived": 0.0, "mend_at": 0}, true)
	for pair in [["vows", Vows], ["temper", Temper], ["groom", Groom], ["giant", Giant], ["strength", Strength], ["den", Den], ["slime", Slime], ["serpent", Serpent]]:
		sim.state[pair[0]] = pair[1].start(sim)
	sim.state.deeds.merge({"trust_cap": 1.0, "taste": 0, "open": {}}, true)
	sim.small_prayer = {}
	for one in sim.state.missions.open.filter(func(some: Dictionary) -> bool: return some.kind in ["sea", "life"]):
		sim.state.missions.open.erase(one)


## The body turns into an egg, and an egg that is wanted takes ichor from the shrine, or faith when there is none.
static func new_day(sim: Sim) -> void:
	var own: Dictionary = sim.state.mortal # shorthand
	if own.phase == "body" and sim.day >= own.until:
		own.phase = "egg"
		sim.egg.warmth = 0.6
		sim.egg.cold = false
		sim.egg.winter_warmth = 0.0
		sim.note("god_egg", null, null, own.dead[-1][1])
	elif own.phase == "egg" and own.choice == "hatch" and own.fed < PRICE:
		var thirst := minf(DRINKS, PRICE - own.fed) # what it would take today
		var some := minf(thirst, sim.state.worship.ichor) # ichor it gets
		var instead := minf(thirst - some, sim.state.worship.faith / FAITH) # what faith makes up for
		own.fed += some + instead
		Worship.add(sim, -instead * FAITH, -some)


## What was drained comes back slowly.
static func new_season(sim: Sim) -> void:
	sim.state.mortal.drained = maxf(0.0, sim.state.mortal.drained - REFILLS)


## True if the egg hatches this morning, whatever its warmth: always for the first one, and for a later one if it was wanted, kept warm all winter and given ichor.
static func ready(sim: Sim) -> bool:
	return not gone(sim) or (sim.state.mortal.phase == "egg" and sim.state.mortal.choice == "hatch" and sim.egg.lessons.has("winter") and sim.state.mortal.fed >= PRICE - 0.01)


## The egg has hatched again into `g`, which has the nature of the one before.
static func reborn(sim: Sim, g: God) -> void:
	if not gone(sim):
		return
	var own: Dictionary = sim.state.mortal # shorthand
	for axis in own.temper:
		g.temper[axis] = own.temper[axis]
	var used := own.dead.map(func(one: Array) -> String: return one[1]) as Array # names gods have had
	var free: Array = Data.god.names.filter(func(name: String) -> bool: return name not in used) # names left
	if g.name in used and not free.is_empty():
		g.name = free[sim.rng("mortal").randi() % free.size()]
	own.phase = ""
	own.choice = ""
	sim.note("god_reborn")
	for key in Data.more.mortal.own.again:
		Factions.please(sim, key, Data.more.mortal.own.again[key])


## The player's order {"do": "egg", "choice": "hatch" or "leave"}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "egg":
		return false
	if gone(sim) and order.choice in ["hatch", "leave"] and sim.state.mortal.choice != order.choice:
		sim.state.mortal.choice = order.choice
		sim.note("egg_kept" if order.choice == "hatch" else "egg_left")
	return true


## Everyone works slowly on the day after its death.
static func pace(sim: Sim, _p: Person) -> float:
	return MOURNS[1] if sim.tick < sim.state.mortal.mourn else 1.0


## A village that decided against a god feels the lack, unless someone never liked it.
static func mood(sim: Sim, p: Person) -> Array:
	return [["Nobody watches over this place", WITHOUT]] if gone(sim) and sim.state.mortal.choice == "leave" and p.god_opinion >= 0 else []


## Warnings about its health, and about the egg it left. Growing passes them on, so that a click opens its page.
static func warnings(sim: Sim) -> Array:
	var own: Dictionary = sim.state.mortal # shorthand
	if sim.god and own.warned:
		return [["%s is %s: %d%% health. %s" % [sim.god.name, "close to death" if own.warned == 2 else "badly hurt", roundi(sim.god.condition * 100), "Keep enemies away from it" if Squads.threat(sim, sim.god.cell, Squads.NOTICE) else ("It is starving" if sim.god.hunger <= 0.0 else "Give people Treat and Egg work so they nurse it")], {"person": sim.god.id}]]
	if own.phase == "egg" and own.choice == "":
		return ["%s left an egg. Decide whether to hatch it" % own.dead[-1][1]]
	return []


## What the Growth page says while there is no god, as [text, tone] pairs.
static func lines(sim: Sim) -> Array:
	var own: Dictionary = sim.state.mortal # shorthand
	var last: Array = own.dead[-1] # the last one
	var out: Array = [["%s died of %s, %s." % [last[1], last[3], Sim.date(last[2]).to_lower()], "plain"]] # the lines
	if own.phase == "body":
		out.append(["Its body lies in the crater. Something is happening to it.", "quiet"])
		return out
	out.append(["There is an egg where it lay. To hatch it again takes %d ichor and a winter in which it is kept warm. It has had %d, and takes what it needs from the shrine, or %d faith instead of each. It would have the same nature and form, but remember nobody." % [PRICE, int(own.fed), int(FAITH)], "plain"])
	out.append([{"hatch": "The village wants it to hatch. " + ("It has had its warm winter." if sim.egg.lessons.has("winter") else "It must be kept warm through the next winter."), "leave": "The village has decided to live without a god. You can change that.", "": "Nobody has decided what to do with it."}[own.choice], "quiet"])
	out.append(["Without a god there are no miracles, no ichor and no help in a fight. Faith can still be gathered, and the Last Oath has less reason to come.", "quiet"])
	return out


## Its health, on its card.
static func god_lines(sim: Sim, g: God) -> Array:
	var out: Array = [] # the lines
	if g.condition < 0.995:
		out.append(["Health %d%%%s" % [roundi(g.condition * 100), ", and it is starving" if g.hunger <= 0.0 else ""], "bad" if g.condition < WELL else "plain"])
	if sim.state.mortal.drained > 0.0:
		out.append(["Weak from the blood you drew. It gets back a little each season. Draw too much, and it dies", "bad"])
	return out
