extends RefCounted
## Tests of the god's den, feeding ground and play space. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")
## Width of the square the scripted player marks for each place, for each size of god. Unit: tiles.
const SIDES := {WorldMap.Zone.DEN: [2, 4, 6], WorldMap.Zone.FEEDING: [2, 3, 4], WorldMap.Zone.PLAY: [3, 5, 7]}


## The scripted player's orders each morning: each of the god's places, larger once it has grown. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	if sim.god == null:
		return
	for zone in SIDES:
		var side: int = SIDES[zone][Growing.size(sim)] # how wide it should be
		var old := sim.map.zone_cells(zone).keys().map(WorldMap.cell_of) # what is marked now
		if old.size() >= Den.needs(sim, zone):
			continue
		var at := Bot.clear_space(sim, side, side, func(c: Vector3i) -> bool: return Bot.open_tile(c, sim) and sim.map.room_of(WorldMap.index(c)) < 0 and sim.can_get(sim.god, c)) # where
		if at != Vector3i.MAX:
			sim.command({"do": "zone", "zone": 0, "cells": old})
			sim.command({"do": "zone", "zone": zone, "cells": Bot.area(at, side, side)})
			return # one a day


func test_it_sleeps_in_its_den_and_not_on_the_crops(t: SceneTree) -> void:
	for has_den in [false, true]:
		var sim := Big.world(t, 1) # a horse, and crops near it
		sim.command({"do": "zone", "zone": WorldMap.Zone.FIELD, "cells": Bot.area(t.at(10, 10), 5, 5)})
		for c in Bot.area(t.at(10, 10), 5, 5):
			sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.CROP, 0.5)
		if has_den:
			sim.command({"do": "zone", "zone": WorldMap.Zone.DEN, "cells": Bot.area(t.at(-20, 10), 4, 4)})
		sim.god.hunger = 1.0
		sim.god.rest = 0.1
		GodMind.think(sim, sim.god)
		t.check(sim.god.task.job == ("sleep_den" if has_den else "sleep_crops"), "with a den %s, it chose %s" % [has_den, sim.god.task])
		t.until(sim, 600, func() -> bool: return not sim.god.task.is_empty() and sim.god.task.steps[sim.god.task.at][0] == "doze")
		var left := Bot.area(t.at(10, 10), 5, 5).filter(func(c: Vector3i) -> bool: return sim.map.feature[WorldMap.index(c)] == WorldMap.Feature.CROP).size() # plants standing
		t.check(left == 25 if has_den else left <= 21, "%d plants left, with a den %s" % [left, has_den])
		Den.update(sim)
		t.check(Den.calm(sim) == has_den, "a den should calm it")


func test_a_den_must_be_large_enough(t: SceneTree) -> void:
	var sim := Big.world(t, 0) # a dog
	sim.command({"do": "zone", "zone": WorldMap.Zone.DEN, "cells": Bot.area(t.at(10, 0), 2, 2)})
	t.check(Den.place(sim, WorldMap.Zone.DEN) != Vector3i.MAX, "four tiles do for a dog")
	sim.state.growing.size = 1
	t.check(Den.place(sim, WorldMap.Zone.DEN) == Vector3i.MAX and Den.alerts(sim).size() == 1, "a horse needs more: %s" % [Den.alerts(sim)])


func test_people_fill_the_feeding_ground_and_leave_it_alone(t: SceneTree) -> void:
	var sim := Big.world(t, 1, 2) # with food to spare
	sim.drop("turnip", 300, t.at(4, 4))
	sim.command({"do": "zone", "zone": WorldMap.Zone.FEEDING, "cells": Bot.area(t.at(12, 0), 3, 2)})
	sim.god.hunger = 0.9
	t.check(t.until(sim, 1500, func() -> bool: return Den.laid_out(sim) > 1.0), "nobody filled it")
	var item: Item = sim.items.values().filter(func(one: Item) -> bool: return sim.map.zone[WorldMap.index(one.cell)] == WorldMap.Zone.FEEDING)[0] # food put out for it
	var p: Person = t.first(sim) # someone peckish
	p.hunger = 0.5
	t.check(Den.keeps(sim, p, item) and sim._brain.food_for(sim, p) != item, "they ate the god's food")
	p.hunger = 0.05
	t.check(not Den.keeps(sim, p, item), "nobody starves beside it")
	sim.god.hunger = 0.3
	sim._god_doer.stop(sim, sim.god)
	t.check(t.until(sim, 1500, func() -> bool: return sim.god.deeds.any(func(deed: Dictionary) -> bool: return deed.act == "eat_ground")), "it never ate there")


func test_a_bored_god_plays_in_its_own_space(t: SceneTree) -> void:
	var sim := Big.world(t, 2) # a house
	sim.command({"do": "zone", "zone": WorldMap.Zone.PLAY, "cells": Bot.area(t.at(15, -10), 7, 7)})
	sim.god.hunger = 1.0
	sim.god.rest = 1.0
	sim.god.play = 0.1
	t.check(t.until(sim, 600, func() -> bool: return sim.god.deeds.any(func(deed: Dictionary) -> bool: return deed.act == "play_ground")), "it never played there: %s" % [sim.god.deeds])
