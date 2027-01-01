extends RefCounted
## The Growth page of the Village window: the god's age and body, and what turns Hearth into Village.

## Name on the page's button.
const TITLE := "Growth"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "How old and big the god is, and what it takes to become a village."


## Whether the page is listed for a new player yet: once the egg has hatched. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.god != null or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var ready := Growing.stage(sim) == 0 and Growing.needs(sim).all(func(one: Array) -> bool: return one[1]) # whether the festival can be held
	if Mortal.gone(sim):
		return ["An egg again" if sim.state.mortal.phase == "egg" else "Dead", sim.state.mortal.phase == "egg" and sim.state.mortal.choice == ""]
	return ["Festival ready" if ready else ("Aged %d" % int(Growing.age(sim)) if sim.god else "An egg"), ready]


## Fills `box` with the page about `sim`. `send` gives an order.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var own: Dictionary = Data.more.growing.own # shorthand
	if Mortal.gone(sim):
		for line in Mortal.lines(sim):
			Look.label(box, line[0], Art.BONE if line[1] == "plain" else Art.SLATE, 14, 620)
		if sim.state.mortal.phase == "egg":
			var both := Look.row(box) # the two choices
			for choice in [["hatch", "Warm it and hatch it", "People keep fires by it, and it takes ichor from the shrine"], ["leave", "Leave it cold", "People live without a god. You can change your mind"]]:
				Look.choice(both, choice[1], sim.state.mortal.choice == choice[0], func() -> void: send.call({"do": "egg", "choice": choice[0]}), choice[2])
	elif sim.god == null:
		Look.label(box, "The god is still an egg.", Art.SLATE, 14, 620)
	else:
		Look.label(box, "%s, aged %d" % [sim.god.name, int(Growing.age(sim))], Art.GOLD, 16)
		Look.label(box, "%s. It eats as much as %s people." % [Growing.now(sim).name, String.num(Growing.appetite(sim), 1)], Art.BONE, 14, 620)
		var next := Growing.size(sim) + 1 # its next size
		if next < own.sizes.size():
			Look.label(box, "It will be %s at age %d, if %d people live here. It never shrinks." % [own.sizes[next].name.to_lower(), own.sizes[next].age, own.sizes[next].people], Art.SLATE, 13, 620)
		Look.label(box, "It can heal people by itself now, a little." if Growing.age(sim) >= Growing.MENDS_AT else "From age %d it will heal people by itself, a little." % Growing.MENDS_AT, Art.SLATE, 13, 620)
	Look.label(box, "This is a %s" % own.stages[Growing.stage(sim)], Art.GOLD, 16)
	if Growing.stage(sim) > 0:
		Look.label(box, "People choose their own tasks. You still set jobs and plan buildings, and give direct orders in an emergency.", Art.BONE, 13, 620)
		return
	Look.label(box, "A Hearth can become a Village when you choose. People then put the work they love first, and stop taking direct orders except in an emergency.", Art.SLATE, 13, 620)
	for one in Growing.needs(sim):
		Look.label(box, ("✓ " if one[1] else "○ ") + one[0], Art.LEAF if one[1] else Art.SLATE, 13)
	if Growing.needs(sim).all(func(one: Array) -> bool: return one[1]):
		Look.button(box, "Hold the festival", func() -> void: send.call({"do": "stage"}), "Hearth becomes Village. It can't be undone.")
