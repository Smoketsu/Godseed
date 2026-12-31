extends RefCounted
## The Rule page of the Village window: good and evil, dread, and the dark acts.

## Name on the page's button.
const TITLE := "Rule"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	return [Deeds.words(sim), false]


## Fills `box` with the page about `sim`. `send` gives an order.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	var own: Dictionary = Data.more.deeds.own # the acts
	Look.label(box, "%s (%+d)" % [Deeds.words(sim), roundi(state.rule)], Art.GOLD, 16)
	Look.label(box, "Your rule goes from -100 to 100. Saving people raises it. Forcing them, and the acts below, lower it.", Art.SLATE, 13, 620)
	for one in state.why.slice(-5):
		Look.label(box, "%+d  %s" % [roundi(one.by), one.text], Art.LEAF if one.by > 0 else Art.EMBER, 13, 620)
	if state.dread > 0.0 or not state.grudges.is_empty():
		Look.label(box, "Dread %d. It keeps %d things unsaid, and wears off by %d each season. When it is gone, all of them are said at once." % [roundi(state.dread), state.grudges.size(), sim.tune.dread_fades], Art.EMBER, 14, 620)
	var shown := CheckBox.new() # whether the acts are offered
	shown.text = "Show the dark acts, here and under Work on people's cards"
	shown.button_pressed = state.shown
	shown.toggled.connect(func(on: bool) -> void: send.call({"do": "deeds_shown", "on": on}))
	box.add_child(shown)
	if not state.shown:
		return
	Look.label(box, "Your people carry these out, and may refuse. Children can never be chosen.", Art.SLATE, 13, 620)
	for act in own.acts:
		var info: Dictionary = own.acts[act] # what it is
		Look.label(box, "%s (rule %d). %s" % [info.name, info.rule, info.does], Art.BONE, 13, 620)
		match act:
			"blood":
				var why := Deeds.why_not_do(sim, "blood", null) # why it can't be done now
				if why:
					Look.label(box, why, Art.SLATE, 13)
				else:
					Look.button(box, info.name, func() -> void: send.call({"do": "deed", "act": "blood"}), "It can't be undone.")
			"tithe":
				Look.choice(box, "The tithe is taken" if state.tithe else "Begin the tithe", state.tithe, func() -> void: send.call({"do": "deed", "act": "tithe", "on": not state.tithe}), "Click to end it" if state.tithe else "Taken at the start of each season.")
			"eat":
				for b in Deeds.fresh_graves(sim):
					Look.button(box, "Open %s's grave" % sim.people[b.owner].name, func() -> void: send.call({"do": "deed", "act": "eat", "building": b.id}), "It can't be undone.")
