extends RefCounted
## Tests of crafting, gear and hunting. `t` is the test runner, tests/run_tests.gd. `sim` is the game and `bot` the scripted player.

## False for a village that never builds a workbench. Unit: none. Range: true or false. Changed by: tests and scripts.
static var on: bool = true


## What a sensible player does about crafting each morning.
func play(sim: Sim, bot: Bot) -> void:
	if not on:
		return
	if sim.day == 2 and bot.cabin != Vector3i.MAX:
		sim.command({"do": "build", "kind": "workbench", "cells": [Bot.clear_space(sim, 1, 1, func(c: Vector3i) -> bool: return sim.why_not_build("workbench", c) == "" and WorldMap.distance(c, bot.cabin + Vector3i(4, 8, 0)) < 6.0)]})
		var wanted := {"spear": 2, "bandage": 6, "coat": 1, "hide": 3} # what to keep
		for kind in wanted:
			sim.command({"do": "keep", "kind": kind, "count": wanted[kind]})
	if sim.day == 21:
		sim.command({"do": "keep", "kind": "bow", "count": 2})
	if sim.day > 2 and sim.stock("cloth") < 8 and sim.map.mark_cells(WorldMap.Mark.MINE).is_empty():
		sim.command({"do": "mark", "mark": WorldMap.Mark.MINE, "cells": Bot.nearest(sim, WorldMap.Feature.RUIN, 4)})


func test_the_bench_keeps_what_is_asked(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # two people with materials
	for load in [["wood", 40], ["stone", 10], ["cloth", 20], ["meal", 20]]:
		sim.drop(load[0], load[1], t.at(3, 3))
	sim.finish_building(sim._add_building("workbench", t.at(6, 3)), t.first(sim))
	for kind in ["spear", "bandage", "coat"]:
		sim.command({"do": "keep", "kind": kind, "count": 2})
	var done := func() -> bool: return sim.stock("spear") >= 2 and sim.stock("bandage") >= 2 and sim.stock("coat") >= 2 and sim.living().all(func(p: Person) -> bool: return p.gear.size() == 2) # whether both have all they need
	t.check(t.until(sim, int(sim.day_ticks() * 3), done), "spears %d, bandages %d, coats %d, gear %s" % [sim.stock("spear"), sim.stock("bandage"), sim.stock("coat"), sim.living().map(func(p: Person) -> Dictionary: return p.gear)])
	for k in 2000:
		sim.step()
	t.check(sim.stock("spear") <= 3 and sim.stock("bandage") <= 4, "they kept making more than was asked: %d spears, %d bandages" % [sim.stock("spear"), sim.stock("bandage")])


func test_coats_keep_out_the_cold_and_wear_out(t: SceneTree) -> void:
	var left: Array = [] # warmth left without and with a coat
	for coat in [false, true]:
		var sim: Sim = t.flat(1) # a cold day and no fire
		for key in ["spring_temp", "summer_temp", "autumn_temp", "winter_temp"]:
			sim.tune[key] = -5.0
		var p: Person = t.first(sim) # who is cold
		p.warmth = 1.0
		if coat:
			p.gear.coat = {"kind": "coat", "wear": 0.0}
		for k in 300:
			sim.step()
		left.append(1.0 - p.warmth)
		if coat:
			for k in 20:
				Craft.new_day(sim)
			t.check(not p.gear.has("coat"), "the coat never wore out")
	t.check(left[1] < left[0] * 0.65 and left[1] > 0.0, "warmth lost: %s" % [left])


func test_hunters_bring_down_deer(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # someone with a spear
	sim.step()
	sim.creatures.clear()
	var deer := sim.add_creature("deer", t.at(14, 6)) # what they hunt
	sim.drop("meal", 20, t.at(3, 3))
	sim.command({"do": "keep", "kind": "hide", "count": 2})
	for k in 300:
		sim.step()
	t.check(sim.creatures.has(deer.id), "someone hunted with bare hands")
	t.first(sim).gear.weapon = {"kind": "spear", "wear": 0.0}
	t.check(t.until(sim, int(sim.day_ticks() * 2), func() -> bool: return sim.stock("hide") >= 2), "no deer was brought down")
	t.check(not sim.creatures.has(deer.id) and sim.stock("meat") > 0 and t.first(sim).gear.weapon.wear > 0.0, "the deer is still there, left no meat, or the spear is like new")
	var loaded := Sim.restore(sim.snapshot()) # the same, saved and loaded
	for k in 300:
		sim.step()
		loaded.step()
	t.check(loaded.fingerprint() == sim.fingerprint(), "a game with creatures goes differently once loaded")


func test_bandages_stop_bleeding(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # someone hurt, with bandages in store
	sim.drop("bandage", 3, t.at(3, 3))
	Body.hurt(sim, t.first(sim), "bite", "arms", 0.3, "")
	t.check(t.until(sim, 800, func() -> bool: return not Body.untreated(t.first(sim))), "nobody treated them")
	t.check(sim.stock("bandage") == 2 and t.first(sim).wounds[0].bleeding == 0.0, "%d bandages left, bleeding %s" % [sim.stock("bandage"), t.first(sim).wounds[0].bleeding])


func test_a_workbench_can_be_planned_and_unused_hooks_change_nothing(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # any village
	t.check(sim.why_not_build("workbench", t.at(6, 3)) == "", "a workbench can't be planned: " + sim.why_not_build("workbench", t.at(6, 3)))
	t.check(Systems.times("no_such_hook", []) == 1.0 and Systems.total("no_such_hook", []) == 0.0, "a hook nobody has changes something")


func test_the_gear_tab_says_what_they_have_and_why_not(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one person
	var p: Person = t.first(sim) # whose card is open
	var world := WorldView.new() # the world on screen
	var hud := Hud.new() # the menus
	hud.world = world
	t.root.add_child(world)
	t.root.add_child(hud)
	world.show_game(sim)
	hud._tab = "gear"
	var words := func() -> String: # everything written on the open tab
		hud.picked = {"person": p.id}
		hud.refresh()
		return " / ".join(hud._card_body.find_children("*", "Label", true, false).map(func(line: Label) -> String: return line.text))
	t.check("There is none in store" in words.call(), "with an empty store it says: " + words.call())
	sim.drop("coat", 1, t.at(3, 3))
	t.check("They will fetch one" in words.call(), "with a coat in store it says: " + words.call())
	p.gear.weapon = {"kind": "spear", "wear": 0.25}
	p.carry_kind = "wood"
	p.carry_count = 3
	t.check("Spear / 75% left" in words.call() and "3 wood" in words.call(), "with a spear and wood it says: " + words.call())
	p.gear = {}
	p.age_years = Squads.ADULT - 1
	t.check("too young" in words.call(), "for a child it says: " + words.call())
	hud.free()
	world.free()
