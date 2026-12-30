extends RefCounted
## The Study page of the Village window: every idea, and which one is being studied.

## Name on the page's button.
const TITLE := "Study"


## Fills `box` with the page about `sim`. The choice goes through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var mine: Dictionary = sim.state.research # shorthand
	var desks := sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "desk" and b.built).size() # places to study
	Look.label(box, "Someone with the Study job works at a desk on one idea at a time. %s" % ("Build a desk first." if desks == 0 else "One person fits at each desk, and you have %d." % desks), Art.SLATE, 13, 620)
	for key in Data.more.research.own.ideas:
		var idea: Dictionary = Data.more.research.own.ideas[key] # one idea
		var line := Look.row(box) # button beside words
		var share: float = 1.0 if key in mine.known else mine.done.get(key, 0.0) / Research.needs(sim, key) # how much is done
		var chosen: bool = mine.idea == key # whether it is being studied
		var button := Look.choice(line, "Known" if key in mine.known else ("Studying" if chosen else "Study"), chosen, func() -> void: send.call({"do": "study", "idea": "" if chosen else key}), "Click to stop" if chosen else "") # the choice
		button.custom_minimum_size.x = 90
		button.disabled = key in mine.known
		var words := VBoxContainer.new() # what it is
		line.add_child(words)
		Look.label(words, idea.name, Art.LEAF if key in mine.known else (Art.GOLD if chosen else Art.BONE), 15)
		Look.label(words, idea.text, Art.SLATE, 13, 440)
		Look.bar(line, share, Art.LEAF)
