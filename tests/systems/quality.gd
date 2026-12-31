extends RefCounted
## Tests of the grades of made things. `t` is the test runner.


## Skill, the right room and a good mood make better work, a beginner's is rough, and only a master makes a masterwork.
func test_skill_decides_the_grade(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # the game
	var p: Person = t.first(sim) # the maker
	p.mood = 50.0
	sim.day_time = 0.4
	var average := func(level: float, helped: bool, best: bool) -> float: # average grade of 300 things
		p.skills.crafting.level = level
		var sum := 0 # of all grades
		for k in 300:
			sum += Quality.grade(Quality.judge(sim, p, "crafting", p.cell, helped, best))
		return sum / 300.0
	var novice: float = average.call(1.0, false, true) # each kind of maker
	var usual: float = average.call(6.0, false, true) # someone middling
	var helped: float = average.call(6.0, true, true) # the same in the right room
	var expert: float = average.call(15.0, true, false) # an expert who makes no masterwork
	t.check(novice < 0.4 and usual > 0.8 and usual < helped and helped < 1.7 and expert > 2.3 and expert <= 3.0, "grades %.2f, %.2f, %.2f and %.2f" % [novice, usual, helped, expert])
	sim.tune.masterworks = 20.0
	t.check(average.call(11.0, true, true) < 3.0 and average.call(16.0, true, true) > 3.4, "masterworks come at the wrong skill")


## Things of another grade lie apart, keep their grade in store and in people's hands, and are worth more.
func test_grades_dont_share_a_stack(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # the game
	for number in [1, 3, 3, 0]:
		sim.drop("spear", 1, t.at(3, 3), 1.0, 0, Quality.marked(number))
	var stacks := sim.items.values().filter(func(item: Item) -> bool: return item.kind == "spear") # what lies there
	t.check(stacks.size() == 3 and sim.stock("spear") == 4 and Factions.spare(sim, "spear:3") == 2 and Factions.spare(sim, "spear") == 1, "%d stacks, %d fine" % [stacks.size(), Factions.spare(sim, "spear:3")])
	t.check(is_equal_approx(Factions.worth("spear:3"), 2.0 * Factions.worth("spear")) and Factions.goods(["spear:3", 1]) == "1 fine spear", Factions.goods(["spear:3", 1]))
	t.check(Factions.take(sim, "spear:3", 1) and Factions.spare(sim, "spear:3") == 1 and Factions.spare(sim, "spear") == 1, "the wrong spear went")
	Reports.save_game(sim, "test_quality")
	var again: Sim = Reports.load_game("test_quality") # the game after saving
	t.check(Factions.spare(again, "spear:3") == 1, "the grade was lost in a save")


## Someone with a plain spear swaps it for a fine one and leaves the old one, and fighters choose before others.
func test_fighters_get_the_best(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # the game
	sim.drop("meal", 20, t.at(3, 3))
	var fighter: Person = sim.living()[0] # in a squad
	var other: Person = sim.living()[1] # not
	for p in sim.living():
		p.age_years = 30
		p.gear = {"weapon": {"kind": "spear", "wear": 0.2}, "coat": {"kind": "coat", "wear": 0.0}}
	fighter.squad = 1
	sim.drop("spear", 1, other.cell, 1.0, 0, Quality.marked(3))
	Quality.update(sim)
	t.check(Quality.choose(sim, other, "weapon") == null and Quality.choose(sim, fighter, "weapon") != null, "the wrong one may take it")
	t.check(t.until(sim, 1500, func() -> bool: return Quality.grade(fighter.gear.weapon) == 3), "the fighter never took it")
	t.check(sim.stock("spear") == 1 and Quality.grade(other.gear.weapon) == 1, "the old spear is gone, or the other one took it")


## A fine coat keeps out more cold and wears out half as fast.
func test_fine_gear_does_more(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # the game
	var pair := sim.living() # one with a plain coat and one with a fine one
	pair[0].gear.coat = {"kind": "coat", "wear": 0.0}
	pair[1].gear.coat = {"kind": "coat", "wear": 0.0, "quality": 3}
	for p in pair:
		Craft.wear(sim, p, "coat", 0.2)
	t.check(is_equal_approx(pair[0].gear.coat.wear, 2.0 * pair[1].gear.coat.wear) and Craft.cold_share(pair[1]) < Craft.cold_share(pair[0]), "wear %s and %s" % [pair[0].gear.coat.wear, pair[1].gear.coat.wear])


## Fine furniture makes a room more comfortable, and its panel says so.
func test_fine_furniture_is_more_comfortable(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # the game
	var c: Vector3i = t.at(5, 5) # corner of a small room
	for tile in Bot.outline(c, 5, 5):
		sim.finish_building(sim._add_building("wall" if tile != c + Vector3i(2, 4, 0) else "door", tile), t.first(sim))
	var bed := sim._add_building("bed", c + Vector3i(1, 1, 0)) # its furniture
	sim.finish_building(bed, t.first(sim))
	sim.map.refresh()
	var room := sim.map.room_of(WorldMap.index(bed.cell)) # the room
	bed.more.mark = {}
	var plain := Comfort.of_room(sim, room) # comfort with a plain bed
	bed.more.mark = Quality.marked(3)
	t.check(is_equal_approx(Comfort.of_room(sim, room), plain * 1.25) and Quality.building_lines(sim, bed)[0][0] == "Fine work", "%.1f, was %.1f" % [Comfort.of_room(sim, room), plain])
