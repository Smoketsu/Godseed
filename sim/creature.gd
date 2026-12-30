class_name Creature
extends Person
## An animal or a stranger on the map: a deer, a wolf, a raider. It has a body, tasks and a path like a person's, so it walks and can be hurt the same way,
## but it has no needs or memories and doesn't live here. data/creatures.json lists the kinds.

## What it is. Unit: none. Range: a key of data/creatures.json. Changed by: set once.
var kind: String = ""
## Attack it came with. Unit: attack number. Range: 0 for wild animals, 1 upward. Changed by: set once.
var party: int = 0
