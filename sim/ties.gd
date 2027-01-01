class_name Ties
extends RefCounted
## What people do to each other changes what they think of each other, and that changes what they do next.
## Each change is kept in Person.ties with its reason, and wears off after a season. data/ties.json holds the reasons and words.
## In every function here `sim` is the game, `p` is the person who feels it, `q` is who it is about, and `key` is a reason in data/ties.json.

## Opinion below which two people won't sit together and argue when they meet. Unit: opinion points.
const SOUR := -20
## Opinion above which people bring each other food and fetch each other out of the cold. Unit: opinion points.
const FOND := 40
## Opinion that talking and singing alone can reach. More takes deeds. Unit: opinion points.
const TALK_LIMIT := 15
## Times one reason can add up at once. Unit: times.
const REPEATS := 4
## Shortest time before the same reason counts again. Unit: days.
const AGAIN := 0.5
## A friend this hungry is brought food. Unit: need points.
const FRIEND_HUNGRY := 0.25
## A friend this cold is fetched to a fire. Unit: need points.
const FRIEND_COLD := 0.25
## Bad feeling healed by living through a storm or a death together. Unit: opinion points.
const SHARED_DANGER := 15
## Chance that someone talks about what a person did, rather than anything else. Unit: share.
const GOSSIP_CHANCE := 0.35


## `p` thinks better or worse of `q` for reason `key`. The same reason counts again only after a while, and wears off after a season,
## or by morning for someone hot-tempered who was wronged. `forever` keeps it for good.
static func feel(sim: Sim, p: Person, q: Person, key: String, forever: bool = false) -> void:
	var points := int(Data.ties[key].points) # change in opinion
	var until := sim.tick + sim.ticks(Sim.DAYS_PER_SEASON) # when it wears off
	if points < 0 and Traits.has(p, "hot_tempered"):
		until = sim.tick + sim.ticks(1.27 - sim.day_time if sim.day_time > 0.27 else 0.27 - sim.day_time) + 1
	if forever:
		until = 0
	for tie in p.ties:
		if tie.who == q.id and tie.key == key:
			if sim.tick >= tie.at + sim.ticks(AGAIN):
				tie.at = sim.tick
				tie.count += 1
				tie.until = until
				if tie.count <= REPEATS:
					tie.points += _shift(p, q.id, points)
			return
	p.ties.append({"who": q.id, "key": key, "count": 1, "points": _shift(p, q.id, points), "until": until, "at": sim.tick})
	if points < 0:
		Feuds.wronged(sim, p, q, p.ties.back())


## Changes `p`'s opinion of person `id` by `points`, within limits, and returns the change made.
static func _shift(p: Person, id: int, points: int) -> int:
	var before: int = p.opinion.get(id, 0) # opinion until now
	p.opinion[id] = clampi(before + points, -100, 100)
	return p.opinion[id] - before


## Talking or singing brings `p` closer to `q` by `points`, up to TALK_LIMIT. Deeds are left out of the sum, so talk can't wear a wrong away.
static func warm_to(p: Person, q: Person, points: int) -> void:
	var now: int = p.opinion.get(q.id, 0) # opinion without deeds
	for tie in p.ties:
		if tie.who == q.id:
			now -= tie.points
	var most := roundi(TALK_LIMIT * minf(1.0, Trials.share(p, "warm"))) # as far as talk goes for them
	if now < most:
		_shift(p, q.id, mini(ceili(points * Trials.share(p, "warm")), most - now))


## Lets go of reasons that have worn off for `p`.
static func fade(sim: Sim, p: Person) -> void:
	for tie in p.ties:
		if tie.until and tie.until <= sim.tick:
			_shift(p, tie.who, -tie.points)
	p.ties = p.ties.filter(func(tie: Dictionary) -> bool: return tie.until == 0 or tie.until > sim.tick)


## True if `p` or `q` can't stand the other.
static func sour(p: Person, q: Person) -> bool:
	return p.opinion.get(q.id, 0) < SOUR or q.opinion.get(p.id, 0) < SOUR


## The strongest reason `p` has for thinking well (`good` true) or badly of `q`, as an entry of Person.ties, or empty.
static func reason(p: Person, q: Person, good: bool) -> Dictionary:
	var best := {} # strongest so far
	for tie in p.ties:
		if tie.who == q.id and (tie.points > 0) == good and tie.points != 0 and (best.is_empty() or absi(tie.points) > absi(best.points)):
			best = tie
	return best


## `tie`, an entry of Person.ties, in words, such as "Took my bed twice".
static func words(tie: Dictionary) -> String:
	return Data.ties[tie.key].text + ["", " twice"][tie.count - 1] if tie.count < 3 else "%s %d times" % [Data.ties[tie.key].text, tie.count]


## The people `p` feels most strongly about, strongest first, as [person, opinion, reason in words] lists. At most `count`.
static func strongest(sim: Sim, p: Person, count: int) -> Array:
	var out: Array = [] # the lists
	for id in p.opinion:
		var q: Person = sim.people[id] # one of the others
		var points: int = p.opinion[id] # what `p` thinks of them
		var tie := reason(p, q, points > 0) # why
		if q.alive and (not tie.is_empty() or p.kin.has(id)):
			out.append([q, points, words(tie) if not tie.is_empty() else "Family"])
	out.sort_custom(func(a: Array, b: Array) -> bool: return absi(a[1]) > absi(b[1]) or (absi(a[1]) == absi(b[1]) and a[0].id < b[0].id))
	return out.slice(0, count)


## `p` and `q`, who don't get on, argue aloud about what really happened. Neither thinks better of the other for it.
static func quarrel(sim: Sim, p: Person, q: Person) -> void:
	var tie := reason(p, q, false) # what `p` holds against `q`
	var accuser := p # who starts
	var other := q # who answers
	if tie.is_empty():
		tie = reason(q, p, false)
		accuser = q
		other = p
	var lines: Dictionary = Data.ties[tie.key] if not tie.is_empty() else {"accuse": "Don't start.", "deny": "I didn't say anything."} # the words
	accuser.speak(lines.accuse, sim.tick + 45, other.id)
	other.speak(lines.deny, sim.tick + 46, accuser.id)
	for r in [p, q]:
		r.remember("quarrel", "Argued with %s" % (q if r == p else p).name, -3, sim.tick + sim.ticks(0.4))
	sim.note_first("quarrel", accuser, "%d_%d" % [mini(p.id, q.id), maxi(p.id, q.id)], other)
	Government.blow(sim, accuser, other)


## Something `p` would say to `q` about what `q`, or someone else living, has done, or "" if nothing comes to mind.
static func gossip(sim: Sim, p: Person, q: Person) -> String:
	var ties := p.ties.filter(func(tie: Dictionary) -> bool: return not sim.people[tie.who].gone and sim.people[tie.who].alive and tie.points != 0) # what they could bring up
	if ties.is_empty() or sim.rng("traits").randf() > GOSSIP_CHANCE:
		return ""
	var tie: Dictionary = ties[sim.rng("traits").randi() % ties.size()] # what they do
	if tie.who == q.id:
		return Data.ties[tie.key].get("thank", "")
	return Data.ties[tie.key].tell.format({"who": sim.people[tie.who].name})


## Everyone in `group` got through something together, so those who can't stand each other soften. `key` says what it was.
static func share_danger(sim: Sim, group: Array, key: String) -> void:
	Feuds.together(sim, group, key)
	for p in group:
		for q in group:
			if p != q and p.opinion.get(q.id, 0) < 0:
				p.opinion[q.id] = mini(0, p.opinion[q.id] + SHARED_DANGER)
				if p.opinion[q.id] >= SOUR and p.opinion[q.id] - SHARED_DANGER < SOUR and p.id < q.id:
					sim.note("mended", p, q, Data.ties[key].text)


## The friend `p` should help now, or null. It only looks. Their own needs come first, and only one person helps at a time.
static func friend_in_need(sim: Sim, p: Person) -> Person:
	if p.age_years < Lives.FOLLOWS or sim.tick < maxi(p.help_at, p.break_until) or p.hunger < 0.3 or p.warmth < 0.5 or p.rest < 0.2 or p.id in sim.singers:
		return null
	for id in p.opinion:
		var q: Person = sim.people[id] # one of the others
		if p.opinion[id] > FOND and q.here() and not sim.held.has("h%d" % id) and not q.task.get("ordered", false) and (_cold(sim, q) or _hungry(q)) and sim.map.can_reach(p.cell, q.cell):
			return q
	return null


## True if `q` is dangerously cold and doing nothing about it.
static func _cold(sim: Sim, q: Person) -> bool:
	return q.warmth < FRIEND_COLD and q.task.get("job", "") != "warm" and sim.temp_at(q.cell) < sim.tune.comfort_temp


## True if `q` is very hungry and not already eating.
static func _hungry(q: Person) -> bool:
	return q.hunger < FRIEND_HUNGRY and q.task.get("job", "") not in ["eat", "sleep", "rest", "down"]


## Task: help `p`'s friend, planned with `brain`. Empty if nobody needs it or there is nothing to help with.
static func plan(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var q := friend_in_need(sim, p) # who to help
	if q == null:
		return {}
	p.help_at = sim.tick + sim.ticks(0.05) # if it fails, wait a little
	var hold := ["h%d" % q.id] # so nobody else sets out too
	if _cold(sim, q) and brain._best_fire(sim, q):
		return Brain.task("help", "Fetching %s out of the cold" % q.name, [["meet", q.id], ["fetch", q.id]], hold)
	var food := brain.food_for(sim, p) # what to bring
	if food == null or not _hungry(q):
		return {}
	var each: float = Data.items[food.kind].food # hunger restored by one piece
	var amount := mini(clampi(roundi((1.0 - q.hunger) / each), 1, 4), food.count - food.reserved) # pieces to bring
	return Brain.task("help", "Bringing %s food" % q.name, [["go", food.cell], ["take", food.id, amount], ["meet", q.id], ["give", q.id, amount * each, "fed"]], hold, [[food.id, amount]])
