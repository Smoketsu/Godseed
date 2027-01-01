class_name Prayers
extends RefCounted
## Small prayers: people ask the hatchling for ordinary things that only the player can arrange. The words are in data/prayers.json.
## One is open at a time. Each person asks at most once a season, and never for the same thing twice.
## Granting one leaves a lasting memory. Ignoring it costs nothing: it is dropped quietly when the season turns.
## In every function here `sim` is the game, `p` is a person and `kind` is a key in data/prayers.json.

## How long a need must go unmet before someone prays. Unit: days.
const PATIENCE := 2.0
## How long the memory of a granted prayer lasts. Unit: days.
const REMEMBERED := 20.0
## Mood points that memory adds. Unit: mood points.
const JOY := 9.0
## Wood for each person that counts as enough for winter. Unit: pieces.
const WOOD_EACH := 12
## Meals and raw food for each person that count as enough. Unit: pieces.
const FOOD_EACH := 4
## Kinds that everyone lacks or nobody does.
const SHARED: Array[String] = ["wood", "food", "stove", "table"]
## Habit below which the hatchling counts as having learned to stop. Unit: habit value.
const UNLEARNED := -0.25


## Seasons since the game began, so that "once a season" holds over the years.
static func season_number(sim: Sim) -> int:
	@warning_ignore("integer_division")
	return sim.day / Sim.DAYS_PER_SEASON


## Notices needs, closes the open prayer when it is granted or too old, and sends someone to pray. Called about every twelve seconds.
static func update(sim: Sim) -> void:
	if sim.god == null:
		return
	if not sim.small_prayer.is_empty():
		_follow_up(sim)
	var ready: Array = [] # [person, kind] pairs that have waited long enough
	var all := {} # kind -> whether the whole village lacks it, asked once, as counting the stores for every person is slow
	for p in sim.living():
		for kind in Data.prayers:
			var key := "%d|%s" % [p.id, kind] # this person's need
			if kind in SHARED and not all.has(kind):
				all[kind] = lacks(sim, p, kind)
			if not (all[kind] if kind in SHARED else lacks(sim, p, kind)):
				sim.needs_since.erase(key)
				continue
			if not sim.needs_since.has(key):
				sim.needs_since[key] = sim.tick
			if sim.tick - sim.needs_since[key] >= sim.ticks(PATIENCE) and kind not in p.asked and p.asked_season < season_number(sim) and _about(p, kind) != sim.last_prayer:
				ready.append([p, kind])
	if ready.is_empty() or not sim.small_prayer.is_empty() or sim.tick < sim.next_prayer or sim.is_night() or sim.storm:
		return
	var pick: Array = ready[sim.rng("god").randi() % ready.size()] # who asks, and for what
	var who: Person = pick[0] # who asks
	if who.task.get("ordered", false) or who.task.get("job", "") in ["sleep", "eat", "warm", "help", "pray", "heal", "rest", "down"] or who.carry_count > 0 or who.hunger < 0.3 or who.warmth < 0.4 or who.id in sim.singers or not sim.map.can_reach(who.cell, sim.god.cell):
		return
	sim._doer.stop(sim, who)
	sim._brain.begin(sim, who, Brain.task("pray", "Going to ask %s for something" % sim.god.name, [["meet", sim.god.id], ["pray", pick[1]]]))


## True if `p` goes without what `kind` asks for, and only the player can change that.
static func lacks(sim: Sim, p: Person, kind: String) -> bool:
	match kind:
		"wood": return sim.season() == 2 and sim.stock("wood") < WOOD_EACH * sim.living().size()
		"food": return sim.food_stock() < FOOD_EACH * sim.living().size()
		"bed": return not Traits.has(p, "sleeps_anywhere") and _bed(sim, p) == null and not sim.buildings.values().any(func(b: Building) -> bool: return b.is_a("bed") and b.built and b.owner == 0)
		"room":
			var bed := _bed(sim, p) # where they sleep
			return bed != null and sim.map.room_of(WorldMap.index(bed.cell)) < 0
		"stove", "table": return not sim.buildings.values().any(func(b: Building) -> bool: return b.is_a(kind) and b.built)
		"manners": return not p.god_wrong.is_empty() and sim.tick - p.god_wrong.tick < sim.ticks(PATIENCE * 2.0) and GodMind.habit(sim.god, p.god_wrong.key) > UNLEARNED
		"visit": return p.mood < 50.0 and sim.tick - p.god_came > sim.ticks(PATIENCE)
	return false


## What a prayer by `p` for `kind` is about, so that two people don't ask for the same thing in a row.
static func _about(p: Person, kind: String) -> String:
	return kind + (p.god_wrong.get("stop", "") if kind == "manners" else "")


## The bed of `p`, or null.
static func _bed(sim: Sim, p: Person) -> Building:
	for b in sim.buildings.values():
		if b.is_a("bed") and b.built and b.owner == p.id:
			return b
	return null


## Opens the prayer of `p` for `kind`: they say it aloud and the Chronicle keeps it. False if the need is gone or someone else got there first.
static func open(sim: Sim, p: Person, kind: String) -> bool:
	if not sim.small_prayer.is_empty() or not lacks(sim, p, kind):
		return false
	var info: Dictionary = Data.prayers[kind] # its words
	var want: String = info.want.format({"stop": p.god_wrong.get("stop", "")}) # what they want
	var words: String = info.ask[sim.rng("god").randi() % info.ask.size()] # how they put it
	sim.small_prayer = {"who": p.id, "kind": kind, "want": want, "words": words, "tick": sim.tick, "season": season_number(sim), "key": p.god_wrong.get("key", "")}
	sim.last_prayer = _about(p, kind)
	p.asked.append(kind)
	p.asked_season = season_number(sim)
	p.speak(words, sim.tick + 80)
	sim.note("prayer", p, sim.god, want)
	return true


## True once the open prayer has been granted.
static func _granted(sim: Sim, p: Person) -> bool:
	var prayer := sim.small_prayer # shorthand
	match prayer.kind:
		"wood": return sim.stock("wood") >= WOOD_EACH * sim.living().size()
		"manners": return GodMind.habit(sim.god, prayer.key) <= UNLEARNED
		"visit": return p.god_came > prayer.tick
	return not lacks(sim, p, prayer.kind)


## Closes the open prayer if it has been granted, or if whoever asked has died or a new season has begun.
static func _follow_up(sim: Sim) -> void:
	var prayer := sim.small_prayer # shorthand
	var p: Person = sim.people[prayer.who] # who asked
	if p.here() and _granted(sim, p):
		if not p.awake():
			return # they find out in the morning
		var info: Dictionary = Data.prayers[prayer.kind] # its words
		p.remember("prayer_" + prayer.kind, info.memory.format({"god": sim.god.name}), JOY, sim.tick + sim.ticks(REMEMBERED))
		p.speak(info.thanks[sim.rng("god").randi() % info.thanks.size()], sim.tick + 70)
		sim.note("prayer_granted", p, sim.god, prayer.want)
	elif p.alive and not p.gone and prayer.season == season_number(sim):
		return
	sim.small_prayer = {}
	sim.next_prayer = sim.tick + sim.ticks(1.0)
