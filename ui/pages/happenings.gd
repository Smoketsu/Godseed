extends RefCounted
## The Year ahead page of the Village window: the year's trouble and what helps against it, then what has happened.

## Name on the page's button.
const TITLE := "Year ahead"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "The trouble this year brings, when it strikes, and what helps against it."


## Whether the page is listed for a new player yet: once trouble is coming, or the first year is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return not Happenings.alerts(sim).is_empty() or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var trouble := not Happenings.alerts(sim).is_empty() # whether it is here or next season
	return [("Trouble now" if Happenings.troubled(sim, sim.state.happenings.trouble) else "Trouble coming") if trouble else "", trouble]


## Fills `box` with the page about `sim`. There is nothing to order here, so `_send` isn't used.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	var key: String = sim.state.happenings.trouble # this year's trouble
	if key and sim.season() >= Happenings.strikes(key) - 1 and sim.season() <= Happenings.strikes(key):
		var info: Dictionary = Data.more.happenings.own.troubles[key] # what it is
		Look.label(box, "%s %s" % [info.name, "is here" if Happenings.troubled(sim, key) else "is coming next season"], Art.EMBER, 15)
		Look.label(box, info.text, Art.BONE, 14, 620)
		Look.label(box, "What helps: %s" % info.helps, Art.LEAF, 14, 620)
	else:
		Look.label(box, "No sign of trouble." if sim.day >= Sim.DAYS_PER_YEAR else "The first year brings only winter. From the second, each year brings one trouble, announced a season ahead.", Art.LEAF, 14, 620)
	Look.label(box, "What has happened", Art.GOLD, 15)
	var past := sim.events.filter(func(event: Dictionary) -> bool: return event.kind in ["happening", "omen", "trouble"]) # events and troubles so far
	past.reverse()
	for event in past.slice(0, 12):
		Look.label(box, "%s: %s" % [Sim.date(event.day), event.text], Art.BONE, 13, 620)
	if past.is_empty():
		Look.label(box, "Nothing out of the ordinary yet.", Art.SLATE, 13)
