extends RefCounted
## Tests of newcomers. `t` is the test runner, tests/run_tests.gd.


## The scripted player lets people in while there is food for them, up to Migrants.FULL, and always up to eight, and gives each a bed: five more in the cabin of `bot`, then up to nine more cabins for eight each. `sim` is the game.
func play(sim: Sim, bot: Bot) -> void:
	var beds := sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "bed").size() # planned or built
	if not sim.state.migrants.group.is_empty():
		var size: int = sim.residents().size() + sim.state.migrants.group.size() # people if they stay
		var food := sim.stock("meal") * 0.6 + sim.stock("turnip") * 0.22 + sim.stock("berries") * 0.18 # days of food for one person
		sim.command({"do": "newcomers", "welcome": size <= 8 or size <= Migrants.FULL and (size <= beds + 5 or not bot.shelter) and food > (size + (Growing.appetite(sim) if sim.god else 0.0)) * (Sim.WINTER_FOOD if sim.season() == 2 else 3.0)}) # with winter ahead they must all last through it
	var want := mini(5, sim.residents().size() - 8) # beds beyond the first eight
	if bot.shelter and sim.residents().size() > 10 + 8 * bot.annexes and bot.annexes < 9 and sim.season() < 2 and sim.stock("wood") > 60:
		bot.annex(sim)
	if bot.shelter and sim.day > 1 and beds - 8 - 8 * bot.annexes < want:
		for step in [Vector3i(2, 1, 0), Vector3i(6, 1, 0), Vector3i(2, 5, 0), Vector3i(6, 5, 0), Vector3i(4, 1, 0)].slice(maxi(0, beds - 8 - 8 * bot.annexes), want):
			sim.command({"do": "build", "kind": "bed", "cells": [bot.cabin + step]})


func test_newcomers_wait_for_an_answer(t: SceneTree) -> void:
	for welcome in [true, false]:
		var sim: Sim = t.flat(4) # a small village
		Migrants.ask(sim, 3)
		var group := Migrants.waiting(sim) # who asks
		t.check(sim.living().size() == 4 and group.size() == 3, "they came in without an answer")
		t.check(group[0].name != group[1].name and group[1].name != group[2].name and group[0].name != group[2].name, "two of them share a name")
		t.check(sim.alerts().any(func(line: String) -> bool: return line.begins_with("3 people ask to stay")), "nobody told the player")
		var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # saved while they wait
		for game in [sim, loaded]:
			game.command({"do": "newcomers", "welcome": welcome})
			for k in 1000:
				game.step()
		t.check(sim.fingerprint() == loaded.fingerprint(), "the loaded game goes differently")
		t.check(sim.living().size() == (7 if welcome else 4), "answer %s left %d people" % [welcome, sim.living().size()])
		t.check(sim.living().all(func(p: Person) -> bool: return p.opinion.size() == sim.living().size() - 1 and p.opinion.keys().all(func(id: int) -> bool: return sim.people.has(id))), "opinions are missing or about people who aren't here")


func test_they_move_on_without_an_answer(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a small village
	Migrants.ask(sim, 1)
	for k in Migrants.WAIT:
		t.check(sim.state.migrants.group.size() == 1, "they left early")
		sim.day += 1
		Migrants.new_day(sim)
	t.check(sim.state.migrants.group.is_empty() and sim.tally.has("newcomers_gone"), "they are still waiting")


func test_when_newcomers_come(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a small village
	sim.tune.newcomer_rate = 1.0
	for season in 8:
		sim.day = season * Sim.DAYS_PER_SEASON
		Migrants.new_season(sim)
		t.check((sim.state.migrants.due > sim.day) == (season in [4, 5, 6]), "season %d: due on day %d" % [season, sim.state.migrants.due])
	while sim.residents().size() < Migrants.FULL:
		sim.add_person(Founding.newcomer(sim), sim.doorstep())
	sim.day = 20
	Migrants.new_season(sim)
	t.check(sim.state.migrants.due == -1, "a full village still draws people")


func test_a_village_that_ran_out_of_names_numbers_them(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a small village
	var used: Array = Data.people.names + Data.people.more_names # all taken
	used.append_array(Data.people.names.map(func(name: String) -> String: return name + " II"))
	var name := Founding.namesake(sim, sim.rng("traits"), used) # what the next one is called
	t.check(name.ends_with(" III") and name not in used and name.get_slice(" ", 0) not in sim.living().map(func(p: Person) -> String: return p.name), "called " + name)
	t.check(Founding.roman(14) == "XIV" and Founding.roman(39) == "XXXIX", "wrong numerals")
