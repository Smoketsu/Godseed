class_name Teaching
extends RefCounted
## Apprentices, and lessons at a school bench. Both need the idea of teaching.
##
## Person.more.teaching holds, for those who learn from someone
##   master  ID of who they learn from, 0 for nobody
##   skill   what they learn, a key of data/more/skills.json
##   next    tick from which they go to watch again
## In every function here `sim` is the game, `p` is a person, `key` is a skill and `brain` plans tasks.

## Youngest apprentice. Unit: years.
const APPRENTICE := 10
## Youngest pupil at the school bench. Unit: years.
const PUPIL := 5
## How much better a master must be to teach someone. Unit: skill levels.
const BETTER := 3.0
## How many masters the card offers.
const OFFERS := 3
## How near their master an apprentice learns faster from their own work. Unit: tiles.
const NEAR := 8.0
## How much faster that is. Unit: multiplier.
const BESIDE := 2.0
## What watching a master at work teaches, beside doing it oneself. Unit: multiplier.
const WATCHING := 3.0
## Longest that an apprentice watches at a time. Unit: seconds.
const SITTING := 30.0
## Shortest sitting that brings them closer. Unit: seconds.
const SHORT := 3.0
## Time between sittings. Unit: days.
const APART := 0.2
## How much closer one sitting brings the two. Unit: opinion points.
const CLOSER := 1
## How long a lesson at the bench lasts. Unit: seconds.
const LESSON := 25.0
## What a lesson teaches each pupil, beside doing the thing oneself. Unit: multiplier.
const TAUGHT := 4.0
## Hours in which there are lessons. Unit: share of a day, from and to.
const HOURS := [0.35, 0.65]


## The day of the last lesson at a bench, -1 for none yet.
static func start(_sim: Sim) -> Dictionary:
	return {"day": -1}


## Who `p` learns from, or null.
static func master(sim: Sim, p: Person) -> Person:
	return sim.people.get(p.more.get("teaching", {}).get("master", 0))


## True if `q` could teach `p` skill `key`.
static func could(sim: Sim, p: Person, q: Person, key: String) -> bool:
	return Research.knows(sim, "teaching") and p != q and p.here() and q.here() and p.age_years >= APPRENTICE and q.age_years >= Government.ADULT and p.skills.has(key) and Skills.level(q, key) >= Skills.level(p, key) + BETTER


## The best teachers for `p`, as [person, skill], one for each skill, the largest difference first and then the skills they love.
static func offers(sim: Sim, p: Person) -> Array:
	var out: Array = [] # the pairs
	for key in p.skills:
		var best: Person = null # who knows most about it
		for q in sim.living():
			if could(sim, p, q, key) and (best == null or Skills.level(q, key) > Skills.level(best, key)):
				best = q
		if best:
			out.append([best, key])
	var gain := func(pair: Array) -> float: return (Skills.level(pair[0], pair[1]) - Skills.level(p, pair[1])) * (2.0 if pair[1] in p.passions else 1.0) # how much there is to learn
	out.sort_custom(func(a: Array, b: Array) -> bool: return gain.call(a) > gain.call(b))
	return out.slice(0, OFFERS)


## The player's choice of a master: `order` is {"do": "apprentice", "person": ID, "master": ID or 0 for none, "skill": key}.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "apprentice":
		return false
	var p: Person = sim.people.get(order.person) # who learns
	var q: Person = sim.people.get(order.master) # from whom
	if p and order.master == 0:
		p.more.erase("teaching")
	elif p and q and could(sim, p, q, order.skill):
		p.more.teaching = {"master": q.id, "skill": order.skill, "next": sim.tick}
		sim.note("apprenticed", p, q, Data.more.skills.own.skills[order.skill].name.to_lower())
	return true


## Ends what is over: the master is gone, or has nothing left to teach.
static func new_day(sim: Sim) -> void:
	for p in sim.living():
		var q := master(sim, p) # who they learn from
		if p.more.has("teaching") and (q == null or not q.alive or q.gone):
			p.more.erase("teaching")
		elif q and Skills.level(p, p.more.teaching.skill) >= Skills.level(q, p.more.teaching.skill) - 1.0:
			sim.note("learned", p, q, Data.more.skills.own.skills[p.more.teaching.skill].name.to_lower())
			p.more.erase("teaching")


## How much faster `p` learns `key` from their own work, because their master is beside them.
static func beside(sim: Sim, p: Person, key: String) -> float:
	if p.more.get("teaching", {}).get("skill", "") != key:
		return 1.0
	var q := master(sim, p) # who they learn from
	return BESIDE if q and q.here() and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) <= NEAR else 1.0


## True if `q`'s task has a step that uses skill `key`.
static func at_it(q: Person, key: String) -> bool:
	return q.here() and not q.fallen and not q.task.is_empty() and q.task.steps.any(func(step: Array) -> bool: return Data.more.skills.own.steps.get(step[0], "") == key)


## Task: watch the master at work, give the day's lesson, or go to it. Empty if none of them is due.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if p is God or p.drafted or p.age_years < PUPIL or not Research.knows(sim, "teaching"):
		return {}
	var mine: Dictionary = p.more.get("teaching", {}) # shorthand
	if not mine.is_empty() and sim.tick >= mine.next:
		var q := master(sim, p) # whom they watch
		if q and at_it(q, mine.skill) and sim.can_get(p, q.cell):
			mine.next = sim.tick + sim.ticks(APART)
			return Brain.task("learn", "Learning from %s" % q.name, [["meet", q.id], ["watch", q.id]])
	if sim.day_time < HOURS[0] or sim.day_time > HOURS[1] or sim.state.teaching.day == sim.day and p.age_years >= Government.ADULT:
		return {}
	if p.age_years < Government.ADULT:
		for q in sim.living():
			if q.task.get("job", "") == "teach" and q.task.steps[1][1] != 0 and p.more.get("schooled", -1) != sim.day and sim.can_get(p, q.cell):
				return Brain.task("learn", "Going to the lesson", [["meet", q.id], ["lesson", q.id]])
		return {}
	if p.priorities.get("study", 0) == 0 or teacher(sim) != p:
		return {}
	var b := brain._nearest_building(sim, p, func(one: Building) -> bool: return one.kind == "school_bench" and one.built and not one.removing and not sim.held.has("b%d" % one.id)) # where
	return {} if b == null else Brain.task("teach", "Giving a lesson", [["near", b.cell], ["teach", b.id]], ["b%d" % b.id])


## Children old enough for lessons.
static func pupils(sim: Sim) -> Array:
	return sim.living().filter(func(q: Person) -> bool: return q.age_years >= PUPIL and q.age_years < Government.ADULT and not q.fallen)


## Who gives today's lesson: whoever here knows any one thing best. Null if there are no children.
static func teacher(sim: Sim) -> Person:
	if pupils(sim).is_empty():
		return null
	var able := sim.living().filter(func(q: Person) -> bool: return q.age_years >= Government.ADULT and not q.fallen and not q.drafted and not q.skills.is_empty() and q.priorities.get("study", 0) > 0 and not Body.needs_bed(q)) # who could
	return able.reduce(func(best: Person, q: Person) -> Person: return q if best == null or Skills.level(q, Skills.ranked(q)[0]) > Skills.level(best, Skills.ranked(best)[0]) else best, null)


## Step ["watch", ID]: stays by their master while they work, and learns. `step` is the step.
static func do_watch(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people.get(step[1]) # whom they watch
	var key: String = p.more.get("teaching", {}).get("skill", "") # what they learn
	if q == null or key == "" or not at_it(q, key) or p.task.work >= SITTING:
		if q and key != "" and p.task.work > SHORT:
			Ties.warm_to(p, q, CLOSER)
			Ties.warm_to(q, p, CLOSER)
		return Doer.DONE
	p.task.work += Doer.TICK
	if q.cell.z != p.cell.z or WorldMap.distance(p.cell, q.cell) > 2.5:
		sim._doer._walk(sim, p, ["near", q.cell])
	elif Skills.in_use(q) == key:
		Skills.practise(sim, p, key, Doer.TICK * WATCHING * Lives.wise(q))
	return Doer.RUNNING


## Step ["teach", building ID]: gives a lesson at the school bench. `step` is the step.
static func do_teach(sim: Sim, p: Person, step: Array) -> int:
	if not sim.buildings.has(step[1]):
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < LESSON * 2.0: # pupils need time to come
		return Doer.RUNNING
	sim.state.teaching.day = sim.day
	return Doer.DONE


## Step ["lesson", ID]: listens, and learns what the teacher knows best. `step` is the step.
static func do_lesson(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people.get(step[1]) # who teaches
	if q == null or q.task.get("job", "") != "teach":
		return Doer.DONE
	p.task.work += Doer.TICK
	Skills.practise(sim, p, Skills.ranked(q)[0], Doer.TICK * TAUGHT * Lives.wise(q))
	if p.task.work < LESSON:
		return Doer.RUNNING
	p.more.schooled = sim.day
	p.remember("lesson", "Had a lesson", 3, sim.tick + sim.ticks(0.5))
	return Doer.DONE


## Who they learn from and who learns from them, on the Work tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "work":
		return []
	var out: Array = [] # the lines
	if master(sim, p):
		out.append(["Learns %s from %s" % [Data.more.skills.own.skills[p.more.teaching.skill].name.to_lower(), master(sim, p).name], "good"])
	for q in sim.living():
		if master(sim, q) == p:
			out.append(["Teaches %s %s" % [q.name, Data.more.skills.own.skills[q.more.teaching.skill].name.to_lower()], "plain"])
	return out


## Lets the player choose a master, on the Work tab. `tab` is the open tab.
static func person_buttons(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "work" or not Research.knows(sim, "teaching"):
		return []
	if master(sim, p):
		return [["Stop learning", {"do": "apprentice", "person": p.id, "master": 0, "skill": ""}, "They no longer go to watch %s" % master(sim, p).name]]
	return offers(sim, p).map(func(pair: Array) -> Array:
		var skill: String = Data.more.skills.own.skills[pair[1]].name.to_lower() # what they would learn
		return ["Learn %s from %s" % [skill, pair[0].name], {"do": "apprentice", "person": p.id, "master": pair[0].id, "skill": pair[1]}, "%s has skill %d, %s %d. They watch %s at work a few times a day and learn faster beside them" % [pair[0].name, int(Skills.level(pair[0], pair[1])), p.name, int(Skills.level(p, pair[1])), pair[0].name]])
