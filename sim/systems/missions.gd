class_name Missions
extends RefCounted
## Things to set out to do, and the mystery behind them.
## Not built yet. See sim/systems.gd for the functions a system may have.


## True once the village knows that belief shapes the god. `sim` is the game.
static func truth(sim: Sim) -> bool:
	return sim.state.get("missions", {}).get("truth", false)
