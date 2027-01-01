extends RefCounted
## The Health page of the Village window: who is hurt or ill, and how it is going.

## Name on the page's button.
const TITLE := "Health"
## Group it is listed in. One of Windows.AREAS.
const AREA := "People"
## What the page is for, in one line.
const ABOUT := "Who is hurt or ill, how bad it is, and who looks after them."


## Whether the page is listed for a new player yet: once somebody is hurt or ill, or has died. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.people.values().any(func(p: Person) -> bool: return not p.wounds.is_empty() or not p.illness.is_empty() or not p.alive)


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var hurt := sim.living().filter(func(p: Person) -> bool: return not p.wounds.is_empty() or not p.illness.is_empty()) # who isn't well
	return ["%d hurt or ill" % hurt.size() if hurt else "All well", hurt.any(Body.untreated)]


## Fills `box` with the page about `sim`. Orders would go through `_send`, but there are none here.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	Look.label(box, "Whoever is nearest treats the wounded. A bed heals people half as fast again.", Art.SLATE, 13, 620)
	var well: Array = [] # names of people with nothing wrong
	for p in sim.living():
		if p.wounds.is_empty() and p.illness.is_empty() and p.scars.is_empty() and Losses.of(p).is_empty():
			well.append(p.name)
			continue
		Look.label(box, "%s: %d%% health%s" % [p.name, roundi(p.condition * 100), ", collapsed" if p.fallen else ""], Art.GOLD, 14)
		for w in p.wounds:
			Look.label(box, "    %s, %d%%, %s" % [Body.words(w), roundi(w.size * 100), "gone bad" if w.bad else ("treated" if w.care > 0.0 else "untreated")], Art.BONE if w.care > 0.0 else Art.EMBER, 13)
		if not p.illness.is_empty():
			Look.label(box, "    %s: %d%% ill, %d%% fought off, %s" % [Body.ailment(p).trim_prefix("the ").capitalize(), roundi(p.illness.sick * 100), mini(99, roundi(p.illness.fight * 100)), "looked after" if p.illness.care > 0.0 else "nobody has seen to it"], Art.BONE if p.illness.care > 0.0 else Art.EMBER, 13)
		for lost in Losses.of(p):
			Look.label(box, "    " + Losses.words(lost), Art.EMBER, 13)
		for key in p.scars:
			Look.label(box, "    Has a %s" % Data.more.body.own.parts[key].scar, Art.SLATE, 13)
	if not well.is_empty():
		Look.label(box, "Well: %s" % ", ".join(well), Art.LEAF, 13, 620)
