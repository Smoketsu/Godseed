extends RefCounted
## Tests of the country around the village. `t` is the test runner, tests/run_tests.gd.


func test_every_country_has_room_for_its_places(t: SceneTree) -> void:
	var lengths := {} # days -> journeys that take so long
	for seed_value in range(1, 31):
		var sim := Sim.start(seed_value, 2, Data.biomes.keys()[seed_value % Data.biomes.size()]) # one game, in each land in turn
		var spots: Dictionary = sim.state.country.spots # where everything is
		t.check(spots.size() == Trade.list().size() + Expeditions.places(sim).size(), "seed %d: only %d places" % [seed_value, spots.size()])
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


func test_new_places_are_heard_of_searched_and_used_up(t: SceneTree) -> void:
	var names := {} # every new place, by name and what it gives
	for seed_value in range(1, 31):
		var sim := Sim.start(seed_value, 4) # one game
		sim.drop("meal", 400, sim.doorstep())
		for k in Country.MOST:
			var key := Country.hear(sim) # a new place
			var place: Dictionary = Expeditions.places(sim)[key] # what it is
			names[place.name + str(place.finds)] = true
			t.check(Country.land(sim, sim.state.country.spots[key]) != "" and Expeditions.rumour(sim, key) and Expeditions.title(sim, key) == place.sign, "seed %d: %s isn't a rumour on dry land" % [seed_value, place.name])
			for item in place.finds:
				t.check(Data.items.has(item), "%s holds %s, which isn't an item" % [place.kind, item])
			for meet in place.meets:
				t.check(Data.more.expeditions.own.meets.has(meet), "%s has an unknown meeting, %s" % [place.kind, meet])
		var cells: Array = [Country.HOME] + sim.state.country.spots.values() # the village and every place
		for a in cells.size():
			for b in a:
				var apart: Vector2i = (cells[a] - cells[b]).abs() # cells between them
				t.check(apart.x >= Country.ROOM.x or apart.y >= Country.ROOM.y, "seed %d: places %s and %s cover each other" % [seed_value, cells[a], cells[b]])
		if seed_value > 3:
			continue
		var key: String = sim.state.country.found.keys()[0] # one to search
		var name: String = sim.state.country.found[key].name # what it turns out to be
		sim.state.country.found[key].left = 2
		for visit in 2:
			sim.command({"do": "expedition", "place": key, "people": sim.living().slice(0, 2).map(func(p: Person) -> int: return p.id)})
			t.check(sim.state.expeditions.trip.place == key, "nobody left for the rumour")
			sim.day = sim.state.expeditions.trip.back + 1 # long enough for a late party
			Expeditions.new_day(sim)
			Expeditions.new_day(sim)
			t.check(visit == 1 or Expeditions.title(sim, key) == name, "it is still a rumour")
			sim.day += 3
			for p in sim.living():
				p.wounds = []
				p.fallen = false
		t.check(not Expeditions.places(sim).has(key) and not sim.state.country.spots.has(key), "it was never used up")
	t.check(names.size() > 100, "only %d different places in 120" % names.size())


func test_news_of_places_comes_from_outside(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a small village
	sim.tune.rumours = 1.0
	for key in ["found", "heard", "last"]: # saved before there were any
		sim.state.country.erase(key)
	Trade.visit(sim, "sealed")
	t.check(Expeditions.places(sim).size() == 5, "news came on the first day")
	sim.day = 20
	Trade.visit(sim, "sealed")
	Trade.visit(sim, "sealed")
	t.check(Expeditions.places(sim).size() == 6 and "The trader spoke of" in sim.events[-2].text + sim.events[-1].text, "a trader brought %d places" % (Expeditions.places(sim).size() - 5))
	var page: GDScript = load("res://ui/pages/country.gd") # the World map
	t.check(page.status(sim) == ["1 rumour", false], "the list of pages says %s" % [page.status(sim)])
	page._at = "new_1"
	for name in ["country", "expeditions"]: # drawn while it is a rumour, and after it is gone
		var box := VBoxContainer.new() # the page
		t.root.add_child(box)
		load("res://ui/pages/%s.gd" % name).choose("new_1") if name == "expeditions" else null
		load("res://ui/pages/%s.gd" % name).fill(box, sim, func(_order: Dictionary) -> void: pass)
		box.queue_free()
	sim.state.country.found.new_1.left = 1
	Country.searched(sim, "new_1")
	for name in ["country", "expeditions"]:
		var box := VBoxContainer.new() # the page
		t.root.add_child(box)
		load("res://ui/pages/%s.gd" % name).fill(box, sim, func(_order: Dictionary) -> void: pass)
		box.queue_free()
	t.check(page._at == "" and load("res://ui/pages/expeditions.gd")._place == "town", "a place that is gone is still chosen")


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
