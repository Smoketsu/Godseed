class_name Rooms
extends RefCounted
## What each closed room is, from the furniture in it. data/more/rooms.json holds the types, so new furniture or a new type needs no code.
##
## A type there has
##   name, needs, gives  words for the player
##   furniture     building kinds that make it
##   least, most   how many of them it takes, 1 and no limit if left out
##   side          true if that furniture may also stand in other rooms, such as a stove that warms a bedroom. It only counts where nothing else does
##   sleep, eat    [memory, mood points] left by sleeping in a bed or eating at a table here
##   pace          step of a task -> how much faster it goes here, as a multiplier
##   spoils        how fast food spoils here, as a multiplier
##   hit           how much more often those who sleep here land a blow, as a multiplier
## sim.state.rooms holds types: the first tile of each room -> its type. Rooms without one are left out. It is worked out again at every slow update.
## In every function here `sim` is the game, `p` is a person, `b` is a building and `room` is the first tile of a room, as WorldMap.room_of() gives it.

## Type of a room with furniture for several types.
const MIXED := "mixed"


## Nothing is worked out yet.
static func start(_sim: Sim) -> Dictionary:
	return {"types": {}}


## Works out every room again, as walls and furniture may have changed.
static func update(sim: Sim) -> void:
	var types := {} # what each room is
	for room in sim.map.all_rooms():
		var key := kind(sim, room) # its type
		if key != "":
			types[room] = key
	sim.state.rooms.types = types


## What `room` is right now: a key of "types" in the data file, or "" for a plain room and for outdoors.
static func kind(sim: Sim, room: int) -> String:
	if Prisoners.prison(sim, room):
		return "cell"
	var pieces := {} # finished furniture here, building kind -> how many
	for i in sim.map.all_rooms().get(room, []):
		var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
		if b and b.built:
			var what: String = Data.buildings[b.kind].get("as", b.kind) # a joined bed counts as a bed
			pieces[what] = pieces.get(what, 0) + 1
	var main := "" # type its main furniture makes
	var side := "" # type its other furniture would make
	var types: Dictionary = Data.more.rooms.own.types # shorthand
	for key in types:
		var count := 0 # pieces that count toward this type
		for piece in types[key].furniture:
			count += pieces.get(piece, 0)
		if count < types[key].get("least", 1) or count > types[key].get("most", count):
			continue
		if types[key].get("side", false):
			side = key if side == "" else side
		elif main != "":
			return MIXED
		else:
			main = key
	return side if main == "" else main


## What the type of the room at grid position `i` says about `what`, such as "sleep", or `plain` if it says nothing.
static func gives(sim: Sim, i: int, what: String, plain: Variant) -> Variant:
	var key: String = sim.state.rooms.types.get(sim.map.room_of(i), "") # its type
	return Data.more.rooms.own.types[key].get(what, plain) if key != "" else plain


## The same for the room that `b` stands in: what it says about `what`, or `plain`. `b` may be null.
static func around(sim: Sim, b: Building, what: String, plain: Variant) -> Variant:
	return gives(sim, WorldMap.index(b.cell), what, plain) if b else plain


## Work goes faster in the right room. The room is that of the furniture they work at.
static func pace(sim: Sim, p: Person) -> float:
	var step: Array = p.task.steps[p.task.at] # what they are doing
	if step.size() < 2 or not step[1] is int:
		return 1.0
	return around(sim, sim.buildings.get(step[1]), "pace", {}).get(step[0], 1.0)


## Food keeps longer in a kitchen or storeroom. `item` is the stack.
static func spoils(sim: Sim, item: Item) -> float:
	return gives(sim, WorldMap.index(item.cell), "spoils", 1.0)


## How much more often `p` lands a blow because of where their bed is, as a multiplier.
static func hits(sim: Sim, p: Person) -> float:
	for b in sim.buildings.values():
		if b.is_a("bed") and b.built and b.owner == p.id:
			return around(sim, b, "hit", 1.0)
	return 1.0


## What to call `room`: "Kitchen", or "Room" for a plain one.
static func title(sim: Sim, room: int) -> String:
	return Data.more.rooms.own.types.get(kind(sim, room), {"name": "Room"}).name


## What `room` gives, or how to make it into something, and how comfortable it is.
static func about(sim: Sim, room: int) -> String:
	var hope: String = Comfort.lacks(sim, room, "")[1] # what would make it better
	return Data.more.rooms.own.types.get(kind(sim, room), {"gives": "Furniture decides what a room is, such as a bed or a table."}).gives + " Comfort %d of 100" % roundi(Comfort.of_room(sim, room)) + (", and %s would help most." % hope if hope else ".")


## Warns when people have long lived worse than they expect.
static func alerts(sim: Sim) -> Array:
	return ["People expect to live better. The Rooms page says what would help"] if Comfort.average(sim) < Comfort.GRUMBLE else []
