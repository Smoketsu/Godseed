extends RefCounted
## Tests of fighting, wolves and squads. `t` is the test runner, tests/run_tests.gd. `sim` is the game and `_bot` the scripted player.


## What a sensible player does about squads each morning: everyone fit and armed is in the first squad.
func play(sim: Sim, _bot: Bot) -> void:
	for p in sim.living():
		var fit: int = 1 if p.gear.has("weapon") and p.age_years >= Squads.ADULT and p.age_years < 65 else 0 # the squad they belong in
		if p.squad != fit:
			sim.command({"do": "squad", "person": p.id, "squad": fit})


## What a sensible player does in a fight: sends the squad at the nearest enemy, and stands down when it is over.
func react(sim: Sim, _bot: Bot) -> void:
	var foes := Squads.enemies(sim).filter(func(c: Creature) -> bool: return not c.more.has("leaving") and WorldMap.distance(c.cell, sim.egg.cell) < 40.0) # who is near
	var squad := Squads.members(sim, 1).filter(func(p: Person) -> bool: return p.condition > 0.4) # who can fight
	if foes.is_empty() or squad.size() < 2:
		if sim.living().any(func(p: Person) -> bool: return p.drafted):
			sim.command({"do": "draft", "people": sim.living().filter(func(p: Person) -> bool: return p.drafted).map(func(p: Person) -> int: return p.id), "on": false})
	elif squad.any(func(p: Person) -> bool: return not p.drafted or (p.post != Vector3i.MIN and p.task.get("job", "") != "fight")):
		foes.sort_custom(func(a: Creature, b: Creature) -> bool: return WorldMap.distance(a.cell, sim.egg.cell) < WorldMap.distance(b.cell, sim.egg.cell))
		sim.command({"do": "march", "people": squad.map(func(p: Person) -> int: return p.id), "cells": [foes[0].cell]})


## A fight between `count` people with or without spears (`armed`) and `wolves` wolves near them, `rounds` times over. Returns the wolves killed and people downed.
func _brawl(t: SceneTree, count: int, armed: bool, wolves: int, rounds: int) -> Array:
	var out := [0, 0] # wolves killed, people downed
	for k in rounds:
		var sim: Sim = t.flat(count) # the people
		sim.step()
		sim.creatures.clear()
		sim.rng("squads").seed = k
		for p in sim.living():
			if armed:
				p.gear.weapon = {"kind": "spear", "wear": 0.0}
		for w in wolves:
			var c := sim.add_creature("wolf", t.first(sim).cell + Vector3i(6, w, 0)) # one wolf
			c.more.until = 99.0
			c.foe = t.first(sim).id
		t.until(sim, 900, func() -> bool: return Squads.enemies(sim).is_empty() or sim.living().all(func(p: Person) -> bool: return p.fallen))
		out[0] += sim.tally.get("killed", 0) + sim.tally.get("killed_first", 0)
		out[1] += count - sim.living().filter(func(p: Person) -> bool: return not p.fallen).size()
	return out


func test_a_spear_beats_a_wolf_and_bare_hands_lose(t: SceneTree) -> void:
	var armed := _brawl(t, 1, true, 1, 8) # one against one with a spear
	var bare := _brawl(t, 1, false, 1, 8) # and without
	t.check(armed[1] <= 2, "with a spear %s of 8 went down" % armed[1])
	t.check(bare[1] >= 5, "with bare hands only %s of 8 went down" % bare[1])


func test_the_called_up_carry_in_the_fallen(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # one down, one beside them, one farther off
	sim.finish_building(sim._add_building("bed", t.at(8, 3)), t.first(sim))
	for p in sim.living():
		sim.command({"do": "squad", "person": p.id, "squad": 2})
	sim.command({"do": "march", "squad": 2, "cells": [t.at(12, 6)]})
	sim.add_creature("wolf", t.at(30, 30)).think_at = 99999 # the fight goes on elsewhere
	var p: Person = t.first(sim) # who falls
	p.condition = 0.2
	p.warmth = 0.5
	sim.tune.comfort_temp = 30.0 # so that it's cold for them
	t.check(t.until(sim, 200, func() -> bool: return Body.in_bed(p)), "they were left lying while the others held their post")


func test_a_squad_goes_attacks_holds_and_stands_down(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # three people with spears
	sim.step()
	sim.creatures.clear()
	sim.drop("meal", 30, t.at(3, 3))
	for p in sim.living():
		p.gear.weapon = {"kind": "spear", "wear": 0.0}
		sim.command({"do": "squad", "person": p.id, "squad": 2})
	t.check(Squads.why_not(sim, {"do": "march", "squad": 1}, t.at(9, 9)) != "" and Squads.why_not(sim, {"do": "march", "squad": 2}, t.at(9, 9)) == "", "an empty squad can be sent, or a full one can't")
	sim.command({"do": "march", "squad": 2, "cells": [t.at(12, 6)]})
	t.check(t.until(sim, 300, func() -> bool: return sim.living().all(func(p: Person) -> bool: return p.cell == p.post)), "they never took position")
	for k in 200:
		sim.step()
	t.check(sim.living().all(func(p: Person) -> bool: return p.drafted and p.cell == p.post), "they left their post")
	var wolf := sim.add_creature("wolf", t.at(12, 20)) # far enough away that nobody minds it
	wolf.more.until = 99.0
	sim.command({"do": "march", "squad": 2, "cells": [wolf.cell]})
	t.check(t.until(sim, 600, func() -> bool: return not sim.creatures.has(wolf.id)), "they never got the wolf")
	var loaded := Sim.restore(sim.snapshot()) # the same, saved and loaded
	sim.command({"do": "draft", "squad": 2, "on": false})
	loaded.command({"do": "draft", "squad": 2, "on": false})
	for k in 300:
		sim.step()
		loaded.step()
	t.check(sim.living().all(func(p: Person) -> bool: return not p.drafted and p.task.get("job", "") != "drafted"), "they didn't go back to work")
	t.check(loaded.fingerprint() == sim.fingerprint(), "a game with squads goes differently once loaded")


func test_an_order_can_be_cancelled(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # one who works, one who is already called up
	var worker: Person = sim.living()[0] # the first
	var guard: Person = sim.living()[1] # the second
	for p in [worker, guard]:
		sim.command({"do": "squad", "person": p.id, "squad": 1})
	t.check(not Squads.tools(sim).any(func(tool: Array) -> bool: return tool[1].do == "cancel_order"), "there is nothing to cancel yet")
	sim.command({"do": "draft", "people": [guard.id], "on": true})
	sim.command({"do": "march", "squad": 1, "cells": [t.at(12, 6)]})
	sim.command({"do": "march", "squad": 1, "cells": [t.at(12, 8)]}) # a second order changes nothing about who worked before
	t.check(Squads.tools(sim).any(func(tool: Array) -> bool: return tool[1].do == "cancel_order"), "no button to cancel the order")
	sim.command({"do": "cancel_order", "squad": 1})
	t.check(not worker.drafted and guard.drafted and not Squads.sent(guard), "worker called up %s, guard called up %s with an order %s" % [worker.drafted, guard.drafted, Squads.sent(guard)])
	sim.command({"do": "order", "person": worker.id, "cell": t.at(9, 9)})
	t.check(worker.task.get("ordered", false), "the worker has no order")
	sim.command({"do": "cancel_order", "people": [worker.id]})
	t.check(not worker.task.get("ordered", false), "the worker still follows it")


func test_people_without_weapons_get_away(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # someone unarmed
	sim.step()
	var p: Person = t.first(sim) # who it is
	var wolf := sim.add_creature("wolf", p.cell + Vector3i(6, 0, 0)) # near enough to notice
	wolf.more.until = 99.0
	for k in 6:
		sim.step()
	t.check(p.task.get("job", "") == "flee", "they carried on: %s" % p.task.get("label", ""))


func test_wolves_come_in_autumn_eat_and_leave(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # someone with food lying outside
	sim.drop("berries", 40, t.at(20, 20))
	sim.day = 9
	sim.day_time = 0.99
	t.check(t.until(sim, int(sim.day_ticks() * 5), func() -> bool: return sim.tally.has("wolves_howl")), "no wolves howled in autumn")
	t.check(Squads.enemies(sim).is_empty(), "they came without a warning")
	t.check(t.until(sim, int(sim.day_ticks() * 1.2), func() -> bool: return not Squads.enemies(sim).is_empty()), "they howled and never came")
	t.check(t.until(sim, int(sim.day_ticks()), func() -> bool: return Squads.enemies(sim).is_empty()), "they never left")
	t.check(sim.tally.has("wolves_ate"), "they left the food alone")


func test_the_hatchling_decides_by_how_it_was_raised(t: SceneTree) -> void:
	var did: Array = [] # what a timid and a bold one do
	for bold in [-0.9, 0.9]:
		var sim: Sim = t.hatched() # a hatchling
		var g := sim.god # shorthand
		sim.step()
		g.temper = {"gentle": 0.0, "bold": bold, "curious": 0.0}
		g.hunger = 0.9
		g.safety = 1.0
		var wolf := sim.add_creature("wolf", sim.map.nearest_where(g.cell + Vector3i(5, 0, 0), 3, func(c: Vector3i) -> bool: return sim.map.can_reach(g.cell, c))) # what it faces
		wolf.more.until = 99.0
		for k in 12:
			sim.step()
		did.append(g.doing.get("act", ""))
	t.check(did[0] == "flee" and did[1] in ["fight", "guard"], "timid and bold did %s" % [did])


func test_a_friend_can_remember_the_hatching_with_the_dead(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # a village that sees it hatch
	GodMind.hatch(sim)
	for event in sim.events:
		if event.kind == "hatch":
			event.saw = sim.living().map(func(p: Person) -> int: return p.id)
	for k in 30:
		t.check(sim._recall(sim.living()[0], sim.living()[1]) != "", "nothing to say")


func test_a_group_too_large_for_the_gap_stays_on_the_map(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one person
	var group := Squads.pack(sim, "wolf", 200) # more than there are tiles close by
	t.check(group.size() == 200 and group.all(func(c: Creature) -> bool: return WorldMap.inside(c.cell)), "some are outside the map")
