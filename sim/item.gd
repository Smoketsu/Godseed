class_name Item
extends SimRecord
## One stack of one kind of thing, lying on a tile.

## Permanent ID. Unit: none. Range: 1 upward. Changed by: set once, never reused.
var id: int = 0
## Key into data/items.json. Unit: none. Range: any key there. Changed by: set once.
var kind: String = ""
## Pieces in the stack. Unit: pieces. Range: 1 to the kind's stack size, doubled on a shelf. Changed by: hauling, eating, building, cooking, spoiling.
var count: int = 0
## Pieces already promised to someone's task. Unit: pieces. Range: 0 to count. Changed by: tasks starting and ending.
var reserved: int = 0
## Person who hid it, so nobody else takes it. Unit: person ID. Range: 0 for anyone's, or a hoarder. Changed by: hiding food, famine, their death.
var keeper: int = 0
## Map this lies on. Unit: map ID. Range: 0, the only map so far. Changed by: nothing yet.
var map_id: int = 0
## Tile and layer (z is -1 below, 0 ground, 1 above). Unit: tiles. Range: inside the map. Changed by: hauling, buildings pushing it aside.
var cell: Vector3i = Vector3i.ZERO
## How fresh food is; the stack is lost at 0. Unit: share. Range: 0 to 1. Changed by: time and temperature; averaged when stacks merge.
var fresh: float = 1.0
## What sets it apart from others of its kind; see Quality. Unit: none. Range: quality 0 to 4 and heirloom ID, or empty for a plain thing. Changed by: set once.
var mark: Dictionary = {}
