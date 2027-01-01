class_name Feuds
extends RefCounted
## Feuds. When two people have done each other enough harm, or one killed somebody the other loved, it becomes a feud, and their families join.
## A child inherits half of it. A leader, a shared danger or a wake can end it.
##
## sim.state.feuds.list holds one entry for each:
##   a, b   person IDs on each side
##   from   the two who began it, one of each side
##   why    what began it, in words
##   day    when it began
## In every function here `sim` is the game, `p` and `q` are people and `feud` is an entry of that list.

## Opinion below which bad blood may become a feud. Unit: opinion points.
const BLOOD := -20
## Chance that it does, on any one day. Unit: share.
const STARTS := 0.2
## Wrongs that may start one at once, keys of the ties: hidden food, the last meal taken, a blow, a parting. A theft or a blow is enough between people who aren't friends.
const WRONGS := ["hoard", "last_food", "struck", "parted"]
## Chance that one of them does, if it leaves them disliking each other. Unit: share.
const SPARK := 0.3
## Most feuds at once. Unit: feuds.
const MOST := 3
## Opinion below which killing someone's dear one doesn't matter to them. Unit: opinion points.
const LOVED := 30
## Chance in a day that the two sides clash, and that a clash comes to blows. Unit: share.
const CLASH := 0.25
## See CLASH. Unit: share.
const BLOWS := 0.3
## How near they must be for it. Unit: tiles.
const NEAR := 25.0
## Chance in a day that a leader who takes no side ends it, and what each level of speech adds. Unit: share.
const LEADER := 0.02
## See LEADER. Unit: share.
const SPEECH := 0.008
## Chance that getting through a danger or a death together ends it. Unit: share.
const TOGETHER := 0.35
## Opinion the two sides have of each other at least, once it is over. Unit: opinion points.
const TRUCE := -10
## Kin who join in.
const CLOSE := ["partner", "parent", "child", "sibling"]


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"list": []}


## The feud between `p` and `q`, or empty.
static func between(sim: Sim, p: Person, q: Person) -> Dictionary:
	for feud in sim.state.feuds.list:
		if (p.id in feud.a and q.id in feud.b) or (p.id in feud.b and q.id in feud.a):
			return feud
	return {}


## `p` and those of their close family who live here, as IDs.
static func _side(sim: Sim, p: Person) -> Array:
	return [p.id] + p.kin.keys().filter(func(id: int) -> bool: return p.kin[id] in CLOSE and sim.people.has(id) and sim.people[id].alive and not sim.people[id].gone)


## `p` and `q` are at feud from now on, because of `why`. Kin of both stay out of it. With `kin` true they may be kin themselves, and are alone in it.
static func begin(sim: Sim, p: Person, q: Person, why: String, kin: bool = false) -> void:
	var list: Array = sim.state.feuds.list # shorthand
	if list.size() >= MOST or (p.kin.has(q.id) and not kin) or not between(sim, p, q).is_empty() or not q.alive or q.gone:
		return
	var a := [p.id] if kin else _side(sim, p) # one side
	var b := [q.id] if kin else _side(sim, q) # the other
	var both := a.filter(func(id: int) -> bool: return id in b) # those who belong to both
	a = a.filter(func(id: int) -> bool: return id not in both)
	b = b.filter(func(id: int) -> bool: return id not in both)
	list.append({"a": a, "b": b, "from": [p.id, q.id], "why": why, "day": sim.day})
	for one in a:
		for other in b:
			Ties.feel(sim, sim.people[one], sim.people[other], "feud", true)
			Ties.feel(sim, sim.people[other], sim.people[one], "feud", true)
	sim.note("feud", p, q, why)


## `feud` is over. `how` says what ended it, in words.
static func end(sim: Sim, feud: Dictionary, how: String) -> void:
	sim.state.feuds.list.erase(feud)
	for pair in [[feud.a, feud.b], [feud.b, feud.a]]:
		for one in pair[0]:
			var p: Person = sim.people[one] # someone on one side
			p.ties = p.ties.filter(func(tie: Dictionary) -> bool: return tie.key != "feud" or tie.who not in pair[1])
			for other in pair[1]:
				p.opinion[other] = maxi(TRUCE, p.opinion.get(other, 0))
	sim.note("feud_over", sim.people[feud.from[0]], sim.people[feud.from[1]], how)


## People on side `ids` who are here now.
static func _here(sim: Sim, ids: Array) -> Array:
	return ids.map(func(id: int) -> Person: return sim.people[id]).filter(func(p: Person) -> bool: return p.here())


## Each day bad blood may become a feud, the sides may clash, and a leader may settle it.
static func new_day(sim: Sim) -> void:
	var stream := sim.rng("feuds") # random numbers for feuds
	for feud in sim.state.feuds.list.duplicate():
		if [feud.a, feud.b].any(func(ids: Array) -> bool: return not ids.any(func(id: int) -> bool: return sim.people[id].alive and not sim.people[id].gone)):
			sim.state.feuds.list.erase(feud) # nobody is left to hate
			continue
		var lead := Government.leader(sim) # who could settle it
		if lead and lead.id not in feud.a and lead.id not in feud.b and stream.randf() < LEADER + Skills.level(lead, "speech") * SPEECH:
			end(sim, feud, "%s made them shake hands" % lead.name)
			continue
		if stream.randf() < CLASH:
			_clash(sim, feud, stream)
	if sim.state.feuds.list.size() >= MOST:
		return
	for p in Government.adults(sim):
		for q in Government.adults(sim):
			var tie := Ties.reason(p, q, false) # what they hold against them
			if p != q and p.opinion.get(q.id, 0) <= BLOOD and not tie.is_empty() and not tie.key.begins_with("road_") and tie.key != "feud" and between(sim, p, q).is_empty() and stream.randf() < STARTS:
				begin(sim, p, q, _said(tie))
				return


## What `tie`, a reason somebody has, says in the words of someone else.
static func _said(tie: Dictionary) -> String:
	var text := Ties.words(tie) # in their own words
	return text.left(1).to_lower() + text.substr(1).replace(" me", " them").replace(" my ", " their ").replace(" us", " everyone")


## `q` has wronged `p`, and `tie` is what `p` holds against them. Between people who don't like each other that may be enough.
static func wronged(sim: Sim, p: Person, q: Person, tie: Dictionary) -> void:
	if tie.key in WRONGS and p.opinion.get(q.id, 0) < 0 and p.age_years >= Government.ADULT and q.age_years >= Government.ADULT and not q is Creature and not q is God and sim.rng("feuds").randf() < SPARK:
		begin(sim, p, q, _said(tie))


## Two grown people from the two sides of `feud` meet and have words, or worse. `stream` gives the random numbers.
static func _clash(sim: Sim, feud: Dictionary, stream: RandomNumberGenerator) -> void:
	for p in _here(sim, feud.a):
		for q in _here(sim, feud.b):
			if [p, q].all(func(r: Person) -> bool: return r.age_years >= Government.ADULT and r.awake() and not r.fallen and not r.drafted) and p.cell.z == q.cell.z and WorldMap.distance(p.cell, q.cell) < NEAR:
				if stream.randf() < BLOWS:
					Strain.blows(sim, p, q)
				else:
					Ties.quarrel(sim, p, q)
				return


## `group` got through something together, and `key` (a key of data/ties.json) says what. That may end a feud among them.
static func together(sim: Sim, group: Array, key: String) -> void:
	var ids := group.map(func(p: Person) -> int: return p.id) # who was there
	for feud in sim.state.feuds.list.duplicate():
		if feud.from.all(func(id: int) -> bool: return id in ids) and sim.rng("feuds").randf() < TOGETHER:
			end(sim, feud, "after %s, it seemed small" % Data.ties[key].text)


## A child born into a feud is on its parents' side, and thinks half as badly of the other. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind != "born":
		return
	var baby: Person = sim.people[event.who] # the child
	for feud in sim.state.feuds.list:
		for pair in [[feud.a, feud.b], [feud.b, feud.a]]:
			var parents: Array = pair[0].filter(func(id: int) -> bool: return baby.kin.get(id, "") == "child") # those on this side
			if parents.is_empty() or baby.id in feud.a or baby.id in feud.b or pair[1].any(func(id: int) -> bool: return baby.kin.has(id)):
				continue
			pair[0].append(baby.id)
			for other in pair[1]:
				@warning_ignore("integer_division")
				baby.opinion[other] = sim.people[parents[0]].opinion.get(other, 0) / 2


## Which feuds `p` is in, with whom and why, on the Ties tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab == "ties":
		for feud in sim.state.feuds.list:
			for pair in [[feud.a, 1, 0], [feud.b, 0, 1]]:
				if p.id in pair[0]:
					out.append(["At feud with %s and theirs since %s. %s began it: %s" % [sim.people[feud.from[pair[1]]].name, Sim.date(feud.day).to_lower(), sim.people[feud.from[0]].name + "'s quarrel with " + sim.people[feud.from[1]].name, feud.why], "bad"])
	return out


## Tells the player who is at feud.
static func alerts(sim: Sim) -> Array:
	return sim.state.feuds.list.map(func(feud: Dictionary) -> Array: return ["%s and %s are at feud, with their families. Their Relationships tab says why" % [sim.people[feud.from[0]].name, sim.people[feud.from[1]].name], {"person": feud.from[0]}])
