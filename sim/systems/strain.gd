class_name Strain
extends RefCounted
## Breakdowns. Someone whose mood stays very low shows it a day before they break, so that a friend, a kinder day or the miracle Calm can stop it.
## The form fits the person: they hide, wander off, eat the stores, smash something or pick a fight.
##
## p.more.strain is there while someone is under strain:
##   form    "hide", "wander", "binge", "smash" or "brawl"
##   due     tick at which they break
##   why     what weighs on them most, in words
##   broke   true once it has come
##   done    true once they have done what they broke down to do
##   tried   tick from which a friend may try again to talk to them
## In every function here `sim` is the game, `p` is a person, `q` is another and `brain` plans tasks.

## Mood below which someone starts to break. Unit: mood points.
const LOW := 15.0
## Mood above which it passes by itself. Unit: mood points.
const BETTER := 28.0
## How long it shows before it comes. Unit: days.
const WARNING := 1.0
## How long a breakdown lasts. Unit: days.
const LASTS := 0.25
## How long after one the next can start. Unit: days.
const REST := 1.0
## What the needs that move a mood are called when they are what's wrong.
const NEEDS := {"Food": "hunger", "Rest": "no sleep", "Warmth": "the cold", "Company": "being alone"}
## Which form a trait leads to.
const FORMS := {"loner": "hide", "egg_drawn": "hide", "wanderer": "wander", "night_owl": "wander", "hoarder": "binge", "survivor": "binge", "sleeps_anywhere": "binge", "hot_tempered": "brawl", "battle_scarred": "smash"}
## Opinion a friend needs to come and talk. Unit: opinion points.
const FRIEND := 10
## How far a friend comes. Unit: tiles.
const NEAR := 40.0
## How long the talk takes. Unit: seconds.
const TALK := 6.0
## Chance that a talk helps, and what each level of speech adds. Unit: share.
const HELPS := 0.4
## See HELPS. Unit: share.
const SPEECH := 0.04
## How long a friend waits after a talk that didn't help. Unit: days.
const AGAIN := 0.3
## What a talk that helps does to their mood. Unit: mood points.
const LIFT := 15.0
## Meals someone eats while breaking down. Unit: pieces.
const BINGE := 6
## Size of the bruise from a blow in a brawl. Unit: share.
const BLOW := 0.12


## Asked at each slow update of `p`: strain starts, passes, or comes to a head.
static func watch(sim: Sim, p: Person) -> void:
	var own: Dictionary = p.more.get("strain", {}) # what weighs on them
	if own.is_empty():
		if p.mood < LOW and (p.break_until == 0 or sim.tick > p.break_until + sim.ticks(REST)):
			p.more.strain = {"form": _form(sim, p), "due": sim.tick + sim.ticks(WARNING), "why": _why(sim, p), "broke": false, "done": false, "tried": 0}
			sim.note_first("strained", p, str(p.id))
	elif own.broke:
		if sim.tick >= p.break_until:
			p.more.erase("strain")
	elif p.mood > BETTER:
		p.more.erase("strain")
	elif sim.tick >= own.due and not p.fallen and not p.drafted:
		own.broke = true
		own.why = _why(sim, p)
		p.break_until = sim.tick + sim.ticks(LASTS)
		sim.note("break", p, null, "%s. What weighed on them most: %s" % [Data.more.strain.own.forms[own.form], own.why])
		sim._doer.stop(sim, p)


## The form that fits `p`: what a trait leads to, what they lack, or who they can't stand. Children only hide.
static func _form(sim: Sim, p: Person) -> String:
	if p.age_years < Government.ADULT:
		return "hide"
	for key in p.traits:
		if FORMS.has(key):
			return FORMS[key]
	if p.hunger < 0.3:
		return "binge"
	if _foe(sim, p):
		return "brawl"
	return ["hide", "wander", "smash"][sim.rng("strain").randi() % 3]


## What lowers the mood of `p` most, in words.
static func _why(sim: Sim, p: Person) -> String:
	var parts := sim.mood_parts(p) # everything that moves it
	parts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var text: String = NEEDS.get(parts[0][0], parts[0][0]) # the worst
	var named := sim.people.values().any(func(q: Person) -> bool: return text.begins_with(q.name)) or (sim.god != null and text.begins_with(sim.god.name)) # whether it starts with a name
	return text if named else text.left(1).to_lower() + text.substr(1)


## The grown person here whom `p` can stand least, or null if they get on with everyone.
static func _foe(sim: Sim, p: Person) -> Person:
	var best: Person = null # the worst so far
	for q in sim.living():
		if q != p and q.age_years >= Government.ADULT and not q.fallen and p.opinion.get(q.id, 0) < (Ties.SOUR if best == null else p.opinion.get(best.id, 0)):
			best = q
	return best


## True while `p` is breaking down.
static func broken(sim: Sim, p: Person) -> bool:
	return sim.tick < p.break_until and p.more.get("strain", {}).get("broke", false)


## Task: what a breakdown makes `p` do, or, for a friend, going to talk to someone before it comes to that.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if broken(sim, p):
		return _act(sim, p, brain)
	if p.more.has("strain") or p.fallen or p.age_years < Government.ADULT or p.hunger < 0.25 or p.warmth < 0.4 or Body.needs_bed(p):
		return {}
	for q in sim.living():
		var own: Dictionary = q.more.get("strain", {}) # what weighs on them
		if not own.is_empty() and q != p and not own.broke and sim.tick >= own.tried and p.opinion.get(q.id, 0) >= FRIEND and q.awake() and not q.drafted and not sim.held.has("talk%d" % q.id) and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < NEAR and sim.map.can_reach(p.cell, q.cell):
			return Brain.task("help", "Talking to %s" % q.name, [["meet", q.id], ["listen", q.id]], ["talk%d" % q.id])
	return {}


## Task: the form of `p`'s breakdown.
static func _act(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var own: Dictionary = p.more.strain # what weighs on them
	var alone := brain._wander(sim, p, "Wants to be left alone", 12) # what is left when the worst is over
	if own.done:
		return alone
	own.done = true
	match own.form:
		"hide", "wander":
			var from := sim.doorstep() # away from here
			var far := 14.0 if own.form == "hide" else 28.0 # how far
			var turn := sim.rng("strain").randf() * TAU # which way first
			for k in 8:
				var aim := from + Vector3i(roundi(cos(turn + k * TAU / 8.0) * far), roundi(sin(turn + k * TAU / 8.0) * far), 0) # where to go
				if WorldMap.inside(aim) and sim.can_get(p, aim):
					return Brain.task("strain", "Hiding from everyone" if own.form == "hide" else "Walking away from it all", [["go", aim], ["wait", 25]])
		"binge":
			var food := brain.food_for(sim, p) # what they fall on
			if food:
				var some := mini(BINGE, food.count - food.reserved) # how much
				return Brain.task("strain", "Eating everything in reach", [["go", food.cell], ["take", food.id, some], ["binge"]], [], [[food.id, some]])
		"smash":
			var b := brain._nearest_building(sim, p, func(one: Building) -> bool: return one.kind in ["table", "bed", "shelf", "fence", "workbench"]) # what they turn on
			if b:
				return Brain.task("strain", "Smashing things", [["near", b.cell], ["wreck", b.id]])
		"brawl":
			var q := _foe(sim, p) # whom they turn on
			if q:
				return Brain.task("strain", "Looking for a fight", [["meet", q.id], ["brawl", q.id]])
	return alone


## Step ["listen", person ID]: a friend hears them out. It may help. `step` is the step.
static func do_listen(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who is under strain
	var own: Dictionary = q.more.get("strain", {}) # what weighs on them
	if own.is_empty() or own.broke or not q.here() or WorldMap.distance(p.cell, q.cell) > 3.0:
		return Doer.FAILED
	if q.task.get("job", "") not in ["rest", "heal", "down"]: # they stay to talk
		sim._doer.stop(sim, q)
		sim._brain.begin(sim, q, Brain.task("rest", "Talking to %s" % p.name, [["wait", TALK]]))
	p.task.work += Doer.TICK
	if p.task.work < TALK:
		return Doer.RUNNING
	var words: Dictionary = Data.more.strain.own # what is said
	own.tried = sim.tick + sim.ticks(AGAIN)
	Skills.practise(sim, p, "speech", TALK * 3.0)
	p.speak(words.say[sim.rng("strain").randi() % words.say.size()], sim.tick + 45, q.id)
	if sim.rng("strain").randf() < HELPS + Skills.level(p, "speech") * SPEECH:
		q.more.erase("strain")
		q.mood = maxf(q.mood, BETTER + LIFT)
		q.remember("heard", "%s heard me out" % p.name, LIFT, sim.tick + sim.ticks(2.0))
		q.speak(words.thanks[sim.rng("strain").randi() % words.thanks.size()], sim.tick + 46, p.id)
		Ties.feel(sim, q, p, "heard")
		sim.note("talked_down", p, q)
	return Doer.DONE


## Step ["binge"]: eats what they carry, all of it.
static func do_binge(_sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	if p.task.work < 5.0:
		return Doer.RUNNING
	p.hunger = 1.0
	p.carry_kind = ""
	p.carry_count = 0
	return Doer.DONE


## Step ["wreck", building ID]: breaks a piece of furniture. It is planned again. `step` is the step.
static func do_wreck(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # what they break
	if b == null or not b.built:
		return Doer.DONE
	p.task.work += Doer.TICK
	if p.task.work < 4.0:
		return Doer.RUNNING
	sim.note("wrecked", p, null, "a " + Data.buildings[b.kind].name.to_lower())
	Giant.smash(sim, WorldMap.index(b.cell))
	return Doer.DONE


## Step ["brawl", person ID]: comes to blows with someone. `step` is the step.
static func do_brawl(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # the other one
	if not q.here() or WorldMap.distance(p.cell, q.cell) > 3.0:
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < 2.0:
		return Doer.RUNNING
	blows(sim, p, q)
	return Doer.DONE


## `p` and `q` hit each other. Nobody dies of it: the wounds are bruises.
static func blows(sim: Sim, p: Person, q: Person) -> void:
	for pair in [[p, q], [q, p]]:
		Body.hurt(sim, pair[0], "bruise", Body.pick_part(sim, ["head", "torso", "arms"]), BLOW, "")
	Ties.feel(sim, q, p, "struck")
	sim.note("brawl", p, q)


## Warns the player a day before a breakdown.
static func alerts(sim: Sim) -> Array:
	var near := sim.living().filter(func(p: Person) -> bool: return p.more.has("strain") and not p.more.strain.broke) # who is close to breaking
	if near.is_empty():
		return []
	return [["%s close to breaking down: %s. A friend can talk to them, and so can Calm" % [near[0].name + " is" if near.size() == 1 else "%s are" % sim._names(near), near[0].more.strain.why], {"person": near[0].id}]]


## Why `p` is under strain, on the Thoughts tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts" or not p.more.has("strain"):
		return []
	var own: Dictionary = p.more.strain # what weighs on them
	if own.broke:
		return [["Broke down, and %s, because of this: %s" % [Data.more.strain.own.forms[own.form], own.why], "bad"]]
	return [["Will break down in %d hours unless things get better. What weighs on them most: %s" % [maxi(1, roundi((own.due - sim.tick) / sim.day_ticks() * 24.0)), own.why], "bad"]]
