extends RefCounted
## Tests of research. `t` is the test runner, tests/run_tests.gd.


## The scripted player builds a desk in the cabin of `bot` on the fourth day and always has something to study. `sim` is the game.
func play(sim: Sim, bot: Bot) -> void:
	if sim.day == 3 and bot.shelter:
		sim.command({"do": "build", "kind": "desk", "cells": [bot.cabin + Vector3i(6, 3, 0)]})
	if sim.state.research.idea == "":
		for key in Data.more.research.own.ideas:
			if not Research.knows(sim, key) and Research.waits_for(sim, key) == "":
				sim.command({"do": "study", "idea": key})
				return


func test_an_idea_is_studied_at_a_desk(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # two people with time to study
	sim.drop("meal", 40, t.at(3, 3))
	t.check(not Research.knows(sim, "bows") and Research.knows(sim, ""), "they know bows from the start, or nothing without an idea")
	t.check(sim.why_not_build("brick_wall", t.at(8, 8)) == "Study Brick walls first" and sim.why_not_build("wall", t.at(8, 8)) == "", "the wrong walls can be planned")
	sim.command({"do": "study", "idea": "bows"})
	for k in 600:
		sim.step()
	t.check(sim.state.research.done.is_empty(), "they studied without a desk")
	sim.finish_building(sim._add_building("desk", t.at(6, 6)), t.first(sim))
	t.check(t.until(sim, 2000, func() -> bool: return sim.state.research.done.get("bows", 0.0) >= 16.0), "nobody studied")
	sim.command({"do": "study", "idea": "smoking"})
	sim.command({"do": "study", "idea": "bows"})
	t.check(sim.state.research.done.bows >= 16.0, "changing over lost the work")
	sim.tune.study_work = 0.1
	t.check(t.until(sim, 3000, func() -> bool: return Research.knows(sim, "bows")), "it was never finished")
	t.check(sim.alerts().has("The desk stands idle. Choose what to study"), "nobody asked what comes next")
	sim.command({"do": "study", "idea": "bows"})
	t.check(sim.state.research.idea == "", "they study what they know")
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # the same, saved and loaded
	t.check(Research.knows(loaded, "bows"), "a save forgot what they know")
