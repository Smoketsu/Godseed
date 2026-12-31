extends RefCounted
## Tests of the god's age and size, and of Hearth becoming Village. `t` is the test runner, tests/run_tests.gd.

## The tests of miracles, for their world with a shrine, a hatchling, faith and ichor.
const Holy := preload("res://tests/systems/miracles.gd")


## The scripted player's orders each morning: a village as soon as it can be one. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	if Growing.stage(sim) == 0 and Growing.needs(sim).all(func(one: Array) -> bool: return one[1]):
		sim.command({"do": "stage"})


func test_it_ages_and_grows_with_its_people(t: SceneTree) -> void:
	var sim := Holy.holy(t, 20) # enough for a horse
	sim.tune.god_age_rate = 1.0
	sim.state.belief.turning = "healer"
	sim.state.belief.change = 0.7
	for _k in Sim.DAYS_PER_YEAR * 6 + 1:
		Growing.new_day(sim)
	t.check(int(Growing.age(sim)) == 6 and Growing.size(sim) == 1 and sim.state.belief.fixed == "healer", "at 6 with 20 people it should be a horse, and stay a Healer: %s" % sim.state.growing)
	t.check(is_equal_approx(Growing.appetite(sim), 4.0), "a horse eats for four")
	sim.god.hunger = 1.0
	t.check(is_equal_approx(Worship.ichor_a_day(sim), sim.tune.ichor_per_day * 2.0), "a horse makes twice the ichor")
	for _k in Sim.DAYS_PER_YEAR * 6:
		Growing.new_day(sim)
	t.check(Growing.size(sim) == 1, "it needs 35 people to be a house")


func test_a_big_god_eats_more(t: SceneTree) -> void:
	var sim := Holy.holy(t, 1) # with a full store
	sim.state.growing.size = 2
	sim.god.hunger = 0.0
	var before := sim.food_stock() # food until now
	GodMind.hand(sim, "feed", Vector3i.MAX)
	t.check(before - sim.food_stock() > 6 and sim.god.hunger < 1.0, "a house should eat more than a handful, not %d" % (before - sim.food_stock()))


func test_it_heals_by_itself_but_never_past_a_level(t: SceneTree) -> void:
	var sim := Holy.holy(t, 1) # one person, hurt
	var p: Person = t.first(sim) # them
	sim.state.growing.lived = 7.0
	sim.god.hunger = 1.0
	sim.god.task = {}
	sim.god.cell = p.cell
	p.condition = 0.4
	Miracles.touched(p).mark = 22.0
	Growing.update(sim)
	t.check(p.condition == 0.4, "that would have made them Touched")
	Miracles.touched(p).mark = 0.0
	Growing.update(sim)
	t.check(p.condition > 0.6 and Miracles.mark(p) == 5.0, "it should have helped")


func test_hearth_becomes_village(t: SceneTree) -> void:
	var sim := Holy.holy(t, 3) # too small, then large enough
	var p: Person = t.first(sim) # someone with a passion
	p.passions = ["cooking"]
	p.priorities.cook = 3
	sim.command({"do": "stage"})
	t.check(Growing.stage(sim) == 0, "it was too early")
	sim.tune.village_people = 3.0
	sim.state.growing.lived = 6.0
	sim.command({"do": "stage"})
	t.check(Growing.stage(sim) == 1 and p.priorities.cook == 1 and Growing.no_orders(sim) != "", "it should be a village that chooses its own tasks")
	p.fallen = true
	t.check(Growing.no_orders(sim) == "", "an emergency should allow orders")


func test_wakes_can_speak_of_the_hatching(t: SceneTree) -> void:
	var sim := Holy.holy(t, 2) # both saw it hatch
	for event in sim.events:
		event.saw = sim.living().map(func(p: Person) -> int: return p.id)
	t.check(sim._recall(sim.living()[0], sim.living()[1]) != "", "nobody could speak of the dead")
