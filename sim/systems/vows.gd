class_name Vows
extends RefCounted
## A lesson the god has learned deeply enough becomes a vow: something it always does, or never does. It keeps up to three, and its panel lists them.
## A vow never stops it eating when it is starving, nor running from danger. A vow against tantrums makes it slower to anger.
##
## sim.state.vows holds
##   kept  the vows, each with key (situation), always (true, or false for never) and day (when it was made)
## In every function here `sim` is the game, `g` is the god and `key` is a situation, as in GodMind.

## The most it keeps. Unit: vows.
const MOST := 3
## How strong a habit must be to become a vow, and how weak it must get to break one. Unit: habit value.
const DEEP := 0.85
## See DEEP. Unit: habit value.
const BREAKS := 0.45
## Lessons it takes, at least. Unit: lessons.
const LESSONS := 5.0
## How much less a new lesson moves a habit it has vowed. Unit: multiplier.
const FIRM := 0.3
## What a vow to do something adds to its score. Unit: score.
const EAGER := 0.4
## How much slower a vow against tantrums makes it to anger. Unit: multiplier.
const MILD := 0.5


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"kept": []}


## The vow about `key`, or empty.
static func about(sim: Sim, key: String) -> Dictionary:
	for vow in sim.state.vows.kept:
		if vow.key == key:
			return vow
	return {}


## Each day it may make one vow, of its strongest habit, or find that it no longer means one.
static func new_day(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null:
		return
	var kept: Array = sim.state.vows.kept # shorthand
	for vow in kept.duplicate():
		var value: float = GodMind.habit(g, vow.key) # how it feels now
		if (value if vow.always else -value) < BREAKS:
			kept.erase(vow)
			sim.note("god_unvows", null, null, words(sim, vow))
	if kept.size() >= MOST:
		return
	for key in GodMind.top_habits(g, 12):
		var h: Dictionary = g.habits[key] # a strong habit
		if absf(h.value) >= DEEP and h.count >= LESSONS and about(sim, key).is_empty() and words(sim, {"key": key, "always": true}) != "":
			kept.append({"key": key, "always": h.value > 0.0, "day": sim.day})
			sim.note("god_vows", null, null, words(sim, kept[-1]))
			return


## `vow` in words, or "" when what it is about can't be said any more.
static func words(sim: Sim, vow: Dictionary) -> String:
	var name := GodMind.habit_name(sim, vow.key) # what it does
	return "" if name == vow.key or name == "" else "%s: %s" % ["Always" if vow.always else "Never", name.left(1).to_lower() + name.substr(1)]


## What a vow does to the score of action `act` in situation `key`: -INF for never, EAGER for always, else 0.
static func pull(sim: Sim, g: God, act: String, key: String) -> float:
	var vow := about(sim, key) # its vow about that
	if vow.is_empty():
		return 0.0
	if vow.always:
		return EAGER
	return 0.0 if act in GodMind.AT_ONCE or (act in GodMind.EATS and g.hunger < GodMind.STARVING) else -INF


## How much a lesson about `key` still moves it, as a multiplier.
static func firm(sim: Sim, key: String) -> float:
	return 1.0 if about(sim, key).is_empty() else FIRM


## How fast it angers, as a multiplier.
static func anger(sim: Sim) -> float:
	return MILD if about(sim, GodMind.situation("tantrum")).get("always", true) == false else 1.0


## Its vows, as [text, tone] pairs for the Learned page of its panel.
static func lines(sim: Sim) -> Array:
	var kept: Array = sim.state.vows.kept # shorthand
	return [["Its vows, %d of %d" % [kept.size(), MOST], "title"]] + (kept.map(func(vow: Dictionary) -> Array: return [words(sim, vow), "good"]) if not kept.is_empty() else [["None yet. A lesson it learns deeply enough becomes one", "quiet"]])
