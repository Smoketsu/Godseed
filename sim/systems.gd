class_name Systems
extends RefCounted
## Where a new system joins the game without changing the files the others change. To add one called "name":
##   1. Put "name" in Data.SYSTEMS.
##   2. Write its rules in sim/systems/name.gd, as static functions. All are optional; the ones below are called by name.
##   3. Write data/more/name.json. Its sections "events", "tuning", "items", "buildings", "jobs", "ties", "lessons", "traits" and "prayers"
##      join the shared files of the same name. "own" is for the system alone: Data.more.name.own.
##      An item or building may have "pixels" instead of an icon: see Art.PAINT.
##   4. For a page in the Village window, write ui/pages/name.gd: a TITLE constant and  static func fill(box, sim, send).
##   5. Write tests/systems/name.gd: functions whose names start with "test_" and take the test runner. A function play(sim, bot) there gives
##      the scripted player's orders for this system each morning.
##
## Functions a system may have, where `sim` is the game, `p` a person and `brain` the planner:
##   start(sim) -> Dictionary      what to remember in sim.state.name, for a new game or a save from before the system
##   update(sim)                   every Sim.SLOW ticks
##   dawn(sim)                     as people wake
##   new_day(sim), new_season(sim) at midnight, the season after the day
##   command(sim, order) -> bool   a player's order that Sim doesn't know; true if it was this system's
##   urgent(sim, p, brain) -> Dictionary   a task that goes before rest and work, or empty
##   job(sim, p, brain, key) -> Dictionary a task for job `key` from its own data file, or empty
##   order_at(sim, p, brain, c) -> Dictionary  a task for a direct order at tile `c`, or empty
##   do_STEP(sim, p, step) -> int  carries out one step of a task; returns Doer.RUNNING, DONE or FAILED
##   pace(sim, p) -> float         multiplies how fast they work now
##   warm(sim, p) -> float         degrees added to the air they feel
##   mood(sim, p) -> Array         [reason, mood points] pairs
##   alerts(sim) -> Array          warnings for the player
##   event(sim, event)             after anything is recorded
##   person_lines(sim, p, tab) -> Array  [text, tone] pairs for a colonist's card, for each tab: "work", "thoughts", "ties", "history" or "health".
##                                 A tone is "good", "bad", "plain", "title" or "quiet"
##   person_buttons(sim, p, tab) -> Array [text, order, hint] lists for the card, for each tab
##   tools(sim) -> Array           [text, tool, hint] lists for the Orders group of commands. A tool is an order plus "drag": "fill" or "";
##                                 the order arrives with "cells", the tiles it was used on
##   why_not(sim, tool, c) -> String  why its tool can't be used on tile `c`, or ""
## Shared calls, which work now and are filled in by whoever builds the system:
##   Sim: add_person(p, c), leave(p), go_away(p), come_back(p, c), residents() (living() leaves out people who are away). Founding.newcomer(sim).
##   Body.hurt(sim, p, kind, part, size, cause), Body.sicken(sim, p), Body.pick_part(sim, parts), Skills.level(p, key), Research.knows(sim, idea),
##   Factions.relation(sim, faction), Government.law(sim, key), Miracles.mark(p), Deeds.add_rule(sim, by, why)
## What a system knows of one person or building goes in their `more` dictionary under its own name, as plain data.

## Scripts that have each function, function -> list of [system name, script]. Unit: none. Range: filled as functions are first called. Changed by: having().
static var _having: Dictionary = {}


## The systems that have function `hook`, as [name, script] pairs in the order of Data.SYSTEMS.
static func having(hook: String) -> Array:
	if not _having.has(hook):
		var out: Array = [] # the pairs
		for name in Data.SYSTEMS:
			var script: GDScript = load("res://sim/systems/%s.gd" % name) # its rules
			if script.get_script_method_list().any(func(method: Dictionary) -> bool: return method.name == hook):
				out.append([name, script])
		_having[hook] = out
	return _having[hook]


## Calls `hook` in every system that has it, with `args`, and returns what each gave back.
static func ask(hook: String, args: Array) -> Array:
	return having(hook).map(func(pair: Array) -> Variant: return pair[1].callv(hook, args))


## The first non-empty task that a system's `hook` gives for `args`, or empty.
static func first_task(hook: String, args: Array) -> Dictionary:
	for pair in having(hook):
		var plan: Dictionary = pair[1].callv(hook, args) # its task
		if not plan.is_empty():
			return plan
	return {}


## Every line that `hook` gives for `args`, from all systems, in one list.
static func lines(hook: String, args: Array) -> Array:
	return ask(hook, args).reduce(func(all: Array, some: Array) -> Array: return all + some, [])


## Gives each system that `sim` doesn't know yet what it starts with.
static func begin(sim: Sim) -> void:
	for pair in having("start"):
		if not sim.state.has(pair[0]):
			sim.state[pair[0]] = pair[1].start(sim)


## Carries out `step` of `p`'s task, for steps that Doer doesn't know.
static func step(sim: Sim, p: Person, step: Array) -> int:
	return having("do_" + step[0])[0][1].call("do_" + step[0], sim, p, step)
