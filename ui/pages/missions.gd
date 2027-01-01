extends RefCounted
## The Missions page of the Village window: what is open now, and what has been found of the mystery.

## Name on the page's button.
const TITLE := "Missions"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "Things someone wants done by a last day, and the trail of the mystery."


## Whether the page is listed for a new player yet: once one is open, or the first year is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return not sim.state.missions.open.is_empty() or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var open: int = sim.state.missions.open.size() # how many
	return ["%d open" % open if open else "", not Missions.alerts(sim).is_empty()]


## Fills `box` with the page about `sim`. `send` gives an order.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var state: Dictionary = sim.state.missions # shorthand
	var own: Dictionary = Data.more.missions.own # the words
	Look.label(box, "Missions" if state.open else "No missions are open. New ones come every few days once the egg has hatched.", Art.GOLD if state.open else Art.SLATE, 15, 620)
	for one in state.open:
		var info: Dictionary = own.kinds[one.kind] # what it is
		Look.label(box, "%s, %d days left" % [info.name, maxi(0, one.day - sim.day)], Art.BONE, 14)
		Look.label(box, one.text, Art.SLATE, 13, 620)
		if Missions.away_for(sim, one.kind):
			Look.label(box, "Someone is on their way.", Art.LEAF, 13)
		elif info.has("trip"):
			var row := HFlowContainer.new() # who could go
			row.custom_minimum_size.x = 620
			box.add_child(row)
			for p in sim.living():
				if Missions.can_go(sim, p):
					Look.button(row, "%s %s" % [info.button, p.name], func() -> void: send.call({"do": "mission", "kind": one.kind, "person": p.id}), info.hint)
		elif info.has("button"):
			if sim.state.worship.ichor >= Missions.VIAL:
				Look.button(box, info.button, func() -> void: send.call({"do": "mission", "kind": one.kind}), info.hint)
			else:
				Look.label(box, "You need %d ichor for it." % Missions.VIAL, Art.EMBER, 13)
	Look.label(box, "The mystery", Art.GOLD, 15)
	for k in state.clues.size():
		Look.label(box, "%s (%s)" % [own.clues[k].title, Sim.date(state.clues[k].day)], Art.BONE, 14)
		Look.label(box, state.clues[k].text, Art.SLATE, 13, 620)
	if state.truth:
		Look.label(box, "The Idol page now says what people believe is doing to the god.", Art.FROST, 13, 620)
	else:
		Look.label(box, own.waiting[state.clues.size()], Art.SLATE, 13, 620)
