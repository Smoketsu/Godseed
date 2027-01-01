extends RefCounted
## Tests of the god's death and return, and the scripted player's choice about its egg. `t` is the test runner, tests/run_tests.gd.

## What the scripted player does with the egg of a god that died: "hatch" or "leave". Unit: none. Range: those two. Changed by: long test games.
static var choice: String = "hatch"


## Decides about the egg as soon as there is one. `sim` is the game, and `_bot` the scripted player.
func play(sim: Sim, _bot: Bot) -> void:
	if Mortal.gone(sim) and sim.state.mortal.phase == "egg" and sim.state.mortal.choice == "":
		sim.command({"do": "egg", "choice": choice})


## A village of six with food and a grown god that they love. `t` is the test runner.
func village(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(6) # the game
	sim.day = 60
	sim.tune.spoil_days = 500.0
	sim.drop("meal", 400, t.at(3, 3))
	GodMind.hatch(sim)
	sim.god.temper.gentle = 0.7
	sim.state.growing.merge({"size": 1, "lived": 8.0}, true)
	for p in sim.living():
		p.god_opinion = 60
		p.age_years = 30
	return sim


## `count` raiders of the Last Oath who came to kill the god, beside it in `sim`.
func killers(sim: Sim, count: int) -> Array:
	var group := Raids.arrive(sim, "god", "oath") # they are here
	sim.state.raids.groups[sim.state.raids.party].kill = true
	for c in group.slice(count):
		sim.creatures.erase(c.id)
	for c in group.slice(0, count):
		c.cell = sim.god.cell + Vector3i(2, 0, 0)
	return group.slice(0, count)


func test_only_killers_can_kill_it(t: SceneTree) -> void:
	var sim := village(t) # a village
	var g := sim.god # shorthand
	g.condition = 0.4
	g.foe = 0
	for k in 20:
		Squads.hit(sim, g, 1.0, "stab", "")
	t.check(is_equal_approx(g.condition, Mortal.BLED), "a blow not meant to kill left %.2f" % g.condition)
	g.foe = killers(sim, 1)[0].id
	for k in 20:
		Squads.hit(sim, g, 1.0, "stab", "")
	Mortal.update(sim)
	t.check(sim.god == null and Mortal.gone(sim) and "came to kill" in sim.state.mortal.dead[0][3], "it lives")
	t.check(sim.being(g.id).name == g.name and not sim.being(g.id).alive, "nobody remembers its name")


func test_hunger_and_blood_kill_it_with_warnings(t: SceneTree) -> void:
	var sim := village(t) # a village
	for k in 2000:
		if sim.god:
			sim.god.hunger = 0.0
			Mortal.update(sim)
	t.check(sim.god == null and sim.state.mortal.dead[0][3] == "hunger" and sim.tally.god_half == 1 and sim.tally.god_quarter == 1, "it can't starve, or nobody was warned")
	sim = village(t)
	for k in 20:
		if sim.god:
			Mortal.drain(sim)
			Mortal.update(sim)
			if k == 1:
				t.check(sim.god != null and sim.god.condition <= 0.71, "two cups weigh nothing")
	t.check(sim.god == null and "blood" in sim.state.mortal.dead[0][3], "it can be bled forever")


func test_people_nurse_and_shield_it(t: SceneTree) -> void:
	var sim := village(t) # a village
	var g := sim.god # shorthand
	g.condition = 0.2
	sim.day_time = 0.4
	Mortal.update(sim)
	t.check(not sim.alerts().filter(func(line: String) -> bool: return g.name in line).is_empty(), "the player isn't told")
	t.check(t.until(sim, 1500, func() -> bool: return sim.living().filter(func(p: Person) -> bool: return p.task.get("label", "").begins_with("Nursing") and p.task.at == 1).size() >= 2), "nobody nurses it")
	t.check(t.until(sim, 3000, func() -> bool: return g.condition > Mortal.NURSED), "it doesn't get better: %.2f" % g.condition)
	g.condition = 0.4
	killers(sim, 1)
	Mortal.update(sim)
	t.check(sim.living().any(func(p: Person) -> bool: return p.task.get("label", "").begins_with("Standing in front")), "nobody stands in front of it")


func test_ropes_slow_it(t: SceneTree) -> void:
	var sim := village(t) # a village
	sim.god.condition = 0.3
	killers(sim, 2)
	t.check(Mortal.pace_of(sim, sim.god) == 1.0, "two can rope it")
	killers(sim, 3)
	t.check(Mortal.pace_of(sim, sim.god) < 1.0, "three can't rope it")


func test_it_hatches_again_with_the_same_nature(t: SceneTree) -> void:
	var sim := village(t) # a village
	var old := sim.god # the first one
	old.trust = 0.9
	sim.state.belief.fixed = "devourer"
	var oath := Factions.relation(sim, "oath") # what the Last Oath thought
	Mortal.die(sim, "hunger")
	t.check(Factions.relation(sim, "oath") > oath + 20.0 and sim.tally.god_word == 4, "nobody outside cares")
	t.check(Miracles.why(sim, "mend", sim.egg.cell) != "" and sim.small_prayer.is_empty(), "somebody still answers")
	sim.command({"do": "egg", "choice": "hatch"})
	t.check(sim.state.mortal.choice == "hatch", "there is no choice")
	var loaded := Sim.restore(bytes_to_var(var_to_bytes(sim.snapshot()))) # saved without a god
	t.check(loaded.fingerprint() == sim.fingerprint() and Mortal.gone(loaded), "its death isn't saved")
	sim._dawn()
	t.check(sim.god == null, "it came back at once")
	sim.state.worship.ichor = 40.0
	for day in Mortal.LIES + 3:
		sim.day += 1
		Mortal.new_day(sim)
	sim.state.worship.ichor = 40.0
	for day in 3:
		Mortal.new_day(sim)
	t.check(sim.state.mortal.phase == "egg" and sim.state.mortal.fed == Mortal.PRICE, "it has had %.0f ichor" % sim.state.mortal.fed)
	sim.day = 80
	sim.egg.winter_warmth = 4.0
	sim.egg.warmth = 0.8
	sim._end_year()
	sim._dawn()
	t.check(sim.god != null and sim.god.id != old.id and sim.god.name != old.name, "it didn't hatch")
	if sim.god:
		t.check(sim.god.temper.gentle == 0.7 and sim.god.trust == 0.5 and sim.state.belief.fixed == "devourer" and Growing.size(sim) == 0 and not Mortal.gone(sim), "it isn't the same, or remembers too much")


func test_a_village_can_live_without_one(t: SceneTree) -> void:
	var sim := village(t) # a village
	Mortal.die(sim, "hunger")
	sim.day += Mortal.LIES
	Mortal.new_day(sim)
	t.check(not Mortal.warnings(sim).is_empty() and not Mortal.lines(sim).is_empty(), "nobody asks what to do")
	sim.command({"do": "egg", "choice": "leave"})
	t.check(Mortal.warnings(sim).is_empty() and sim._brain._job_tend(sim, sim.living()[0]).is_empty(), "they still warm it")
	sim.egg.warmth = 1.0
	sim.egg.winter_warmth = 5.0
	sim.day = 80
	sim._end_year()
	sim._dawn()
	t.check(sim.god == null, "it hatched against their will")
	t.until(sim, 3000, func() -> bool: return false)
	t.check(sim.living().size() == 6, "somebody died of it")
