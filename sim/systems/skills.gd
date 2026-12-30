class_name Skills
extends RefCounted
## What people are good at. Levels run from 0 to 20 and rise with use.
## Not built yet. See sim/systems.gd for the functions a system may have.


## How good `p` is at `key` (building, crafting, farming, gathering, cooking, medicine, study, fighting, speech or godcare). Until skills are built, everyone is middling.
static func level(_p: Person, _key: String) -> float:
	return 5.0
