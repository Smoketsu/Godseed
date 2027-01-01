extends RefCounted
## Tests of the slime. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## The open field of Big.world(), with a slime of `size`.
func slime(t: SceneTree, size: int) -> Sim:
	var sim: Sim = Big.world(t, size) # the game
	sim.god_form = "slime"
	return sim


func test_it_goes_where_people_go_at_any_size(t: SceneTree) -> void:
	for size in 3:
		var sim := slime(t, size) # a house-sized slime, and a room with one door
		Big.ring(t, sim, t.at(20, -5), t.at(30, 5), 1)
		t.check(not Giant.big(sim, sim.god) and sim.can_get(sim.god, t.at(25, 0)), "size %d doesn't fit a gap of one tile" % size)
		sim.god.task = Brain.task("come", "", [["go", t.at(25, 0)]])
		sim.god.cell = t.at(25, 12)
		t.check(t.until(sim, 600, func() -> bool: return sim.god.cell == t.at(25, 0) or sim.god.cell.y < 5), "size %d stayed outside" % size)
		t.check(Giant.alerts(sim).is_empty() and sim.state.giant.want.is_empty(), "it shouldn't ask for wide roads")


func test_it_brings_trees_and_feeds_the_soil(t: SceneTree) -> void:
	var sim := slime(t, 1) # one marked tree, and a store
	sim.command({"do": "zone", "zone": WorldMap.Zone.STORE, "cells": Bot.area(t.at(8, 8), 3, 3)})
	sim.map.set_feature(WorldMap.index(t.at(20, 0)), WorldMap.Feature.TREE)
	sim.map.refresh()
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [t.at(20, 0)]})
	sim.command({"do": "priority", "person": t.first(sim).id, "job": "chop", "level": 0})
	sim.god.hunger = 1.0
	sim.command({"do": "hand", "act": "point", "cell": t.at(20, 0)})
	t.check(t.until(sim, 1200, func() -> bool: return sim.stock("wood") > 0 and sim.events.any(func(e: Dictionary) -> bool: return e.text.contains("inside itself"))), "it brought nothing: %s" % sim.god.task)


func test_it_puts_out_a_forest_fire(t: SceneTree) -> void:
	var sim := slime(t, 0) # two burning trees
	var trees := [WorldMap.index(t.at(14, 0)), WorldMap.index(t.at(16, 0))] # where they stand
	for i in trees:
		sim.map.set_feature(i, WorldMap.Feature.TREE)
	sim.map.refresh()
	sim.day = Sim.DAYS_PER_SEASON * Happenings.strikes("forest_fire")
	sim.state.happenings.trouble = "forest_fire"
	sim.state.happenings.blight = trees
	t.check(not GodMind._try_douse(sim, sim.god).is_empty(), "it ignores the fire")
	t.check(t.until(sim, 900, func() -> bool: return sim.state.happenings.trouble == ""), "it still burns: %s" % sim.god.task)
	t.check(trees.all(func(i: int) -> bool: return sim.map.feature[i] == WorldMap.Feature.TREE), "the trees burned down")


func test_it_sits_on_fires_but_not_when_it_freezes(t: SceneTree) -> void:
	var sim := slime(t, 0) # a lit campfire
	var b := sim._add_building("campfire", t.at(8, 0)) # the fire
	sim.finish_building(b, t.first(sim))
	b.fuel = 5.0
	b.lit = true
	sim.god.play = 0.1
	sim.storm = false
	sim.outdoor = -5.0
	t.check(Slime.snuff(sim, sim.god).is_empty(), "people would freeze")
	sim.outdoor = 8.0
	var option := Slime.snuff(sim, sim.god) # the chance to
	option.merge({"act": "snuff", "key": GodMind.situation("snuff")})
	sim._god_doer.stop(sim, sim.god)
	GodMind.start(sim, sim.god, option)
	t.check(t.until(sim, 400, func() -> bool: return b.fuel <= 0.0), "the fire still burns: %s" % sim.god.task)


func test_it_draws_illness_out_and_has_enough_of_it(t: SceneTree) -> void:
	var sim := slime(t, 0) # someone ill
	var p: Person = t.first(sim) # who
	p.illness = {"kind": "flu", "sick": 0.6, "fight": 0.1, "care": 0.0}
	sim._god_doer.stop(sim, sim.god)
	var option := Slime.draw(sim, sim.god) # the chance to
	t.check(option.get("who") == p, "it doesn't go to them")
	option.merge({"act": "draw", "key": GodMind.situation("draw", option.object)})
	GodMind.start(sim, sim.god, option)
	t.check(t.until(sim, 600, func() -> bool: return sim.state.slime.sick > 0.2), "it took nothing: %s" % sim.god.task)
	t.check(p.illness.is_empty() or (p.illness.sick < 0.4 and p.illness.fight >= 0.5), "they are as ill as before: %s" % p.illness)
	sim.state.slime.sick = 0.7
	p.illness = {"kind": "flu", "sick": 0.6, "fight": 0.1, "care": 0.0}
	t.check(Slime.draw(sim, sim.god).is_empty() and "sore" in Temper.reasons(sim, sim.god), "it should have had enough")


func test_it_dissolves_what_it_lies_on_but_not_in_its_den(t: SceneTree) -> void:
	var sim := slime(t, 1) # some wood under it
	sim.tune.god_clumsy = 10.0
	sim.state.giant.mild_until = 0
	sim.drop("wood", 20, t.at(25, 25))
	sim.god.cell = t.at(25, 25)
	sim.god.path = []
	sim.god.task = Brain.task("sleep_fire", "", [["doze"]])
	sim.command({"do": "zone", "zone": WorldMap.Zone.DEN, "cells": Bot.area(t.at(23, 23), 5, 5)})
	Slime._dissolve(sim, sim.god)
	t.check(sim.items.values().any(func(i: Item) -> bool: return i.kind == "wood" and i.count == 20), "its den isn't safe")
	sim.command({"do": "zone", "zone": 0, "cells": Bot.area(t.at(23, 23), 5, 5)})
	Slime._dissolve(sim, sim.god)
	t.check(sim.items.values().any(func(i: Item) -> bool: return i.kind == "wood" and i.count == 20 - Slime.BITES[1]), "nothing dissolved")


func test_it_becomes_what_it_eats(t: SceneTree) -> void:
	var sim := slime(t, 0) # one that only gets meat
	var before: float = sim.god.temper.bold # its nature until now
	for k in 5:
		Slime.ate(sim, "meat", Growing.appetite(sim))
	t.check(Slime.made_of(sim) == "meat" and sim.god.temper.bold > before, "meat does nothing: %s" % sim.state.slime)
	t.check(Slime.colour(sim) != Color.WHITE and Forms.look(sim).tint == Slime.colour(sim), "it keeps its colour")
	t.check("raw meat" in str(Slime.god_lines(sim, sim.god)), "its panel doesn't say so")


func test_it_fills_a_broken_wall(t: SceneTree) -> void:
	var sim := slime(t, 0) # a yard whose wall has just been broken
	Big.ring(t, sim, t.at(20, -5), t.at(30, 5), 0)
	var i := WorldMap.index(t.at(25, 6)) # the piece that breaks
	Giant.smash(sim, i)
	sim.map.refresh()
	t.check(Strength.watch(sim, sim.god).is_empty(), "there is nobody to keep out")
	Squads.pack(sim, "raider", 1, 1)
	sim.god.condition = 1.0
	t.check(Strength.watch(sim, sim.god).get("steps", [[0, Vector3i.MAX]])[0][1] == t.at(25, 6), "it doesn't fill the hole: %s" % Strength.watch(sim, sim.god))
	sim.god_form = "canine"
	t.check(Strength.watch(sim, sim.god).is_empty(), "a small canine can't")


func test_it_tells_what_it_feels_once_it_trusts_you(t: SceneTree) -> void:
	var sim := slime(t, 1) # one that is busy
	sim.god.trust = 0.5
	sim.god.task = Brain.task("roam", "", [["stay", 5]])
	sim.god.doing = {"act": "roam", "key": "", "why": "Does it go on?"}
	sim.god.order = {}
	sim.god.held_until = 0
	t.check(GodMind.thought(sim) == "" and "how angry it is" in str(Temper.god_lines(sim, sim.god)), "it tells a stranger: %s %s" % [GodMind.thought(sim), Temper.god_lines(sim, sim.god)])
	sim.god.trust = 0.7
	t.check(GodMind.thought(sim) == "Does it go on?" and "Anger" in str(Temper.god_lines(sim, sim.god)), "it tells nobody")


func test_it_learns_from_people_more_than_from_the_hand(t: SceneTree) -> void:
	var moved := {} # form and teacher -> how far one lesson moved a habit
	for form in ["canine", "slime"]:
		var sim := slime(t, 0) # a fresh one
		sim.god_form = form
		GodMind.lesson(sim, sim.god, GodMind.situation("haul"), 1.0, 1.0, "you")
		moved[form] = sim.god.habits[GodMind.situation("haul")].value
		GodMind._copy(sim, sim.god, "comfort", t.first(sim), 1.0)
		moved[form + " copies"] = sim.god.habits[GodMind.situation("comfort")].value
	t.check(moved.slime < moved.canine and moved["slime copies"] > moved["canine copies"], "it learns like a canine: %s" % moved)
