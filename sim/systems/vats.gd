class_name Vats
extends RefCounted
## The flesh vats: found in a husk once a child of the village has grown up, studied, and fed with ichor and the dead. data/more/vats.json holds the words.
## They grow vatborn, adults without a mind, who can take the victim's place in a dark act. After a few, one says a name from the graveyard, and any may wake.
## Limits that must stay: a vatborn is always grown as an adult, nobody who died under Deeds.ADULT is ever used, and `allow_vats` takes all of it out of the game.
##
## A vatborn is a Creature of kind "vatborn", so nothing that counts the village counts them. They need nothing and lie in their vat.
## more.vatborn holds
##   from   person IDs of the dead they were made from, the newest first
##   awake  day they woke, or -1
## A vat's more.vats holds from, as above, due (the day its vatborn is grown, or -1) and last (person ID of the last body in it, or 0; the vat never comes quite clean)
## sim.state.vats holds
##   found   day on which the husk was found, or -1
##   sealed  day on which the player sealed the husk or shut the vats, or -1
##   grown   how many vatborn have been grown
##   known   what people know: 0 nothing, 1 that they are made from our dead, 2 that one said a name, 3 that one woke, 4 that one was silenced
##   used    person IDs of the dead taken from their graves
## In every function here `sim` is the game, `c` is a vatborn, `p` is a villager and `b` is a building.

## Chance that a party finds the husk, by the kind of place it went to. Unit: share of trips.
const FINDS := {"husks": 1.0, "field": 0.35}
## Chance that it turns up under a ruin that someone clears. Unit: share of ruins.
const DIGS := 0.03
## Ichor that one vatborn takes. Unit: ichor.
const ICHOR := 5.0
## Time one takes to grow. Unit: days.
const GROWS := 5
## The vatborn from which one says a name. Unit: vatborn grown.
const NAMED := 3
## Chance in a day that one wakes after that, the day it is grown included, so that using them at once doesn't avoid it. Unit: share.
const WAKES := 0.35
## How long someone awake waits for an answer before they walk off. Unit: days.
const WAITS := 4
## What each step of "known" does to everyone's mood while the vats are in use. Unit: mood points.
const DISLIKE: Array[float] = [0.0, -2.0, -4.0, -6.0, -9.0]
## How much of a dark act's harm to the village's rule is left when it is done to a vatborn, for each step of "known". Unit: share.
const HARM: Array[float] = [0.25, 0.25, 0.5, 0.75, 1.0]
## How much more willing people are to do it to one, when it does no harm at all. Unit: share of willingness.
const EASIER := 0.4
## Step of "known" from which whoever sees it holds it against whoever did it.
const FACES := 2
## The Mark of someone who wakes and is taken in. Unit: Mark points.
const MARK := 60.0
## Youngest and oldest they can be. Unit: years. Never lower the first.
const AGES := [18, 45]
## Share that is left of what they could do, and of what they and others felt. Unit: share.
const LEFT := 0.5
## Rule from growing one, taking one in, and sealing or shutting the vats. Unit: rule points.
const RULE := {"grow": -2.0, "take": 6.0, "seal": 5.0}
## What the Sealed and the Last Oath think of a husk sealed untouched, and of vats shut after they were used. Unit: relation points.
const PLEASED := [15.0, 6.0]
## The mood that sealing it untouched leaves, and shutting the vats. Unit: mood points.
const RELIEF := [6.0, 3.0]
## How long people feel that, and mind a family grave that was opened. Unit: days.
const FEELS := 20


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"found": -1, "sealed": -1, "grown": 0, "known": 0, "used": []}


## True while the village could use the vats: found, not sealed and not turned off.
static func open(sim: Sim) -> bool:
	var state: Dictionary = sim.state.get("vats", {}) # shorthand
	return not state.is_empty() and state.found >= 0 and state.sealed < 0 and sim.tune.allow_vats > 0.0


## Every vatborn there is.
static func all(sim: Sim) -> Array:
	return sim.creatures.values().filter(is_one)


## True if `p`, who may be null, is a vatborn.
static func is_one(p: Person) -> bool:
	return p is Creature and p.more.has("vatborn")


## True if `p`, who may be null, is a vatborn who has not woken.
static func asleep(p: Person) -> bool:
	return is_one(p) and p.more.vatborn.awake < 0


## Share of a dark act's harm to the village's rule that is left when it is done to `victim`, who may be null.
static func harm(sim: Sim, victim: Person) -> float:
	return HARM[sim.state.vats.known] if asleep(victim) else 1.0


## True if people hold what is done to `victim`, who may be null, against whoever does it. Until one says a name, nobody thinks of the vatborn as anyone.
static func felt(sim: Sim, victim: Person) -> bool:
	return not asleep(victim) or sim.state.vats.known >= FACES


## The village learns `step`, a step of "known". The families of the dead are told once a name has been said.
static func _learn(sim: Sim, step: int) -> void:
	var state: Dictionary = sim.state.vats # shorthand
	var before: int = state.known # until now
	state.known = maxi(before, step)
	if before < FACES and state.known >= FACES:
		for id in state.used:
			_told(sim, sim.people[id])


## Whoever loved `dead`, or is their family, learns that the grave is empty.
static func _told(sim: Sim, dead: Person) -> void:
	for p in sim.residents():
		if p.kin.has(dead.id) or p.opinion.get(dead.id, 0) > Deeds.LOVED:
			p.remember("vat_grave%d" % dead.id, "%s's grave is empty" % dead.name, -8.0, sim.tick + sim.ticks(FEELS))


## True once someone who was born here has grown up, living or dead.
static func _grown_child(sim: Sim) -> bool:
	return sim.people.values().any(func(p: Person) -> bool: return p.bio.begins_with("Born at the crater.") and p.age_years >= Government.ADULT)


## Somebody searched where a husk may lie, with this `chance` of finding it.
static func _search(sim: Sim, chance: float) -> void:
	if sim.state.vats.found >= 0 or sim.tune.allow_vats == 0.0 or not _grown_child(sim) or sim.rng("vats").randf() >= chance:
		return
	sim.state.vats.found = sim.day
	sim.note("vats_found")


## A party came home from a place of `kind`.
static func searched(sim: Sim, kind: String) -> void:
	_search(sim, FINDS.get(kind, 0.0))


## Somebody cleared a ruin.
static func dug(sim: Sim) -> void:
	_search(sim, DIGS)


## What vat `b` holds.
static func mine(b: Building) -> Dictionary:
	if not b.more.has("vats"):
		b.more.vats = {"from": [], "due": -1, "last": 0}
	return b.more.vats


## Finished vats.
static func vats(sim: Sim) -> Array:
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "vat" and b.built and not b.removing)


## Graves of grown people that nobody has opened, those that the fewest people would miss first.
static func graves(sim: Sim) -> Array:
	var out := sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "grave" and sim.people.has(b.owner) and sim.people[b.owner].age_years >= Deeds.ADULT and not Deeds.mine(sim.people[b.owner]).has("eaten")) # those left
	var missed := {} # grave ID -> how much people would mind
	for b in out:
		missed[b.id] = sim.living().reduce(func(sum: int, p: Person) -> int: return sum + maxi(0, p.opinion.get(b.owner, 0)) + (100 if p.kin.has(b.owner) else 0), 0)
	out.sort_custom(func(a: Building, b: Building) -> bool: return missed[a.id] < missed[b.id] or (missed[a.id] == missed[b.id] and a.id < b.id))
	return out


## Why nothing can be grown in vat `b` now, or "".
static func why_not_grow(sim: Sim, b: Building) -> String:
	if not open(sim):
		return "The vats are shut"
	if mine(b).due >= 0:
		return "Grown in %d days" % maxi(1, mine(b).due - sim.day)
	if all(sim).any(func(c: Creature) -> bool: return c.cell == b.cell):
		return "Somebody is still in it"
	if sim.state.worship.ichor < ICHOR:
		return "It takes %d ichor" % ICHOR
	return "No grave is left to open" if graves(sim).is_empty() else ""


## The player's orders: {"do": "vat", "building": ID} grows one from the grave least missed, {"do": "vats_seal"} seals the husk or shuts the vats for good,
## and {"do": "vatborn", "id": ID} takes in someone who woke. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	match order.do:
		"vat":
			var b: Building = sim.buildings.get(order.building) # which vat
			if b in vats(sim) and why_not_grow(sim, b) == "":
				_grow(sim, b)
		"vats_seal":
			if sim.state.vats.found >= 0 and sim.state.vats.sealed < 0:
				_seal(sim)
		"vatborn":
			var c: Creature = sim.creatures.get(order.id) # who
			if is_one(c) and not asleep(c):
				_take_in(sim, c)
		_:
			return false
	return true


## Opens the grave least missed, and fills vat `b`.
static func _grow(sim: Sim, b: Building) -> void:
	var dead: Person = sim.people[graves(sim)[0].owner] # who is used
	var own := mine(b) # shorthand
	Deeds.mine(dead).eaten = true
	sim.state.vats.used.append(dead.id)
	sim.state.worship.ichor -= ICHOR
	own.from = [dead.id] + ([own.last] if own.last else [])
	own.last = dead.id
	own.due = sim.day + GROWS
	Deeds.add_rule(sim, RULE.grow, sim.note("vat_fed", dead).text)
	if sim.state.vats.known >= FACES:
		_told(sim, dead)


## The husk is sealed untouched, or the vats are shut. Those who never woke are let go, and the village faces what it knows.
static func _seal(sim: Sim) -> void:
	var state: Dictionary = sim.state.vats # shorthand
	var late := int(not state.used.is_empty()) # 1 once they were used
	state.sealed = sim.day
	if sim.state.research.idea == "vats":
		sim.state.research.idea = ""
	for c in all(sim).filter(asleep):
		gone(sim, c)
	for b in vats(sim):
		mine(b).due = -1
	if late:
		_learn(sim, FACES)
	for key in ["sealed", "oath"]:
		Factions.please(sim, key, PLEASED[late])
	Deeds.add_rule(sim, RULE.seal, sim.note("vats_shut" if late else "vats_sealed").text)
	for p in sim.residents():
		p.remember("vats_shut", "We shut the vats" if late else "We sealed the husk, and left it alone", RELIEF[late], sim.tick + sim.ticks(FEELS))


## `c` is gone from the map, whatever became of them.
static func gone(sim: Sim, c: Creature) -> void:
	sim._doer.stop(sim, c)
	sim.creatures.erase(c.id)


## Vatborn are finished, say a name, wake, or walk off.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.vats # shorthand
	for c in all(sim):
		if not asleep(c) and sim.day - c.more.vatborn.awake >= WAITS:
			sim.note("vat_left", c)
			gone(sim, c)
	if not open(sim):
		return
	var named: bool = state.grown >= NAMED # one had said a name before this morning
	for b in vats(sim):
		if mine(b).due >= 0 and sim.day >= mine(b).due:
			var c := sim.add_creature("vatborn", b.cell) # who was grown
			c.more.vatborn = {"from": mine(b).from, "awake": -1}
			mine(b).due = -1
			state.grown += 1
			if state.grown == 1:
				sim.note("vat_grown", c)
			_learn(sim, 1)
			if state.grown == NAMED:
				sim.note("vat_name", c, null, sim.people[c.more.vatborn.from[0]].name)
				_learn(sim, FACES)
	if named:
		for c in all(sim).filter(asleep):
			if sim.rng("vats").randf() < WAKES:
				c.more.vatborn.awake = sim.day
				c.name = "Someone in the vat"
				sim.note("vat_woke", c, null, sim.people[c.more.vatborn.from[0]].name)
				_learn(sim, 3)


## `c`, who was awake, was killed. Everyone knows, and the families of whom they remembered being mourn again.
static func silenced(sim: Sim, c: Creature) -> void:
	_learn(sim, 4)
	for id in c.more.vatborn.from:
		for p in sim.residents():
			if p.kin.has(id) or p.opinion.get(id, 0) > Deeds.LOVED:
				p.remember("vat_lost%d" % id, "%s woke up, and we silenced them" % sim.people[id].name, -12.0, sim.tick + sim.ticks(FEELS))


## `c`, who woke, lives here from now on, with a heavy Mark and pieces of the people they were made from.
static func _take_in(sim: Sim, c: Creature) -> void:
	var dead: Array = c.more.vatborn.from.map(func(id: int) -> Person: return sim.people[id]) # whom they were made from, the newest first
	var first: Person = dead[0] # who they remember being
	var p := Founding.newcomer(sim) # who they are now
	p.age_years = clampi(first.age_years, AGES[0], AGES[1])
	p.bio = Data.more.vats.own.bio.format({"who": first.name})
	p.lines = Data.more.vats.own.lines.duplicate()
	p.look.skin = first.look.skin
	p.look.hair = dead[-1].look.hair if dead[-1].age_years <= 54 else p.look.hair
	p.traits = []
	for one in dead:
		for key in one.traits:
			if key not in p.traits and Data.traits[key].get("kind", "") != "event" and not Founding.CLASHES.any(func(pair: Array) -> bool: return key in pair and p.traits.any(func(other: String) -> bool: return other in pair)):
				p.traits.append(key)
				break
	p.trait_at = {}
	for key in p.traits:
		p.trait_at[key] = sim.tick
	gone(sim, c)
	sim.add_person(p, sim.doorstep() if sim.map.blocked[WorldMap.index(c.cell)] else c.cell)
	for key in p.skills:
		p.skills[key].level = maxf(p.skills[key].level, first.skills.get(key, {"level": 0.0}).level * LEFT)
	for q in sim.residents():
		if q == p:
			continue
		for one in dead:
			p.opinion[q.id] = clampi(p.opinion.get(q.id, 0) + roundi(one.opinion.get(q.id, 0) * LEFT), -100, 100)
			q.opinion[p.id] = clampi(q.opinion.get(p.id, 0) + roundi(q.opinion.get(one.id, 0) * LEFT), -100, 100)
			if one.kin.has(q.id) or q.kin.has(one.id): # family knows them, and they can't become a couple
				p.kin[q.id] = "relative"
				q.kin[p.id] = "relative"
				q.remember("vat_kin", "%s has %s's voice" % [p.name, one.name], -4.0, sim.tick + sim.ticks(FEELS))
	sim.note("vat_taken", p, null, first.name)
	Miracles.gain(sim, p, MARK)
	Deeds.add_rule(sim, RULE.take, Data.more.vats.own.taken.format({"who": p.name}))


## What the vats do to everyone's mood: more with each thing they know, and for a year after they are shut, less each day.
static func mood(sim: Sim, _p: Person) -> Array:
	var state: Dictionary = sim.state.vats # shorthand
	if state.known == 0 or sim.tune.allow_vats == 0.0:
		return []
	var left: float = 1.0 if state.sealed < 0 else 1.0 - (sim.day - state.sealed) / float(Sim.DAYS_PER_YEAR) # how much is left of it
	return [[Data.more.vats.own.known[state.known], DISLIKE[state.known] * left]] if left > 0.0 else []


## What needs the player. Deeds shows these, since the vats are on its page.
static func notices(sim: Sim) -> Array:
	var out: Array = [] # the warnings
	if all(sim).any(func(c: Creature) -> bool: return not asleep(c)):
		out.append("Someone in the vats is awake. Decide on the Rule page what becomes of them")
	if open(sim) and sim.day - sim.state.vats.found < 3 and sim.state.vats.used.is_empty():
		out.append("Something warm was found in a husk. The Rule page says what you can do with it")
	return out


## What the card of creature `c` says: [text, tone] pairs.
static func creature_lines(sim: Sim, c: Creature) -> Array:
	if not is_one(c):
		return []
	var names := " and ".join(c.more.vatborn.from.map(func(id: int) -> String: return sim.people[id].name)) # whom they were made from
	if asleep(c):
		return [["Grown from %s. There is nobody in there" % names if sim.state.vats.known < FACES else "Grown from %s. They may wake" % names, "plain"]]
	return [["Awake, and remembers being %s. They wait %d more days for someone to say what happens now" % [names, maxi(1, WAITS - sim.day + c.more.vatborn.awake)], "bad"]]


## What the player can do with creature `c`: [text, order, hint] lists. Dark acts show once the player asked to see them.
static func creature_buttons(sim: Sim, c: Creature) -> Array:
	if not is_one(c):
		return []
	if asleep(c):
		return Deeds.act_buttons(sim, c)
	var out := [["Take them in", {"do": "vatborn", "id": c.id}, "They become one of the village, with a heavy Mark. Rule rises by %d." % RULE.take]] # the buttons
	if Deeds.why_not_do(sim, "silence", c) == "":
		var info: Dictionary = Data.more.deeds.own.acts.silence # what it is
		out.append([info.name, {"do": "deed", "act": "silence", "person": c.id}, "%s Rule %d. It can't be undone." % [info.does, info.rule]])
	return out


## What vat `b` is doing, for its panel.
static func building_lines(sim: Sim, b: Building) -> Array:
	if b.kind != "vat":
		return []
	var why := why_not_grow(sim, b) # why nothing can be grown
	return [[why if why else "Empty. The Rule page (V) says what it needs", "plain"]]
