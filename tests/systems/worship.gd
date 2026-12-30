extends RefCounted
## Tests of the shrine, faith and ichor. `t` is the test runner, tests/run_tests.gd.


## The scripted player's orders each morning: a shrine once there is stone, and Worship for everyone. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	if sim.day >= 3 and sim.stock("stone") >= 8 and not sim.buildings.values().any(func(b: Building) -> bool: return Data.buildings[b.kind].has("shrine")):
		var spot := Bot.clear_space(sim, 3, 3, func(c: Vector3i) -> bool: return sim.why_not_build("shrine", c) == "" and sim.map.zone[WorldMap.index(c)] == 0 and sim.map.feature[WorldMap.index(c)] == 0 and WorldMap.distance(c, sim.egg.cell) > 5.0) # open ground around it
		sim.command({"do": "build", "kind": "shrine", "cells": [spot + Vector3i(1, 1, 0)]})


## A quiet world of `count` people with food and a finished shrine. `t` is the test runner.
static func blessed(t: SceneTree, count: int) -> Sim:
	var sim: Sim = t.flat(count) # the world
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 60, t.at(3, 3))
	sim.finish_building(sim._add_building("shrine", t.at(6, 6)), t.first(sim))
	return sim


func test_people_make_faith_once_a_day(t: SceneTree) -> void:
	var sim := blessed(t, 4) # four free people
	t.until(sim, Sim.SLOW, func() -> bool: return sim.state.worship.opened)
	t.check(sim.state.worship.faith == 30.0 and sim.state.worship.ichor == 5.0, "the first shrine should pay for one Mend: %s" % sim.state.worship)
	t.check(t.until(sim, 1500, func() -> bool: return sim.living().all(func(p: Person) -> bool: return Worship.soul(p).day == 0)), "somebody never went")
	t.check(absf(sim.state.worship.today - 4 * 0.5 * sim.tune.faith_rate) < 0.2, "four people at half devotion made %s" % sim.state.worship.today)
	t.check(sim.tally.get("worship", 0) + sim.tally.get("worship_first", 0) == 4, "somebody went twice in a day")


func test_a_well_fed_god_makes_ichor(t: SceneTree) -> void:
	var sim := blessed(t, 2) # with a hatchling
	sim.command({"do": "hatch"})
	sim.god.hunger = 1.0
	t.check(is_equal_approx(Worship.ichor_a_day(sim), sim.tune.ichor_per_day), "a fed god should make ichor")
	sim.god.hunger = 0.2
	t.check(Worship.ichor_a_day(sim) == 0.0, "a hungry god made ichor")


func test_devotion_follows_what_people_think(t: SceneTree) -> void:
	var sim := blessed(t, 2) # one who loves the god, one who can't stand it
	var p: Person = sim.living()[0] # loves it
	var q: Person = sim.living()[1] # doesn't
	for k in 20:
		p.god_opinion = 60
		q.god_opinion = -60
		Worship.dawn(sim)
	t.check(Worship.devotion(p) > 0.7 and Worship.devotion(q) < 0.3, "devotion is %s and %s" % [Worship.devotion(p), Worship.devotion(q)])
