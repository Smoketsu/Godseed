extends RefCounted
## Tests of comfort, wealth and what people expect. `t` is the test runner, tests/run_tests.gd.

## The tests of rooms, for a closed room with furniture.
const Rooms_ := preload("res://tests/systems/rooms.gd")


## The scripted player gives the cabin of `bot` in `sim` a floor in the second year and rugs when there are hides to spare.
func play(sim: Sim, bot: Bot) -> void:
	if not bot.shelter or sim.day < Sim.DAYS_PER_YEAR or sim.day % Sim.DAYS_PER_SEASON:
		return
	sim.command({"do": "build", "kind": "floor", "cells": Bot.area(bot.cabin + Vector3i(1, 1, 0), bot.size.x - 2, bot.size.y - 2)})
	if sim.stock("hide") > 8:
		sim.command({"do": "build", "kind": "rug", "cells": [bot.cabin + Vector3i(2, 2, 0), bot.cabin + Vector3i(5, 4, 0)]})


## One person with a bed in a closed room that also holds `kinds` of furniture, in a mild world.
func _home(t: SceneTree, kinds: Array) -> Sim:
	var sim: Sim = t.flat() # the world
	Rooms_.new()._room(t, sim, 4, ["bed"] + kinds)
	sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "bed")[0].owner = t.first(sim).id
	return sim


func test_a_better_room_is_more_comfortable(t: SceneTree) -> void:
	var sim := _home(t, []) # a bare bedroom
	var room := sim.map.room_of(WorldMap.index(t.at(5, 5))) # it
	var bare := Comfort.of_room(sim, room) # its comfort
	t.check(bare > 30.0 and bare < 70.0, "a bare bedroom has %.0f" % bare)
	for i in sim.map.all_rooms()[room]:
		sim.map.floor_at[i] = 1
	var floored := Comfort.of_room(sim, room) # the same with a floor
	t.check(is_equal_approx(floored, bare + 15.0), "a floor made it %.0f" % floored)
	sim.finish_building(sim._add_building("rug", t.at(8, 8)), t.first(sim))
	sim.finish_building(sim._add_building("armchair", t.at(7, 8)), t.first(sim))
	t.check(is_equal_approx(Comfort.of_room(sim, room), floored + 20.0) and Rooms.kind(sim, room) == "bedroom", "a rug and a chair made it %.0f" % Comfort.of_room(sim, room))
	sim.finish_building(sim._add_building("workbench", t.at(6, 8)), t.first(sim))
	t.check(Comfort.of_room(sim, room) < floored, "a workbench in the bedroom changed nothing")


func test_expectations_follow_wealth_slowly_and_fall_faster(t: SceneTree) -> void:
	var sim: Sim = t.flat() # nothing in store
	t.check(Comfort.wealth(sim) == 0.0, "nothing is worth %.0f" % Comfort.wealth(sim))
	sim.drop("coat", 100, t.at(5, 5))
	t.check(is_equal_approx(Comfort.wealth(sim), 100 * Factions.worth("coat")), "the coats are worth %.0f" % Comfort.wealth(sim))
	Comfort.new_day(sim)
	t.check(sim.state.comfort.step == 0, "one good day changed what they expect")
	var up := 1 # days until they expect more
	while sim.state.comfort.step == 0 and up < 100:
		Comfort.new_day(sim)
		up += 1
	t.check(up > 3 and up < 20 and sim.tally.get("expect_more", 0) == 1, "it took %d days" % up)
	sim.items.clear()
	var down := 0 # days until they make do
	while sim.state.comfort.step > 0 and down < 100:
		Comfort.new_day(sim)
		down += 1
	t.check(down < up and sim.tally.get("expect_less", 0) == 1, "it took %d days to make do" % down)


func test_falling_short_wears_on_people_but_breaks_nobody(t: SceneTree) -> void:
	var sim: Sim = t.flat() # someone with no bed in a rich colony
	var p: Person = t.first(sim) # them
	t.check(Comfort.feels(sim, p) == 0.0, "they start with a grudge")
	sim.state.comfort.step = 4
	var days := func(count: int) -> void: # lets time pass for comfort alone
		for k in int(count * sim.day_ticks() / Comfort.EVERY):
			sim.tick += Comfort.EVERY - sim.tick % Comfort.EVERY
			Comfort.update(sim)
	days.call(1)
	t.check(Comfort.feels(sim, p) > -1.0, "it hit them at once: %.1f" % Comfort.feels(sim, p))
	days.call(10)
	var early := Comfort.feels(sim, p) # after ten days
	days.call(60)
	t.check(early < -1.0 and Comfort.feels(sim, p) < early and Comfort.feels(sim, p) >= Comfort.WORST, "it went from %.1f to %.1f" % [early, Comfort.feels(sim, p)])
	t.check(Rooms.alerts(sim).size() == 1 and Comfort.mood(sim, p)[0][0] == "Expects to live better", "nobody says so")
	t.check(Comfort.wish(sim, p) == "a bed", "they would like %s" % Comfort.wish(sim, p))
	p.mood = 14.0
	t.check(Comfort.feels(sim, p) == 0.0, "it pushes someone who is already near breaking")
	p.traits = ["sleeps_anywhere"]
	days.call(20)
	t.check(p.more.comfort.expects < 50.0, "someone who sleeps anywhere expects %.0f" % p.more.comfort.expects)


func test_a_good_room_cheers_until_they_are_used_to_it(t: SceneTree) -> void:
	var sim := _home(t, []) # a bedroom in a poor colony
	var p: Person = t.first(sim) # whose it is
	var best := 0.0 # the most it cheered them
	for k in 600:
		sim.tick += Comfort.EVERY - sim.tick % Comfort.EVERY
		Comfort.update(sim)
		best = maxf(best, Comfort.feels(sim, p))
	t.check(best > 2.0 and p.more.comfort.has > 20.0, "it cheered them by %.1f" % best)
	t.check(Comfort.wish(sim, p) == "a rug or an armchair where they sleep", "they would like %s" % Comfort.wish(sim, p))
	t.check(Comfort.person_lines(sim, p, "thoughts").size() == 2 and Comfort.person_lines(sim, p, "work").is_empty(), "their card doesn't say so")


func test_a_save_from_before_comfort_opens_gently(t: SceneTree) -> void:
	var sim := Sim.start(4) # a game
	Bot.new().play(sim, 2)
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.snapshot())) # its save
	data.state.erase("comfort")
	var old := Sim.restore(data) # opened again, as if from before
	for k in 300:
		old.step()
	t.check(old.state.comfort.step == 0 and Comfort.average(old) > -1.0, "an old save took %.1f" % Comfort.average(old))
