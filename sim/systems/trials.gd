class_name Trials
extends RefCounted
## Traits that change numbers. Quick study, Warm-hearted and Frail come at birth; Survivor, Battle-scarred, Hollow, Godtouched and Butcher from what
## someone lived through. Friends make the bad ones less likely, and nobody has more than MOST traits in all.
##
## p.more.trials holds
##   starved  days without any food in the belly, until they eat well again
##   beaten   true from falling in a fight until they get up
##   dark     dark acts they have carried out
##   job      the job they did most yesterday, and same: for how many days running
##   did      how often they were seen at each job today, job -> times
##   why      why they have each trait that something gave them, trait -> words
## In every function here `sim` is the game and `p` is a person.

## Most traits one person has. Unit: traits.
const MOST := 6
## The three.
const GIFTS := ["quick_study", "warm_hearted", "frail"]
## Chance that someone is born with one of the three. Unit: share.
const BORN := 0.3
## Days of hunger that make a survivor. Unit: days.
const STARVED := 0.4
## Dark acts that make a butcher. Unit: acts.
const DARK := 2
## Chance that a loss leaves someone hollow, and what each friend takes off it. Unit: share.
const HOLLOW := 0.6
## See HOLLOW. Unit: share.
const FRIENDS := 0.12
## Opinion that makes a friend here. Unit: opinion points.
const FOND := 25
## Days of the same work that bore a quick study. Unit: days.
const BORED := 4
## Devotion below which someone distrusts the godtouched. Unit: share.
const DOUBTS := 0.35


## What this system knows about `p`.
static func mine(p: Person) -> Dictionary:
	if not p.more.has("trials"):
		p.more.trials = {"starved": 0.0, "beaten": false, "dark": 0, "job": "", "same": 0, "did": {}, "why": {}}
	return p.more.trials


## Someone new may have been born with one of the three, in place of the last of `traits`.
static func born(sim: Sim, traits: Array) -> void:
	var stream := sim.rng("trials") # random numbers for this
	if stream.randf() < BORN:
		traits[-1] = GIFTS[stream.randi() % GIFTS.size()]


## `p` has trait `key` from now on, because of `why`.
static func gain(sim: Sim, p: Person, key: String, why: String) -> void:
	if Traits.has(p, key) or p.traits.size() >= MOST:
		return
	p.traits.append(key)
	p.lines.append_array(Data.traits[key].lines)
	mine(p).why[key] = why
	sim.note("changed", p, null, "%s: %s" % [Data.traits[key].name, why])


## True if nothing in a fight makes `p` run.
static func steady(p: Person) -> bool:
	return Traits.has(p, "battle_scarred") or Traits.has(p, "butcher")


## How fast `p` learns, grows hungry, is hurt, warms to people and rests, by `what`: "learn", "hunger", "hurt", "warm" or "sleep". A multiplier.
static func share(p: Person, what: String) -> float:
	var out := 1.0 # the multiplier
	for key in p.traits:
		out *= Data.traits[key].get("shares", {}).get(what, 1.0)
	return out


## Hunger is counted, and what people do.
static func update(sim: Sim) -> void:
	for p in sim.living():
		var own := mine(p) # what is known of them
		if p.hunger <= 0.0:
			own.starved += Sim.SLOW / sim.day_ticks()
		elif p.hunger > 0.5 and own.starved > 0.0:
			if own.starved >= STARVED:
				gain(sim, p, "survivor", "they lived through having nothing to eat")
			own.starved = 0.0
		if own.beaten and not p.fallen:
			own.beaten = false
			gain(sim, p, "battle_scarred", "they nearly died in a fight")
		var job: String = p.task.get("job", "") # what they are at
		if Data.jobs.has(job):
			own.did[job] = own.did.get(job, 0) + 1


## What someone did most today is compared with yesterday, and the godtouched keep their faith.
static func new_day(sim: Sim) -> void:
	for p in sim.living():
		var own := mine(p) # what is known of them
		var most := "" # the job they did most
		for job in own.did:
			if most == "" or own.did[job] > own.did[most]:
				most = job
		own.same = own.same + 1 if most != "" and most == own.job else 0
		own.job = most
		own.did = {}
		if Traits.has(p, "godtouched") and Worship.devotion(p) < 0.5:
			Worship.move(p, 0.5 - Worship.devotion(p))


## Falling in a fight, a dark act, and the death of a partner or a child leave their mark. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	var p: Person = sim.people.get(event.who) # who it was about
	if p == null:
		return
	if event.kind == "fell" and p.wounds.any(func(w: Dictionary) -> bool: return w.has("by")):
		mine(p).beaten = true
	elif event.kind == "death":
		for q in sim.living():
			if q.kin.get(p.id, "") == "partner" or p.kin.get(q.id, "") == "child":
				var friends: int = q.opinion.values().filter(func(points: int) -> bool: return points >= FOND).size() # who is there for them
				if sim.rng("trials").randf() < HOLLOW - FRIENDS * friends:
					gain(sim, q, "hollow", "they lost %s" % p.name)


## `p` was saved from death by a miracle. Those who doubt the god trust them less.
static func saved(sim: Sim, p: Person) -> void:
	if Traits.has(p, "godtouched"):
		return
	gain(sim, p, "godtouched", "a miracle saved them")
	for q in sim.living():
		if q != p and Worship.devotion(q) < DOUBTS:
			Ties.feel(sim, q, p, "godtouched")


## `p` has carried out a dark act. After the second, the others are afraid of them.
static func dark(sim: Sim, p: Person) -> void:
	mine(p).dark += 1
	if mine(p).dark < DARK or Traits.has(p, "butcher"):
		return
	gain(sim, p, "butcher", "they did what was asked, more than once")
	for q in sim.living():
		if q != p:
			Ties.feel(sim, q, p, "butcher", true)


## Repeated work bores a quick study.
static func mood(_sim: Sim, p: Person) -> Array:
	return [["The same work, day after day", -5.0]] if Traits.has(p, "quick_study") and mine(p).same >= BORED else []


## Why `p` has the traits that life gave them, on the Thoughts tab. `tab` is the open tab.
static func person_lines(_sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts" or not p.more.has("trials"):
		return []
	return p.more.trials.why.keys().filter(func(key: String) -> bool: return Traits.has(p, key)).map(func(key: String) -> Array: return ["%s, because %s" % [Data.traits[key].name, p.more.trials.why[key]], "plain"])
