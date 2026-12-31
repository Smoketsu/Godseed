extends RefCounted
## Tests of factions. `t` is the test runner, tests/run_tests.gd.


## The scripted player sends food to a faction that is about to raid. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	for key in Factions.list():
		if Factions.relation(sim, key) < -40.0 and Government.food_days(sim) > 6.0:
			sim.command({"do": "gift", "faction": key})


func test_relations_decide_who_raids(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a small village
	t.check(Factions.raider(sim) == "", "someone raids at the start")
	GodMind.hatch(sim)
	for k in 4:
		Factions.new_season(sim)
	t.check(Factions.raider(sim) == "oath" and sim.tally.has("enemies"), "the Last Oath doesn't mind a god: %s" % Factions.relation(sim, "oath"))
	sim.drop("meal", 20, t.at(3, 3))
	sim.command({"do": "gift", "faction": "oath"})
	var after := Factions.relation(sim, "oath") # with one gift
	sim.command({"do": "gift", "faction": "oath"})
	t.check(sim.stock("meal") == 6 and Factions.relation(sim, "oath") == after, "a second gift in one season was sent")
	Factions.please(sim, "oath", 40.0)
	t.check(Factions.raider(sim) == "", "they raid people they like")
