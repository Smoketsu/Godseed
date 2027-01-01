class_name Crews
extends RefCounted
## Crews: the player says how many people do each job, and the village chooses who, by skill, health and liking.
##
## sim.state.crews holds
##   on    true while crews are in use
##   want  job -> how many people should do it; a job that isn't here is shared out as before
##   was   person ID -> job -> the priority they had before a crew changed it
##   own   person ID -> job -> true, for priorities the player set for one person. Crews leave those alone
##   told  true once the player has heard of crews
## In every function here `sim` is the game, `p` is a person and `job` is a key of data/jobs.json.

## Village size from which the game tells the player about crews. Unit: people.
const TELLS := 20
## What a passion for the work counts for when choosing, in skill levels.
const LIKES := 4.0
## What having done it until now counts for, so that crews don't change all the time. Unit: skill levels.
const KEEPS := 2.0
## What each other crew someone is in already counts against them. Unit: skill levels.
const BUSY := 6.0
## Priority of the job for its crew. Unit: priority level.
const FIRST := 1


## Crews are off until the player turns them on.
static func start(_sim: Sim) -> Dictionary:
	return {"on": false, "want": {}, "was": {}, "own": {}, "told": false}


## The player's orders, `order`: {"do": "crews", "on": true or false} and {"do": "crew", "job": key, "count": number, or below 0 for nobody in particular}.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do not in ["crews", "crew"]:
		return false
	var mine: Dictionary = sim.state.crews # shorthand
	if order.do == "crews":
		mine.on = order.on
		mine.told = true
	elif Data.jobs.has(order.job):
		mine.want.erase(order.job)
		if order.count >= 0:
			mine.want[order.job] = mini(int(order.count), 99)
	share_out(sim)
	return true


## The player set a priority of `p` by hand for `job`, which wins over any crew.
static func by_hand(sim: Sim, p: Person, job: String) -> void:
	var own: Dictionary = sim.state.crews.own # shorthand
	own.get_or_add(p.id, {})[job] = true
	if sim.state.crews.was.has(p.id):
		sim.state.crews.was[p.id].erase(job)


## People come, go, learn and fall ill, so crews are chosen again each midnight.
static func new_day(sim: Sim) -> void:
	share_out(sim)


## Tells of crews once the village is large enough to want them.
static func alerts(sim: Sim) -> Array:
	return [["Crews can share out the work (P)", {"window": "work"}]] if not sim.state.crews.on and not sim.state.crews.told and sim.living().size() >= TELLS else []


## Gives everyone their priorities back, and then chooses the crews again.
static func share_out(sim: Sim) -> void:
	var mine: Dictionary = sim.state.crews # shorthand
	var before := {} # job -> IDs of those in its crew until now
	for id in mine.was:
		for job in mine.was[id]:
			if sim.people.has(id):
				if sim.people[id].priorities.get(job, 0) == FIRST:
					before.get_or_add(job, {})[id] = true
				sim.people[id].priorities[job] = mine.was[id][job]
	mine.was = {}
	if not mine.on:
		return
	var crews := {} # person ID -> how many crews they are in
	for job in Data.jobs:
		if not mine.want.has(job):
			continue
		var able: Array = [] # who may be chosen, as [how suitable, person]
		var left: int = mine.want[job] # places still open
		for p in sim.living():
			if mine.own.get(p.id, {}).has(job):
				left -= int(p.priorities.get(job, 0) in [1, 2]) # the player put them on it
			else:
				able.append([_suits(sim, p, job, before.get(job, {}).has(p.id)) - BUSY * crews.get(p.id, 0), p])
		able.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1].id < b[1].id))
		for pair in able:
			var p: Person = pair[1] # one of them
			mine.was.get_or_add(p.id, {})[job] = p.priorities.get(job, 0)
			var chosen: bool = left > 0 and pair[0] > -100.0 # whether they join
			p.priorities[job] = FIRST if chosen else 0
			if chosen:
				left -= 1
				crews[p.id] = crews.get(p.id, 0) + 1


## How suitable `p` is for `job`, in skill levels. `had` is whether they are in its crew already. Those who can't do it get less than -100.
static func _suits(sim: Sim, p: Person, job: String, had: bool) -> float:
	if false in Systems.ask("can_work", [sim, p, job]):
		return -1000.0
	var key: String = Data.more.skills.own.jobs.get(job, "study" if job == "study" else "") # the skill it uses
	return (Skills.level(p, key) if key else 0.0) * Losses.left(p, "work") + (LIKES if key in p.passions else 0.0) + (KEEPS if had else 0.0) - (50.0 if Body.needs_bed(p) else 0.0)


## Who is in the crew for `job`.
static func members(sim: Sim, job: String) -> Array:
	return sim.living().filter(func(p: Person) -> bool: return p.priorities.get(job, 0) in [1, 2])
