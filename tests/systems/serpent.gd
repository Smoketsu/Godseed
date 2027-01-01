extends RefCounted
## Tests of the serpent. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## The open field of Big.world(), with a serpent of `size`.
func serpent(t: SceneTree, size: int) -> Sim:
	var sim: Sim = Big.world(t, size) # the game
	sim.god_form = "serpent"
	return sim


func test_it_fits_tunnels_but_its_body_blocks_the_road(t: SceneTree) -> void:
	var sim := serpent(t, 2) # a house-sized one, and a yard with a gap of one tile
	Big.ring(t, sim, t.at(20, -5), t.at(30, 5), 1)
	sim.god.cell = t.at(25, 12)
	sim.god.task = Brain.task("come", "", [["go", t.at(25, 0)], ["stay", 20]])
	t.check(t.until(sim, 900, func() -> bool: return sim.god.cell == t.at(25, 0)), "it stayed outside, at %s" % sim.god.cell)
	t.check(t.at(25, 6) in sim.state.serpent.trail, "its body isn't in the gap: %s" % [sim.state.serpent.trail])
	var p: Person = t.first(sim) # someone in the way
	p.cell = t.at(25, 6)
	t.check(Serpent.slows(sim, p) < 1.0 and Serpent.slows(sim, sim.god) == 1.0, "people walk over it as if it weren't there")
	sim.command({"do": "zone", "zone": WorldMap.Zone.DEN, "cells": Bot.area(t.at(24, -1), 3, 3)})
	Serpent.tick(sim)
	t.check(sim.state.serpent.trail.is_empty() and Serpent.slows(sim, p) == 1.0, "it should curl up in its den")


func test_it_coils_round_what_it_guards(t: SceneTree) -> void:
	var sim := serpent(t, 1) # a house in an open field
	sim.finish_building(sim._add_building("wall", t.at(25, 0)), t.first(sim))
	sim.map.refresh()
	sim.god.cell = t.at(25, 8)
	sim.god.trust = 1.0
	sim.god.hunger = 1.0
	sim.command({"do": "hand", "act": "point", "cell": t.at(25, 0)})
	t.check(t.until(sim, 600, func() -> bool: return Serpent.coiled(sim)), "it never coiled: %s" % sim.god.task)
	t.check(Strength.blocks(sim, t.at(24, 1)) and Strength.blocks(sim, t.at(26, 0)) and not Strength.blocks(sim, t.at(27, 0)), "its coils lie elsewhere")
	t.check(Serpent.body(sim).size() == 8 and Serpent.body(sim).all(func(c: Vector3i) -> bool: return Serpent.bars(sim, c) and c != t.at(25, 0)), "it is drawn elsewhere: %s" % [Serpent.body(sim)])
	var foe: Creature = Squads.pack(sim, "raider", 1, 1)[0] # someone who wants in
	foe.cell = t.at(25, 2)
	var well := foe.condition # before
	t.until(sim, 400, func() -> bool: return not sim.creatures.has(foe.id) or foe.condition < well)
	t.check(not sim.creatures.has(foe.id) or foe.condition < well, "it never bit them")


func test_it_eats_seldom_and_then_a_great_deal(t: SceneTree) -> void:
	var sim := serpent(t, 1) # one that isn't hungry yet, beside a full store
	for k in 3:
		sim.drop("turnip", 60, t.at(8 + k, 8))
	sim.state.growing.lived = 7.0
	sim.god.hunger = 0.5
	Serpent.update(sim)
	t.check(GodMind._try_eat_store(sim, sim.god).is_empty(), "it should wait")
	sim.god.hunger = 0.25
	Serpent.update(sim)
	var before := sim.food_stock() # food until now
	t.until(sim, 2400, func() -> bool: return sim.god.hunger > Serpent.FULL - 0.05)
	t.check(sim.god.hunger > 0.7, "it stopped at %.2f: %s" % [sim.god.hunger, sim.god.task])
	t.check(before - sim.food_stock() > 25, "a meal of %d pieces is nothing" % (before - sim.food_stock()))
	var was := sim.god.hunger # how full it is
	sim.god.task = Brain.task("come", "", [["stay", 999]])
	t.until(sim, sim.ticks(0.5), func() -> bool: return false)
	t.check(was - sim.god.hunger < 0.6 * sim.tune.hunger_per_day * 0.5, "it is hungry again")


func test_it_never_stops_learning(t: SceneTree) -> void:
	var sim := serpent(t, 2) # an old one
	sim.state.growing.lived = 30.0
	t.check(Growing.learns(sim) == 1.0, "it is too old to learn")
	sim.god_form = "canine"
	t.check(Growing.learns(sim) < 0.5, "an old canine learns slowly")
