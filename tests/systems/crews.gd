extends RefCounted
## Tests of crews. `t` is the test runner, tests/run_tests.gd. `sim` is the game and `_bot` the scripted player.

## From how many people the scripted player uses crews. Unit: people.
const FROM := 14


## A sensible player sees to it that somebody always studies and makes things, once there are enough people.
func play(sim: Sim, _bot: Bot) -> void:
	var many := sim.living().size() # how many live here
	if many < FROM or sim.day % Sim.DAYS_PER_SEASON:
		return
	if not sim.state.crews.on:
		sim.command({"do": "crews", "on": true})
	for pair in [["study", 2], ["craft", ceili(many / 12.0)]]:
		if sim.state.crews.want.get(pair[0], -1) != pair[1]:
			sim.command({"do": "crew", "job": pair[0], "count": pair[1]})


func test_the_best_are_chosen_and_a_hand_set_priority_wins(t: SceneTree) -> void:
	var sim: Sim = t.flat(6) # a village
	var all := sim.living() # them
	for k in 6:
		all[k].skills.cooking.level = k * 3.0
		all[k].passions = []
		all[k].priorities.cook = 3
	sim.command({"do": "crew", "job": "cook", "count": 2})
	t.check(all.all(func(p: Person) -> bool: return p.priorities.cook == 3), "crews changed something before they were on")
	sim.command({"do": "priority", "person": all[5].id, "job": "cook", "level": 0})
	sim.command({"do": "crews", "on": true})
	t.check(all.map(func(p: Person) -> int: return p.priorities.cook) == [0, 0, 0, 1, 1, 0], "the cooks: %s" % [all.map(func(p: Person) -> int: return p.priorities.cook)])
	sim.command({"do": "priority", "person": all[0].id, "job": "cook", "level": 1})
	Crews.new_day(sim)
	t.check(all.map(func(p: Person) -> int: return p.priorities.cook) == [1, 0, 0, 0, 1, 0], "with one put there by hand: %s" % [all.map(func(p: Person) -> int: return p.priorities.cook)])
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # the saved village
	loaded.command({"do": "crews", "on": false})
	t.check(loaded.living().map(func(p: Person) -> int: return p.priorities.cook) == [1, 3, 3, 3, 3, 0], "they didn't get their own back: %s" % [loaded.living().map(func(p: Person) -> int: return p.priorities.cook)])


func test_the_sick_and_children_are_passed_over(t: SceneTree) -> void:
	var sim: Sim = t.flat(4) # a village
	var all := sim.living() # them
	for p in all:
		p.skills.building.level = 5.0
		p.passions = []
	all[0].age_years = 8
	all[1].fallen = true
	all[1].skills.building.level = 19.0
	sim.command({"do": "crews", "on": true})
	sim.command({"do": "crew", "job": "build", "count": 2})
	t.check(Crews.members(sim, "build") == [all[2], all[3]], "the builders are %s" % [Crews.members(sim, "build").map(func(p: Person) -> int: return all.find(p))])
	sim.command({"do": "crew", "job": "build", "count": 9})
	t.check(not all[0] in Crews.members(sim, "build"), "a child builds")
