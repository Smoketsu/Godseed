class_name Lives
extends RefCounted
## Growing up and growing old. Children follow the grown-ups they like and copy their work, and at sixteen take a trade and a habit from whoever they
## watched most. From fifty-five people slow down, teach better, name who gets their heirloom and try to end a quarrel.
## Ageing itself, births and deaths are in Families.
##
## Person.more.lives holds, for those who have any of it
##   seen   for children: person ID -> skill -> seconds they watched them use it
##   next   tick from which they go to follow someone again, or to make peace
##   from   ID of who they took after when they grew up, 0 for nobody
##   trade  the skill they took up then, a key of data/more/skills.json, or ""
##   habit  the trait they took on then, or ""
##   peace  for the old: ID of whoever they want to make peace with, 0 for nobody
## In every function here `sim` is the game, and `p` and `q` are people.

## Youngest that follows the grown-ups around. Unit: years.
const FOLLOWS := 3
## How near a child must be to see what someone does. Unit: tiles.
const NEAR := 6.0
## How far a child goes to follow someone. Unit: tiles.
const FAR := 25.0
## How long a child follows at a time. Unit: seconds.
const STAYS := 20.0
## Time between a child's follows, and between an old one's tries at peace. Unit: days.
const APART := [0.3, 1.0]
## What a child learns from copying, beside doing it. Unit: multiplier.
const COPIES := 1.0
## Skills nobody lets a child copy.
const KEPT_FROM := ["fighting"]
## Opinion a child needs of someone to follow them. Unit: opinion points.
const LIKES := 0
## Level in their trade that a grown child has at least. Unit: skill levels.
const KNOWS := 4.0
## Work priority their trade gets, unless it has a better one. Unit: priority level.
const TAKES_UP := 2
## What each year past Families.OLD takes from pace, and the least that is left. Unit: share.
const SLOWS := [0.015, 0.6]
## What each of those years adds to their teaching, and the most it can add. Unit: share.
const WISER := [0.03, 0.5]
## How much better both think of each other after one talk. Unit: opinion points.
const SOFTER := 12
## Chance that one talk ends a feud. Unit: share.
const ENDS := 0.35


## What this system keeps about `p`.
static func mine(p: Person) -> Dictionary:
	if not p.more.has("lives"):
		p.more.lives = {"seen": {}, "next": 0, "from": 0, "trade": "", "habit": "", "peace": 0}
	return p.more.lives


## How fast `p` walks and works for their age, as a multiplier.
static func spry(p: Person) -> float:
	return 1.0 if p is God else clampf(1.0 - (p.age_years - Families.OLD) * SLOWS[0], SLOWS[1], 1.0)


## How well `p` teaches for their age, as a multiplier.
static func wise(p: Person) -> float:
	return 1.0 + clampf((p.age_years - Families.OLD) * WISER[0], 0.0, WISER[1])


## The old work more slowly.
static func pace(_sim: Sim, p: Person) -> float:
	return spry(p)


## Children remember who they saw at what work.
static func update(sim: Sim) -> void:
	var busy := [] # [person, skill] for each grown-up at work
	for q in sim.living():
		var key := Skills.in_use(q) # what they do
		if key != "" and key not in KEPT_FROM and q.age_years >= Government.ADULT:
			busy.append([q, key])
	if busy.is_empty():
		return
	for p in sim.living():
		if p.age_years < FOLLOWS or p.age_years >= Government.ADULT or not p.awake():
			continue
		for pair in busy:
			if pair[0].cell.z == p.cell.z and WorldMap.distance(p.cell, pair[0].cell) <= NEAR:
				var seen: Dictionary = mine(p).seen.get_or_add(pair[0].id, {}) # what they saw this one do
				seen[pair[1]] = seen.get(pair[1], 0.0) + Sim.SLOW * Doer.TICK


## Who `p` would follow now: whoever they like best of those at work nearby, or null.
static func _model(sim: Sim, p: Person) -> Person:
	var best: Person = null # the best so far
	for q in sim.living():
		var key := Skills.in_use(q) # what they do
		if q.age_years < Government.ADULT or key == "" or key in KEPT_FROM or q.cell.z != p.cell.z or WorldMap.distance(p.cell, q.cell) > FAR:
			continue
		if p.opinion.get(q.id, 0) >= (p.opinion.get(best.id, 0) + 1 if best else LIKES) and sim.can_get(p, q.cell):
			best = q
	return best


## Task: a child goes along with someone at work, or an old one goes to make peace. Empty if neither is due. `_brain` isn't needed.
static func urgent(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	if p is God or p.drafted or p.fallen or sim.is_night() or (p.age_years < FOLLOWS or p.age_years >= Government.ADULT) and p.age_years < Families.OLD:
		return {}
	var own := mine(p) # shorthand
	if sim.tick < own.next:
		return {}
	if p.age_years < Government.ADULT:
		own.next = sim.tick + sim.ticks(APART[0])
		var q := _model(sim, p) # whom they follow
		return Brain.task("learn", "Copying %s" % q.name, [["meet", q.id], ["copy", q.id]]) if q else {}
	var foe: Person = sim.people.get(own.peace) # whom they want to make peace with
	if foe == null or not foe.awake() or foe.fallen or not sim.can_get(p, foe.cell):
		return {}
	own.next = sim.tick + sim.ticks(APART[1])
	return Brain.task("talk", "Making peace with %s" % foe.name, [["meet", foe.id], ["settle", foe.id]])


## Step ["copy", ID]: stays near them while they work, and does as they do. `step` is the step.
static func do_copy(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people.get(step[1]) # whom they copy
	p.task.work += Doer.TICK
	if q == null or not q.here() or q.cell.z != p.cell.z or p.task.work >= STAYS:
		if q and p.task.work >= STAYS:
			Ties.warm_to(p, q, 1)
			Ties.warm_to(q, p, 1)
		return Doer.DONE
	if WorldMap.distance(p.cell, q.cell) > 2.5:
		sim._doer._walk(sim, p, ["near", q.cell])
	elif Skills.in_use(q) not in KEPT_FROM + [""]:
		Skills.practise(sim, p, Skills.in_use(q), Doer.TICK * COPIES)
	return Doer.RUNNING


## Step ["settle", ID]: an old one says they are sorry. It may take more than one visit. `step` is the step.
static func do_settle(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people.get(step[1]) # to whom
	if q == null or not q.here():
		return Doer.FAILED
	var said: Array = Data.more.lives.own.peace # what they may say
	p.speak(said[sim.rng("lives").randi() % said.size()], sim.tick + 45, q.id)
	Ties.warm_to(p, q, SOFTER)
	Ties.warm_to(q, p, SOFTER)
	var feud := Feuds.between(sim, p, q) # what there is between them
	if not feud.is_empty():
		if sim.rng("lives").randf() >= ENDS:
			return Doer.DONE
		Feuds.end(sim, feud, "%s wanted it settled while there was time" % p.name)
	elif Ties.sour(p, q) or Ties.sour(q, p):
		return Doer.DONE
	mine(p).peace = 0
	sim.note("made_peace", p, q)
	return Doer.DONE


## The old put their affairs in order: who gets their heirloom, and whom they want to make peace with.
static func new_season(sim: Sim) -> void:
	for p in sim.living():
		if p.age_years < Families.OLD:
			continue
		for one in Heirlooms.list(sim).values():
			if one.owner == p.id and one.place == "" and Heirlooms.named(sim, one) == null:
				var heir := Heirlooms._heir(sim, p, Data.items[one.kind].slot, false) # who should have it
				if heir:
					one.heir = heir.id
					sim.note("heir_named", p, heir, one.name)
		var foe: Person = sim.people.get(mine(p).peace) # whom they have in mind
		if foe and foe.alive and not foe.gone:
			continue
		mine(p).peace = 0
		for q in sim.living():
			if q != p and q.age_years >= Government.ADULT and p.opinion.get(q.id, 0) < mini(Ties.SOUR, p.opinion.get(mine(p).peace, 0)) + 1:
				mine(p).peace = q.id


## `p` has turned sixteen: they take up the trade they saw most of, from whoever they watched most, and one of that person's habits.
static func grown(sim: Sim, p: Person) -> void:
	var own := mine(p) # shorthand
	var total := func(id: int) -> float: return own.seen[id].values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) # seconds they watched someone
	for id in own.seen:
		if sim.people.has(id) and (own.from == 0 or total.call(id) > total.call(own.from)):
			own.from = id
	p.lines = Data.more.lives.own.lines.duplicate()
	p.urgent = Data.more.lives.own.urgent.duplicate()
	for key in p.traits:
		p.lines.append_array(Data.traits[key].lines)
	if own.from == 0:
		own.seen = {}
		return
	var q: Person = sim.people[own.from] # who they take after
	for key in own.seen[own.from]:
		if own.trade == "" or own.seen[own.from][key] > own.seen[own.from][own.trade]:
			own.trade = key
	own.seen = {}
	p.skills[own.trade].level = maxf(KNOWS, p.skills[own.trade].level)
	p.skills[own.trade].used = sim.day
	var jobs: Dictionary = Data.more.skills.own.jobs # job -> skill
	for job in Data.jobs: # a job without an entry has the name of its skill, or none
		if jobs.get(job, job) == own.trade and p.priorities.get(job, 0) != 0:
			p.priorities[job] = mini(TAKES_UP, p.priorities[job])
	p.lines.append(Data.more.lives.own.trades[own.trade])
	var habits: Array = q.traits.filter(func(key: String) -> bool: return key not in p.traits and Data.traits[key].get("kind", "") != "event" and not Founding.CLASHES.any(func(pair: Array) -> bool: return key in pair and p.traits.any(func(had: String) -> bool: return had != key and had in pair))) # what they could pick up
	if not habits.is_empty() and p.traits.size() < Founding.TRAITS + 1:
		own.habit = habits[sim.rng("lives").randi() % habits.size()]
		p.traits.append(own.habit)
		p.trait_at[own.habit] = sim.tick
		p.lines.append_array(Data.traits[own.habit].lines)
	p.bio = "%s Learned %s from %s." % [p.bio, Data.more.skills.own.skills[own.trade].name.to_lower(), q.name]
	sim.note("took_up", p, q, Data.more.skills.own.skills[own.trade].name.to_lower())


## Whom they took after, or whom they watch, and what the old still want to settle. `tab` is the open tab of the card of `p`.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var own: Dictionary = p.more.get("lives", {}) # shorthand
	var out: Array = [] # the lines
	var skills: Dictionary = Data.more.skills.own.skills # for their names
	if tab == "work" and own.get("from", 0):
		out.append(["Took up %s from %s" % [skills[own.trade].name.to_lower(), sim.people[own.from].name], "good"])
	if tab == "thoughts" and own.get("habit", ""):
		out.append(["%s, like %s" % [Data.traits[own.habit].name, sim.people[own.from].name], "plain"])
	if tab == "work" and p.age_years < Government.ADULT and own.get("seen", {}):
		var most: Array = [0, "", 0.0] # who they watched most at one thing: [ID, skill, seconds]
		for id in own.seen:
			for key in own.seen[id]:
				if own.seen[id][key] > most[2]:
					most = [id, key, own.seen[id][key]]
		if sim.people.has(most[0]):
			out.append(["Mostly watches %s at %s" % [sim.people[most[0]].name, skills[most[1]].name.to_lower()], "plain"])
	if tab == "work" and p.age_years > Families.OLD:
		out.append(["Slower with age: %d%% pace. Teaches %d%% better" % [roundi(spry(p) * 100), roundi(wise(p) * 100 - 100)], "quiet"])
	if tab == "ties" and sim.people.has(own.get("peace", 0)):
		out.append(["Wants to make peace with %s" % sim.people[own.peace].name, "plain"])
	if tab == "gear":
		for one in Heirlooms.list(sim).values():
			if one.owner == p.id and Heirlooms.named(sim, one):
				out.append(["%s goes to %s one day" % [one.name, Heirlooms.named(sim, one).name], "quiet"])
	return out
