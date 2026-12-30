class_name Miracles
extends RefCounted
## What faith and ichor can do, who refuses, and the Mark it leaves.
## Not built yet. See sim/systems.gd for the functions a system may have.


## How much of the god is in `p`, from 0 to 99.
static func mark(_p: Person) -> float:
	return 0.0


## True where blows and arrows are stopped by a shield, at tile `_c`.
static func shielded(_sim: Sim, _c: Vector3i) -> bool:
	return false
