class_name Government
extends RefCounted
## The village's leader, its three laws and how far people approve.
## Not built yet. See sim/systems.gd for the functions a system may have.


## The setting of law `key` in `sim`: "food" is "everyone", "workers" or "children"; "hours" is "short", "normal" or "long"; "crime" is "forgive", "confine" or "banish".
static func law(_sim: Sim, key: String) -> String:
	return {"food": "everyone", "hours": "normal", "crime": "forgive"}[key]
