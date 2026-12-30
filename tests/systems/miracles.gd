extends RefCounted
## Tests of miracles and the Mark. `t` is the test runner, tests/run_tests.gd.

## The tests of the shrine, for their quiet world with one.
const Shrine := preload("res://tests/systems/worship.gd")


## The scripted player's orders each morning: Mend for whoever may die, unless they refuse, and Cleanse when there is faith to spare. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	for p in sim.living():
		if p.condition < 0.4:
			sim.command({"do": "miracle", "miracle": "mend", "person": p.id})
		elif not p.illness.is_empty() and sim.state.worship.faith > 60.0:
			sim.command({"do": "miracle", "miracle": "cleanse", "person": p.id})


## A quiet world of `count` people with a shrine, a hatchling that trusts the player, and plenty of faith and ichor. `t` is the test runner.
static func holy(t: SceneTree, count: int) -> Sim:
	var sim := Shrine.blessed(t, count) # the world
	sim.command({"do": "hatch"})
	sim.god.trust = 0.8
	sim.state.worship.faith = 120.0
	sim.state.worship.ichor = 40.0
	return sim


func test_mend_heals_and_marks(t: SceneTree) -> void:
	var sim := holy(t, 2) # one hurt, one watching
	var p: Person = t.first(sim) # the one who is hurt
	Body.hurt(sim, p, "cut", "legs", 0.8, "")
	p.condition = 0.2
	Body.stand_or_fall(sim, p)
	sim.command({"do": "miracle", "miracle": "mend", "person": p.id})
	t.check(p.wounds.is_empty() and p.condition >= 0.8 and not p.fallen, "Mend didn't heal")
	t.check(Miracles.mark(p) == 15.0 and Miracles.level(p) == 0, "Mend left %s Mark" % Miracles.mark(p))
	t.check(sim.state.worship.faith == 90.0 and sim.state.worship.ichor == 35.0, "Mend cost the wrong amount: %s" % sim.state.worship)
	sim.command({"do": "miracle", "miracle": "mend", "person": p.id})
	t.check(sim.state.worship.faith == 90.0, "Mend was spent on someone well")


func test_a_new_level_takes_something(t: SceneTree) -> void:
	var sim := holy(t, 3) # one of them is changed
	var p: Person = t.first(sim) # who
	var q: Person = sim.living()[1] # their friend
	p.opinion = {q.id: 60}
	p.traits = ["loner"]
	var could := Miracles.at_risk(sim, p).size() # things they could lose
	t.check(could >= 2, "a trait and a friend should be at risk, not %d things" % could)
	Miracles.gain(sim, p, 26.0)
	t.check(Miracles.level(p) == 1 and Miracles.touched(p).lost.size() == 1 and not Miracles.at_risk(sim, p).any(func(one: Dictionary) -> bool: return one.text == Miracles.touched(p).lost[0]), "being Touched should take one thing: %s" % [Miracles.touched(p)])
	t.check(not Worship.is_free(p) and Worship.worth(sim, p) == 0.0, "someone Touched still makes faith")
	Miracles.gain(sim, p, 500.0)
	t.check(Miracles.mark(p) == Miracles.TOP and Miracles.level(p) == 3, "the Mark should stop at 99")
	Miracles.gain(sim, p, -50.0)
	t.check(Miracles.mark(p) == Miracles.TOP, "the Mark fell")


func test_people_can_refuse_until_they_pass_out(t: SceneTree) -> void:
	var sim := holy(t, 2) # one who wants none of it
	var p: Person = t.first(sim) # them
	Worship.soul(p).devotion = 0.1
	Body.hurt(sim, p, "cut", "arms", 0.5, "")
	sim.command({"do": "miracle", "miracle": "mend", "person": p.id})
	t.check(not p.wounds.is_empty() and sim.state.worship.faith == 120.0, "they said no")
	var before: int = p.god_opinion # what they think of it
	sim.command({"do": "miracle", "miracle": "mend", "person": p.id, "force": true})
	t.check(p.wounds.is_empty() and p.god_opinion < before and sim.tally.get("forced", 0) == 1, "forcing it should work and be remembered")
	Body.hurt(sim, p, "cut", "arms", 0.5, "")
	p.fallen = true
	sim.command({"do": "miracle", "miracle": "mend", "person": p.id})
	t.check(p.wounds.is_empty() and sim.tally.forced == 1, "nobody can refuse after passing out")


func test_miracles_on_the_ground(t: SceneTree) -> void:
	var sim := holy(t, 2) # with a small field
	var c: Vector3i = t.at(12, 12) # its middle
	var i := WorldMap.index(c) # the same tile
	sim.map.set_feature(i, WorldMap.Feature.CROP, 0.1)
	var plain := Miracles.grows(sim, i) # growth without rain
	t.check(Miracles.strike(sim, "rain", c) and Miracles.grows(sim, i) > plain, "rain should help it grow")
	t.check(Miracles.strike(sim, "quicken", c) and sim.map.growth[i] == 1.0, "Quicken didn't ripen it")
	sim.map.set_feature(i, WorldMap.Feature.NONE)
	Miracles.update(sim)
	Miracles.dawn(sim)
	t.check(sim.living().all(func(p: Person) -> bool: return Miracles.mark(p) == 1.0), "everyone who ate it should have 1 Mark")
	var deer := sim.add_creature("deer", c) # something to burn
	sim.map.set_feature(i, WorldMap.Feature.BUSH, 1.0)
	sim.state.worship.faith = 120.0
	t.check(Miracles.strike(sim, "shield", c) and Miracles.shielded(sim, c) and not Miracles.shielded(sim, c + Vector3i(9, 0, 0)), "the shield is in the wrong place")
	sim.state.worship.faith = 120.0
	Miracles.strike(sim, "fire", c)
	t.check(sim.map.feature[i] == WorldMap.Feature.BUSH and deer.condition == 1.0, "fire went through a shield")
	sim.state.miracles.areas = []
	sim.state.worship.faith = 120.0
	Miracles.strike(sim, "fire", c)
	t.check(sim.map.feature[i] == WorldMap.Feature.NONE and deer.condition < 1.0, "fire burned nothing")


func test_calm_cleanse_and_dream(t: SceneTree) -> void:
	var sim := holy(t, 1) # one person with everything wrong
	var p: Person = t.first(sim) # them
	p.mood = 5.0
	p.break_until = sim.tick + 500
	Body.sicken(sim, p)
	for key in ["calm", "cleanse", "dream"]:
		sim.command({"do": "miracle", "miracle": key, "person": p.id})
	t.check(p.break_until == 0 and p.mood >= 50.0 and p.illness.is_empty() and sim.tally.get("miracle_dream", 0) == 1, "one of the three did nothing")
	t.check(Miracles.mark(p) == 20.0, "they should leave 20 Mark, not %s" % Miracles.mark(p))


func test_distrust_makes_miracles_dearer_and_belief_cheaper(t: SceneTree) -> void:
	var sim := holy(t, 1) # one price at a time
	t.check(Miracles.price(sim, "mend").faith == 30.0, "the plain price is wrong")
	sim.god.trust = 0.0
	t.check(Miracles.price(sim, "mend").faith == 45.0, "distrust should add half")
	sim.god.trust = 0.8
	sim.state.belief.fixed = "healer"
	t.check(Miracles.price(sim, "mend").faith == 23.0 and Miracles.price(sim, "fire").faith == 35.0, "a Healer should mend for less")
