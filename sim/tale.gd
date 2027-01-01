class_name Tale
extends RefCounted
## Tells the village's story from what happened: who came, the years with what mattered most in each, and what became of the first people.
## Nothing is made up. The sentences are the Chronicle's own, chosen by the weights in data/more/lineage.json.
## In every function here `sim` is the game.

## Most things told of one year, besides who was born, came and died. Unit: sentences.
const A_YEAR := 4


## The story until now, as a list of paragraphs.
static func tell(sim: Sim) -> Array:
	var out: Array = [_beginning(sim)] # the paragraphs
	@warning_ignore("integer_division")
	for year in range(0, sim.day / Sim.DAYS_PER_YEAR + 1):
		var text := _year(sim, year) # what happened in it
		if text:
			out.append("Year %d. %s" % [year + 1, text])
	out.append(_fates(sim))
	return out


## `names` as words: "Ana, Bo and Cai".
static func list(names: Array) -> String:
	return names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


## Most of a year's dead who are named. Unit: people.
const NAMED := 6


## Who came first, and where.
static func _beginning(sim: Sim) -> String:
	var names := Lineage.founders(sim).map(func(id: int) -> String: return sim.people[id].name) # the founders
	return "%s came to a crater with an egg in it, and stayed. The land was %s." % [list(names), Data.biomes[sim.map.biome].name.to_lower()] if not names.is_empty() else "People came to a crater with an egg in it, and stayed."


## What mattered in `year`, counted from 0, or "" if nothing did.
static func _year(sim: Sim, year: int) -> String:
	var weights: Dictionary = Data.more.lineage.own.weights # event kind -> how much it matters
	var best := {} # kind -> the first such event of the year
	var dead: Array = [] # names of those who died
	var born: Array = [] # names of the children
	var came := 0 # newcomers
	for event in sim.events:
		@warning_ignore("integer_division")
		if event.day / Sim.DAYS_PER_YEAR != year or not event.notable:
			continue
		if event.kind == "death":
			dead.append("%s (%s)" % [sim.people[event.who].name, event.what])
		elif event.kind == "born":
			born.append(sim.people[event.who].name)
		came += int(event.kind == "joined")
		if weights.has(event.kind) and not best.has(event.kind) and event.kind != "born":
			best[event.kind] = event
	var told: Array = best.values() # what to tell
	told.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return weights[a.kind] > weights[b.kind] or (weights[a.kind] == weights[b.kind] and a.id < b.id))
	told = told.slice(0, A_YEAR)
	told.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	var out: Array = told.map(func(event: Dictionary) -> String: return event.text.get_slice(". ", 0).trim_suffix(".") + "." if event.kind == "feud" else event.text) # the sentences; a feud without its reasons
	if not born.is_empty():
		out.append("%s %s born." % [list(born), "was" if born.size() == 1 else "were"])
	if came:
		out.append("One newcomer was taken in." if came == 1 else "%d newcomers were taken in." % came)
	if not dead.is_empty():
		out.append("%s died." % (list(dead) if dead.size() <= NAMED + 1 else "%s and %d others" % [", ".join(dead.slice(0, NAMED)), dead.size() - NAMED]))
	return " ".join(out)


## What became of the first people, and how many live here now.
static func _fates(sim: Sim) -> String:
	var out: Array = [] # the sentences
	for id in Lineage.founders(sim):
		var p: Person = sim.people[id] # one of them
		var below := Lineage.descendants(sim, p).size() # who comes from them
		var end := "is still here, aged %d" % p.age_years # how it went
		if not p.alive:
			for event in sim.events:
				if event.kind == "death" and event.who == id:
					end = "died of %s at %d" % [event.what, p.age_years]
		elif p.gone:
			end = "left"
		out.append("%s %s%s." % [p.name, end, "" if below == 0 else ", and %d %s from them" % [below, "person descends" if below == 1 else "people descend"]])
	var now := sim.residents().size() # who lives here
	out.append("%s here now." % ("Nobody lives" if now == 0 else ("One person lives" if now == 1 else "%d people live" % now)))
	return " ".join(out)
