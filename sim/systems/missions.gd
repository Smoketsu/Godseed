class_name Missions
extends RefCounted
## Things to set out to do, and the mystery behind them. At most three missions are open at once. data/more/missions.json holds the kinds, the clues and the words.
##
## sim.state.missions holds
##   open    missions open now: id, kind (a key of "kinds"), text, day (the last day it can be done), who (whoever asked, or 0) and whom (whoever it is about, or 0)
##   next    first day on which a new one may come
##   trips   people sent somewhere: who, kind and tick (when they are back)
##   clues   what has been found of the mystery, in the order of "clues": id, text and day
##   cold    first day on which the trail can be picked up again after it was ignored
##   truth   true once the village knows that belief shapes the god
## Person.more.missions holds bitter, true for someone Godbitter, who will never worship again.
## In every function here `sim` is the game, `p` is a person, `kind` is a key of "kinds" and `one` is an entry of open.

## The most missions open at once. Unit: missions.
const MOST := 3
## Health below which someone who loves them prays for a life. Unit: share.
const PLEAD := 0.45
## Health at which that prayer is answered. Unit: share.
const SAVED := 0.65
## Opinion from which someone prays for another. Unit: opinion points.
const LOVES := 25
## Ichor in a vial. Unit: ichor.
const VIAL := 3.0
## Chance that someone sent away comes back hurt. Unit: share.
const HURT := 0.25
## How near the edge of the map the god must get to see over it. Unit: tiles.
const EDGE := 6
## Trust won by showing the god what it wants to see. Unit: share.
const SHOWN := 0.05
## Age from which someone can be sent away alone. Unit: years.
const ADULT := 16


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"open": [], "next": 6, "trips": [], "clues": [], "cold": 0, "truth": false}


## True once the village knows that belief shapes the god.
static func truth(sim: Sim) -> bool:
	return sim.state.get("missions", {}).get("truth", false)


## True if `p` prayed for a life and was ignored.
static func bitter(p: Person) -> bool:
	return p.more.get("missions", {}).get("bitter", false)


## Opens a mission of `kind`, asked by `who` about `whom` (either may be null).
static func open(sim: Sim, kind: String, who: Person = null, whom: Person = null) -> void:
	var info: Dictionary = Data.more.missions.own.kinds[kind] # what it is
	var text: String = info.text.format({"who": who.name if who else "", "whom": whom.name if whom else "", "god": sim.god.name if sim.god else "The egg"}) # its words
	sim.state.missions.open.append({"id": sim.new_id(), "kind": kind, "text": text, "day": sim.day + int(info.days), "who": who.id if who else 0, "whom": whom.id if whom else 0})
	sim.note("mission", who, whom, text)


## The open mission of `kind`, or empty.
static func find(sim: Sim, kind: String) -> Dictionary:
	for one in sim.state.missions.open:
		if one.kind == kind:
			return one
	return {}


## Closes mission `one`. `text` goes in the Chronicle, as done if `done` is true and otherwise as missed.
static func close(sim: Sim, one: Dictionary, done: bool, text: String) -> void:
	sim.state.missions.open.erase(one)
	sim.note("mission_done" if done else "mission_missed", sim.people.get(one.who), sim.people.get(one.whom), text)


## True if somebody is on their way for a mission of `kind`.
static func away_for(sim: Sim, kind: String) -> bool:
	return sim.state.missions.trips.any(func(trip: Dictionary) -> bool: return trip.kind == kind)


## Brings travellers back, settles prayers and the god's wish, and lets people pray for a life.
static func update(sim: Sim) -> void:
	var state: Dictionary = sim.state.missions # shorthand
	for trip in state.trips.filter(func(some: Dictionary) -> bool: return sim.tick >= some.tick):
		state.trips.erase(trip)
		_return(sim, trip)
	var wish := find(sim, "sea") # what the god wants to see
	if not wish.is_empty() and sim.god and _at_edge(sim.god.cell):
		GodMind.trusts(sim.god, SHOWN, "you took it where it wanted to go")
		GodMind.shift(sim.god, "curious", 0.1)
		sim.god.play = 1.0
		close(sim, wish, true, "%s stood at the edge and looked for a long time. Then it went looking for its supper." % sim.god.name)
	var plea := find(sim, "life") # a prayer for someone's life
	if plea.is_empty():
		if state.open.size() < MOST and not Worship.shrines(sim).is_empty() and not Mortal.gone(sim):
			_plead(sim)
		return
	var p: Person = sim.people[plea.who] # who prayed
	var q: Person = sim.people[plea.whom] # for whom
	if not p.here() or q.gone:
		state.open.erase(plea)
	elif not q.alive:
		_embitter(sim, p)
		close(sim, plea, false, "%s died, and %s had asked for help." % [q.name, p.name])
	elif q.condition >= SAVED and not q.fallen:
		GodMind.feels(p, 20, "%s lived" % q.name)
		Worship.move(p, 0.2)
		p.remember("prayer_life", "%s lived" % q.name, 15.0, sim.tick + sim.ticks(Sim.DAYS_PER_SEASON))
		close(sim, plea, true, "%s will live. %s told everyone twice." % [q.name, p.name])


## Somebody prays for the life of whoever is worst off, if anyone loves them enough.
static func _plead(sim: Sim) -> void:
	for q in sim.living():
		if q.condition >= PLEAD:
			continue
		for p in sim.living():
			if p != q and p.awake() and not bitter(p) and p.age_years >= 8 and p.opinion.get(q.id, 0) >= LOVES:
				open(sim, "life", p, q)
				return


## `p` turns against the god for good.
static func _embitter(sim: Sim, p: Person) -> void:
	p.more.missions = {"bitter": true}
	Worship.move(p, -1.0)
	GodMind.feels(p, -60, "It let them die")
	sim.note("godbitter", p)


## True if tile `c` is near the edge of the map.
static func _at_edge(c: Vector3i) -> bool:
	return mini(mini(c.x, c.y), mini(WorldMap.SIZE - 1 - c.x, WorldMap.SIZE - 1 - c.y)) < EDGE


## Each day clues may come to light, missions nobody did run out, and a new one may come.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.missions # shorthand
	_look(sim)
	for one in state.open.filter(func(some: Dictionary) -> bool: return sim.day > some.day and not away_for(sim, some.kind)):
		_miss(sim, one)
	if sim.day < state.next or state.open.size() >= MOST or sim.living().is_empty():
		return
	var could: Array = [] # what may come
	var step: int = state.clues.size() # how far the mystery has come
	if step in [3, 4] and sim.day >= state.cold and not away_for(sim, ["murals", "records"][step - 3]):
		could = [["murals", "records"][step - 3]] # the trail comes before anything else
	elif sim.god:
		could = ["sea"]
		if not Worship.shrines(sim).is_empty():
			could.append("vial")
	could = could.filter(func(kind: String) -> bool: return find(sim, kind).is_empty())
	if not could.is_empty():
		open(sim, could[sim.rng("missions").randi() % could.size()])
		state.next = sim.day + int(sim.tune.mission_gap)


## Nobody did mission `one` in time.
static func _miss(sim: Sim, one: Dictionary) -> void:
	var stream := sim.rng("missions") # random numbers for missions
	match one.kind:
		"life":
			sim.state.missions.open.erase(one) # they live still, so nobody is to blame
		"vial":
			var weak := sim.living().filter(func(p: Person) -> bool: return p.age_years >= ADULT and Worship.devotion(p) < 0.45) # who might be talked into it
			if weak.is_empty() or sim.state.worship.ichor < VIAL:
				close(sim, one, false, "The Husbandry gave up waiting and went home.")
				return
			var p: Person = weak[stream.randi() % weak.size()] # who is
			Worship.add(sim, 0.0, -VIAL)
			close(sim, one, false, "The Husbandry asked %s instead. A vial of ichor is gone from the shrine." % p.name)
		"sea":
			if sim.god:
				sim.god.safety = 0.2
				GodMind.trusts(sim.god, -SHOWN, "you never took it where it wanted to go")
			close(sim, one, false, "%s went to see for itself, in the dark. It came back wet, shaking, and pleased with itself." % sim.god.name if sim.god else "Nobody went.")
		_:
			sim.state.missions.cold = sim.day + Sim.DAYS_PER_SEASON
			close(sim, one, false, "Nobody went. The trail has gone cold for now.")


## Finds the clues that show themselves: the egg's shapes, the idol and the change.
static func _look(sim: Sim) -> void:
	var own: Dictionary = Data.more.missions.own # the words
	var belief: Dictionary = sim.state.belief # what people think the god is
	match sim.state.missions.clues.size():
		0:
			if sim.god:
				clue(sim, {"shape": own.shapes[Belief.leading(sim)]})
		1:
			if belief.idol:
				clue(sim, {"carver": sim.people[belief.carver].name})
		2:
			if Belief.looks(sim):
				clue(sim, {"feature": Forms.say(sim, Data.more.belief.own.beliefs[Belief.looks(sim)].feature)})


## Adds the next clue. `words` fills its text. The last one is the truth.
static func clue(sim: Sim, words: Dictionary) -> void:
	var state: Dictionary = sim.state.missions # shorthand
	var next: Dictionary = Data.more.missions.own.clues[state.clues.size()] # what is found
	state.clues.append({"id": next.id, "text": next.text.format(words), "day": sim.day})
	sim.note("clue", null, null, next.text.format(words))
	if state.clues.size() == Data.more.missions.own.clues.size():
		state.truth = true
		sim.note("truth")


## Sends `p` away for mission `kind`.
## shortcut: the journey is only time and luck; hand it to Expeditions once that system can carry a mission's errand.
static func send(sim: Sim, kind: String, p: Person) -> void:
	if find(sim, kind).is_empty() or away_for(sim, kind) or not can_go(sim, p):
		return
	sim.note("trip_out", p)
	sim.go_away(p)
	sim.state.missions.trips.append({"who": p.id, "kind": kind, "tick": sim.tick + sim.ticks(Data.more.missions.own.kinds[kind].trip)})


## True if `p` can be sent away: an adult who is well, with someone else left at home.
static func can_go(sim: Sim, p: Person) -> bool:
	return p.here() and not p is God and p.age_years >= ADULT and not p.fallen and p.condition > 0.5 and sim.living().size() > 1


## Whoever went on `trip` is back, with what they found.
static func _return(sim: Sim, trip: Dictionary) -> void:
	var p: Person = sim.people[trip.who] # who
	if not p.alive or p.gone:
		return
	sim.come_back(p, sim.doorstep())
	p.hunger = minf(p.hunger, 0.4)
	p.rest = minf(p.rest, 0.4)
	sim.note("trip_back", p)
	if sim.rng("missions").randf() < HURT:
		Body.hurt(sim, p, "cut", "legs", 0.3, "a fall on the way home cut their {part}")
	var one := find(sim, trip.kind) # what they went for
	if not one.is_empty():
		sim.state.missions.open.erase(one)
	clue(sim, {"who": p.name})


## The player's orders: {"do": "mission", "kind": kind}, with "person" for whoever is sent. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "mission":
		return false
	var one := find(sim, order.kind) # what it is about
	if one.is_empty():
		return true
	if order.has("person"):
		if Data.more.missions.own.kinds[order.kind].has("trip"):
			send(sim, order.kind, sim.people[order.person])
	elif order.kind == "vial" and sim.state.worship.ichor >= VIAL:
		Worship.add(sim, 0.0, -VIAL)
		for item in Data.more.missions.own.pay:
			sim.drop(item, int(Data.more.missions.own.pay[item]), sim.doorstep())
		close(sim, one, true, "The Husbandry took their vial, held it to the light, and paid without counting.")
	return true


## The Godbitter never worship. `job` is a kind of work.
static func can_work(_sim: Sim, p: Person, job: String) -> bool:
	return job != "worship" or not bitter(p)


## Warns on the last day of a mission.
static func alerts(sim: Sim) -> Array:
	return sim.state.missions.open.filter(func(one: Dictionary) -> bool: return one.day <= sim.day + 1 and not away_for(sim, one.kind)).map(func(one: Dictionary) -> String: return "%s: this mission is about to run out. See what is left to do" % Data.more.missions.own.kinds[one.kind].name)


## Says that `p` is Godbitter, or what they prayed for. `tab` is the open tab of their card.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts":
		return []
	var out: Array = [["Godbitter: will never pray again", "bad"]] if bitter(p) else [] # the lines
	for one in sim.state.missions.open:
		if one.who == p.id:
			out.append([one.text, "title"])
	return out
