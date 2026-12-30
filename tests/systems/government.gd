extends RefCounted
## Tests of the leader, the laws and approval. `t` is the test runner, tests/run_tests.gd.


## The scripted player keeps the first laws, but confines those who steal or attack. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	if Government.law(sim, "crime") == "forgive":
		sim.command({"do": "law", "law": "crime", "setting": "confine"})


## A mild village of `count` people with plenty to eat. `t` is the test runner.
func fed(t: SceneTree, count: int) -> Sim:
	var sim: Sim = t.flat(count) # the game
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 200, t.at(3, 3))
	return sim


func test_the_best_liked_person_leads(t: SceneTree) -> void:
	var sim := fed(t, 5) # a small village
	var people := sim.living() # everyone
	for p in people:
		p.opinion[people[2].id] = 50
	people[2].opinion[people[3].id] = 60
	Government.new_day(sim)
	t.check(sim.state.government.leader == people[2].id, "the wrong person leads")
	sim.command({"do": "appoint", "person": people[4].id})
	t.check(sim.state.government.leader == people[4].id and sim.state.government.approval < 40.0, "appointing someone cost nothing")
	sim._die(people[4], "hunger")
	Government.new_day(sim)
	t.check(sim.state.government.leader == people[2].id, "nobody took over after the leader died")
	sim.go_away(people[2])
	Government.new_day(sim)
	t.check(sim.state.government.leader == people[2].id, "a leader who is away was replaced")


func test_low_approval_drives_people_out(t: SceneTree) -> void:
	var sim := fed(t, 5) # a small village
	Government.new_day(sim)
	sim.day = Sim.DAYS_PER_SEASON
	Government.new_season(sim)
	t.check(sim.residents().size() == 5, "someone left a contented village")
	sim.state.government.approval = 10.0
	t.check(sim.alerts().any(func(line: String) -> bool: return line.begins_with("People are ready to leave")), "nobody warned the player")
	Government.new_season(sim)
	t.check(sim.residents().size() == 4 and sim.tally.has("left_unhappy"), "nobody left")


func test_hours_change_the_working_day(t: SceneTree) -> void:
	var worked := {} # setting -> trees felled in one day
	for setting in ["short", "normal", "long"]:
		var sim := fed(t, 3) # the same village three times
		for x in 60:
			sim.map.set_feature(WorldMap.index(t.at(6 + x % 10, -12 + floori(x / 10.0))), WorldMap.Feature.TREE)
		sim.map.refresh()
		sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": Bot.area(t.at(6, -12), 10, 6)})
		sim.command({"do": "law", "law": "hours", "setting": setting})
		sim.tune.accident_rate = 0.0
		var fire := sim._add_building("campfire", t.at(0, 4)) # where evenings are spent
		sim.finish_building(fire, t.first(sim))
		fire.fuel = 24.0
		for p in sim.living():
			p.rest = 1.0
		for k in int(sim.day_ticks() * 0.6):
			sim.step()
		worked[setting] = sim.stock("wood")
	t.check(worked.short < worked.normal and worked.normal < worked.long, "wood by hours: %s" % worked)


func test_the_food_law_makes_some_wait(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # no food at all
	var old: Person = t.first(sim) # no longer a worker
	old.age_years = 65
	var young: Person = sim.living()[1] # a worker
	young.age_years = 30
	Government.update(sim)
	t.check(Government.hungry_at(sim, old) == 1.0, "someone waits though all are alike")
	sim.command({"do": "law", "law": "food", "setting": "workers"})
	t.check(Government.hungry_at(sim, old) < 1.0 and Government.hungry_at(sim, young) == 1.0, "workers don't come first")
	sim.command({"do": "law", "law": "food", "setting": "children"})
	t.check(Government.hungry_at(sim, young) < 1.0, "adults don't wait for children")
	sim.drop("meal", 100, t.at(3, 3))
	Government.update(sim)
	t.check(Government.hungry_at(sim, young) == 1.0, "they wait with plenty in store")


func test_a_blow_is_judged_by_the_law(t: SceneTree) -> void:
	for setting in ["forgive", "confine", "banish"]:
		var sim := fed(t, 4) # the same village three times
		sim.command({"do": "law", "law": "crime", "setting": setting})
		var p: Person = t.first(sim) # who hits
		var q: Person = sim.living()[1] # who is hit
		p.opinion[q.id] = -80
		for k in 400:
			Government.blow(sim, p, q)
		t.check(sim.tally.get("brawl", 0) == 1 and not q.wounds.is_empty(), "%d blows" % sim.tally.get("brawl", 0))
		for k in 100:
			sim.step()
		t.check(p.gone == (setting == "banish") and Government.confined(sim, p) == (setting == "confine"), "%s: gone %s, confined %s" % [setting, p.gone, Government.confined(sim, p)])
		if setting == "confine":
			t.check(p.task.get("job", "") in ["confined", "eat", "heal", "rest"], "they are free to %s" % p.task.get("job", "do nothing"))
			for k in int(sim.day_ticks() * 1.1):
				sim.step()
			t.check(not Government.confined(sim, p), "they were never let out")
