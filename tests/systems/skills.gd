extends RefCounted
## Tests of skills. `t` is the test runner, tests/run_tests.gd.


func test_skills_rise_with_use_and_fade_without(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # two people
	var p: Person = t.first(sim) # who learns
	p.skills.building.level = 6.0
	p.passions = []
	Skills.practise(sim, p, "building", 60.0)
	var plain: float = p.skills.building.level - 6.0 # what a minute teaches
	p.skills.building.level = 6.0
	p.passions = ["building"]
	Skills.practise(sim, p, "building", 60.0)
	t.check(plain > 0.0 and is_equal_approx(p.skills.building.level - 6.0, plain * 2.0), "a minute teaches %s, and %s with a passion" % [plain, p.skills.building.level - 6.0])
	for k in 60:
		Skills.practise(sim, p, "building", 600.0)
	t.check(p.skills.building.level <= Skills.TOP and sim.tally.get("skilled", 0) == 3, "level %s, %d masteries noted" % [p.skills.building.level, sim.tally.get("skilled", 0)])
	sim.day += 30
	Skills.new_day(sim)
	t.check(p.skills.building.level < Skills.TOP - sim.tune.skill_fade * 0.5, "it never faded")


func test_skilled_people_work_faster_and_learn_from_work(t: SceneTree) -> void:
	var took: Array = [] # ticks to fell a tree, unskilled and skilled
	for level in [0.0, 18.0]:
		var sim: Sim = t.flat(1) # someone and a tree
		var p: Person = t.first(sim) # who fells it
		p.skills.gathering.level = level
		var c: Vector3i = t.at(5, 0) # where it stands
		sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.TREE)
		sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [c]})
		t.check(t.until(sim, 1500, func() -> bool: return sim.stock("wood") > 0), "the tree still stands")
		took.append(sim.tick)
		t.check(p.skills.gathering.level > level, "felling a tree taught them nothing")
	t.check(took[1] < took[0], "unskilled %d ticks, skilled %d" % took)


func test_people_from_older_saves_get_skills(t: SceneTree) -> void:
	var sim: Sim = Sim.start(3) # a village
	var saved := sim.snapshot() # as before skills
	saved.state.erase("skills")
	for plain in saved.people:
		plain.erase("skills")
		plain.erase("passions")
	var loaded := Sim.restore(saved) # opened now
	t.check(loaded.living().all(func(p: Person) -> bool: return p.skills.size() == 10 and p.passions.size() in [1, 2]), "someone has no skills")
	t.check(loaded.living().map(func(p: Person) -> float: return Skills.level(p, "building")) == sim.living().map(func(p: Person) -> float: return Skills.level(p, "building")), "the same people got other skills")
