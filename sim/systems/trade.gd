class_name Trade
extends RefCounted
## Buying and selling with the settlement of each faction, through a trader who visits or a caravan of the village's own.
## data/more/trade.json holds the settlements, by faction: name, days (how far away Country puts it), sells (item -> pieces each season) and wants (items they pay full worth for).
## A bargain is two dictionaries, item with its grade (Quality.key) -> pieces: `buy` is what the village gets and `sell` what it gives.
##
## sim.state.trade holds
##   stock      faction -> item -> pieces its settlement can sell now
##   short      faction -> item it is short of this season, and pays more for
##   due        day a trader comes, -1 for none this season
##   trader     faction whose trader is here, "" for none
##   until      day on which the trader leaves
##   pack       item -> pieces the trader still has
##   caravan    the party away now, or empty: to (faction), people (IDs), back (day), buy (item -> pieces they bring) and risk (chance that they are robbed)
##   tools      share of the people here who have a set of old-world tools
## In every function here `sim` is the game, `key` is a faction and `kind` an item. `visit` is true for the trader who is here, and false for a caravan to the settlement.

## Days a trader stays. Unit: days.
const STAY := 2
## Kinds of goods a trader brings. Unit: kinds.
const KINDS := 4
## How much more a trader who came all the way asks. Unit: multiplier.
const VISIT := 1.25
## What a settlement pays for something it is short of, something it wants, and anything else. Unit: share of its worth.
const PAYS := {"short": 1.5, "wants": 1.0, "other": 0.5}
## How much each level of the best speaker's skill above or below a middling 5 takes off what is asked. Unit: share.
const SPEECH := 0.02
## Relation gained for each point of worth bought. Unit: points.
const THANKS := 0.06
## Fewest and most people in a caravan. Unit: people.
const PARTY := [1, 3]
## Most pieces one person can carry, each way. Unit: pieces.
const CARRY := 60
## Share of the goods that robbers take. Unit: share.
const ROBBED := 0.34
## How much faster someone with old-world tools works. Unit: share.
const TOOLS := 0.15
## How much a lesson in bargaining each trade is. Unit: seconds of practice.
const PRACTICE := 60.0


## Every settlement, faction -> what it is.
static func list() -> Dictionary:
	return Data.more.trade.own.settlements


## Every settlement begins with one season's goods, and short of something.
static func start(sim: Sim) -> Dictionary:
	var out := {"stock": {}, "short": {}, "due": -1, "trader": "", "until": 0, "pack": {}, "caravan": {}, "tools": 0.0} # what to remember
	for key in list():
		out.stock[key] = list()[key].sells.duplicate()
		out.short[key] = _pick(sim, list()[key].wants)
	return out


## One of `choices`, by chance.
static func _pick(sim: Sim, choices: Array) -> Variant:
	return choices[sim.rng("trade").randi() % choices.size()]


## Settlements make more goods, up to two seasons' worth, and run short of something else. A trader may be on the way.
static func new_season(sim: Sim) -> void:
	var mine: Dictionary = sim.state.trade # shorthand
	for key in list():
		for kind in list()[key].sells:
			var made := int(list()[key].sells[kind]) # pieces each season
			mine.stock[key][kind] = mini(int(mine.stock[key].get(kind, 0)) + made, made * 2)
		mine.short[key] = _pick(sim, list()[key].wants)
	mine.due = sim.day + sim.rng("trade").randi_range(1, Sim.DAYS_PER_SEASON - STAY) if sim.rng("trade").randf() < sim.tune.trader_rate else -1


## A trader arrives or leaves, and a caravan comes home.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.trade # shorthand
	if mine.trader and sim.day >= mine.until:
		sim.note("trader_gone", null, null, list()[mine.trader].name)
		mine.trader = ""
		mine.pack = {}
	if mine.due == sim.day and mine.trader == "" and not sim.living().is_empty():
		mine.due = -1
		var willing := list().keys().filter(func(key: String) -> bool: return Factions.relation(sim, key) >= Factions.NO_TRADE) # who would come
		if not willing.is_empty():
			visit(sim, _pick(sim, willing))
	if not mine.caravan.is_empty() and sim.day >= mine.caravan.back:
		_return(sim)


## A trader from faction `key` arrives with some of what its settlement sells.
static func visit(sim: Sim, key: String) -> void:
	var mine: Dictionary = sim.state.trade # shorthand
	mine.trader = key
	mine.until = sim.day + STAY
	mine.pack = {}
	for kind in Founding.shuffled(sim.rng("trade"), list()[key].sells.keys()).slice(0, KINDS):
		mine.pack[kind] = int(list()[key].sells[kind])
	sim.note("trader", null, null, list()[key].name)


## Counts who has tools, now and then, so that pace() needn't.
static func update(sim: Sim) -> void:
	sim.state.trade.tools = minf(1.0, sim.stock("tools") / float(maxi(1, sim.living().size())))


## Old-world tools in store make everyone's work faster, as far as they go round.
static func pace(sim: Sim, _p: Person) -> float:
	return 1.0 + TOOLS * sim.state.trade.tools


## What faction `key` has to sell, item -> pieces.
static func goods(sim: Sim, key: String, visit: bool) -> Dictionary:
	return sim.state.trade.pack if visit else sim.state.trade.stock[key]


## The people with IDs `ids` who would do the talking; for a trader who is here, everyone.
static func _speakers(sim: Sim, ids: Array, visit: bool) -> Array:
	return sim.living() if visit else ids.filter(func(id: int) -> bool: return sim.people.has(id)).map(func(id: int) -> Person: return sim.people[id])


## Whoever of `people` speaks best, or null if there is nobody.
static func _speaker(people: Array) -> Person:
	return people.reduce(func(best: Person, p: Person) -> Person: return p if best == null or Skills.level(p, "speech") > Skills.level(best, "speech") else best, null)


## What faction `key` asks for one piece of `kind`: less from friends and to a good speaker among the people with IDs `ids`. Unit: value points.
static func asks(sim: Sim, key: String, kind: String, ids: Array, visit: bool) -> float:
	var p := _speaker(_speakers(sim, ids, visit)) # who bargains
	var margin := clampf(1.5 - Factions.relation(sim, key) / 100.0, 1.0, 2.0) * (VISIT if visit else 1.0) # what they add
	return Factions.worth(kind) * maxf(1.0, margin * (1.0 - ((Skills.level(p, "speech") - 5.0) * SPEECH if p else 0.0)))


## What faction `key` pays for one piece of `kind`. Unit: value points.
static func pays(sim: Sim, key: String, kind: String) -> float:
	return Factions.worth(kind) * PAYS["short" if sim.state.trade.short[key] == Quality.kind(kind) else ("wants" if Quality.kind(kind) in list()[key].wants else "other")]


## What `buy` costs from faction `key`, bargained for by the people with IDs `ids`. Unit: value points.
static func cost(sim: Sim, key: String, buy: Dictionary, ids: Array, visit: bool) -> float:
	return buy.keys().reduce(func(sum: float, kind: String) -> float: return sum + int(buy[kind]) * asks(sim, key, kind, ids, visit), 0.0)


## What faction `key` gives for `sell`. Unit: value points.
static func value(sim: Sim, key: String, sell: Dictionary) -> float:
	return sell.keys().reduce(func(sum: float, kind: String) -> float: return sum + int(sell[kind]) * pays(sim, key, kind), 0.0)


## Pieces in `load`, a dictionary of item -> pieces.
static func pieces(load: Dictionary) -> int:
	return load.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)


## Goods worth at least `need` to faction `key`, best paid first and never fine ones, masterworks or heirlooms, from at most `share` of what is spare. As much as there is, if that isn't enough.
static func payment(sim: Sim, key: String, need: float, share: float = 1.0) -> Dictionary:
	var out := {} # item -> pieces
	var kinds := Factions.kinds(sim).filter(func(kind: String) -> bool: return kind != "tools" and Quality.grade(Quality.mark(kind)) < 3 and not Quality.mark(kind).has("heirloom") and not goods(sim, key, false).has(kind)) # what to pay with; not what they sell themselves
	var kinds_at := {} # each one's place in that list
	for k in kinds.size():
		kinds_at[kinds[k]] = k
	kinds.sort_custom(func(a: String, b: String) -> bool: return pays(sim, key, a) / Factions.worth(a) > pays(sim, key, b) / Factions.worth(b) if pays(sim, key, a) / Factions.worth(a) != pays(sim, key, b) / Factions.worth(b) else kinds_at[a] < kinds_at[b])
	for kind in kinds:
		var count := mini(floori(Factions.spare(sim, kind) * share), ceili(need / pays(sim, key, kind))) # pieces of it
		if count > 0:
			out[kind] = count
			need -= count * pays(sim, key, kind)
		if need <= 0.001:
			break
	return out


## Why nothing comes of buying `buy` for `sell` from faction `key`, or "" if it can be done. `ids` are the people of a caravan. The page shows this text.
static func refusal(sim: Sim, key: String, buy: Dictionary, sell: Dictionary, ids: Array, visit: bool) -> String:
	if visit and sim.state.trade.trader != key:
		return "The trader has left"
	if not visit:
		if not sim.state.trade.caravan.is_empty():
			return "A caravan is already out"
		if Factions.relation(sim, key) < Factions.NO_TRADE:
			return "They won't trade with us"
	if buy.is_empty() or sell.is_empty():
		return "Choose what to buy, and what to pay with"
	var there := goods(sim, key, visit) # what they have
	for kind in buy:
		if int(buy[kind]) <= 0 or int(buy[kind]) > int(there.get(kind, 0)):
			return "They don't have that much"
	for kind in sell:
		if int(sell[kind]) <= 0 or int(sell[kind]) > Factions.spare(sim, kind):
			return "We don't have that much"
	if value(sim, key, sell) < cost(sim, key, buy, ids, visit) - 0.01:
		return "They want more for that"
	if visit:
		return ""
	if ids.size() < PARTY[0] or ids.size() > PARTY[1]:
		return "Choose one to three people to go"
	for k in ids.size():
		if ids.find(ids[k]) != k or not sim.people.has(ids[k]) or not Expeditions.fit(sim, sim.people[ids[k]]):
			return "Someone chosen can't go"
	if sim.living().size() - ids.size() < Expeditions.HOME:
		return "At least two people must stay"
	if maxi(pieces(buy), pieces(sell)) > CARRY * ids.size():
		return "Too much to carry: %d pieces each" % CARRY
	return "" if not Factions.parcel(sim, food_for(sim, key, ids.size()), sell).is_empty() else "Not enough food in store for the trip"


## Worth of the food `count` people need to reach the settlement of faction `key` and come back.
static func food_for(sim: Sim, key: String, count: int) -> float:
	return Country.days(sim, key) * count * Expeditions.FOOD


## Chance from 0 to 1 that the people with IDs `ids` are robbed: each of them, and each weapon, makes it less likely.
static func risk(sim: Sim, ids: Array) -> float:
	return sim.tune.robbers / maxi(1, ids.size() + ids.filter(func(id: int) -> bool: return sim.people[id].gear.has("weapon")).size())


## The player's orders: {"do": "trade", "buy", "sell"} with the trader who is here, and {"do": "caravan", "faction", "people", "buy", "sell"}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	var mine: Dictionary = sim.state.trade # shorthand
	if order.do not in ["trade", "caravan"]:
		return false
	var visit: bool = order.do == "trade" # whether it is with the trader here
	var key: String = mine.trader if visit else order.faction # who with
	var ids: Array = order.get("people", []) # who goes
	var buy: Dictionary = order.get("buy", {}) # what we get
	var sell: Dictionary = order.get("sell", {}) # what we give
	if not list().has(key) or refusal(sim, key, buy, sell, ids, visit) != "":
		return true
	var there := goods(sim, key, visit) # what they have
	var price := cost(sim, key, buy, ids, visit) # what it is worth to them
	var speaker := _speaker(_speakers(sim, ids, visit)) # who bargains
	for kind in sell:
		Factions.take(sim, kind, int(sell[kind]))
		if Quality.mark(kind).has("heirloom"):
			Heirlooms.sold(sim, Quality.mark(kind).heirloom, key)
	for kind in buy:
		there[kind] = int(there[kind]) - int(buy[kind])
		if Quality.mark(kind).has("heirloom"):
			Heirlooms.fetched(sim, Quality.mark(kind).heirloom)
	Factions.please(sim, key, price * THANKS)
	if speaker:
		Skills.practise(sim, speaker, "speech", PRACTICE)
	if visit:
		for kind in buy:
			Factions.bring(sim, kind, int(buy[kind]), sim.doorstep())
		sim.note("traded", null, null, "%s for %s" % [words(sell), words(buy)])
		return true
	for pair in Factions.parcel(sim, food_for(sim, key, ids.size())):
		Factions.take(sim, pair[0], pair[1])
	mine.caravan = {"to": key, "people": ids.duplicate(), "back": sim.day + Country.days(sim, key), "buy": buy.duplicate(), "risk": risk(sim, ids)}
	sim.note("caravan_out", null, null, "%s set out for %s with %s" % [Expeditions._names(sim, ids), list()[key].name, words(sell)])
	for id in ids:
		sim.go_away(sim.people[id])
	return true


## The caravan comes home with what it bought, unless robbers took some.
static func _return(sim: Sim) -> void:
	var trip: Dictionary = sim.state.trade.caravan # the party that was away
	sim.state.trade.caravan = {}
	var party: Array = trip.people.map(func(id: int) -> Person: return sim.people[id]) # who went
	var from := Migrants.edge(sim) # where they walk in
	for p in party:
		sim.come_back(p, from)
		p.hunger = 0.5
		p.rest = 0.4
		p.company = 1.0
		p.warmth = maxf(p.warmth, 0.6)
		for q in party:
			if p != q:
				Ties.feel(sim, p, q, "travelled")
	var brought: Dictionary = trip.buy # what got home
	if sim.rng("trade").randf() < trip.risk:
		for kind in brought:
			brought[kind] = floori(int(brought[kind]) * (1.0 - ROBBED))
		sim.note("caravan_robbed")
	for kind in brought:
		Factions.bring(sim, kind, int(brought[kind]), from)
		if int(brought[kind]) == 0 and Quality.mark(kind).has("heirloom"):
			Heirlooms.strayed(sim, Quality.mark(kind).heirloom)
	sim.note("caravan_back", null, null, "%s came back from %s with %s" % [Expeditions._names(sim, trip.people), list()[trip.to].name, words(brought)])


## `load`, a dictionary of item -> pieces, in words, such as "12 scrap and 3 coats".
static func words(load: Dictionary) -> String:
	var parts := load.keys().filter(func(kind: String) -> bool: return int(load[kind]) > 0).map(func(kind: String) -> String: return Factions.goods([kind, int(load[kind])])) # each kind
	return "nothing" if parts.is_empty() else (parts[0] if parts.size() == 1 else ", ".join(parts.slice(0, -1)) + " and " + parts[-1])


## Says that a trader is here.
static func alerts(sim: Sim) -> Array:
	return ["A trader from %s is here. See what they buy and sell" % list()[sim.state.trade.trader].name] if sim.state.trade.trader else []
