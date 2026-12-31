extends RefCounted
## Tests of the kiln, the forge and the herb bench. `t` is the test runner, tests/run_tests.gd. `sim` is the game and `bot` the scripted player.

## False for a village that never makes medicine. Unit: none. Range: true or false. Changed by: scripts that compare villages.
static var medicine: bool = true
## What to keep once a bench stands, bench -> item -> pieces.
const WANTS := {"kiln": {"brick": 12, "jar": 6}, "forge": {"forged_spear": 2, "iron_tools": 6, "plated_coat": 1}, "herb_bench": {"salve": 3, "brew": 4, "draught": 3}}


## A sensible player builds each bench once people know how, and asks it to keep a little of everything.
func play(sim: Sim, bot: Bot) -> void:
	if not bot.shelter or bot.cabin == Vector3i.MAX:
		return
	for kind in WANTS:
		if (kind == "herb_bench" and not medicine) or not Research.knows(sim, Data.buildings[kind].idea):
			continue
		if not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == kind):
			var spot := Bot.clear_space(sim, 1, 1, func(c: Vector3i) -> bool: return sim.why_not_build(kind, c) == "" and sim.map.zone[WorldMap.index(c)] == 0 and sim.map.room_of(WorldMap.index(c)) < 0 and Bot.area(c - Vector3i(1, 1, 0), 3, 3).all(sim.map.can_stand)) # out in the open, so that it blocks no door
			if spot != Vector3i.MAX:
				sim.command({"do": "build", "kind": kind, "cells": [spot]})
			for item in WANTS[kind]:
				sim.command({"do": "keep", "kind": item, "count": WANTS[kind][item]})
	if Research.knows(sim, "smithing"):
		sim.command({"do": "keep", "kind": "iron_tools", "count": mini(99, sim.living().size())})
	if Research.knows(sim, "kilns"):
		sim.command({"do": "keep", "kind": "jar", "count": clampi(ceili(sim.food_stock() / Workplaces.HOLDS), 6, 40)})


## A flat village of `count` in `t` that knows `ideas`, with a finished `bench` and plenty of everyday materials.
func _with(t: SceneTree, count: int, ideas: Array, bench: String) -> Sim:
	var sim: Sim = t.flat(count) # the village
	sim.state.research.known = ideas
	for load in [["wood", 60], ["scrap", 30], ["cloth", 20], ["meal", 40]]:
		sim.drop(load[0], load[1], t.at(3, 3))
	sim.finish_building(sim._add_building(bench, t.at(6, 3)), t.first(sim))
	sim.state.workplaces.spots = {}
	return sim


func test_an_order_for_jars_brings_its_own_clay(t: SceneTree) -> void:
	var sim := _with(t, 2, ["kilns"], "kiln") # they have no clay
	sim.command({"do": "keep", "kind": "jar", "count": 2})
	t.check(Craft.short(sim) == ["jar", "clay"], "they think they need %s" % [Craft.short(sim)])
	var i := WorldMap.index(t.at(9, 9)) # where some lies
	sim.state.workplaces.spots[i] = ["clay", 0]
	t.check(t.until(sim, int(sim.day_ticks()), func() -> bool: return sim.stock("jar") >= 2), "no jars were made; clay %d" % sim.stock("clay"))
	t.check(Workplaces.ready(sim, i) == "", "the place gives clay without end")
	sim.day += Workplaces.RENEWS
	t.check(Workplaces.ready(sim, i) == "clay", "it never gives clay again")


func test_a_forge_waits_for_its_charcoal(t: SceneTree) -> void:
	var sim := _with(t, 2, ["kilns", "charcoal", "forging", "smithing"], "forge") # a forge and no kiln
	sim.command({"do": "keep", "kind": "forged_spear", "count": 1})
	for k in 400:
		sim.step()
	t.check(sim.stock("forged_spear") == 0, "a spear was forged without charcoal")
	sim.finish_building(sim._add_building("kiln", t.at(8, 3)), t.first(sim))
	t.check(t.until(sim, int(sim.day_ticks()), func() -> bool: return sim.stock("forged_spear") + sim.living().filter(func(p: Person) -> bool: return p.gear.get("weapon", {}).get("kind", "") == "forged_spear").size() > 0), "no spear; charcoal %d" % sim.stock("charcoal"))


func test_medicine_reaches_the_sick(t: SceneTree) -> void:
	for pair in [["fever", "salve"], ["lungs", "brew"], ["flu", "brew"], ["husk", "brew"]]:
		var left: Array = [] # how much of it is fought off after the same time, without and with medicine
		for some in [false, true]:
			var sim := _with(t, 2, [], "workbench") # one ill, one well
			var q: Person = sim.living()[1] # who is ill
			sim.tune.accident_rate = 0.0
			Body.sicken(sim, q, pair[0])
			q.illness.sick = 0.5
			if some:
				sim.drop(pair[1], 2, t.at(3, 5))
			for k in 500:
				sim.step()
			left.append(q.illness.get("fight", 1.0))
			t.check(not some or sim.stock(pair[1]) == 1, "%d %s left after one illness" % [sim.stock(pair[1]), pair[1]])
		t.check(left[1] > left[0] + 0.2, "%s against %s: fought off %s" % [pair[1], pair[0], left])


func test_a_salve_closes_a_bad_wound(t: SceneTree) -> void:
	var sim := _with(t, 2, [], "workbench") # one hurt
	var q: Person = sim.living()[1] # who
	Body.hurt(sim, q, "bite", "arms", 0.3, "")
	q.wounds[0].bad = true
	sim.drop("salve", 1, t.at(3, 5))
	t.check(t.until(sim, 800, func() -> bool: return q.wounds.is_empty() or not q.wounds[0].bad) and sim.stock("salve") == 0, "the wound is %s, salves left %d" % [q.wounds, sim.stock("salve")])


func test_a_draught_stops_a_breakdown(t: SceneTree) -> void:
	var sim := _with(t, 1, [], "workbench") # someone close to breaking
	var p: Person = t.first(sim) # who
	p.more.strain = {"form": "hide", "due": sim.tick + 1000, "why": "", "broke": false, "done": false, "tried": 0}
	p.mood = 18.0
	sim.drop("draught", 2, t.at(3, 5))
	t.check(t.until(sim, 900, func() -> bool: return not p.more.has("strain")), "the strain is still there at mood %.0f" % p.mood)
	t.check(sim.stock("draught") == 1, "%d draughts left of 2" % sim.stock("draught"))


func test_jars_and_iron_tools_go_round(t: SceneTree) -> void:
	var sim := _with(t, 4, [], "workbench") # four people, 40 meals
	sim.drop("jar", 2, t.at(3, 6))
	sim.drop("iron_tools", 1, t.at(4, 6))
	Trade.update(sim)
	Workplaces.update(sim)
	t.check(is_equal_approx(sim.state.workplaces.jars, 0.5) and is_equal_approx(Workplaces.spoils(sim, null), 0.75), "two jars for 40 meals: %s" % sim.state.workplaces)
	t.check(is_equal_approx(Workplaces.pace(sim, null), 1.0 + Workplaces.IRON / 4.0), "one set among four: %.3f" % Workplaces.pace(sim, null))


func test_a_herb_field_gives_herbs(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one farmer
	sim.drop("meal", 20, t.at(3, 3))
	var i := WorldMap.index(t.at(6, 6)) # the field, one tile
	t.check(sim.can_zone(WorldMap.Zone.HERBS, t.at(6, 6)), "herbs can't be zoned on grass")
	sim.command({"do": "zone", "zone": WorldMap.Zone.HERBS, "cells": [t.at(6, 6)]})
	t.check(t.until(sim, 1000, func() -> bool: return sim.map.feature[i] == WorldMap.Feature.CROP), "nobody sowed it")
	sim.map.growth[i] = 1.0
	t.check(t.until(sim, 1500, func() -> bool: return sim.stock("herb") == Workplaces.HERB_CROP) and sim.stock("turnip") == 0, "it gave %d herbs and %d turnips" % [sim.stock("herb"), sim.stock("turnip")])


func test_each_land_has_its_own_clay_and_herbs(t: SceneTree) -> void:
	for land in Data.biomes:
		var sim := Sim.start(3, 8, land) # a new game there
		for pair in [["clay", "clay"], ["herb", "herbs"]]:
			var found: int = sim.state.workplaces.spots.values().filter(func(spot: Array) -> bool: return spot[0] == pair[0]).size() # places on the map
			t.check(found == int(sim.map.land()[pair[1]]), "%s has %d places for %s" % [land, found, pair[0]])


func test_ideas_come_in_order_and_old_ones_stay_known(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # a village that knows nothing
	sim.command({"do": "study", "idea": "smithing"})
	t.check(sim.state.research.idea == "" and Research.waits_for(sim, "smithing") == "charcoal", "smithing can be studied first")
	var old := sim.snapshot() # as if from before there were kilns
	old.state.erase("workplaces")
	old.state.research.known = ["brick", "forging"]
	var loaded := Sim.restore(old) # opened now
	t.check(loaded.why_not_build("brick_wall", t.at(8, 8)) == "" and Research.knows(loaded, "kilns"), "they forgot brick walls: " + loaded.why_not_build("brick_wall", t.at(8, 8)))
	t.check("forged_spear" not in Craft.makeable(loaded), "spears are still forged at a workbench")
