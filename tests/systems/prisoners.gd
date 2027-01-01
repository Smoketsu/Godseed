extends RefCounted
## Tests of prisoners. `t` is the test runner, tests/run_tests.gd.

## The room tests, for their closed room.
const Closed := preload("res://tests/systems/rooms.gd")
## What the scripted player does with one prisoner after another.
const WAYS := ["win", "ransom", "work", "free"]


## The scripted player's orders each morning in `sim`: once raiders come, a room with a bed to spare becomes the prison as long as people have beds enough, and each prisoner gets the next way. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	var beds := sim.buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed") and b.built and b.owner >= 0).size() # beds outside the prison
	if beds < sim.residents().size() and not sim.state.prisoners.rooms.is_empty() and Prisoners.all(sim).is_empty(): # people need the room themselves
		sim.command({"do": "prison", "cells": [WorldMap.cell_of(sim.state.prisoners.rooms[0])]})
	if sim.state.raids.party > 0 and sim.state.prisoners.rooms.is_empty() and beds >= sim.residents().size() + 8:
		for b in sim.buildings.values():
			var room := sim.map.room_of(WorldMap.index(b.cell)) # its room
			if b.kind == "bed" and b.built and b.owner == 0 and room >= 0 and Prisoners._beds(sim, room).all(func(other: Building) -> bool: return other.owner == 0):
				sim.command({"do": "prison", "cells": [b.cell]})
				return
	for c in Prisoners.all(sim):
		if Prisoners.held(c) and c.more.prisoner.way == "hold":
			var way: String = WAYS[c.id % 4] # what becomes of them
			sim.command({"do": "prisoner", "id": c.id, "way": way if Prisoners.why_way(sim, c, way) == "" else "win"})


## A world of three people with a prison, and a raider from faction `from` who has just gone down.
static func caught(t: SceneTree, from: String) -> Sim:
	var sim: Sim = t.flat(3) # the world
	for p in sim.living():
		p.age_years = 30
	var inside: Vector3i = Closed.new()._room(t, sim, 4, ["bed"]) # a tile in the cell
	sim.command({"do": "prison", "cells": [inside]})
	sim.drop("meal", 60, t.at(-3, 6))
	sim.state.raids.groups[1] = {"want": "food", "size": 1, "down": 0, "took": {}, "thief": false, "from": from, "done": true}
	for k in 40:
		var c := sim.add_creature("raider", t.at(-2, 3), 1) # one of them
		Squads.fell(sim, c)
		if c.kind == "prisoner":
			break
	sim.day_time = 0.3
	return sim


## A world as above, with the prisoner, from faction `from`, already in the cell.
static func locked(t: SceneTree, from: String) -> Sim:
	var sim := caught(t, from) # the world
	t.until(sim, 1500, func() -> bool: return Prisoners.all(sim).is_empty() or Prisoners.held(Prisoners.all(sim)[0]))
	return sim


func test_a_raider_who_goes_down_is_bandaged_and_locked_in(t: SceneTree) -> void:
	var none: Sim = t.flat(2) # a village without a prison
	var c := none.add_creature("raider", t.at(3, 3), 1) # one raider there
	Squads.fell(none, c)
	t.check(Prisoners.all(none).is_empty() and none.creatures.is_empty(), "nobody is taken without a prison")
	var sim := caught(t, "oath") # one with a prison
	t.check(Prisoners.all(sim).size() == 1 and Prisoners.alerts(sim).size() == 1, "nobody lived")
	var down: Creature = Prisoners.all(sim)[0] # who lies there
	t.first(sim).task = Brain.task("fight", "Fighting", [["fight", down.id]])
	t.check(Squads.do_fight(sim, t.first(sim), ["fight", down.id]) != Doer.RUNNING, "whoever was fighting them goes on")
	t.first(sim).task = {}
	t.until(sim, 1500, func() -> bool: return Prisoners.all(sim).is_empty() or Prisoners.held(Prisoners.all(sim)[0]))
	t.check(Prisoners.all(sim).size() == 1, "they bled to death")
	var one: Creature = Prisoners.all(sim)[0] # the prisoner
	t.check(Prisoners.prison(sim, sim.map.room_of(WorldMap.index(one.cell))) and one.more.prisoner.age >= 18, "they aren't in the cell")
	t.check(Prisoners.creature_buttons(sim, one).size() == 4 and Rooms.kind(sim, sim.map.room_of(WorldMap.index(one.cell))) == "cell", "the choices are missing")
	one.hunger = 0.3
	t.check(t.until(sim, 1500, func() -> bool: return one.hunger > 0.6), "nobody fed them")
	for k in 3000:
		sim.step()
	t.check(Prisoners.held(one) and Prisoners.prison(sim, sim.map.room_of(WorldMap.index(one.cell))), "they walked out")
	var bed: Building = sim.buildings[one.more.prisoner.bed] # their bed
	t.check(bed.owner == -1 and Traits.sleeper(sim, t.first(sim), bed) == null, "a villager took the bed")


func test_they_can_be_ransomed(t: SceneTree) -> void:
	var sim := locked(t, "husbandry") # the world
	var c: Creature = Prisoners.all(sim)[0] # the prisoner
	var before := Factions.relation(sim, "husbandry") # what their people think
	var wood := sim.stock("hide") + sim.stock("meat") + sim.stock("meal") # goods until now
	sim.command({"do": "prisoner", "id": c.id, "way": "ransom"})
	c.hunger = 1.0
	sim.day += Prisoners.ANSWER
	Prisoners.new_day(sim)
	t.check(sim.tally.get("ransomed", 0) == 1 and sim.stock("hide") + sim.stock("meat") + sim.stock("meal") > wood and Factions.relation(sim, "husbandry") > before, "no ransom")
	t.check(t.until(sim, 1500, func() -> bool: return not sim.creatures.has(c.id)), "they never left: %s" % c.task)
	sim = locked(t, "")
	c = Prisoners.all(sim)[0]
	sim.command({"do": "prisoner", "id": c.id, "way": "ransom"})
	t.check(c.more.prisoner.way == "hold", "nobody would pay for them")


func test_they_can_be_won_over(t: SceneTree) -> void:
	var sim := locked(t, "oath") # the world
	var c: Creature = Prisoners.all(sim)[0] # the prisoner
	var before := Factions.relation(sim, "oath") # what their people think
	sim.command({"do": "prisoner", "id": c.id, "way": "win"})
	t.check(t.until(sim, 3000, func() -> bool: return c.more.prisoner.will > 0.0), "nobody talks to them")
	t.check(c.more.prisoner.will < 0.5, "too quick")
	c.more.prisoner.will = 1.0
	Prisoners.new_day(sim)
	var p: Person = sim.living().back() # who joined
	t.check(sim.living().size() == 4 and p.name == c.name and p.age_years >= 18 and Prisoners.all(sim).is_empty() and Factions.relation(sim, "oath") < before, "they didn't join")
	sim.step()


func test_they_can_be_let_go_or_put_to_work(t: SceneTree) -> void:
	var sim := locked(t, "oath") # the world
	var c: Creature = Prisoners.all(sim)[0] # the prisoner
	var before := Factions.relation(sim, "oath") # what their people think
	var kind: Person = t.first(sim) # someone who will mind
	kind.traits = ["generous"]
	c.condition = 1.0
	c.hunger = 1.0
	sim.map.feature[WorldMap.index(t.at(-8, 8))] = WorldMap.Feature.TREE
	sim.map.refresh()
	sim.command({"do": "mark", "mark": WorldMap.Mark.CHOP, "cells": [t.at(-8, 8)]})
	for p in sim.living():
		p.priorities.chop = 0
	sim.day_time = 0.3
	sim.command({"do": "prisoner", "id": c.id, "way": "work"})
	t.check(Factions.relation(sim, "oath") < before and Prisoners.mood(sim, kind).size() == 1, "nobody minds")
	t.check(t.until(sim, 700, func() -> bool: return sim.map.feature[WorldMap.index(t.at(-8, 8))] != WorldMap.Feature.TREE), "no work was done: %s" % c.task)
	sim.day_time = 0.9
	t.until(sim, 500, func() -> bool: return Prisoners.prison(sim, sim.map.room_of(WorldMap.index(c.cell))))
	t.check(Prisoners.prison(sim, sim.map.room_of(WorldMap.index(c.cell))), "they should be back in the cell at night")
	before = Factions.relation(sim, "oath")
	sim.command({"do": "prisoner", "id": c.id, "way": "free"})
	t.check(Factions.relation(sim, "oath") > before, "their people should be glad")
	t.check(t.until(sim, 1500, func() -> bool: return not sim.creatures.has(c.id)), "they never left: %s" % c.task)


func test_a_dark_act_can_use_one_and_costs_as_much(t: SceneTree) -> void:
	var sim := locked(t, "oath") # the world
	var c: Creature = Prisoners.all(sim)[0] # the prisoner
	sim.finish_building(sim._add_building("shrine", t.at(-6, 6)), t.first(sim))
	t.check(Deeds.why_not_do(sim, "sacrifice", c) == "", "it should be possible: " + Deeds.why_not_do(sim, "sacrifice", c))
	var rule := Deeds.rule(sim) # until now
	var before := Factions.relation(sim, "oath") # what their people think
	Deeds.call_act(sim, "sacrifice", t.first(sim), c)
	t.check(not sim.creatures.has(c.id) and Deeds.rule(sim) < rule and Factions.relation(sim, "oath") < before, "it cost nothing")
	for k in 100:
		sim.step()


func test_neglect_has_a_price(t: SceneTree) -> void:
	var sim := locked(t, "oath") # the world
	var c: Creature = Prisoners.all(sim)[0] # the prisoner
	c.hunger = 0.0
	c.condition = 0.01
	Prisoners.update(sim)
	Prisoners.update(sim)
	t.check(not sim.creatures.has(c.id) and sim.tally.get("prisoner_died", 0) == 1, "they should starve")
	sim = locked(t, "oath")
	c = Prisoners.all(sim)[0]
	sim.command({"do": "prison", "cells": [c.cell]})
	sim.day += 1
	Prisoners.update(sim)
	t.check(c.more.prisoner.state == "leaving" and sim.state.prisoners.rooms.is_empty(), "nothing holds them once the mark is gone")
