class_name Cast
extends RefCounted
## The people the game follows closely, once there are too many to follow everyone. It only changes what is shown: they come first in the list
## of people, and their news is told in full.
##
## sim.state.cast holds in: person ID -> {"why": the reason in words, "since": day they came in}
## In every function here `sim` is the game and `p` is a person.

## How many people are followed. With no more than this in the village, everybody is.
const MOST := 25
## Shortest time in the cast, so that it doesn't flicker. Unit: days.
const STAYS := 5
## Relatives in the village it takes to be the head of a family. Unit: people.
const FAMILY := 2


## Nobody yet; the first midnight fills it.
static func start(sim: Sim) -> Dictionary:
	return {"in": _choose(sim, {})}


## Chooses again each midnight.
static func new_day(sim: Sim) -> void:
	sim.state.cast["in"] = _choose(sim, sim.state.cast["in"])


## Why each person would be followed, person ID -> words, the best reasons first.
static func reasons(sim: Sim) -> Dictionary:
	var out := {} # what to return
	var add := func(id: int, why: String) -> void: # the first reason someone gets stands
		var p: Person = sim.people.get(id) # who
		if p and p.alive and not p.gone and not out.has(id):
			out[id] = why
	for p in sim.pinned():
		add.call(p.id, "You pinned them")
	add.call(sim.state.get("government", {}).get("leader", 0), "Leads the village")
	if sim.god:
		add.call(sim.god.caretaker, "Looks after %s" % sim.god.name)
	for thing in sim.state.get("heirlooms", {}).get("list", {}).values():
		add.call(thing.maker, "Made %s" % thing.name)
		add.call(thing.owner, "Owns %s" % thing.name)
	for feud in sim.state.get("feuds", {}).get("list", []):
		for id in feud.from:
			add.call(id, "Is in a feud over %s" % feud.why)
	for k in range(1, Squads.COUNT + 1):
		var best := captain(sim, k) # who leads it in a fight
		add.call(best.id if best else 0, "The best fighter of squad %d" % k)
	if sim.god:
		var liked: Array = sim.living().filter(func(p: Person) -> bool: return sim.god.opinion.get(p.id, 0) > 0) # those the god likes
		liked.sort_custom(func(a: Person, b: Person) -> bool: return sim.god.opinion[a.id] > sim.god.opinion[b.id] or (sim.god.opinion[a.id] == sim.god.opinion[b.id] and a.id < b.id))
		for p in liked.slice(0, 3):
			add.call(p.id, "A favourite of %s" % sim.god.name)
	for p in sim.living():
		var family: Array = p.kin.keys().filter(func(id: int) -> bool: return sim.people.has(id) and sim.people[id].here()) # their relatives here
		if family.size() >= FAMILY and family.all(func(id: int) -> bool: return sim.people[id].age_years < p.age_years or (sim.people[id].age_years == p.age_years and id > p.id)):
			add.call(p.id, "Head of a family of %d" % (family.size() + 1))
	return out


## The best fighter of squad `k`, or null if it is empty.
static func captain(sim: Sim, k: int) -> Person:
	return Squads.members(sim, k).reduce(func(best: Person, p: Person) -> Person: return p if best == null or Skills.level(p, "fighting") > Skills.level(best, "fighting") else best, null)


## The cast from today, given `old`, the one until now: those pinned, those who came in lately, and then the best reasons, up to MOST.
static func _choose(sim: Sim, old: Dictionary) -> Dictionary:
	var why := reasons(sim) # everyone with a reason
	var order: Array = sim.pinned().map(func(p: Person) -> int: return p.id) # IDs, first come first in
	order += old.keys().filter(func(id: int) -> bool: return sim.day - old[id].since < STAYS and sim.people.has(id) and sim.people[id].alive and not sim.people[id].gone)
	order += why.keys()
	var out := {} # what to return
	for id in order:
		if out.size() < MOST and not out.has(id):
			out[id] = {"why": why.get(id, old.get(id, {"why": ""}).why), "since": old.get(id, {"since": sim.day}).since}
	return out


## True if the game follows person `id`: everyone in a small village, and otherwise the cast, anyone pinned and the dead.
static func follows(sim: Sim, id: int) -> bool:
	return sim.living().size() <= MOST or sim.state.cast["in"].has(id) or (sim.people.has(id) and (sim.people[id].pinned or not sim.people[id].alive)) or (sim.god and sim.god.id == id)


## True if `event` is told in full: it is about someone the game follows, about nobody, or a death.
static func tells(sim: Sim, event: Dictionary) -> bool:
	return event.kind == "death" or (event.who == 0 and event.whom == 0) or follows(sim, event.who) or follows(sim, event.whom)


## Why the game follows `p`, on the Work tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	return [["Followed closely: " + sim.state.cast["in"][p.id].why, "good"]] if tab == "work" and sim.state.cast["in"].get(p.id, {"why": ""}).why != "" else []
