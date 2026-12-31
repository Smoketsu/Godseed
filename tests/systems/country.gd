extends RefCounted
## Tests of the country around the village. `t` is the test runner, tests/run_tests.gd.


func test_every_country_has_room_for_its_places(t: SceneTree) -> void:
	var lengths := {} # days -> journeys that take so long
	for seed_value in range(1, 31):
		var sim := Sim.start(seed_value, 2, Data.biomes.keys()[seed_value % Data.biomes.size()]) # one game, in each land in turn
		var spots: Dictionary = sim.state.country.spots # where everything is
		t.check(spots.size() == Trade.list().size() + Expeditions.places().size(), "seed %d: only %d places" % [seed_value, spots.size()])
		t.check(Country.land(sim, Country.HOME) == sim.map.biome, "seed %d: the village stands in %s" % [seed_value, Country.land(sim, Country.HOME)])
		var cells: Array = [Country.HOME] + spots.values() # the village and every place
		for a in cells.size():
			t.check(a == 0 or Country.land(sim, cells[a]) != "", "seed %d: a place is in the water" % seed_value)
			for b in a:
				var apart: Vector2i = (cells[a] - cells[b]).abs() # cells between them
				t.check(apart.x >= Country.ROOM.x or apart.y >= Country.ROOM.y, "seed %d: places %s and %s cover each other" % [seed_value, cells[a], cells[b]])
		for key in spots:
			lengths[Country.days(sim, key)] = lengths.get(Country.days(sim, key), 0) + 1
	print("      journeys, days: how many: ", lengths)
	t.check(lengths.size() >= 3, "journeys take only %s days" % [lengths.keys()])


func test_games_differ_and_saves_keep_their_country(t: SceneTree) -> void:
	var sim := Sim.start(4, 2) # one game
	t.check(sim.state.country == Sim.start(4, 2).state.country, "the same seed gives another country")
	t.check(sim.state.country.spots != Sim.start(5, 2).state.country.spots, "two seeds give the same country")
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # the same game, saved
	t.check(loaded.state.country == sim.state.country, "the country changed when it was loaded")


func test_an_old_save_keeps_its_journeys(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # a village whose people are away
	sim.drop("meal", 80, t.at(3, 3))
	sim.command({"do": "expedition", "place": "town", "people": sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id)})
	sim.state.erase("country") # saved before there was one
	sim.state.expeditions.trip.back = sim.day + 9
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # opened now
	t.check(loaded.state.country.spots.size() == 9 and loaded.state.expeditions.trip.back == sim.day + 9, "the party or the country is lost")
	t.check(Country.travellers(loaded)[0][1] == 0.0, "the party isn't on the map")


func test_travellers_go_out_and_come_back(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # a village
	t.check(Country.travellers(sim).is_empty(), "someone is on the road")
	var days := Country.days(sim, "sealed") # length of the journey
	sim.day_time = 0.0
	sim.state.trade.caravan = {"to": "sealed", "people": [], "back": sim.day + days, "buy": {}, "risk": 0.0}
	t.check(Country.travellers(sim) == [["sealed", 0.0, "caravan"]], "it didn't start at the village")
	sim.state.trade.caravan.back = sim.day + days / 2.0
	t.check(is_equal_approx(Country.travellers(sim)[0][1], 1.0), "it isn't there halfway through")
	sim.state.raids.merge({"next": sim.day + 0.2, "from": "oath", "seen": false}, true)
	t.check(Country.travellers(sim).size() == 1, "raiders nobody has seen are on the map")
	sim.state.raids.seen = true
	t.check(Country.travellers(sim).size() == 2, "raiders who were seen aren't on the map")


func test_the_map_opens_the_right_page(t: SceneTree) -> void:
	var world := WorldView.new() # the game
	world.sim = t.flat(3)
	var windows := Windows.new() # the windows
	windows.world = world
	t.root.add_child(windows)
	var press := func(text: String) -> void: # presses the button that reads `text`
		var found := windows._frame.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text) # those that do
		t.check(not found.is_empty(), "there is no button %s" % text)
		if not found.is_empty():
			found[0].pressed.emit()
	windows.open_page("country")
	press.call("Last Watch")
	press.call("Trade with them")
	t.check(windows._page == "trade" and load("res://ui/pages/trade.gd")._with == "oath", "it opened %s" % windows._page)
	windows.open_page("country")
	press.call("The burnt library")
	press.call("Send a party")
	t.check(windows._page == "expeditions" and load("res://ui/pages/expeditions.gd")._place == "library", "it opened %s" % windows._page)
	load("res://ui/pages/country.gd")._at = ""
	windows.free()
	world.free()
