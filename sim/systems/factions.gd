class_name Factions
extends RefCounted
## The four groups outside, what they think of the village, and gifts to them. data/more/factions.json holds them, what they remember and what goods are worth.
## Trade with them is in sim/systems/trade.gd.
##
## sim.state.factions holds
##   relations  faction -> how it sees the village, -100 to 100
##   gifts      faction -> season in which it last got a gift, counted from the start of the game
## In every function here `sim` is the game and `key` is a faction.

## Relation below which a faction raids. Unit: points.
const HOSTILE := -50.0
## Relation below which a faction won't trade. Unit: points.
const NO_TRADE := -20.0
## Relation gained by a gift. Unit: points.
const GIFT_THANKS := 12.0
## How much of the way each relation slips back toward where it started, each season. Unit: share.
const FORGETS := 0.08
## Worth of the food in one gift. Unit: value points.
const GIFT_WORTH := 40.0


## Everyone thinks of the village what they think of strangers.
static func start(_sim: Sim) -> Dictionary:
	var relations := {} # faction -> relation
	for key in list():
		relations[key] = float(list()[key].start)
	return {"relations": relations, "gifts": {}}


## Every faction, key -> what it is.
static func list() -> Dictionary:
	return Data.more.factions.own.factions


## How faction `key` sees the village in `sim`, from -100 to 100.
static func relation(sim: Sim, key: String) -> float:
	return sim.state.factions.relations[key]


## Changes what faction `key` thinks by `points`, and records it when it turns to raiding or away from it.
static func please(sim: Sim, key: String, points: float) -> void:
	var before := relation(sim, key) # until now
	var now := clampf(before + points, -100.0, 100.0) # from now on
	sim.state.factions.relations[key] = now
	if (before < HOSTILE) != (now < HOSTILE):
		sim.note("enemies" if now < HOSTILE else "not_enemies", null, null, list()[key].name)


## The faction a raid would come from: the one that hates the village most, or "" if none hates it enough.
static func raider(sim: Sim) -> String:
	var worst := "" # the most hostile so far
	for key in list():
		if relation(sim, key) < HOSTILE and (worst == "" or relation(sim, key) < relation(sim, worst)):
			worst = key
	return worst


## Old kindness and old wrongs are slowly forgotten, and relations drift with what each faction believes.
static func new_season(sim: Sim) -> void:
	for key in list():
		please(sim, key, float(list()[key].drift_god if sim.god else list()[key].drift) + (float(list()[key].start) - relation(sim, key)) * FORGETS)


## What one piece of `kind` is worth, an item or its key with a grade (see Quality). Unit: value points; one piece of wood is worth 1.
static func worth(kind: String) -> float:
	return float(Data.more.factions.own.worth.get(Quality.kind(kind), 5)) * Quality.life(Quality.mark(kind)) * (Heirlooms.DEAR if kind.count(":") == 2 else 1.0)


## Pieces of `kind`, an item with its grade as Quality.key(), that nobody hides and no task has been promised.
static func spare(sim: Sim, kind: String) -> int:
	var name := Quality.kind(kind) # the item
	var mark := Quality.mark(kind) # its grade
	var out := 0 # pieces counted so far
	for item in sim.items.values():
		if item.keeper == 0 and item.kind == name and item.mark == mark:
			out += item.count - item.reserved
	return out


## Everything in store that is spare, as keys, in the order of the data and then by grade.
static func kinds(sim: Sim) -> Array:
	var found := {} # key -> its place in the order
	for item in sim.items.values():
		if item.keeper == 0 and item.count > item.reserved:
			found[Quality.key(item.kind, item.mark)] = Data.items.keys().find(item.kind) * 10 + Quality.grade(item.mark)
	var out := found.keys() # the keys
	out.sort_custom(func(a: String, b: String) -> bool: return found[a] < found[b] if found[a] != found[b] else a < b)
	return out


## Takes `count` spare pieces of `kind` out of the stores. Returns false, and takes nothing, if there are too few.
static func take(sim: Sim, kind: String, count: int) -> bool:
	if spare(sim, kind) < count:
		return false
	for item in sim.items.values():
		if count > 0 and item.keeper == 0 and Quality.key(item.kind, item.mark) == kind:
			var some := mini(count, item.count - item.reserved) # pieces from this stack
			sim.remove_item(item, some)
			count -= some
	return true


## `count` pieces of `kind`, an item with its mark as Quality.key(), arrive in the village at tile `c`.
static func bring(sim: Sim, kind: String, count: int, c: Vector3i) -> void:
	var mark := Quality.mark(kind) # what sets it apart
	sim.drop(Quality.kind(kind), count, c, 1.0, 0, mark)
	if mark.has("heirloom") and count > 0:
		Heirlooms.home(sim, mark.heirloom)


## Food to give away, dearest last, worth at least `value` points, as [[item, pieces], ...], or empty if there is too little.
## `without` (item -> pieces) is already meant for something else.
static func parcel(sim: Sim, value: float, without: Dictionary = {}) -> Array:
	var out: Array = [] # what goes in
	for kind in Data.items.keys().filter(func(k: String) -> bool: return Data.items[k].food > 0):
		var count := mini(spare(sim, kind) - int(without.get(kind, 0)), ceili(value / worth(kind))) # pieces of it
		if count > 0:
			out.append([kind, count])
			value -= count * worth(kind)
		if value <= 0.0:
			return out
	return []


## The player's order {"do": "gift", "faction": key}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "gift":
		return false
	var gift := parcel(sim, GIFT_WORTH) # what is sent
	if gift.is_empty() or not may_give(sim, order.faction):
		return true
	for pair in gift:
		take(sim, pair[0], pair[1])
	sim.state.factions.gifts[order.faction] = _season(sim)
	please(sim, order.faction, GIFT_THANKS)
	sim.note("gift_sent", null, null, list()[order.faction].name)
	return true


## Season now, counted from the start of the game.
static func _season(sim: Sim) -> int:
	return floori(sim.day / float(Sim.DAYS_PER_SEASON))


## True if faction `key` hasn't had a gift this season.
static func may_give(sim: Sim, key: String) -> bool:
	return sim.state.factions.gifts.get(key, -1) != _season(sim)


## `pair`, a [key, pieces] pair, in words, such as "12 scrap".
static func goods(pair: Array) -> String:
	return "%d %s" % [pair[1], Quality.title(Quality.kind(pair[0]), Quality.mark(pair[0]), pair[1])]


## The factions remember some of what happens. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if sim.state.has("factions"):
		var acts: Dictionary = Data.more.factions.own.acts.get(event.kind, {}) # faction -> points
		for key in acts:
			please(sim, key, acts[key])
