class_name Migrants
extends RefCounted
## People who ask to stay: one to three together, most seasons from the second spring, never in winter. They wait two days for the player's answer.
##
## sim.state.migrants holds
##   due     day a group will come, -1 for none this season
##   group   those waiting now, each a Person as plain data; they aren't in sim.people until they are let in
##   until   day on which they give up and move on
##   why     what brought them, in words that follow "They"
## In every function here `sim` is the game.

## Village size at which nobody new comes. Groups grow rarer on the way there. Unit: people.
const FULL := 20
## Village size up to which groups come as often as they ever will. Unit: people.
const ROOMY := 12
## Days a group waits for an answer. Unit: days.
const WAIT := 2
## Most people in one group. Unit: people.
const MOST := 3
## Chance that two in a group are family. Unit: share.
const FAMILY := 0.5
## How far from the egg they come in. Unit: tiles.
const EDGE := 30.0


## Nobody is waiting, and the next season decides whether anyone comes. `sim` isn't needed for it.
static func start(_sim: Sim) -> Dictionary:
	return {"due": -1, "group": [], "until": 0, "why": ""}


## Decides whether a group comes this season, and on which day.
static func new_season(sim: Sim) -> void:
	var stream := sim.rng("migrants") # random numbers for newcomers
	var room := clampf(float(FULL - sim.residents().size()) / (FULL - ROOMY), 0.0, 1.0) # 1 in a small village, 0 in a full one
	var comes: bool = stream.randf() < sim.tune.newcomer_rate * room # whether they come at all
	sim.state.migrants.due = sim.day + stream.randi_range(1, 2) if comes and sim.day >= Sim.DAYS_PER_YEAR and sim.season() != 3 else -1


## Those who have waited long enough move on, and a group that is due arrives.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.migrants # shorthand
	if not mine.group.is_empty() and sim.day >= mine.until:
		sim.note("newcomers_gone", null, null, names(sim))
		mine.group = []
	if sim.day == mine.due and mine.group.is_empty() and not sim.residents().is_empty():
		ask(sim, mini(sim.rng("migrants").randi_range(1, MOST), FULL - sim.residents().size()))


## A group of `count` new people asks to stay.
static func ask(sim: Sim, count: int) -> void:
	var stream := sim.rng("migrants") # random numbers for newcomers
	var group: Array = [] # the people
	for k in count:
		group.append(Founding.newcomer(sim, group.map(func(p: Person) -> String: return p.name)))
	for p in group:
		p.hunger = 0.5
		p.rest = 0.6
		for q in group:
			if p != q:
				p.opinion[q.id] = Sim.FELLOW_OPINION
	if count > 1 and stream.randf() < FAMILY:
		Founding.make_family(stream, group[0], group[1])
	var reasons: Array = Data.more.migrants.own.why # what may have brought them
	sim.state.migrants = {"due": -1, "group": group.map(func(p: Person) -> Dictionary: return p.to_dict()), "until": sim.day + WAIT, "why": reasons[stream.randi() % reasons.size()]}
	sim.note("newcomers_ask", null, null, names(sim))


## Those waiting, as people. They are copies: changing them changes nothing in the game.
static func waiting(sim: Sim) -> Array:
	return sim.state.migrants.group.map(func(plain: Dictionary) -> Person:
		var p := Person.new() # one of them
		p.from_dict(plain)
		return p)


## Names of those waiting, joined for reading.
static func names(sim: Sim) -> String:
	return " and ".join(sim.state.migrants.group.map(func(plain: Dictionary) -> String: return plain.name))


## The player's answer to the whole group, since they came together: `order` is {"do": "newcomers", "welcome": true or false}.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "newcomers":
		return false
	var group := waiting(sim) # who gets the answer
	if group.is_empty():
		return true
	if not order.welcome:
		sim.note("newcomers_refused", null, null, names(sim))
	sim.state.migrants.group = []
	if order.welcome:
		var from := edge(sim) # where they walk in
		for p in group:
			for job in Data.jobs: # jobs newer than the save they waited in
				p.priorities[job] = p.priorities.get(job, 3)
			sim.add_person(p, from)
			sim.note("joined", p)
	return true


## A tile far from the egg, on a side people can walk in from.
static func edge(sim: Sim) -> Vector3i:
	var turn := sim.rng("migrants").randf() * TAU # side to try first
	for k in 8:
		var aim := sim.egg.cell + Vector3i(roundi(cos(turn + k * TAU / 8.0) * EDGE), roundi(sin(turn + k * TAU / 8.0) * EDGE), 0) # a place on that side
		var spot := sim.map.nearest_where(aim, 6, func(c: Vector3i) -> bool: return sim.map.can_reach(sim.doorstep(), c)) # a tile there to stand on
		if spot != Vector3i.MAX:
			return spot
	return sim.doorstep()


## Tells the player that someone is waiting, and until when.
static func alerts(sim: Sim) -> Array:
	var count: int = sim.state.migrants.group.size() # how many wait
	if count == 0:
		return []
	return ["%s to stay. Answer %s in the Village window (V)" % ["Someone asks" if count == 1 else "%d people ask" % count, "today" if sim.state.migrants.until - sim.day <= 1 else "by tomorrow night"]]
