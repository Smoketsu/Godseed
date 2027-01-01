extends RefCounted
## The Decisions page of the Village window: what waits for the player's answer, and what was decided before.

## Name on the page's button.
const TITLE := "Decisions"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "Questions that wait for your answer, and what you decided before."


## Whether the page is listed for a new player yet: once there is one, or the first year is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return not sim.state.matters.open.is_empty() or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var waits: bool = not sim.state.matters.open.is_empty() # whether there is one
	return ["1 waiting" if waits else "", waits]


## Fills `box` with the page about `sim`. The answer goes through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var matter: Dictionary = sim.state.matters.open # what waits, or empty
	if matter.is_empty():
		Look.label(box, "Nothing to decide now." if sim.day >= Sim.DAYS_PER_YEAR else "Nothing to decide yet. From the second year, something comes up most seasons.", Art.SLATE, 14, 620)
	else:
		var info: Dictionary = Matters.list()[matter.key] # what it is
		Look.label(box, Matters.words(matter, info.name), Art.EMBER, 15)
		Look.label(box, Matters.words(matter, info.text), Art.BONE, 14, 620)
		for k in info.options.size():
			var option: Dictionary = info.options[k] # one answer
			var refusal := Matters.why_not_choose(sim, matter, option) # why it can't be given
			var button := Look.button(box, Matters.words(matter, option.name), func() -> void: send.call({"do": "decide", "option": k}), refusal) # gives it
			button.disabled = refusal != ""
			button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			Look.label(box, "%s.%s" % [Matters.words(matter, option.does), " Costs %s." % " and ".join(Matters.price(sim, option).map(Factions.goods)) if option.has("cost") and refusal == "" else ""], Art.SLATE, 13, 620)
			if refusal:
				Look.label(box, refusal + ".", Art.EMBER, 13, 620)
		Look.label(box, "If you don't answer by the end of %s, it will be \"%s\"." % [Sim.date(matter.until - 1).to_lower(), Matters.words(matter, info.options[info.silent].name)], Art.FROST, 13, 620)
	Look.label(box, "What was decided", Art.GOLD, 15)
	var past := sim.events.filter(func(event: Dictionary) -> bool: return event.kind == "decided") # answers so far
	past.reverse()
	for event in past.slice(0, 8):
		Look.label(box, "%s: %s" % [Sim.date(event.day), event.text], Art.BONE, 13, 620)
	if past.is_empty():
		Look.label(box, "Nothing yet.", Art.SLATE, 13)
