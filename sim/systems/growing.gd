class_name Growing
extends RefCounted
## The god's size and age, and Hearth becoming Village.
## Not built yet. See sim/systems.gd for the functions a system may have.


## The size of the god's body: 0 for a dog, 1 for a horse, 2 for a house. Until growing is built it stays small. `_sim` is the game.
static func size(_sim: Sim) -> int:
	return 0
