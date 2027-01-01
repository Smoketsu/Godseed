extends RefCounted
## The Government page of the Village window: the leader, approval and the three laws.

## Name on the page's button.
const TITLE := "Government"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "Who leads, what people think of how you rule, and three laws to choose."


## Whether the page is listed for a new player yet: once the first summer is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON * 2


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var approval: float = sim.state.government.approval # shorthand
	return ["Approval %d" % roundi(approval), approval < Government.UNREST]


## Fills `box` with the page about `sim`. Changes go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var mine: Dictionary = sim.state.government # shorthand
	var lead := Government.leader(sim) # who leads
	Look.label(box, "%s leads the village." % lead.name if lead else "Nobody leads yet. The adults choose someone at midnight.", Art.GOLD, 15)
	Look.label(box, "The adults choose again each spring. To put someone else in charge, use the button on their card.", Art.SLATE, 13, 620)
	var line := Look.row(box) # approval
	Look.label(line, "Approval %d" % roundi(mine.approval)).custom_minimum_size.x = 100
	Look.bar(line, mine.approval / 100.0, Look.health_colour(mine.approval / 100.0), 200)
	Look.label(line, "heading for %d" % roundi(Government.aim(sim)), Art.SLATE, 13)
	for pair in Government.reasons(sim):
		if absf(pair[1]) >= 1.0:
			Look.label(box, "    %+d  %s" % [roundi(pair[1]), pair[0]], Art.LEAF if pair[1] > 0 else Art.EMBER, 13)
	Look.label(box, "Below %d, one unhappy person leaves each season. Each person who runs out of food costs %d." % [Government.UNREST, Government.HUNGER_COST], Art.SLATE, 13, 620)
	for key in Data.more.government.own.laws:
		var law: Dictionary = Data.more.government.own.laws[key] # one law
		Look.label(box, law.name, Art.GOLD, 15)
		var row := Look.row(box) # its settings
		for setting in law.settings:
			Look.choice(row, law.settings[setting].name, Government.law(sim, key) == setting, func() -> void: send.call({"do": "law", "law": key, "setting": setting}), law.settings[setting].text)
		Look.label(box, law.settings[Government.law(sim, key)].text, Art.SLATE, 13, 620)
