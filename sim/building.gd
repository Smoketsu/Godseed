class_name Building
extends SimRecord
## Something built, or a plan waiting to be built.

## Permanent ID. Unit: none. Range: 1 upward. Changed by: set once, never reused.
var id: int = 0
## Key into data/buildings.json. Unit: none. Range: any key there. Changed by: set once.
var kind: String = ""
## Map this stands on. Unit: map ID. Range: 0, the only map so far. Changed by: nothing yet.
var map_id: int = 0
## Tile and layer (z is -1 below, 0 ground, 1 above). Unit: tiles. Range: inside the map. Changed by: set once.
var cell: Vector3i = Vector3i.ZERO
## False while this is only a plan. Unit: none. Range: true or false. Changed by: finishing the building work.
var built: bool = false
## Materials brought so far, item kind -> pieces. Unit: pieces. Range: 0 to the cost. Changed by: deliveries.
var delivered: Dictionary = {}
## True when the player wants it taken down. Unit: none. Range: true or false. Changed by: the Remove and Cancel tools.
var removing: bool = false
## Wood left to burn. Unit: wood. Range: 0 to the kind's fuel capacity. Changed by: refuelling, burning.
var fuel: float = 0.0
## True while the fire burns. Unit: none. Range: true or false. Changed by: fuel, cold and nightfall.
var lit: bool = false
## Person who sleeps in this bed, or who lies in this grave. Unit: person ID. Range: 0 for nobody, or an ID. Changed by: going to bed, death.
var owner: int = 0
## True if it is planned again once it is gone, because someone shut in is taking it down or something broke it. Unit: none. Range: true or false. Changed by: being shut in, raiders, falling walls, the player's own orders.
var rebuild: bool = false
## What the systems in Data.SYSTEMS keep about this building, system -> plain data. Unit: see each system. Range: any. Changed by: those systems.
var more: Dictionary = {}


## True if this is a `what`, or a better one that does the same, such as a joined bed: see "as" in its data.
func is_a(what: String) -> bool:
	return kind == what or Data.buildings[kind].get("as", "") == what
