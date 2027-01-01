class_name Research
extends RefCounted
## Ideas the village studies at a desk, one at a time. data/more/research.json holds them: the seconds of work each takes, and in "after" the ideas that must be known first.
##
## sim.state.research holds
##   idea    key of the idea being studied, "" for none
##   done    seconds of work so far on each idea begun, idea -> seconds, so changing over loses nothing
##   known   keys of the ideas they have
## In every function here `sim` is the game, `p` is a person and `key` is an idea.

## Work in one sitting at the desk. Unit: seconds.
const SITTING := 8.0
## How fast crops grow with irrigation. Unit: multiplier.
const WATERED := 1.25
## How fast food spoils once people smoke it. Unit: multiplier.
const SMOKED := 0.6


## Nothing is known, begun or chosen.
static func start(_sim: Sim) -> Dictionary:
	return {"idea": "", "done": {}, "known": []}


## True if the village knows idea `key`, or `key` is "" because no idea is needed.
static func knows(sim: Sim, key: String) -> bool:
	return key == "" or key in sim.state.research.known


## Adds `seconds` of work to the idea being studied. `p` did it, or brought home what helped.
static func add(sim: Sim, p: Person, seconds: float) -> void:
	var mine: Dictionary = sim.state.research # shorthand
	var key: String = mine.idea # what it goes to
	if key == "":
		return
	mine.done[key] = mine.done.get(key, 0.0) + seconds
	if mine.done[key] >= needs(sim, key):
		mine.known.append(key)
		mine.done.erase(key)
		mine.idea = ""
		sim.note("idea_known", p, null, Data.more.research.own.ideas[key].name.to_lower())


## Seconds of work idea `key` takes in all.
static func needs(sim: Sim, key: String) -> float:
	return Data.more.research.own.ideas[key].work * sim.tune.study_work


## The first idea that must be known before idea `key` can be studied, or "" if it can be now. An idea that nobody has found yet waits for itself, and isn't shown.
static func waits_for(sim: Sim, key: String) -> String:
	if Data.more.research.own.ideas[key].has("found") and not Vats.open(sim):
		return key
	for first in Data.more.research.own.ideas[key].get("after", []):
		if not knows(sim, first):
			return first
	return ""


## The player's choice of what to study: `order` is {"do": "study", "idea": key}, or "" to stop.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "study":
		return false
	if order.idea == "" or (Data.more.research.own.ideas.has(order.idea) and not knows(sim, order.idea) and waits_for(sim, order.idea) == ""):
		sim.state.research.idea = order.idea
	return true


## Job `key`: sit at the nearest free desk while there is something to study. `brain` finds the desk.
static func job(sim: Sim, p: Person, brain: Brain, key: String) -> Dictionary:
	if key != "study" or sim.state.research.idea == "":
		return {}
	var desk := brain._nearest_building(sim, p, func(b: Building) -> bool: return b.kind == "desk" and not b.removing and not sim.held.has("b%d" % b.id)) # where to sit
	return {} if desk == null else Brain.task("study", "Studying %s" % Data.more.research.own.ideas[sim.state.research.idea].name.to_lower(), [["near", desk.cell], ["study", desk.id]], ["b%d" % desk.id])


## Step ["study", desk ID]: one sitting at the desk. `step` is the step.
static func do_study(sim: Sim, p: Person, step: Array) -> int:
	if sim.state.research.idea == "" or not sim.buildings.has(step[1]):
		return Doer.FAILED
	if not sim._doer._work(sim, p, SITTING):
		return Doer.RUNNING
	add(sim, p, SITTING)
	return Doer.DONE


## Irrigated crops grow faster, on every tile.
static func grows(sim: Sim, _i: int) -> float:
	return WATERED if knows(sim, "irrigation") else 1.0


## Smoked food keeps longer, whatever it is.
static func spoils(sim: Sim, _item: Item) -> float:
	return SMOKED if knows(sim, "smoking") else 1.0


## Asks for a choice when there is a desk and nothing to study at it.
static func alerts(sim: Sim) -> Array:
	if sim.state.research.idea != "" or Data.more.research.own.ideas.keys().all(func(key: String) -> bool: return knows(sim, key) or waits_for(sim, key) == key) or not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "desk" and b.built):
		return []
	return ["The desk stands idle. Choose what to study"]
