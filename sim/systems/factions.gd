class_name Factions
extends RefCounted
## The four groups outside, what they think of the village, and trade with them. data/more/factions.json holds them, what they carry and what they remember.
##
## sim.state.factions holds
##   relations  faction -> how it sees the village, -100 to 100
##   due        day a trader comes, -1 for none this season
##   trader     faction whose trader is here, "" for none
##   until      day on which the trader leaves
##   deals      what the trader offers: give and get are [item, pieces] seen from the village
##   gifts      faction -> season in which it last got a gift, counted from the start of the game
## In every function here `sim` is the game and `key` is a faction.

## Relation below which a faction raids. Unit: points.
const HOSTILE := -50.0
## Relation below which a faction sends no traders. Unit: points.
const NO_TRADE := -20.0
## Days a trader stays. Unit: days.
const STAY := 2
## Deals a trader brings. Unit: deals.
const DEALS := 4
## Relation gained by each deal. Unit: points.
const DEAL_THANKS := 3.0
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
	return {"relations": relations, "due": -1, "trader": "", "until": 0, "deals": [], "gifts": {}}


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


## Old kindness and old wrongs are slowly forgotten, relations drift with what each faction believes, and one that is friendly enough may send a trader.
static func new_season(sim: Sim) -> void:
	for key in list():
		please(sim, key, float(list()[key].drift_god if sim.god else list()[key].drift) + (float(list()[key].start) - relation(sim, key)) * FORGETS)
	var willing := list().keys().filter(func(key: String) -> bool: return relation(sim, key) >= NO_TRADE) # who would come
	var mine: Dictionary = sim.state.factions # shorthand
	var stream := sim.rng("factions") # random numbers for the world outside
	mine.due = sim.day + stream.randi_range(1, Sim.DAYS_PER_SEASON - STAY) if not willing.is_empty() and stream.randf() < sim.tune.trader_rate else -1


## A trader arrives or leaves.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.factions # shorthand
	if mine.trader and sim.day >= mine.until:
		sim.note("trader_gone", null, null, list()[mine.trader].name)
		mine.trader = ""
		mine.deals = []
	if mine.due == sim.day and mine.trader == "" and not sim.living().is_empty():
		mine.due = -1
		var willing := list().keys().filter(func(key: String) -> bool: return relation(sim, key) >= NO_TRADE) # who would come
		if not willing.is_empty():
			visit(sim, willing[sim.rng("factions").randi() % willing.size()])


## A trader from faction `key` arrives with goods.
static func visit(sim: Sim, key: String) -> void:
	var stream := sim.rng("factions") # random numbers for the world outside
	var mine: Dictionary = sim.state.factions # shorthand
	mine.trader = key
	mine.until = sim.day + STAY
	mine.deals = []
	var sells := Founding.shuffled(stream, list()[key].sells.keys().filter(func(kind: String) -> bool: return Data.items.has(kind))) # what they have, in a random order
	for k in DEALS:
		var kind: String = sells[k % sells.size()] # what they offer
		var count := int(list()[key].sells[kind]) # pieces of it
		var buys: Array = list()[key].buys.filter(func(other: String) -> bool: return Data.items.has(other) and other != kind) # what they would take for it
		var want: String = buys[stream.randi() % buys.size()] # what they ask
		mine.deals.append({"get": [kind, count], "give": [want, maxi(1, ceili(count * worth(kind) * price(sim, key) / worth(want)))]})
	sim.note("trader", null, null, list()[key].name)


## What one piece of item `kind` is worth. Unit: value points; one piece of wood is worth 1.
static func worth(kind: String) -> float:
	return float(Data.more.factions.own.worth.get(kind, 5))


## How much faction `key` asks for each point of worth it gives: 1.5 from a stranger, and 1 from a friend.
static func price(sim: Sim, key: String) -> float:
	return clampf(1.5 - relation(sim, key) / 100.0, 1.0, 2.0)


## Pieces of item `kind` that nobody hides and no task has been promised.
static func spare(sim: Sim, kind: String) -> int:
	var out := 0 # pieces counted so far
	for item in sim.items.values():
		if item.kind == kind and item.keeper == 0:
			out += item.count - item.reserved
	return out


## Takes `count` spare pieces of item `kind` out of the stores. Returns false, and takes nothing, if there are too few.
static func take(sim: Sim, kind: String, count: int) -> bool:
	if spare(sim, kind) < count:
		return false
	for item in sim.items.values():
		if item.kind == kind and item.keeper == 0 and count > 0:
			var some := mini(count, item.count - item.reserved) # pieces from this stack
			sim.remove_item(item, some)
			count -= some
	return true


## Food to give away, dearest last, worth at least `value` points, as [[item, pieces], ...], or empty if there is too little.
static func parcel(sim: Sim, value: float) -> Array:
	var out: Array = [] # what goes in
	for kind in Data.items.keys().filter(func(k: String) -> bool: return Data.items[k].food > 0):
		var count := mini(spare(sim, kind), ceili(value / worth(kind))) # pieces of it
		if count > 0:
			out.append([kind, count])
			value -= count * worth(kind)
		if value <= 0.0:
			return out
	return []


## The player's orders: {"do": "trade", "deal": number} and {"do": "gift", "faction": key}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	var mine: Dictionary = sim.state.factions # shorthand
	match order.do:
		"trade":
			if order.deal >= 0 and order.deal < mine.deals.size() and take(sim, mine.deals[order.deal].give[0], mine.deals[order.deal].give[1]):
				var deal: Dictionary = mine.deals[order.deal] # what was agreed
				mine.deals.remove_at(order.deal)
				sim.drop(deal.get[0], deal.get[1], sim.doorstep())
				please(sim, mine.trader, DEAL_THANKS)
				sim.note("traded", null, null, "%s for %s" % [goods(deal.give), goods(deal.get)])
		"gift":
			var gift := parcel(sim, GIFT_WORTH) # what is sent
			if gift.is_empty() or not may_give(sim, order.faction):
				return true
			for pair in gift:
				take(sim, pair[0], pair[1])
			mine.gifts[order.faction] = _season(sim)
			please(sim, order.faction, GIFT_THANKS)
			sim.note("gift_sent", null, null, list()[order.faction].name)
		_:
			return false
	return true


## Season now, counted from the start of the game.
static func _season(sim: Sim) -> int:
	return floori(sim.day / float(Sim.DAYS_PER_SEASON))


## True if faction `key` hasn't had a gift this season.
static func may_give(sim: Sim, key: String) -> bool:
	return sim.state.factions.gifts.get(key, -1) != _season(sim)


## `pair`, an [item, pieces] pair, in words, such as "12 scrap".
static func goods(pair: Array) -> String:
	return "%d %s" % [pair[1], Data.items[pair[0]].name]


## The factions remember some of what happens. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if sim.state.has("factions"):
		var acts: Dictionary = Data.more.factions.own.acts.get(event.kind, {}) # faction -> points
		for key in acts:
			please(sim, key, acts[key])


## Says that a trader is here.
static func alerts(sim: Sim) -> Array:
	return ["A trader from %s is here (V)" % list()[sim.state.factions.trader].name] if sim.state.factions.trader else []
