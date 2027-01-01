extends RefCounted
## The Study page of the Village window: every idea, and which one is being studied.

## Name on the page's button.
const TITLE := "Study"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "Ideas to study at a desk. Each lets people build or make something new."


## Whether the page is listed for a new player yet: once the first season is over, or there is a desk. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON or sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "desk")


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var mine: Dictionary = sim.state.research # shorthand
	if mine.idea:
		return ["%d%%" % int(100.0 * mine.done.get(mine.idea, 0.0) / Research.needs(sim, mine.idea)), false]
	var choose := not Research.alerts(sim).is_empty() # whether a desk stands idle
	return ["Choose one" if choose else "", choose]


## Fills `box` with the page about `sim`. The choice goes through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var mine: Dictionary = sim.state.research # shorthand
	var desks := sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "desk" and b.built).size() # places to study
	Look.label(box, "Someone with the Study job works at a desk on one idea at a time. %s" % ("Build a desk first." if desks == 0 else "One person fits at each desk, and you have %d." % desks), Art.SLATE, 13, 620)
	for key in Data.more.research.own.ideas:
		if Research.waits_for(sim, key) == key and key not in mine.known:
			continue
		var idea: Dictionary = Data.more.research.own.ideas[key] # one idea
		var line := Look.row(box) # button beside words
		var share: float = 1.0 if key in mine.known else mine.done.get(key, 0.0) / Research.needs(sim, key) # how much is done
		var chosen: bool = mine.idea == key # whether it is being studied
		var button := Look.choice(line, "Known" if key in mine.known else ("Studying" if chosen else "Study"), chosen, func() -> void: send.call({"do": "study", "idea": "" if chosen else key}), "Click to stop" if chosen else "") # the choice
		button.custom_minimum_size.x = 90
		var first := Research.waits_for(sim, key) # what must be known before it
		button.disabled = key in mine.known or first != ""
		var words := VBoxContainer.new() # what it is
		line.add_child(words)
		Look.label(words, idea.name, Art.LEAF if key in mine.known else (Art.GOLD if chosen else Art.BONE), 15)
		Look.label(words, idea.text + (" First study %s." % Data.more.research.own.ideas[first].name.to_lower() if first and key not in mine.known else ""), Art.SLATE, 13, 440)
		Look.bar(line, share, Art.LEAF)
