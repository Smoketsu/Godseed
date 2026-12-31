extends RefCounted
## The Rooms page of the Village window: every type of room, what makes it and how many there are.

## Name on the page's button.
const TITLE := "Rooms"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var count: int = sim.state.rooms.types.size() # rooms of some type
	return ["%d room%s" % [count, "" if count == 1 else "s"] if count else "", false]


## Fills `box` with the page about `sim`. There is nothing to choose, so `_send` isn't used.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	Look.label(box, "A space closed in by walls and a door becomes a type of room when you put the right furniture in it. Fires, stoves and shelves can stand in any room. Point at a room to see what it is.", Art.SLATE, 13, 620)
	var have := {} # type -> how many rooms are of it
	for room in sim.map.all_rooms():
		var key := Rooms.kind(sim, room) # what this one is
		have[key] = have.get(key, 0) + 1
	for key in Data.more.rooms.own.types:
		var type: Dictionary = Data.more.rooms.own.types[key] # one type
		var count: int = have.get(key, 0) # how many there are
		if key == Rooms.MIXED and count == 0:
			continue
		Look.label(box, "%s: %s" % [type.name, count if count else "none yet"], Art.GOLD if count else Art.BONE, 15)
		Look.label(box, ("%s. " % type.needs if type.has("needs") else "") + type.gives, Art.SLATE, 13, 620)
