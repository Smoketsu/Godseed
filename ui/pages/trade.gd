extends RefCounted
## The Trade page of the Village window: the trader who is here and the four settlements, what each sells, wants and thinks of the village, and a bargain to put together.

## Name on the page's button.
const TITLE := "Trade"
## Group of the page's button in the list of pages.
const AREA := "Beyond"
## What the page is for, in one line.
const ABOUT := "What the four settlements buy and sell, and sending goods to them."
## Width of each half of the bargain. Unit: pixels.
const HALF := 316

## Who the player is dealing with. Unit: none. Range: a faction, or "trader" for the one who is here. Changed by: the player, and a trader who comes or leaves.
static var _with: String = "husbandry"
## Day on which the last trader the player was shown leaves, so that each new one is shown first, once. Unit: days. Range: 0 upward. Changed by: a new trader.
static var _shown: int = 0
## What the player means to buy, item -> pieces. Unit: pieces. Range: 1 to what they have. Changed by: the player.
static var _buy: Dictionary = {}
## What the player means to pay with, item -> pieces. Unit: pieces. Range: 1 to what is spare. Changed by: the player.
static var _sell: Dictionary = {}
## IDs of the people chosen for a caravan. Unit: person ID. Range: any number; one to three can go. Changed by: the player.
static var _people: Array = []


## Whether the page is listed for a new player yet: once the first season is over, or a trader came. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON or sim.state.trade.trader != ""


## What to show beside the page's name about `sim`: some words, and whether they need the player.
static func status(sim: Sim) -> Array:
	return ["Trader here", true] if sim.state.trade.trader else (["", false] if sim.state.trade.caravan.is_empty() else ["Caravan away", false])


## Fills `box` with the page about `sim`. Orders go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var mine: Dictionary = sim.state.trade # shorthand
	if _with == "trader" and mine.trader == "":
		_with = "husbandry"
		_buy = {}
		_sell = {}
	if mine.trader and mine.until != _shown and _buy.is_empty():
		_with = "trader"
		_sell = {}
		_shown = mine.until
	var again := func() -> void: # draws the page again after a choice
		Look.clear(box)
		fill(box, sim, send)
	var pick := func(other: String) -> void: # deals with someone else
		choose(other)
		again.call()
	if not mine.caravan.is_empty():
		Look.label(box, "%s went to %s, and will be home on %s with %s." % [Expeditions._names(sim, mine.caravan.people), Trade.list()[mine.caravan.to].name, Sim.date(mine.caravan.back).to_lower(), Trade.words(mine.caravan.buy)], Art.FROST, 14, 640)
	var tabs := HFlowContainer.new() # who to deal with
	box.add_child(tabs)
	if mine.trader:
		Look.choice(tabs, "Trader who is here", _with == "trader", pick.bind("trader"), "Leaves at the end of %s" % Sim.date(mine.until - 1).to_lower())
	for key in Trade.list():
		Look.choice(tabs, "%s, %d days" % [_big(Trade.list()[key].name), Country.days(sim, key)], _with == key, pick.bind(key), "There and back")
	var visit := _with == "trader" # whether the trader came to us
	var with: String = mine.trader if visit else _with # their faction
	_who(box, sim, send, with)
	_people = _people.filter(func(id: int) -> bool: return sim.people.has(id) and Expeditions.fit(sim, sim.people[id]))
	if not visit:
		_party(box, sim, again)
	var price := Trade.cost(sim, with, _buy, _people, visit) # what they ask
	var paid := Trade.value(sim, with, _sell) # what we offer
	var sum := Look.row(box) # the two totals, and striking the bargain
	Look.label(sum, "They ask %d, we offer %d" % [ceili(price), floori(paid)], Art.GOLD if paid >= price - 0.01 else Art.EMBER, 14)
	Look.button(sum, "Fill in the payment", func() -> void:
		_sell = Trade.payment(sim, with, price)
		again.call(), "Pays with what they want most").disabled = _buy.is_empty()
	var refusal := Trade.refusal(sim, with, _buy, _sell, _people, visit) # why nothing comes of it
	Look.button(sum, "Trade" if visit else "Send the caravan", func() -> void:
		send.call({"do": "trade", "buy": _buy.duplicate(), "sell": _sell.duplicate()} if visit else {"do": "caravan", "faction": with, "people": _people.duplicate(), "buy": _buy.duplicate(), "sell": _sell.duplicate()})
		_buy = {}
		_sell = {}
		again.call()).disabled = refusal != ""
	Look.label(box, refusal if refusal else ("What you get is put down in the middle of the village" if visit else "%d%% likely to be robbed. They take about %d meals' worth of food" % [roundi(Trade.risk(sim, _people) * 100), ceili(Trade.food_for(sim, with, _people.size()) / Factions.worth("meal"))]), Art.SLATE, 13, 640)

	var halves := Look.row(box) # what to buy beside what to pay with
	halves.add_theme_constant_override("separation", 16)
	var there := Trade.goods(sim, with, visit) # what they have
	var left := _half(halves, "They sell") # theirs
	for kind in there:
		_line(left, sim, kind, _buy, int(there[kind]), Trade.asks(sim, with, kind, _people, visit), Art.BONE, again)
	var right := _half(halves, "We pay with") # ours
	var ours := Factions.kinds(sim) # what the village has
	ours.sort_custom(func(a: String, b: String) -> bool: return _rank(sim, with, a) < _rank(sim, with, b))
	for kind in ours:
		_line(right, sim, kind, _sell, Factions.spare(sim, kind), Trade.pays(sim, with, kind), [Art.GOLD, Art.LEAF, Art.SLATE][_rank(sim, with, kind) / 100], again)
	if ours.is_empty():
		Look.label(right, "Nothing in store", Art.SLATE, 13)

## Deals with faction `with` from now on; the World map asks for this.
static func choose(with: String) -> void:
	_with = with
	_buy = {}
	_sell = {}


## `text` with a capital first letter.
static func _big(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Place of `kind` in our half: 0 for what faction `with` is short of in `sim`, from 100 for what it wants, and from 200 for the rest.
static func _rank(sim: Sim, with: String, kind: String) -> int:
	return 0 if sim.state.trade.short[with] == Quality.kind(kind) else (100 if Quality.kind(kind) in Trade.list()[with].wants else 200) + Data.items.keys().find(Quality.kind(kind))


## Adds to `box` what faction `with` is, thinks of the village in `sim` and wants. A gift goes through `send`.
static func _who(box: VBoxContainer, sim: Sim, send: Callable, with: String) -> void:
	var faction: Dictionary = Factions.list()[with] # who lives there
	var relation := Factions.relation(sim, with) # what they think
	var line := Look.row(box) # words beside the gift
	var name := Look.label(line, "%s  %+d%s" % [_big(faction.name), roundi(relation), ", enemies who raid" if relation < Factions.HOSTILE else (", won't trade" if relation < Factions.NO_TRADE else (", friends" if relation > 50.0 else ""))], Art.EMBER if relation < Factions.NO_TRADE else (Art.LEAF if relation > 20.0 else Art.BONE), 15) # their name
	name.tooltip_text = faction.text
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	var gift := Look.button(line, "Send food", func() -> void: send.call({"do": "gift", "faction": with}), "A gift of about %d meals' worth of food. It pleases them. Once a season" % roundi(Factions.GIFT_WORTH / Factions.worth("meal"))) # a gift
	gift.disabled = not Factions.may_give(sim, with) or Factions.parcel(sim, Factions.GIFT_WORTH).is_empty()
	Look.label(box, "Short of %s this season, and pays half as much again. Also wants %s." % [Data.items[sim.state.trade.short[with]].name, ", ".join(Trade.list()[with].wants.filter(func(kind: String) -> bool: return kind != sim.state.trade.short[with]).map(func(kind: String) -> String: return Data.items[kind].name))], Art.LEAF, 13, 640)


## Adds a column titled `title` to `parent` and returns it.
static func _half(parent: Node, title: String) -> VBoxContainer:
	var out := VBoxContainer.new() # the column
	out.custom_minimum_size.x = HALF
	parent.add_child(out)
	Look.label(out, title, Art.GOLD, 15)
	return out


## Adds a row for `kind` in `sim` to `parent`: how many of the `most` pieces are in `load`, at `price` each, written in `colour`. `again` draws the page after a change.
static func _line(parent: Node, sim: Sim, kind: String, load: Dictionary, most: int, price: float, colour: Color, again: Callable) -> void:
	var line := Look.row(parent) # the row
	var name := Look.label(line, _big(Quality.title(Quality.kind(kind), Quality.mark(kind), 2)) if not Quality.mark(kind).has("heirloom") else _big(Heirlooms.called(sim, Quality.mark(kind))), colour, 14) # what it is
	name.custom_minimum_size.x = 116
	name.tooltip_text = Data.items[Quality.kind(kind)].meaning
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	Look.label(line, "%.1f" % price, Art.SLATE, 13).custom_minimum_size.x = 34
	var step := clampi(roundi(10.0 / Factions.worth(kind)), 1, 10) # pieces for each press
	var change := func(by: int) -> void: # takes more or less of it
		load[kind] = clampi(int(load.get(kind, 0)) + by, 0, most)
		if load[kind] == 0:
			load.erase(kind)
		again.call()
	Look.button(line, "−", change.bind(-step), "%d fewer" % step).disabled = not load.has(kind)
	var count := Look.label(line, "%d of %d" % [load.get(kind, 0), most], Art.BONE if load.has(kind) else Art.SLATE, 13) # how many
	count.custom_minimum_size.x = 74
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.button(line, "+", change.bind(step), "%d more" % step).disabled = int(load.get(kind, 0)) >= most


## Adds the choice of who in `sim` goes with a caravan to `box`. `again` draws the page after a change.
static func _party(box: VBoxContainer, sim: Sim, again: Callable) -> void:
	Look.label(box, "Who goes? Each carries %d pieces. Good speakers pay less; company and weapons deter robbers." % Trade.CARRY, Art.GOLD, 14, 640)
	var faces := HFlowContainer.new() # everyone who could
	box.add_child(faces)
	for p in sim.living().filter(func(q: Person) -> bool: return Expeditions.fit(sim, q)):
		var choose := func() -> void: # picks or leaves out this person
			if p.id in _people:
				_people.erase(p.id)
			else:
				_people.append(p.id)
			again.call()
		Look.choice(faces, p.name, p.id in _people, choose, "Speech %d%s" % [roundi(Skills.level(p, "speech")), ", armed" if p.gear.has("weapon") else ""])
