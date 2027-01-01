extends RefCounted
## Tests of the flesh vats. `t` is the test runner, tests/run_tests.gd.

## The tests of the dark acts, for their world of adults who do as they are told.
const Dark := preload("res://tests/systems/deeds.gd")


## The scripted player's orders each morning in `sim`: every second village seals the husk, and the others build a vat, keep it full, sacrifice who sleeps in it and take in whoever wakes. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	if not Vats.open(sim) and Vats.all(sim).is_empty():
		return
	if sim.world_seed % 2 == 0:
		sim.command({"do": "vats_seal"})
		return
	for c in Vats.all(sim):
		sim.command({"do": "deed", "act": "sacrifice", "person": c.id} if Vats.asleep(c) else {"do": "vatborn", "id": c.id})
	if Research.knows(sim, "vats") and not sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "vat"):
		sim.command({"do": "build", "kind": "vat", "cells": [sim.map.nearest_where(sim.egg.cell, 20, func(c: Vector3i) -> bool: return sim.why_not_build("vat", c) == "" and sim.map.room_of(WorldMap.index(c)) < 0)]})
	for b in Vats.vats(sim):
		sim.command({"do": "vat", "building": b.id})


## A world of six adults with a found husk, a vat, ichor and `count` graves of adults. `t` is the test runner.
static func warm(t: SceneTree, count: int) -> Sim:
	var sim := Dark.grim(t, 6 + count) # the world
	for p: Person in sim.living().slice(6):
		p.age_years = 40
		sim._die(p, "a test")
	for p in sim.living():
		p.memories = []
	sim.state.worship.ichor = 100.0
	sim.state.vats.found = 0
	sim.finish_building(sim._add_building("vat", t.at(8, 8)), t.first(sim))
	return sim


## Fills the vat of `sim` and lets days pass until it is done. Returns who was grown, or null.
static func grow(sim: Sim) -> Creature:
	var before := Vats.all(sim).size() # how many there were
	sim.command({"do": "vat", "building": Vats.vats(sim)[0].id})
	sim.day += Vats.GROWS
	Vats.new_day(sim)
	return Vats.all(sim).back() if Vats.all(sim).size() > before else null


func test_the_husk_waits_for_a_grown_child(t: SceneTree) -> void:
	var sim: Sim = t.flat(3) # a village without one
	Vats.searched(sim, "husks")
	t.check(sim.state.vats.found < 0 and Research.waits_for(sim, "vats") == "vats", "it was found before a child grew up")
	sim.command({"do": "study", "idea": "vats"})
	t.check(sim.state.research.idea == "", "an idea nobody has found can be studied")
	t.first(sim).bio = "Born at the crater. Learned building from a friend."
	t.first(sim).age_years = 16
	Vats.searched(sim, "market")
	t.check(sim.state.vats.found < 0, "it was found at a market")
	sim.tune.allow_vats = 0.0
	Vats.searched(sim, "husks")
	t.check(sim.state.vats.found < 0, "it was found though it is turned off")
	sim.tune.allow_vats = 1.0
	Vats.searched(sim, "husks")
	t.check(sim.state.vats.found == sim.day and Research.waits_for(sim, "vats") == "" and Vats.notices(sim).size() == 1, "it wasn't found")


func test_sealing_it_is_a_good_choice(t: SceneTree) -> void:
	var sim := warm(t, 1) # a village that leaves it alone
	var sealed := Factions.relation(sim, "sealed") # what they think before
	sim.god = null # it works without a god too
	sim.command({"do": "vats_seal"})
	t.check(Factions.relation(sim, "sealed") == sealed + 15.0 and Deeds.rule(sim) == 5.0 and not Vats.open(sim), "nobody thanked us")
	t.check(Vats.mood(sim, t.first(sim)).is_empty() and t.first(sim).memories.any(func(m: Dictionary) -> bool: return m.key == "vats_shut" and m.value > 0.0), "people don't feel better for it")
	sim.command({"do": "vat", "building": Vats.vats(sim)[0].id})
	t.check(sim.state.vats.used.is_empty(), "a sealed vat still works")


func test_the_young_dead_are_never_used(t: SceneTree) -> void:
	var sim := warm(t, 2) # with two graves
	var young: Person = sim.people.values().filter(func(p: Person) -> bool: return not p.alive)[0] # one of the dead
	young.age_years = 15
	t.check(Vats.graves(sim).size() == 1 and Vats.graves(sim)[0].owner != young.id, "a child's grave could be opened")
	grow(sim)
	t.check(young.id not in sim.state.vats.used and sim.state.vats.used.size() == 1 and Vats.graves(sim).is_empty(), "the wrong grave was opened")
	t.check(Deeds.fresh_graves(sim).all(func(b: Building) -> bool: return b.owner not in sim.state.vats.used), "an empty grave can be opened again")


func test_a_vatborn_takes_the_victims_place_at_less_cost(t: SceneTree) -> void:
	var sim := warm(t, 1) # with one grave
	var c := grow(sim) # who was grown
	t.check(c != null and sim.state.worship.ichor == 95.0, "nobody was grown")
	for id in sim.living().map(func(p: Person) -> int: return p.id):
		sim.people[id].cell = sim.map.nearest_where(c.cell, 6, func(at: Vector3i) -> bool: return at != c.cell and sim.map.can_stand(at))
	var rule := Deeds.rule(sim) # before the act
	sim.state.deeds.shown = true
	t.check(Vats.creature_buttons(sim, c).size() >= 2, "its card offers nothing")
	sim.command({"do": "deed", "act": "sacrifice", "person": c.id})
	t.check(t.until(sim, 1500, func() -> bool: return Vats.all(sim).is_empty()), "nobody carried it out")
	t.check(sim.state.worship.faith >= 60.0, "it gave no faith")
	t.check(Deeds.rule(sim) == rule - 3.75 and sim.state.deeds.grudges.is_empty() and sim.state.deeds.turns.is_empty() and sim.state.deeds.dread == 0.0 and sim.state.reckonings.wrongs.is_empty(), "people minded as if it were one of them: %s" % sim.state.deeds)


func test_one_says_a_name_and_wakes(t: SceneTree) -> void:
	var sim := warm(t, 3) # with three graves
	var kin: Person = sim.living()[0] # who is family of the third
	var dead: Array = Vats.graves(sim).map(func(b: Building) -> Person: return sim.people[b.owner]) # the dead, in the order they will be used
	var last: Person = dead[2] # the third
	kin.kin[last.id] = "sibling"
	last.kin[kin.id] = "sibling"
	last.opinion[kin.id] = 80
	last.skills.medicine.level = 18.0
	last.traits = ["generous"]
	for k in 3:
		var c := grow(sim) # one of them
		if k < 2:
			t.check(sim.state.vats.known == 1 and not kin.memories.any(func(m: Dictionary) -> bool: return m.key.begins_with("vat_grave")), "a name was said too soon")
			Vats.gone(sim, c)
	var c: Creature = Vats.all(sim)[0] # the third
	t.check(sim.tally.get("vat_name", 0) == 1 and sim.state.vats.known == 2 and c.more.vatborn.from == [last.id, dead[1].id], "nobody said a name: %s" % sim.state.vats)
	t.check(kin.memories.any(func(m: Dictionary) -> bool: return m.key == "vat_grave%d" % last.id), "the family wasn't told")
	for k in 200:
		if Vats.asleep(c):
			Vats.new_day(sim)
	t.check(not Vats.asleep(c) and Vats.notices(sim).size() == 1 and Deeds.why_not_do(sim, "feed", c) != "", "nobody woke, or they can still be used")
	var old := Sim.restore(sim.snapshot()) # the game saved and opened again
	t.check(old != null and not Vats.asleep(old.creatures[c.id]), "a save loses whoever woke")
	sim.command({"do": "vatborn", "id": c.id})
	var p: Person = sim.living()[-1] # who was taken in
	t.check(sim.living().size() == 7 and Vats.all(sim).is_empty() and p.age_years >= 18 and Miracles.mark(p) >= 50.0, "they weren't taken in")
	t.check(p.skills.medicine.level >= 9.0 and p.opinion[kin.id] >= 30 and not Families._suited(p, kin) and p.kin.has(kin.id), "they remember nothing")


func test_silencing_one_who_is_awake_costs_in_full(t: SceneTree) -> void:
	var sim := warm(t, 1) # with one grave
	var c := grow(sim) # who was grown
	t.check(Deeds.why_not_do(sim, "silence", c) != "" and Deeds.why_not_do(sim, "silence", sim.living()[0]) != "", "someone who isn't awake can be silenced")
	c.more.vatborn.awake = sim.day
	var rule := Deeds.rule(sim) # before the act
	Deeds.call_act(sim, "silence", sim.living()[0], c)
	t.check(Vats.all(sim).is_empty() and Deeds.rule(sim) == rule - 10.0 and sim.state.vats.known == 4, "it cost too little")
	sim.command({"do": "vats_seal"})
	var now: float = Vats.mood(sim, sim.living()[0])[0][1] # what it does to moods
	sim.day += Sim.DAYS_PER_YEAR
	t.check(now < -8.0 and Vats.mood(sim, sim.living()[0]).is_empty(), "the village never gets over it")


func test_whoever_woke_walks_off_when_nobody_answers(t: SceneTree) -> void:
	var sim := warm(t, 1) # with one grave
	grow(sim).more.vatborn.awake = sim.day
	sim.day += Vats.WAITS
	Vats.new_day(sim)
	t.check(Vats.all(sim).is_empty() and sim.tally.get("vat_left", 0) == 1, "they are still there")


func test_an_older_save_and_turning_them_off(t: SceneTree) -> void:
	var data := warm(t, 1).snapshot() # a save from before the vats
	data.state.erase("vats")
	var old := Sim.restore(data) # the game it opens as
	t.check(old != null and old.state.vats.found == -1, "an older save doesn't open")
	var sim := warm(t, 2) # one with a vatborn
	var c := grow(sim) # who was grown
	sim.tune.allow_vats = 0.0
	t.check(Deeds.why_not_do(sim, "feed", c) != "" and Vats.why_not_grow(sim, Vats.vats(sim)[0]) != "" and Vats.mood(sim, t.first(sim)).is_empty(), "they still work when they are turned off")


func test_the_page_shows_each_state(t: SceneTree) -> void:
	var sim := warm(t, 2) # with two graves
	var page: GDScript = load("res://ui/pages/deeds.gd") # the Rule page
	var words := func() -> String: # everything the page says now
		var box := VBoxContainer.new() # where it is drawn
		page.fill(box, sim, sim.command)
		var out := " ".join(box.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Label or n is Button).map(func(n: Node) -> String: return n.text)) # its words
		box.free()
		return out
	t.check("Seal the husk" in words.call() and "grave" in words.call(), "the choices aren't shown")
	var c := grow(sim) # who was grown
	t.check("Shut the vats" in words.call() and "One is ready" in words.call(), "what was grown isn't shown")
	c.more.vatborn.awake = sim.day
	t.check("Take them in" in words.call() and "Silence them" in words.call(), "whoever woke isn't shown")
	sim.command({"do": "vats_seal"})
	t.check("The vats are shut" in words.call() and "Take them in" in words.call(), "whoever is awake can't be taken in once the vats are shut")
	sim.state.vats.found = -1
	t.check("The flesh vats" not in words.call(), "the page gives the vats away")
