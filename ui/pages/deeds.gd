extends RefCounted
## The Rule page of the Village window: good and evil, dread, and the dark acts.

## Name on the page's button.
const TITLE := "Rule"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "How good or evil your rule has been, and what people dare to say about it."


## Whether the page is listed for a new player yet: once the egg has hatched. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.god != null or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	return [Deeds.words(sim), not Vats.notices(sim).is_empty()]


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
	_vats(box, sim, send)
	var shown := CheckBox.new() # whether the acts are offered
	shown.text = "Show the dark acts, here and under Work on people's cards"
	shown.button_pressed = state.shown
	shown.toggled.connect(func(on: bool) -> void: send.call({"do": "deeds_shown", "on": on}))
	box.add_child(shown)
	if not state.shown:
		return
	Look.label(box, "Your people carry these out, and may refuse. Children can never be chosen.", Art.SLATE, 13, 620)
	for act in own.acts:
		if own.acts[act].at == "vat":
			continue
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


## The flesh vats, in `box`, once they are found: what they are, each vat, whoever woke, and the way out. `sim` is the game and `send` gives an order.
static func _vats(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var state: Dictionary = sim.state.vats # shorthand
	if state.found < 0 or sim.tune.allow_vats == 0.0:
		return
	Look.label(box, "The flesh vats", Art.GOLD, 16)
	for c in Vats.all(sim).filter(func(c: Creature) -> bool: return not Vats.asleep(c)):
		for line in Vats.creature_lines(sim, c):
			Look.label(box, line[0], Art.EMBER, 13, 620)
		var row := Look.row(box) # what to do about them
		for one in Vats.creature_buttons(sim, c):
			Look.button(row, one[0], func() -> void: send.call(one[1]), one[2])
	if state.sealed >= 0:
		Look.label(box, "The vats are shut." if not state.used.is_empty() else "The husk is sealed. The Sealed and the Last Oath think better of you for it.", Art.SLATE, 13, 620)
		return
	if state.used.is_empty():
		Look.label(box, "A husk was found with a warm room in it. Studied (Study page), it would grow bodies without minds, from ichor and our dead, for the acts below. People dislike that less than killing, at first. You can also leave it alone.", Art.BONE, 13, 620)
	else:
		Look.label(box, "%d grown so far. %s" % [state.grown, Data.more.vats.own.known[state.known]], Art.BONE, 13, 620)
	if Vats.all(sim).any(Vats.asleep):
		Look.label(box, "One is ready. Once the dark acts below are shown, click the vat's sleeper on the map to choose one for them.", Art.SLATE, 13, 620)
	for b in Vats.vats(sim):
		var why := Vats.why_not_grow(sim, b) # why nothing can be grown in it
		if why:
			Look.label(box, "A vat: %s" % why.to_lower(), Art.SLATE, 13)
		else:
			var dead: Person = sim.people[Vats.graves(sim)[0].owner] # whose grave would be opened
			Look.button(box, "Grow one from %s's grave" % dead.name, func() -> void: send.call({"do": "vat", "building": b.id}), "%d ichor and %d days. This is the grave that is missed least. Rule %d." % [Vats.ICHOR, Vats.GROWS, Vats.RULE.grow])
	if state.used.is_empty():
		Look.button(box, "Seal the husk", func() -> void: send.call({"do": "vats_seal"}), "For good. Rule rises by %d, and the Sealed and the Last Oath think %d better of you." % [Vats.RULE.seal, Vats.PLEASED[0]])
	else:
		Look.button(box, "Shut the vats", func() -> void: send.call({"do": "vats_seal"}), "For good. Whoever isn't awake is let go. The families learn whose graves were opened. Rule rises by %d." % Vats.RULE.seal)
