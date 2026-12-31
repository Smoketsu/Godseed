class_name Skills
extends RefCounted
## What people are good at. Levels run from 0 to 20, rise with use and fade slowly without it. A passion for something doubles how fast it is learned.
## In every function here `sim` is the game, `p` is a person and `key` is a skill in data/more/skills.json.
## Its "steps" say which skill each step of work practises; a new system adds its own steps there.

## Highest level.
const TOP := 20.0
## Level at which work goes at its plain pace, and what someone nobody knows anything about is taken to have.
const PLAIN := 5.0
## Extra pace for each level above PLAIN, and less for each below. Unit: share.
const PACE := 0.05
## Days without use before a skill starts to fade. Unit: days.
const KEPT := 5
## Levels that get a line in the chronicle.
const MASTERIES := {8: "skilled", 14: "expert", 19: "a master"}


## Everyone in a save from before skills gets theirs.
static func start(sim: Sim) -> Dictionary:
	for p in sim.people.values():
		give(p)
	return {}


## Gives `p` the skills and passions that their past and age suggest. The same person always gets the same ones.
static func give(p: Person) -> void:
	if not p.skills.is_empty():
		return
	var stream := RandomNumberGenerator.new() # random numbers of their own, so nobody else's luck changes
	stream.seed = hash([p.id, p.name, p.bio])
	var own: Dictionary = Data.more.skills.own # the skills
	var pasts: Array = Data.people.pasts.filter(func(past: Dictionary) -> bool: return past.bio == p.bio) # what they did before
	for key in own.skills:
		p.skills[key] = {"level": stream.randf_range(0.0, 1.0) if p.age_years < 14 else stream.randf_range(0.5, 6.0), "used": 0}
	for past in pasts:
		for job in past.priorities:
			if own.jobs.has(job):
				p.skills[own.jobs[job]].level += 4.0
		for key in past.get("skills", {}):
			p.skills[key].level += past.skills[key]
	var likes: Array = own.skills.keys() # what they might have a passion for
	for k in stream.randi_range(1, 2):
		p.passions.append(likes.pop_at(stream.randi() % likes.size()))


## How good `p` is at `key` (building, crafting, farming, gathering, cooking, medicine, study, fighting, speech or godcare), from 0 to 20.
static func level(p: Person, key: String) -> float:
	return p.skills[key].level if p.skills.has(key) else PLAIN


## `p` uses skill `key` for `seconds` and gets better at it.
static func practise(sim: Sim, p: Person, key: String, seconds: float) -> void:
	if not p.skills.has(key):
		return
	var skill: Dictionary = p.skills[key] # what they know
	var before: float = skill.level # level until now
	skill.used = sim.day
	skill.level = minf(TOP, before + seconds / 60.0 * sim.tune.skill_rate * Miracles.learns(p) * Trials.share(p, "learn") * Teaching.beside(sim, p, key) * (2.0 if key in p.passions else 1.0) * (1.0 - before / (TOP + 1.0)))
	for mark in MASTERIES:
		if before < mark and skill.level >= mark:
			sim.note("skilled", p, null, "%s at %s" % [MASTERIES[mark], Data.more.skills.own.skills[key].name.to_lower()])


## The skill that `p`'s work uses now, or "".
static func in_use(p: Person) -> String:
	return "" if p.task.is_empty() else Data.more.skills.own.steps.get(p.task.steps[p.task.at][0], "")


## Skilled people work faster.
static func pace(_sim: Sim, p: Person) -> float:
	var key := in_use(p) # the skill that counts
	return 1.0 if key == "" else 1.0 + (level(p, key) - PLAIN) * PACE


## What nobody has used for days fades, down to a level that isn't forgotten.
static func new_day(sim: Sim) -> void:
	for p in sim.residents():
		for key in p.skills:
			if p.skills[key].level > PLAIN and sim.day - p.skills[key].used > KEPT:
				p.skills[key].level = maxf(PLAIN, p.skills[key].level - sim.tune.skill_fade)


## `p`'s skills in order, best first.
static func ranked(p: Person) -> Array:
	var keys: Array = p.skills.keys() # all ten
	keys.sort_custom(func(a: String, b: String) -> bool: return level(p, a) > level(p, b))
	return keys


## The best skills and the passions of `p`, for the Work tab of their card. `tab` is the open tab.
static func person_lines(_sim: Sim, p: Person, tab: String) -> Array:
	if tab != "work" or p.skills.is_empty():
		return []
	var out: Array = [["Skills", "title"]] # the lines
	for key in ranked(p):
		out.append(["%d  %s%s" % [int(level(p, key)), Data.more.skills.own.skills[key].name, ", a passion" if key in p.passions else ""], "good" if key in p.passions else "plain" if level(p, key) >= PLAIN else "quiet"])
	return out
