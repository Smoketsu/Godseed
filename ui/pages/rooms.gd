extends RefCounted
## The Rooms page of the Village window: every type of room, what makes it and how many there are.

## Name on the page's button.
const TITLE := "Rooms"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "What each room counts as, how comfortable it is, and what would make it better."


## Whether the page is listed for a new player yet: once there is a room of some type. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return not sim.state.rooms.types.is_empty() or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var count: int = sim.state.rooms.types.size() # rooms of some type
	return ["Expect better", true] if not Rooms.alerts(sim).is_empty() else ["%d room%s" % [count, "" if count == 1 else "s"] if count else "", false]


## Fills `box` with the page about `sim`. There is nothing to choose, so `_send` isn't used.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	var people := sim.living().filter(func(p: Person) -> bool: return p.more.has("comfort")) # everyone who has lived here for a moment
	var mean := func(what: String) -> int: return roundi(people.reduce(func(sum: float, p: Person) -> float: return sum + p.more.comfort[what], 0.0) / maxi(1, people.size())) # an average over them
	Look.label(box, "%s: people have a comfort of %d and expect %d" % [Comfort.step(sim).name, mean.call("has"), mean.call("expects")], Art.EMBER if mean.call("has") < mean.call("expects") else Art.LEAF, 15)
	Look.label(box, "The colony is worth %d. As that grows, people come to expect more. They hope for %s." % [roundi(Comfort.wealth(sim)), Comfort.step(sim).hopes], Art.SLATE, 13, 620)
	var wish := Comfort.common_wish(sim) # what would help
	if wish:
		Look.label(box, "What would help most: %s." % wish, Art.BONE, 13, 620)
	Look.label(box, "A space closed in by walls and a door becomes a type of room when you put the right furniture in it. Fires, stoves and shelves can stand in any room. Point at a room to see what it is.", Art.SLATE, 13, 620)
	var have := {} # type -> how many rooms are of it
	var best := {} # type -> comfort of the best one
	for room in sim.map.all_rooms():
		var key := Rooms.kind(sim, room) # what this one is
		have[key] = have.get(key, 0) + 1
		best[key] = maxf(best.get(key, 0.0), Comfort.of_room(sim, room))
	for key in Data.more.rooms.own.types:
		var type: Dictionary = Data.more.rooms.own.types[key] # one type
		var count: int = have.get(key, 0) # how many there are
		if key == Rooms.MIXED and count == 0:
			continue
		Look.label(box, "%s: %s" % [type.name, "%d, comfort %s%d" % [count, "up to " if count > 1 else "", roundi(best[key])] if count else "none yet"], Art.GOLD if count else Art.BONE, 15)
		Look.label(box, ("%s. " % type.needs if type.has("needs") else "") + type.gives, Art.SLATE, 13, 620)
