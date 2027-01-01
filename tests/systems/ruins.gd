extends RefCounted
## Tests of a village where nobody is left. `t` is the test runner, tests/run_tests.gd.


## After a new start the scripted player mends the first cabin and lays out fields again. `sim` is the game and `bot` the scripted player.
func play(sim: Sim, bot: Bot) -> void:
	if sim.state.ruins.times == 0 or Ruins.empty(sim) or Ruins.lived(sim) > Sim.DAYS_PER_YEAR or bot.cabin == Vector3i.MAX:
		return
	var at := bot.cabin # shorthand
	var door := at + Vector3i(4, bot.size.y - 1, 0) # gap in the south wall
	var bare := func(c: Vector3i) -> bool: return sim.why_not_build("wall", c) == "" # whether nothing stands there
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": Bot.area(at, bot.size.x, bot.size.y)})
	sim.command({"do": "build", "kind": "wall", "cells": Bot.outline(at, bot.size.x, bot.size.y).filter(func(c: Vector3i) -> bool: return c != door and bare.call(c))})
	for one in [["door", door], ["campfire", at + Vector3i(4, 3, 0)], ["bed", at + Vector3i(3, 1, 0)], ["bed", at + Vector3i(5, 1, 0)], ["bed", at + Vector3i(3, 5, 0)], ["stove", at + Vector3i(1, 3, 0)], ["table", at + Vector3i(7, 3, 0)]]:
		if bare.call(one[1]):
			sim.command({"do": "build", "kind": one[0], "cells": [one[1]]})
	if sim.season() < 2 and sim.map.zone_cells(WorldMap.Zone.FIELD).size() < 30:
		var field := Bot.clear_space(sim, 4, 5, Bot.soil.bind(sim)) # one field a day
		if field != Vector3i.MAX:
			sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": Bot.area(field, 4, 5)})


## A game in which everyone has just died. With `god` there is a god as gentle as `gentle`, and otherwise an egg. `t` is the test runner.
func emptied(t: SceneTree, gentle: float, god: bool = true) -> Sim:
	var sim: Sim = t.flat(3) # the game
	sim.day = 60
	sim._add_building("wall", t.at(8, 8)).built = true
	if god:
		GodMind.hatch(sim)
		sim.god.temper.gentle = gentle
	for p in sim.living():
		sim._die(p, "cold")
	return sim


## Passes midnight in `sim` until someone comes, for at most `days`. Returns the days it took.
func wait(sim: Sim, days: int) -> int:
	for k in days:
		if not Ruins.empty(sim):
			return k
		sim.day += 1
		Ruins.new_day(sim)
	return days


func test_wanderers_start_again(t: SceneTree) -> void:
	for gentle in [0.8, -0.8]:
		var sim := emptied(t, gentle) # an empty village
		t.check(Ruins.empty(sim) and not sim.state.ruins.over, "the game ended with a god alive")
		var took := wait(sim, 30) # days until someone came
		t.check(took >= Ruins.WAITS[0], "someone came after %d days" % took)
		t.check(sim.living().size() in [1, 2, 3], "%d came" % sim.living().size())
		t.check(sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "grave").size() == 3, "the graves are gone")
		t.check(sim.living().all(func(p: Person) -> bool: return p.god_opinion * gentle > 0.0), "they think the wrong thing of it")
		t.check(range(WorldMap.AREA, WorldMap.AREA * 2).any(func(i: int) -> bool: return sim.map.feature[i] == WorldMap.Feature.BUSH), "no weeds")


func test_it_is_over_without_a_god(t: SceneTree) -> void:
	var sim := emptied(t, 0.0) # an empty village with a god
	Mortal.die(sim, "grief")
	Ruins.update(sim)
	t.check(sim.state.ruins.over, "it goes on without anyone")
	t.check(not sim.state.lineage.pages[-1][2].is_empty(), "the last page is empty")
	sim.day += 40
	Ruins.new_day(sim)
	t.check(sim.living().is_empty(), "someone came after the end")


func test_an_egg_waits_too(t: SceneTree) -> void:
	var sim := emptied(t, 0.0, false) # an empty village with an egg
	t.check(not sim.state.ruins.over, "the egg was alive")
	wait(sim, 30)
	t.check(not sim.living().is_empty(), "nobody came")


func test_an_old_village_can_be_found(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a game that will be over
	Heirlooms.name_it(sim, "spear", "mind", {"maker": "Ada", "mind": "Night"}, sim.living()[0].id, sim.living()[0].id, "Ada made it")
	var old := Ruins.legacy(sim) # what is left
	var later: Sim = t.flat(3) # the new one
	Ruins.remember(later, old)
	later = Sim.restore(later.snapshot())
	t.check(later.state.country.lands == sim.state.country.lands, "it is another country")
	t.check(Expeditions.places(later).has("old_home"), "the old village isn't there")
	later.command({"do": "expedition", "place": "old_home", "people": [later.living()[0].id]})
	if later.state.expeditions.trip.is_empty():
		Expeditions._leave(later, "old_home", [later.living()[0].id])
	for k in 12:
		if not later.state.expeditions.trip.is_empty():
			later.day += 1
			Expeditions.new_day(later)
	var one: Dictionary = Heirlooms.list(later).values()[0] # the heirloom
	Heirlooms.new_day(later)
	t.check(one.place == "" and one.owner != 0, "the heirloom is %s" % one)


func test_an_empty_village_runs_for_a_year(t: SceneTree) -> void:
	for god in [true, false]:
		var sim := emptied(t, 0.0, god) # an empty village
		sim.state.ruins.due = 1000
		for k in int(sim.day_ticks() * 6):
			sim.step()
		t.check(Sim.restore(sim.snapshot()).fingerprint() == sim.fingerprint(), "it doesn't load as it was saved")
		t.check(sim.god != null or not god, "the god died alone")
