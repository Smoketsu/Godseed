class_name Lineage
extends RefCounted
## What goes from one generation to the next: who descends from whom, a dead parent's bed, and what the god felt for someone's parents and grandparents.
## When the last founder dies, the village's story so far is written down. Heirlooms, half a feud and a trade are passed on in Heirlooms, Feuds and Lives.
##
## sim.state.lineage holds
##   pages  the story as it was told each time: [day, title, list of paragraphs]
##   last   day the last founder died, -1 before that
## Person.more.lineage.known is true once the god has recognised whose grandchild they are.
## Person.kin says what a person is to someone: p.kin[q.id] is "child" if p is q's child.
## In every function here `sim` is the game, `p` and `q` are people and `g` is the god.

## Share of the god's feelings for its parents that a child starts with. Theirs pass on to their own children in the same way.
const PASSES := 0.5
## Youngest grandchild that the god recognises. Unit: years.
const KNOWS_FROM := 3
## How near it must be. Unit: tiles.
const NEAR := 5.0
## How much it likes them then, and they it. Unit: opinion points.
const KNOWN := [25, 20]
## What sleeping in a dead parent's bed does for a mood, and for how long. Unit: mood points, days.
const HOME := [4.0, 10.0]
## What the last founder's death does to everyone's mood, and for how long. Unit: mood points, days.
const MARKED := [5.0, 5.0]


## No page is written yet.
static func start(_sim: Sim) -> Dictionary:
	return {"pages": [], "last": -1}


## Who came first, as IDs.
static func founders(sim: Sim) -> Array:
	for event in sim.events:
		if event.kind == "arrive":
			return event.saw
	return []


## IDs of those whose kin line says `p` is their `what`: "child" gives their parents, "parent" their children, "sibling" their brothers and sisters.
static func whose(sim: Sim, p: Person, what: String) -> Array:
	return p.kin.keys().filter(func(id: int) -> bool: return p.kin[id] == what and sim.people.has(id))


## The grandparents of `p`, as IDs.
static func grandparents(sim: Sim, p: Person) -> Array:
	var out: Array = [] # their IDs
	for id in whose(sim, p, "child"):
		for older in whose(sim, sim.people[id], "child"):
			if older not in out:
				out.append(older)
	return out


## Everyone who descends from `p`, as IDs, each once.
static func descendants(sim: Sim, p: Person) -> Array:
	var out := whose(sim, p, "parent") # their children, and then theirs
	for id in out: # the list grows as it is read
		for younger in whose(sim, sim.people[id], "parent"):
			if younger not in out:
				out.append(younger)
	return out


## Every family with children, as [how many generations down, person, the other parent of the children that follow or null] in reading order, oldest line first.
## Someone with children by two people has two lines. Nobody's children are listed twice.
static func tree(sim: Sim) -> Array:
	var out: Array = [] # the lines
	var done := {} # children listed already
	for p in sim.people.values():
		if whose(sim, p, "child").is_empty() and not whose(sim, p, "parent").all(func(id: int) -> bool: return done.has(id)):
			_branch(sim, p, 0, done, out)
	return out


## Adds `p`, `deep` generations down, and their descendants to `out`. `done` holds the children listed already.
static func _branch(sim: Sim, p: Person, deep: int, done: Dictionary, out: Array) -> void:
	var by := {} # the other parent's ID, 0 if unknown -> children
	for id in whose(sim, p, "parent"):
		if not done.has(id):
			done[id] = true
			var others := whose(sim, sim.people[id], "child").filter(func(one: int) -> bool: return one != p.id) # the other parent
			by.get_or_add(others[0] if not others.is_empty() else 0, []).append(id)
	if by.is_empty():
		out.append([deep, p, null])
	for other in by:
		out.append([deep, p, sim.people.get(other)])
		for id in by[other]:
			_branch(sim, sim.people[id], deep + 1, done, out)


## A child starts with half of what the god feels for its parents, a dead parent's bed goes to a child, and the last founder's death is marked. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind == "born":
		var baby: Person = sim.people[event.who] # the child
		var parents := whose(sim, baby, "child").map(func(id: int) -> Person: return sim.people[id]) # theirs
		if sim.god and not parents.is_empty():
			sim.god.opinion[baby.id] = int(parents.reduce(func(sum: float, q: Person) -> float: return sum + sim.god.opinion.get(q.id, 0), 0.0) / parents.size() * PASSES)
			baby.god_opinion = int(parents.reduce(func(sum: float, q: Person) -> float: return sum + q.god_opinion, 0.0) / parents.size() * PASSES)
	elif event.kind == "death" and sim.people.has(event.who) and sim.state.has("lineage"):
		_leave_home(sim, sim.people[event.who])
		if sim.state.lineage.last < 0 and not sim.residents().is_empty() and founders(sim).all(func(id: int) -> bool: return not sim.people[id].alive or sim.people[id].gone):
			sim.state.lineage.last = sim.day
			sim.note("last_founder", sim.people[event.who])
			write(sim, "The founders' story")
			for p in sim.residents():
				p.remember("founders", "The first of us are all gone", MARKED[0], sim.tick + sim.ticks(MARKED[1]))


## The bed of `p`, who has died, goes to a child of theirs without one, or else to a grown one with a worse one.
static func _leave_home(sim: Sim, p: Person) -> void:
	for b in sim.buildings.values():
		if b.owner != p.id or not b.is_a("bed"):
			continue
		var heirs := whose(sim, p, "parent").map(func(id: int) -> Person: return sim.people[id]).filter(func(q: Person) -> bool: return q.here()) # children here
		heirs = heirs.filter(func(q: Person) -> bool: return Comfort.bed(sim, q) == null) + heirs.filter(func(q: Person) -> bool: return Comfort.bed(sim, q) != null) # those without a bed first
		for q in heirs:
			var old := Comfort.bed(sim, q) # where they sleep now
			if old and (q.age_years < Government.ADULT or Comfort.near(sim, old) >= Comfort.near(sim, b)):
				continue
			if old:
				old.owner = 0
			b.owner = q.id
			q.remember("home", "Sleeps where %s slept" % p.name, HOME[0], sim.tick + sim.ticks(HOME[1]))
			sim.note("home_kept", q, p)
			break


## The god meets a child whose grandparent it loved, and knows them.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null or g.fallen or g.task.get("job", "").begins_with("sleep_"):
		return
	for p in sim.living():
		if p.age_years < KNOWS_FROM or p.cell.z != g.cell.z or p.more.get("lineage", {}).get("known", false) or WorldMap.distance(p.cell, g.cell) > NEAR + Giant.half(sim) or not p.awake():
			continue
		for id in grandparents(sim, p):
			if g.opinion.get(id, 0) >= GodMind.LOVED:
				p.more.lineage = {"known": true}
				g.opinion[p.id] = mini(100, maxi(0, g.opinion.get(p.id, 0)) + KNOWN[0])
				GodMind.feels(p, KNOWN[1], "knew whose grandchild I am")
				sim.note("god_knew", p, sim.people[id])
				return


## Writes the village's story down as it is now, under `title`.
static func write(sim: Sim, title: String) -> void:
	sim.state.lineage.pages.append([sim.day, title, Tale.tell(sim)])


## The grandparents of `p`, and how many descend from them, on the Ties tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab == "ties" and p is not God:
		var older := grandparents(sim, p) # their grandparents
		if not older.is_empty():
			out.append(["Grandchild of %s" % ", ".join(older.map(func(id: int) -> String: return sim.people[id].name)), "plain"])
		var below := descendants(sim, p).size() # who comes from them
		if below:
			out.append(["%d %s from them. See Families under Village" % [below, "person descends" if below == 1 else "people descend"], "quiet"])
	return out
