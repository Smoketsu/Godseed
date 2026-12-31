extends RefCounted
## Tests of what a big god breaks, and of its self-control. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## The scripted player's answer to a warning in `sim`: stroke it, and hold it back while it is still angry. `_bot` is the player.
func react(sim: Sim, _bot: Bot) -> void:
	if sim.god and Temper.raging(sim):
		sim.command({"do": "hand", "act": "hold"})
		sim.command({"do": "hand", "act": "stroke"})


## A big god of size `size` beside a row of fences, about to lose its temper.
static func angry(t: SceneTree, size: int) -> Sim:
	var sim := Big.world(t, size) # the world
	sim.god.cell = t.at(20, 0)
	for x in 12:
		sim.finish_building(sim._add_building("fence", t.at(15 + x, 6)), t.first(sim))
	sim.map.refresh()
	sim.god.hunger = 0.5
	sim.god.company = 0.05
	sim.state.temper.anger = 1.0
	Temper.update(sim)
	return sim


## Fences standing in `sim`.
static func fences(sim: Sim) -> int:
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "fence" and b.built).size()


func test_it_warns_and_then_breaks_things(t: SceneTree) -> void:
	for size in [1, 2]:
		var sim := angry(t, size) # about to
		t.check(Temper.raging(sim) and not Temper.alerts(sim).is_empty() and fences(sim) == 12, "no warning")
		t.until(sim, 400, func() -> bool: return not Temper.raging(sim))
		for k in 5:
			sim.step()
		t.check(12 - fences(sim) in ([3] if size == 1 else [6, 7, 8]), "size %d broke %d fences" % [size, 12 - fences(sim)])
		t.check(sim.god.deeds.any(func(deed: Dictionary) -> bool: return deed.act == "tantrum"), "it can't be scolded for it")
		t.check(t.first(sim).alive, "it killed someone")


func test_comfort_talks_it_down_and_teaches_it(t: SceneTree) -> void:
	var sim := angry(t, 1) # about to
	var before: float = sim.state.temper.control # self-control until now
	sim.command({"do": "hand", "act": "hold"})
	t.check(Temper.raging(sim) and sim.state.temper.rage_at > sim.tick + 40, "holding it should buy time")
	sim.command({"do": "hand", "act": "stroke"})
	sim.command({"do": "hand", "act": "stroke"})
	t.check(not Temper.raging(sim) and sim.state.temper.control > before, "it should have calmed down: %s" % sim.state.temper)
	t.until(sim, 200, func() -> bool: return false)
	t.check(fences(sim) == 12, "it broke something all the same")


func test_unmet_needs_make_it_angry_and_self_control_slows_that(t: SceneTree) -> void:
	var anger: Array = [] # after a while hungry, with little and with much self-control
	for control in [0.15, 0.9]:
		var sim := Big.world(t, 1) # a hungry horse
		sim.state.temper.control = control
		for k in 5:
			sim.god.hunger = 0.05
			Temper.update(sim)
		anger.append(sim.state.temper.anger)
	t.check(anger[0] > anger[1] * 1.5 and anger[1] > 0.0, "%s" % [anger])


func test_a_happy_tail_breaks_less_in_the_open(t: SceneTree) -> void:
	var broke: Array = [] # things broken among furniture and in the open
	for crowded in [true, false]:
		var sim := Big.world(t, 1) # a happy horse on the move
		sim.tune.god_clumsy = 0.5
		sim.god.cell = t.at(20, 0)
		sim.god.play = 1.0
		sim.god.company = 1.0
		for x in 12:
			sim.finish_building(sim._add_building("bed", t.at(15 + x, 2 if crowded else 12)), t.first(sim))
		for k in 20:
			sim.god.path = [t.at(21, 0)]
			Temper._wag(sim, sim.god)
		broke.append(sim.state.temper.broke)
	t.check(broke[0] >= 3 and broke[1] == 0, "%s" % [broke])


func test_a_fence_stops_people_but_not_the_cold(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a ring of fences
	Big.ring(t, sim, t.at(20, -3), t.at(26, 3), 0, "fence")
	t.check(not sim.map.can_reach(sim.doorstep(), t.at(23, 0)) and sim.map.room_of(WorldMap.index(t.at(23, 0))) < 0, "a fence should keep people out, and be no room")
