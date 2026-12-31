extends RefCounted
## The Outside page of the Village window: the trader who is here, and what each faction thinks of the village.

## Name on the page's button.
const TITLE := "Outside"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Beyond"


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	return ["Trader here" if sim.state.factions.trader else "", sim.state.factions.trader != ""]


## Fills `box` with the page about `sim`. Deals and gifts go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var mine: Dictionary = sim.state.factions # shorthand
	if mine.trader:
		Look.label(box, "A trader from %s, here until the end of %s" % [Factions.list()[mine.trader].name, Sim.date(mine.until - 1).to_lower()], Art.GOLD, 15, 620)
		for k in mine.deals.size():
			var deal: Dictionary = mine.deals[k] # one offer
			var line := Look.row(box) # button beside words
			var have := Factions.spare(sim, deal.give[0]) # what the village could pay with
			var button := Look.button(line, "Trade", func() -> void: send.call({"do": "trade", "deal": k}), "What you get is put down in the middle of the village") # the choice
			button.disabled = have < deal.give[1]
			Look.label(line, "You get %s for %s" % [Factions.goods(deal.get), Factions.goods(deal.give)])
			Look.label(line, "(you have %d)" % have, Art.SLATE, 13)
	else:
		Look.label(box, "No trader is here. One comes most seasons from any faction that doesn't dislike you.", Art.SLATE, 13, 620)
	Look.label(box, "The four factions", Art.GOLD, 15)
	for key in Factions.list():
		var faction: Dictionary = Factions.list()[key] # one of them
		var relation := Factions.relation(sim, key) # what they think
		var line := Look.row(box) # button beside words
		var button := Look.button(line, "Send food", func() -> void: send.call({"do": "gift", "faction": key}), "Costs about %d meals' worth of food and pleases them. Once a season" % roundi(Factions.GIFT_WORTH / Factions.worth("meal"))) # a gift
		button.disabled = not Factions.may_give(sim, key) or Factions.parcel(sim, Factions.GIFT_WORTH).is_empty()
		var words := VBoxContainer.new() # who they are
		line.add_child(words)
		Look.label(words, "%s  %+d%s" % [faction.name.left(1).to_upper() + faction.name.substr(1), roundi(relation), ", enemies who raid" if relation < Factions.HOSTILE else (", friends" if relation > 50.0 else "")], Art.EMBER if relation < Factions.NO_TRADE else (Art.LEAF if relation > 20.0 else Art.BONE), 14)
		Look.label(words, faction.text, Art.SLATE, 13, 500)
