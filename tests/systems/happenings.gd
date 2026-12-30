extends RefCounted
## Tests of random events and the yearly troubles. `t` is the test runner, tests/run_tests.gd.


## A mild village with a field, walls, food and a desk, so that every event has something to act on. `t` is the test runner.
func village(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(4) # the game
	sim.drop("turnip", 100, t.at(3, 3))
	for c in Bot.outline(t.at(6, 6), 5, 5):
		sim.finish_building(sim._add_building("wall", c), t.first(sim))
	for c in Bot.area(t.at(-12, 6), 6, 4):
		sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.CROP, 0.3)
	for c in Bot.area(t.at(-12, -12), 6, 4):
		sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.TREE)
	sim.map.set_feature(WorldMap.index(t.at(12, 0)), WorldMap.Feature.BUSH, 0.0)
	sim.command({"do": "study", "idea": "bows"})
	sim.map.refresh()
	return sim


func test_every_event_does_what_it_says(t: SceneTree) -> void:
	var changed := { # event -> whether it shows in a game
		"cart": func(sim: Sim) -> bool: return sim.stock("scrap") == 12 and sim.stock("wood") == 24,
		"glut": func(sim: Sim) -> bool: return sim.map.growth[WorldMap.index(t.at(12, 0))] == 1.0,
		"warm_spell": func(sim: Sim) -> bool: return Happenings.weather(sim) == 7.0,
		"lights": func(sim: Sim) -> bool: return sim.living().all(func(p: Person) -> bool: return sim._remembers(p, "happening")),
		"notebook": func(sim: Sim) -> bool: return sim.state.research.done.bows == 60.0,
		"cold_snap": func(sim: Sim) -> bool: return Happenings.weather(sim) == -9.0,
		"mould": func(sim: Sim) -> bool: return sim.stock("turnip") == 50,
		"tremor": func(sim: Sim) -> bool: return Happenings._walls(sim).size() == 14 and sim.buildings.size() == 16 and sim.living().any(func(p: Person) -> bool: return not p.wounds.is_empty()),
		"lightning": func(sim: Sim) -> bool: return Woods._trees(sim).size() == 10,
		"crows": func(sim: Sim) -> bool: return Happenings._crops(sim).size() < 24,
	}
	t.check(Data.more.happenings.own.events.keys().all(func(key: String) -> bool: return changed.has(key)), "an event has no test")
	for key in changed:
		var sim := village(t) # a fresh village
		Happenings.happen(sim, key)
		t.check(changed[key].call(sim), "%s didn't do what it says" % key)
		for k in 200:
			sim.step()


func test_events_come_about_once_a_season(t: SceneTree) -> void:
	var sim := village(t) # the game
	for day in range(1, 400):
		sim.day = day
		if day % Sim.DAYS_PER_SEASON == 0:
			Happenings.new_season(sim)
		Happenings.new_day(sim)
	var count: int = sim.tally.get("happening", 0) # in eighty seasons
	t.check(count > 45 and count <= 80, "%d events in 80 seasons" % count)
	t.check(sim.tally.get("omen", 0) == 19 and sim.tally.get("trouble", 0) == 19, "%d omens and %d troubles in 19 years" % [sim.tally.get("omen", 0), sim.tally.get("trouble", 0)])


func test_the_troubles_of_the_year(t: SceneTree) -> void:
	var sim := village(t) # the game
	var mine: Dictionary = sim.state.happenings # shorthand
	sim.day = 26 # the second summer
	mine.trouble = "dry_summer"
	var i := WorldMap.index(t.at(-12, 6)) # a field far from water
	t.check(Happenings.grows(sim, i) < 1.0, "a dry summer changes nothing")
	sim.map.set_terrain(WorldMap.index(t.at(-14, 6)), WorldMap.Terrain.WATER)
	t.check(Happenings.grows(sim, i) == 1.0, "water nearby doesn't help")
	mine.trouble = "blight"
	for k in 4:
		Happenings.new_day(sim)
	t.check(Happenings._crops(sim).size() < 24, "the blight killed nothing")
	sim.drop("turnip", 900, t.at(3, 3))
	sim.day = 31 # the second autumn
	mine.trouble = "rats"
	var before := sim.stock("turnip") # food before a night of rats
	Happenings.new_day(sim)
	t.check(sim.stock("turnip") < before and sim.stock("turnip") > before * 0.9, "rats left %d of %d" % [sim.stock("turnip"), before])
	sim.day = 39 # the last day of the second winter
	mine.trouble = "long_winter"
	Happenings.new_day(sim)
	t.check(sim.storm_start > 39.0 and sim.storm_end < 40.0, "there is no second storm")
