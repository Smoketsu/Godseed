class_name Traits
extends RefCounted
## What each trait makes people do without being told. Every trait helps the village and causes trouble.
## Person.traits holds the keys, data/traits.json holds the words, and Brain asks here before ordinary work.
##
## Their own hunger, cold and tiredness stop a trait, and so does a direct order. No trait can kill.
## In every function here `sim` is the game, `p` is the person who has the trait, `key` is a trait's key and `brain` makes plans.

## Food a hoarder hides at once. Unit: pieces.
const HOARD := 10
## How fast hidden food spoils, since hoarders wrap it well. Unit: multiplier.
const HOARD_SPOILS := 0.25
## Health at which anyone starving makes hoarders give up what they hid. Unit: share.
const FAMINE := 0.7
## Chance that someone drawn to the egg slips out on any one night. Unit: share.
const VIGIL_CHANCE := 0.45
## Wood that feels safe to a worrier. Unit: days of one fire.
const WOOD_DAYS := 10.0
## How long a worrier who felled a tree leaves it at that. They hint that wood is short; they can't keep a village warm. Unit: days.
const FELL_REST := 3.0
## Distance at which another worker is too close for a loner. Unit: tiles.
const ELBOW := 3.5
## Distance of a wanderer's walk from the egg. Unit: tiles.
const ROAM := 34.0
## How far a generous person looks for someone hungrier. Unit: tiles.
const SHARE_REACH := 12.0
## Pace of a night owl in the morning. Unit: multiplier.
const MORNING_PACE := 0.7
## How far an argument carries. Unit: tiles.
const EARSHOT := 7.0


## True if `p` has trait `key`.
static func has(p: Person, key: String) -> bool:
	return key in p.traits


## The trait `p` would follow now, or "". It only looks, so it can be asked at any time.
static func wants(sim: Sim, p: Person) -> String:
	if p.age_years < Lives.FOLLOWS or p.traits.is_empty() or sim.tick < p.break_until or sim.storm or p.hunger < 0.25 or p.warmth < 0.35 or p.rest < 0.15 or p.id in sim.singers:
		return ""
	for key in p.traits.map(func(one: String) -> String: return "hoarder" if one == "survivor" else one): # a survivor hides food as a hoarder does
		if sim.tick >= p.trait_at.get(key, 0) and _ready_for(sim, p, key):
			return key
	return ""


## True if it is the right moment for trait `key` of `p`. Traits that only shape other tasks have no moment.
static func _ready_for(sim: Sim, p: Person, key: String) -> bool:
	match key:
		"hoarder":
			return sim.food_stock(true) >= HOARD * 2 and not sim.is_night() and not sim.items.values().any(func(item: Item) -> bool: return item.keeper == p.id)
		"wanderer":
			return sim.day_time > 0.25 and sim.day_time < 0.4 and sim.season() != 3 and sim.outdoor > 2.0 and p.hunger > 0.6 and p.rest > 0.6
		"egg_drawn":
			return sim.is_night() and sim.day_time > 0.5
		"storyteller":
			return sim.day_time > 0.8 and sim.is_evening() and sim.singers.is_empty() and gathered(sim).size() >= 3 and sim.people.values().all(func(q: Person) -> bool: return q.alive or q.mourned)
		"worrier":
			return sim.day_time > 0.74 and sim.day_time < 0.86 and sim.stock("wood") < WOOD_DAYS * sim.tune.fuel_per_day
	return false


## The task that follows trait `key` of `p`, planned with `brain`. Empty if it can't be done; then they wait a little before trying again.
static func plan(sim: Sim, p: Person, brain: Brain, key: String) -> Dictionary:
	var out := {} # the task
	match key:
		"hoarder": out = _plan_hoard(sim, p, brain)
		"wanderer": out = _plan_roam(sim, p)
		"egg_drawn": out = _plan_vigil(sim, p, brain)
		"storyteller": out = _plan_tale(sim, p)
		"worrier": out = _plan_fell(sim, p, brain)
	if out.is_empty() and p.trait_at.get(key, 0) <= sim.tick:
		p.trait_at[key] = sim.tick + sim.ticks(0.04)
	return out


## `p` says why they do it: a line kept under `part` in the words of trait `key`.
static func say(sim: Sim, p: Person, key: String, part: String = "say") -> void:
	var choices: Array = Data.traits[key][part] # lines to choose from
	p.speak(choices[sim.rng("traits").randi() % choices.size()], sim.tick + 50)


## People sitting at a fire now.
static func gathered(sim: Sim) -> Array:
	return sim.living().filter(func(q: Person) -> bool: return q.task.get("job", "") == "gather" and q.path.is_empty())


## Tick at which the next season starts.
static func _next_season(sim: Sim) -> int:
	return sim.tick + sim.ticks(Sim.DAYS_PER_SEASON - sim.day % Sim.DAYS_PER_SEASON - sim.day_time) + 1


## Task: hide food by their bed, or by where they stand if they have none.
static func _plan_hoard(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var food := brain._nearest_item(sim, p, func(kind: String) -> bool: return Data.items[kind].has("cook"), HOARD) # what to take
	if food == null:
		return {}
	var middle := p.cell # hide it near here
	for b in sim.buildings.values():
		if b.is_a("bed") and b.owner == p.id:
			middle = b.cell
	var map := sim.map # shorthand
	var spot := map.nearest_where(middle, 8, func(c: Vector3i) -> bool: return sim.can_get(p, c) and map.zone[WorldMap.index(c)] == 0 and map.item_at[WorldMap.index(c)] == 0 and map.building_at[WorldMap.index(c)] == 0) # where it goes
	return {} if spot == Vector3i.MAX else Brain.task("trait", "Hiding something", [["go", food.cell], ["take", food.id, HOARD], ["go", spot], ["hide"]], [], [[food.id, HOARD]])


## Hidden food goes back to everyone. `keeper` is whose, or null for all of it, because someone is starving.
static func open_hoards(sim: Sim, keeper: Person = null) -> void:
	for item in sim.items.values():
		if item.keeper == 0 or (keeper and item.keeper != keeper.id):
			continue
		var owner := sim.being(item.keeper) # who hid it
		item.keeper = 0
		if owner is God:
			sim.note("god_dug_up", owner)
			continue
		if owner.alive:
			owner.trait_at.hoarder = _next_season(sim)
			say(sim, owner, "hoarder", "give")
			sim.note("hoard_given", owner)
			for q in sim.living():
				if q != owner and q.hunger < 0.2:
					Ties.feel(sim, q, owner, "gave_up")


## Task: walk far out, search until afternoon and bring something home.
static func _plan_roam(sim: Sim, p: Person) -> Dictionary:
	var turn := sim.rng("traits").randf() * TAU # direction to try first
	for k in 8:
		var aim := sim.egg.cell + Vector3i(roundi(cos(turn + k * TAU / 8.0) * ROAM), roundi(sin(turn + k * TAU / 8.0) * ROAM), 0) # where to look
		var spot := sim.map.nearest_where(aim, 8, func(c: Vector3i) -> bool: return sim.can_get(p, c)) # a tile there to stand on
		if spot != Vector3i.MAX:
			p.trait_at.wanderer = _next_season(sim)
			say(sim, p, "wanderer")
			sim.note("roam_out", p)
			return Brain.task("trait", "Gone to see what's out there", [["go", spot], ["roam"], ["go", sim.doorstep()], ["show"]])
	return {}


## Task, some nights: sit with the egg until after midnight. Choosing to stay in bed is a choice for the whole night.
static func _plan_vigil(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	p.trait_at.egg_drawn = sim.tick + sim.ticks(0.6)
	if sim.rng("traits").randf() > VIGIL_CHANCE:
		return {}
	for k in Brain.TENDERS:
		if not sim.held.has("egg%d" % k):
			var out := brain._sit_with_egg(sim, p, k) # the same seat a tender takes
			if not out.is_empty():
				out.job = "trait"
				out.label = "Slipping out to %s" % (sim.god.name if sim.god else "the egg")
				out.steps = [out.steps[0], ["vigil"]]
			return out
	return {}


## Task: tell a story to everyone at the fire, then leave the next two evenings free.
static func _plan_tale(sim: Sim, p: Person) -> Dictionary:
	p.trait_at.storyteller = sim.tick + sim.ticks(2.6)
	return Brain.task("trait", "Telling a story", [["tale"]])


## Task: fell the nearest tree the player has not marked.
static func _plan_fell(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var trees := {} # unmarked trees near the village, tile index -> true
	for i in range(WorldMap.AREA, WorldMap.AREA * 2):
		if sim.map.feature[i] == WorldMap.Feature.TREE and sim.map.mark[i] == 0 and WorldMap.distance(WorldMap.cell_of(i), sim.egg.cell) < 28.0:
			trees[i] = true
	var tree := brain._nearest_cell(sim, p, trees, true, func(_i: int) -> bool: return true) # which one to fell
	if tree < 0:
		return {}
	say(sim, p, "worrier")
	p.trait_at.worrier = sim.tick + sim.ticks(FELL_REST)
	sim.note_first("worry_fell", p, str(p.id))
	return brain._tile_task("chop", "Felling a tree nobody marked", "chop", tree)


## True if `q` is standing at a job rather than walking to one.
static func _working(q: Person) -> bool:
	return Data.jobs.has(q.task.get("job", "")) and q.path.is_empty()


## Someone working too close to `p`, who is at work and likes to be alone, or null.
static func crowder(sim: Sim, p: Person) -> Person:
	if not _working(p):
		return null
	for q in sim.living():
		if q != p and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < ELBOW and _working(q):
			return q
	return null


## Loner `p` puts their tools down because `other` joined them. It happens at most twice a day, or nothing would get built.
static func down_tools(sim: Sim, p: Person, other: Person) -> void:
	p.trait_at.loner = sim.tick + sim.ticks(0.4)
	say(sim, p, "loner")
	sim.note_first("tools_down", p, str(p.id), other)
	Ties.feel(sim, other, p, "walked_off")


## How fast traits let `p` work now, as a multiplier.
static func pace(sim: Sim, p: Person) -> float:
	var out := 1.0 # the multiplier
	if has(p, "loner") and Data.jobs.has(p.task.job) and crowder(sim, p) == null:
		out *= 2.0
	if has(p, "night_owl") and sim.day_time > 0.25 and sim.day_time < 0.5:
		out *= MORNING_PACE
	return out


## True while night owl `p` is still up working: from nightfall to midnight, unless worn out.
static func up_late(sim: Sim, p: Person) -> bool:
	return has(p, "night_owl") and sim.day_time > 0.5 and p.rest > 0.2


## Someone other than `p`, or the hatchling, who is asleep in bed `b` or on their way to it, or null.
static func sleeper(sim: Sim, p: Person, b: Building) -> Person:
	if sim.god and sim.god != p and sim.god.task.get("job", "") == "sleep_bed" and sim.god.task.steps[0][1] == b.cell:
		return sim.god
	for q in sim.living():
		if q != p and not q.task.is_empty() and q.task.steps[-1][0] in ["sleep", "lie"] and q.task.steps[-1][1] == b.id:
			return q
	return null


## The hungriest person up and near generous `p`, if they are hungrier than `p`, or null.
static func hungriest_near(sim: Sim, p: Person) -> Person:
	var best: Person = null # hungriest so far
	for q in sim.living():
		if q != p and q.hunger < minf(0.5, p.hunger + 0.1) and q.awake() and q.task.get("job", "") not in ["eat", "rest"] and WorldMap.distance(p.cell, q.cell) < SHARE_REACH and (best == null or q.hunger < best.hunger) and sim.can_get(p, q.cell):
			best = q
	return best


## `who` has wronged `p`, who remembers it as `text` under memory key `key`. A hot temper turns it into an argument at once,
## which spoils the mood of everyone near.
static func wrong(sim: Sim, p: Person, who: Person, key: String, text: String) -> void:
	p.remember(key, text, -6, sim.tick + sim.ticks(0.8))
	Ties.feel(sim, p, who, key)
	if p.age_years < Lives.FOLLOWS or not has(p, "hot_tempered") or not p.awake() or sim.tick < p.trait_at.get("hot_tempered", 0):
		return
	p.trait_at.hot_tempered = sim.tick + sim.ticks(0.5)
	say(sim, p, "hot_tempered")
	Ties.feel(sim, who, p, "shouted")
	for q in sim.living():
		if q != p and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < EARSHOT and q.awake():
			q.remember("shouting", "%s was shouting" % p.name, -4, sim.tick + sim.ticks(0.5))
	sim.note("argument", p, who, text.replace(who.name + " ", "").replace(" my ", " their "))


## `p` has taken the last food in store. The hungriest hot temper nearby counts that as a wrong.
static func took_last(sim: Sim, p: Person) -> void:
	for q in sim.living():
		if q != p and has(q, "hot_tempered") and q.hunger < 0.5 and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < EARSHOT * 2.0:
			wrong(sim, q, p, "last_food", "%s took the last of the food" % p.name)
			return
