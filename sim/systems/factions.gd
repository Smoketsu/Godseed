class_name Factions
extends RefCounted
## The groups outside, what they think of the village, and trade.
## Not built yet. See sim/systems.gd for the functions a system may have.


## How faction `key` sees the village in `sim`, from -100 to 100.
static func relation(_sim: Sim, _key: String) -> float:
	return 0.0


## The faction angry enough to raid now, or "". Raiders from no faction come either way.
static func raider(_sim: Sim) -> String:
	return ""
