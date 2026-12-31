extends RefCounted
## Tests of vows. `t` is the test runner, tests/run_tests.gd.

## The tests of a big god, for their open field.
const Big := preload("res://tests/systems/giant.gd")


## Makes `sim`'s god feel `value` about action `act`, and returns the situation.
static func learned(sim: Sim, act: String, value: float) -> String:
	var tags: Array = Data.god.acts[act].tags.duplicate() # the action's tags
	var key := "|".join(tags) # the situation
	sim.god.habits[key] = {"value": value, "count": 9.0}
	return key


func test_a_deep_lesson_becomes_a_vow_and_at_most_three(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a well-taught god
	sim.god.habits.clear()
	learned(sim, "roam", 0.5)
	Vows.new_day(sim)
	t.check(sim.state.vows.kept.is_empty(), "too early for a vow")
	for act in ["snatch", "tantrum", "plough", "fetch"]:
		learned(sim, act, -0.95)
	for k in 6:
		Vows.new_day(sim)
	t.check(sim.state.vows.kept.size() == Vows.MOST, "%s" % [sim.state.vows.kept])
	var lines := Vows.lines(sim) # its panel
	t.check(lines.size() == Vows.MOST + 1 and lines[1][0].begins_with("Never: "), "%s" % [lines])
	for key in sim.god.habits:
		sim.god.habits[key].value = 0.0
	Vows.new_day(sim)
	t.check(sim.state.vows.kept.is_empty(), "it unlearned them")


func test_a_vow_never_stops_it_eating_when_starving(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a god that vowed not to steal nor to play
	var steal := learned(sim, "snatch", -0.95) # one vow
	var roam := learned(sim, "roam", -0.95) # another
	Vows.new_day(sim)
	Vows.new_day(sim)
	sim.god.hunger = 0.5
	t.check(Vows.pull(sim, sim.god, "snatch", steal) == -INF and Vows.pull(sim, sim.god, "roam", roam) == -INF, "a vow should hold: %s" % [sim.state.vows.kept])
	sim.god.hunger = 0.01
	t.check(Vows.pull(sim, sim.god, "snatch", steal) == 0.0, "it would starve")
	t.check(Vows.firm(sim, steal) < 1.0, "a vow should be hard to unteach")


func test_a_vow_slows_its_temper(t: SceneTree) -> void:
	var sim := Big.world(t, 1) # a god that vowed never to lose its temper
	t.check(Vows.anger(sim) == 1.0, "no vow yet")
	sim.state.vows.kept.append({"key": GodMind.situation("tantrum"), "always": false, "day": 1})
	t.check(Vows.anger(sim) == Vows.MILD, "it should be milder")
