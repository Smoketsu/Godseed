extends RefCounted
## Tests of care crews. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## The scripted player's orders each morning in `sim`: a ladder in store for a god the size of a house. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	if Growing.size(sim) == 2 and sim.stock("ladder") == 0:
		sim.command({"do": "keep", "kind": "ladder", "count": 1})


## A god of size `size` with a matted coat, and `count` people.
static func shabby(t: SceneTree, size: int, count: int) -> Sim:
	var sim := Big.world(t, size, count) # the world
	sim.god.cell = t.at(15, 0)
	sim.god.hunger = 1.0
	sim.god.company = 1.0
	sim.state.groom.coat = 0.3
	return sim


func test_it_takes_a_crew(t: SceneTree) -> void:
	for case in [[1, 1, false], [1, 2, true], [2, 2, false], [2, 3, true]]:
		var sim := shabby(t, case[0], case[1]) # a size, some people, and whether that is enough
		sim.drop("ladder", 1, t.at(3, 0))
		var done: bool = t.until(sim, 1200, func() -> bool: return sim.state.groom.coat > 0.8) # whether it was groomed
		t.check(done == case[2], "size %d with %d people: groomed %s" % [case[0], case[1], done])


func test_a_house_needs_a_ladder(t: SceneTree) -> void:
	var sim := shabby(t, 2, 4) # nobody can reach
	t.check(Groom.join(sim, t.first(sim)).is_empty() and Groom.alerts(sim).size() == 1, "they need a ladder")
	sim.drop("ladder", 1, t.at(3, 0))
	t.check(not Groom.join(sim, t.first(sim)).is_empty() and Groom.alerts(sim).is_empty(), "they have a ladder")


func test_a_crew_sees_to_its_wounds(t: SceneTree) -> void:
	var sim := shabby(t, 1, 3) # hurt, and well kept
	sim.state.groom.coat = 1.0
	Body.hurt(sim, sim.god, "stab", "torso", 0.3, "")
	t.check(Body.untreated(sim.god), "it should have a wound")
	t.check(t.until(sim, 1200, func() -> bool: return not Body.untreated(sim.god)), "nobody saw to it")


func test_neglect_brings_sores_and_sores_anger(t: SceneTree) -> void:
	var sim := shabby(t, 1, 1) # alone, so nobody grooms it
	for k in int(5 * sim.day_ticks() / Sim.SLOW):
		Groom.update(sim)
	t.check(sim.state.groom.sores >= Groom.HURTS and "sore" in Temper.reasons(sim, sim.god), "no sores: %s" % sim.state.groom)
	sim.state.groom.coat = 1.0
	for k in int(2 * sim.day_ticks() / Sim.SLOW):
		Groom.update(sim)
	t.check(sim.state.groom.sores < 0.5, "a good brushing should heal it")
