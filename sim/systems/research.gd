class_name Research
extends RefCounted
## Ideas the village studies at a desk, one at a time.
## Not built yet. See sim/systems.gd for the functions a system may have.


## True if the village knows idea `key`. Until research is built, it knows everything. `sim` is the game.
static func knows(_sim: Sim, _key: String) -> bool:
	return true
