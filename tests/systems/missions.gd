extends RefCounted
## Tests of missions and the mystery. `t` is the test runner, tests/run_tests.gd.

## The tests of miracles, for their world with a shrine, a hatchling, faith and ichor.
const Holy := preload("res://tests/systems/miracles.gd")


## The scripted player's orders each morning: sends whoever is healthiest on the mystery's trail, and sells a vial when there is ichor to spare. `sim` is the game and `_bot` the player.
func play(sim: Sim, _bot: Bot) -> void:
	for one in sim.state.missions.open.duplicate():
		if Data.more.missions.own.kinds[one.kind].has("trip"):
			var able := sim.living().filter(func(p: Person) -> bool: return Missions.can_go(sim, p)) # who could go
			able.sort_custom(func(a: Person, b: Person) -> bool: return a.condition + a.hunger > b.condition + b.hunger)
			if not able.is_empty():
				sim.command({"do": "mission", "kind": one.kind, "person": able[0].id})
		elif one.kind == "vial" and sim.state.worship.ichor > 12.0:
			sim.command({"do": "mission", "kind": "vial"})


func test_a_prayer_for_a_life(t: SceneTree) -> void:
	var sim := Holy.holy(t, 3) # one is dying, one loves them
	var p: Person = sim.living()[0] # who prays
	var q: Person = sim.living()[1] # for whom
	p.task = {}
	p.opinion = {q.id: 60}
	q.condition = 0.3
	Missions.update(sim)
	t.check(Missions.find(sim, "life").get("who", 0) == p.id, "nobody prayed")
	Miracles.bless(sim, "mend", q, true)
	Missions.update(sim)
	t.check(Missions.find(sim, "life").is_empty() and p.god_opinion >= 20 and not Missions.bitter(p), "it should be answered")
	q.condition = 0.3
	Missions.update(sim)
	sim._die(q, "their wounds")
	Missions.update(sim)
	t.check(Missions.bitter(p) and not Missions.can_work(sim, p, "worship") and Missions.can_work(sim, p, "farm"), "they should be Godbitter")


func test_the_five_clues_come_in_order(t: SceneTree) -> void:
	var sim := Holy.holy(t, 4) # a village on the trail
	Missions.new_day(sim)
	t.check(sim.state.missions.clues.size() == 1, "the egg is the first clue")
	Missions.new_day(sim)
	t.check(sim.state.missions.clues.size() == 1, "the idol isn't carved yet")
	sim.state.belief.idol = "guardian"
	sim.state.belief.carver = t.first(sim).id
	sim.state.belief.turning = "guardian"
	sim.state.belief.change = 0.6
	Missions.new_day(sim)
	Missions.new_day(sim)
	t.check(sim.state.missions.clues.size() == 3 and not Missions.truth(sim), "the idol and the change should follow")
	for kind in ["murals", "records"]:
		sim.state.missions.open = []
		sim.state.missions.next = 0
		Missions.new_day(sim)
		t.check(not Missions.find(sim, kind).is_empty(), "%s never came up" % kind)
		var p: Person = sim.living()[0] # who goes
		sim.command({"do": "mission", "kind": kind, "person": p.id})
		t.check(p.away and Missions.away_for(sim, kind), "%s should be on their way" % p.name)
		sim.tick += sim.ticks(4.0)
		Missions.update(sim)
		t.check(p.here(), "%s never came back" % p.name)
	t.check(Missions.truth(sim) and sim.tally.get("truth", 0) == 1, "the truth should be out")


func test_ignored_missions_cost_something(t: SceneTree) -> void:
	var sim := Holy.holy(t, 2) # nobody does anything
	Worship.soul(t.first(sim)).devotion = 0.1
	var trust: float = sim.god.trust # before
	for kind in ["vial", "sea", "murals"]:
		Missions.open(sim, kind)
	Missions.new_day(sim)
	t.check(sim.state.missions.open.size() == Missions.MOST, "there should be three, and no more")
	sim.day += 10
	sim.state.missions.next = 1000
	Missions.new_day(sim)
	t.check(sim.state.missions.open.is_empty() and sim.state.worship.ichor == 37.0 and sim.god.trust < trust and sim.state.missions.cold > sim.day, "being ignored should cost ichor, trust and time: %s" % sim.state.missions)


func test_a_vial_and_a_walk(t: SceneTree) -> void:
	var sim := Holy.holy(t, 2) # both done
	Missions.open(sim, "vial")
	Missions.open(sim, "sea")
	sim.command({"do": "mission", "kind": "vial"})
	t.check(sim.state.worship.ichor == 37.0 and sim.stock("cloth") == 4, "the Husbandry should pay")
	sim.god.cell = Vector3i(2, 48, 0)
	Missions.update(sim)
	t.check(sim.state.missions.open.is_empty() and sim.tally.mission_done == 2, "it should have seen over the edge")
