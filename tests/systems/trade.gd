extends RefCounted
## Tests of trade with other settlements. `t` is the test runner, tests/run_tests.gd.


## The scripted player spends part of what is spare on tools, scrap, cloth and meals, with any trader who comes and with a caravan of two each season. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	var mine: Dictionary = sim.state.trade # shorthand
	if mine.trader and Government.food_days(sim) < Sim.WINTER_FOOD: # hungry, so it buys food with whatever else it has
		var buy := {} # food -> pieces
		var sell := Trade.payment(sim, mine.trader, 300.0, 0.6) # what it can pay with
		for kind in sell.keys():
			if Data.items[Quality.kind(kind)].food > 0.0:
				sell.erase(kind)
		var left := Trade.value(sim, mine.trader, sell) # points to spend
		for kind in ["meal", "turnip", "berries", "honey"]:
			var count := mini(int(Trade.goods(sim, mine.trader, true).get(kind, 0)), floori(left / Trade.asks(sim, mine.trader, kind, [], true))) # pieces of it
			if count > 0:
				buy[kind] = count
				left -= count * Trade.asks(sim, mine.trader, kind, [], true)
		if not buy.is_empty():
			sim.command({"do": "trade", "buy": buy, "sell": sell})
	if mine.trader and Government.food_days(sim) > 12.0: # food is what it pays with most
		var buy := _basket(sim, mine.trader, true, [], 40.0) # what to buy
		sim.command({"do": "trade", "buy": buy[0], "sell": buy[1]})
	if sim.day % Sim.DAYS_PER_SEASON == 1 and sim.season() < 3 and sim.living().size() >= 8 and Government.food_days(sim) > 12.0 and sim.state.expeditions.trip.is_empty():
		var ids := sim.living().filter(func(p: Person) -> bool: return Expeditions.fit(sim, p)).slice(0, 2).map(func(p: Person) -> int: return p.id) # who goes
		for key in ["sealed", "lambent", "husbandry"]:
			var buy := _basket(sim, key, false, ids, 80.0) # what to buy
			if Trade.refusal(sim, key, buy[0], buy[1], ids, false) == "":
				sim.command({"do": "caravan", "faction": key, "people": ids, "buy": buy[0], "sell": buy[1]})
				return


## What to buy from faction `key`, and what to pay with, for at most `most` points in `sim`: [buy, sell]. `ids` and `visit` are as in Trade.
func _basket(sim: Sim, key: String, visit: bool, ids: Array, most: float) -> Array:
	var buy := {} # item -> pieces
	var all := Trade.payment(sim, key, most, 0.35) # the most to pay
	var left := Trade.value(sim, key, all) # points still to spend
	for kind in ["tools", "cloth", "scrap", "honey", "meal"]:
		var count := mini(int(Trade.goods(sim, key, visit).get(kind, 0)), floori(left / Trade.asks(sim, key, kind, ids, visit))) # pieces of it
		if kind == "tools": # one set each is enough
			count = clampi(sim.living().size() - sim.stock("tools"), 0, count)
		if count > 0:
			buy[kind] = count
			left -= count * Trade.asks(sim, key, kind, ids, visit)
	return [buy, Trade.payment(sim, key, Trade.cost(sim, key, buy, ids, visit), 0.35)]


func test_a_trader_comes_bargains_and_leaves(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a small village
	for key in Trade.list():
		Trade.visit(sim, key)
		t.check(sim.state.trade.pack.size() == Trade.KINDS, "%s brought %d kinds" % [key, sim.state.trade.pack.size()])
	var kind: String = sim.state.trade.pack.keys()[0] # what to buy
	var had: int = sim.state.trade.pack[kind] # how many they had
	sim.command({"do": "trade", "buy": {kind: 1}, "sell": {"wood": 50}})
	sim.command({"do": "trade", "deal": 0})
	t.check(sim.stock(kind) == 0, "they gave it away for nothing")
	sim.drop("wood", 60, t.at(3, 3))
	sim.command({"do": "trade", "buy": {kind: 1}, "sell": {"wood": 1}})
	sim.command({"do": "trade", "buy": {kind: had + 1}, "sell": {"wood": 60}})
	sim.command({"do": "trade", "buy": {kind: -1}, "sell": {"wood": 60}})
	sim.command({"do": "trade", "buy": {kind: 1}, "sell": {"wood": 60, "stone": -5}})
	t.check(sim.stock(kind) == 0 and sim.stock("wood") == 60, "a bad bargain was struck")
	var before := Factions.relation(sim, "lambent") # what they thought
	sim.command({"do": "trade", "buy": {kind: 1}, "sell": {"wood": 50}})
	t.check(sim.stock(kind) == 1 and sim.stock("wood") == 10 and sim.state.trade.pack[kind] == had - 1, "the goods are wrong")
	t.check(Factions.relation(sim, "lambent") > before, "the bargain wasn't remembered")
	sim.day += Trade.STAY
	Trade.new_day(sim)
	t.check(sim.state.trade.trader == "", "the trader never left")


func test_a_caravan_goes_and_comes_back(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # a small village
	var ids := sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id) # who goes
	var order := {"do": "caravan", "faction": "sealed", "people": ids, "buy": {"tools": 1}, "sell": {"wood": 60}} # the trip
	sim.drop("wood", 200, t.at(3, 3))
	sim.command(order)
	t.check(sim.living().size() == 4, "they left without food")
	sim.drop("meal", 60, t.at(6, 6))
	t.check(Trade.refusal(sim, "sealed", {"tools": 1}, {"wood": 200}, ids, false) != "", "two people carried 200 pieces")
	t.check(Trade.refusal(sim, "sealed", {"tools": 1}, {"wood": 60}, [ids[0], ids[0]], false) != "", "someone went twice")
	t.check(Trade.refusal(sim, "oath", {"scrap": 1}, {"wood": 60}, ids, false) != "", "the Last Oath trades with people it can't stand")
	sim.command(order)
	t.check(sim.living().size() == 2 and sim.stock("wood") == 140 and sim.stock("meal") < 60, "they didn't set out")
	sim.command(order)
	t.check(sim.stock("wood") == 140, "a second caravan left")
	for risk in [0.0, 1.0]: # safe home, then robbed
		sim.state.trade.caravan.buy = {"scrap": 9}
		sim.state.trade.caravan.risk = risk
		var saved: Dictionary = sim.state.trade.caravan.duplicate(true) # to come home twice
		sim.day += Country.days(sim, "sealed")
		Trade.new_day(sim)
		t.check(sim.living().size() == 4 and sim.stock("scrap") == (9 if risk == 0.0 else 14), "with risk %s there are %d people and %d scrap" % [risk, sim.living().size(), sim.stock("scrap")])
		saved.back = sim.day
		sim.state.trade.caravan = saved


func test_prices_follow_friendship_need_and_speech(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a small village
	var ids := [t.first(sim).id] # who bargains
	t.first(sim).skills = {"speech": {"level": 0.0, "passion": 0}}
	var plain := Trade.asks(sim, "sealed", "scrap", ids, false) # from a poor speaker
	t.first(sim).skills = {"speech": {"level": 15.0, "passion": 0}}
	var fair := Trade.asks(sim, "sealed", "scrap", ids, false) # from a good one
	Factions.please(sim, "sealed", 60.0)
	t.check(plain > fair and fair > Trade.asks(sim, "sealed", "scrap", ids, false), "speech or friendship is worth nothing")
	sim.state.trade.short.sealed = "wood"
	t.check(Trade.pays(sim, "sealed", "wood") > Trade.pays(sim, "sealed", "berries") and Trade.pays(sim, "sealed", "berries") > Trade.pays(sim, "sealed", "stone"), "they pay the same for anything")
	for key in Trade.list(): # buying and selling back must never pay
		for kind in Trade.list()[key].sells:
			t.check(kind not in Trade.list()[key].wants, "%s both sells and wants %s" % [key, kind])


func test_tools_speed_up_work(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a small village
	Trade.update(sim)
	var before := Trade.pace(sim, t.first(sim)) # without tools
	sim.drop("tools", 1, t.at(3, 3))
	Trade.update(sim)
	t.check(before == 1.0 and is_equal_approx(Trade.pace(sim, t.first(sim)), 1.0 + Trade.TOOLS / 2.0), "one set for two people gives %s" % Trade.pace(sim, t.first(sim)))


func test_an_old_save_can_trade(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a village from before settlements
	sim.state.erase("trade")
	sim.state.factions.merge({"due": 3, "trader": "sealed", "until": 9, "deals": [{"get": ["scrap", 4], "give": ["wood", 9]}]})
	Systems.begin(sim)
	Trade.new_season(sim)
	t.check(sim.alerts() is Array and sim.state.trade.stock.size() == 4, "the settlements are missing")


func test_the_page_strikes_a_bargain(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a small village
	var page: GDScript = load("res://ui/pages/trade.gd") # the page
	var box := VBoxContainer.new() # where it is drawn
	var given: Array = [] # orders the page gave
	var press := func(text: String) -> void: # presses the button that reads `text`
		var found := box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text) # those that do
		t.check(not found.is_empty() and not found[0].disabled, "%s can't be pressed" % text)
		if not found.is_empty():
			found[0].pressed.emit()
	sim.drop("wood", 100, t.at(3, 3))
	sim.drop("meal", 20, t.at(6, 6))
	t.root.add_child(box)
	page._people = []
	page.fill(box, sim, func(order: Dictionary) -> void: given.append(order))
	press.call("The Vault, %d days" % Country.days(sim, "sealed"))
	press.call("+")
	press.call(t.first(sim).name) # before paying, as the price depends on who bargains
	press.call("Fill in the payment")
	press.call("Send the caravan")
	t.check(given.size() == 1 and given[0].faction == "sealed" and Trade.refusal(sim, "sealed", given[0].buy, given[0].sell, given[0].people, false) == "", "the page gave %s" % [given])
	sim.command(given[0])
	t.check(page.status(sim) == ["Caravan away", false], "the caravan didn't leave")
	Trade.visit(sim, "lambent")
	Look.clear(box)
	page.fill(box, sim, func(_order: Dictionary) -> void: pass)
	t.check(page._with == "trader", "a new trader isn't shown first")
	box.queue_free()
