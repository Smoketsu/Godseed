extends RefCounted
## Tests of factions and trade. `t` is the test runner, tests/run_tests.gd.


## The scripted player takes every deal it can pay for from more than twice what is asked, and sends food to a faction that is about to raid. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	var deals: Array = sim.state.factions.deals # what is on offer
	for k in range(deals.size() - 1, -1, -1):
		if Factions.spare(sim, deals[k].give[0]) > deals[k].give[1] * 2:
			sim.command({"do": "trade", "deal": k})
	for key in Factions.list():
		if Factions.relation(sim, key) < -40.0 and Government.food_days(sim) > 6.0:
			sim.command({"do": "gift", "faction": key})


func test_a_trader_comes_trades_and_leaves(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a small village
	for key in Factions.list():
		Factions.visit(sim, key)
		t.check(sim.state.factions.deals.size() == Factions.DEALS, "%s brought %d deals" % [key, sim.state.factions.deals.size()])
	var deal: Dictionary = sim.state.factions.deals[0] # one offer
	sim.command({"do": "trade", "deal": 0})
	t.check(sim.stock(deal.get[0]) == 0, "they gave it away for nothing")
	sim.drop(deal.give[0], deal.give[1] + 1, t.at(3, 3))
	var before := Factions.relation(sim, "lambent") # what they thought
	sim.command({"do": "trade", "deal": 0})
	t.check(sim.stock(deal.get[0]) == deal.get[1] and sim.stock(deal.give[0]) == 1, "the goods are wrong: %s" % deal)
	t.check(Factions.relation(sim, "lambent") > before and sim.state.factions.deals.size() == Factions.DEALS - 1, "the deal wasn't remembered")
	sim.command({"do": "trade", "deal": 9})
	sim.day += Factions.STAY
	Factions.new_day(sim)
	t.check(sim.state.factions.trader == "", "the trader never left")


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
