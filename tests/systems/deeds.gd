extends RefCounted
## Tests of the village's rule, dread and the dark acts. `t` is the test runner, tests/run_tests.gd.

## The tests of miracles, for their world with a shrine, a hatchling, faith and ichor.
const Holy := preload("res://tests/systems/miracles.gd")


## A holy world of `count` adults who do as they are told, with no faith or ichor. `t` is the test runner.
static func grim(t: SceneTree, count: int) -> Sim:
	var sim := Holy.holy(t, count) # the world
	sim.state.worship.faith = 0.0
	sim.state.worship.ichor = 0.0
	for p in sim.living():
		p.age_years = 30
		p.opinion = {}
		Worship.soul(p).devotion = 1.0
	return sim


func test_a_sacrifice_pays_and_is_remembered(t: SceneTree) -> void:
	var sim := grim(t, 6) # six people, one of whom dies
	var victim: Person = sim.living()[5] # who
	var friend: Person = sim.living()[4] # who loved them
	friend.opinion = {victim.id: 60}
	sim.command({"do": "deed", "act": "sacrifice", "person": victim.id})
	t.check(not sim.state.deeds.open.is_empty() and sim.state.deeds.open.who != friend.id, "a stranger should have agreed")
	t.check(t.until(sim, 1500, func() -> bool: return not victim.alive), "nobody carried it out")
	t.check(sim.state.worship.faith >= 60.0 and sim.state.worship.ichor >= 10.0, "it should give 60 faith and 10 ichor: %s" % sim.state.worship)
	t.check(Deeds.rule(sim) == -15.0 and not sim.state.deeds.grudges.is_empty() and sim.state.deeds.turns[0].who == friend.id, "it should cost rule and turn their friend: %s" % sim.state.deeds)
	sim.day += Deeds.TURNS
	Deeds.new_day(sim)
	t.check(friend.gone or not Deeds.can_work(sim, friend, "worship"), "their friend went on as before")
	for _k in 5:
		Deeds.new_season(sim)
	t.check(sim.state.deeds.dread == 0.0 and sim.state.deeds.grudges.is_empty(), "the bill never came")


func test_children_are_never_chosen(t: SceneTree) -> void:
	var sim := grim(t, 3) # one of them is a child
	var child: Person = sim.living()[0] # who
	child.age_years = 15
	sim.state.deeds.shown = true
	for act in ["harvest", "feed", "sacrifice"]:
		sim.command({"do": "deed", "act": act, "person": child.id})
		t.check(sim.state.deeds.open.is_empty() and Deeds.why_not_do(sim, act, child) != "", "a child was chosen for %s" % act)
	t.check(Deeds.person_buttons(sim, child, "work").is_empty(), "a child's card offers a dark act")
	sim.living()[1].age_years = 12
	sim.living()[2].age_years = 40
	t.check(not Deeds.order_act(sim, "feed", sim.living()[2]), "a child agreed to do it")


func test_people_refuse_when_they_love_them(t: SceneTree) -> void:
	var sim := grim(t, 3) # two who love the third
	var victim: Person = sim.living()[2] # who
	for p in sim.living():
		p.opinion = {victim.id: 80}
	sim.command({"do": "deed", "act": "feed", "person": victim.id})
	t.check(sim.state.deeds.open.is_empty() and sim.tally.get("deed_refused", 0) == 1, "somebody agreed")


func test_feeding_the_god_teaches_it_to_bite(t: SceneTree) -> void:
	var sim := grim(t, 5) # one of them is fed to it
	Deeds.call_act(sim, "feed", sim.living()[0], sim.living()[4])
	Deeds.update(sim)
	t.check(sim.god.hunger >= 0.9 and sim.state.worship.ichor == 10.0 and sim.state.deeds.taste == 1, "it should be full, and ichor made")
	sim.state.deeds.full_until = 0
	sim.god.hunger = 0.05
	sim.god.cell = sim.living()[0].cell
	sim.god.task = {}
	Deeds.update(sim)
	t.check(sim.tally.get("deed_bite", 0) == 1 and sim.living().any(func(p: Person) -> bool: return not p.wounds.is_empty()), "it should have gone for someone")


func test_an_organ_saves_a_life_without_mark(t: SceneTree) -> void:
	var sim := grim(t, 3) # one gives, one is saved
	var hurt: Person = sim.living()[0] # who is saved
	hurt.condition = 0.3
	Deeds.call_act(sim, "harvest", sim.living()[1], sim.living()[2])
	t.check(hurt.condition >= 0.8 and Miracles.mark(hurt) == 0.0, "it should save them with no Mark")
	t.check(Body.part_health(sim.living()[2], "torso") < 0.6, "the other should be maimed")


func test_blood_costs_trust_for_good(t: SceneTree) -> void:
	var sim := grim(t, 2) # one holds the knife
	Deeds.call_act(sim, "blood", sim.living()[0], null)
	t.check(is_equal_approx(sim.god.trust, 0.7) and is_equal_approx(sim.state.deeds.trust_cap, 0.95) and sim.state.worship.ichor == 3.0, "it should cost trust and give 3 ichor")
	t.check(Deeds.why_not_do(sim, "blood", null) != "", "it can only be cut once a season")


func test_the_tithe_and_the_dead(t: SceneTree) -> void:
	var sim := grim(t, 3) # two after one has died
	sim.command({"do": "deed", "act": "tithe", "on": true})
	Deeds.new_season(sim)
	t.check(sim.state.worship.ichor == 3.0 and Deeds.pace(sim, sim.living()[0]) < 1.0, "each of three should give 1 ichor and be weak")
	sim._die(sim.living()[2], "the cold")
	var graves := Deeds.fresh_graves(sim) # theirs
	t.check(graves.size() == 1, "there should be a fresh grave")
	sim.command({"do": "deed", "act": "eat", "building": graves[0].id})
	t.check(sim.stock("meat") == Deeds.GRAVE_MEAT and Deeds.fresh_graves(sim).is_empty(), "it should give meat once")


func test_each_act_can_be_turned_off(t: SceneTree) -> void:
	var sim := grim(t, 3) # with everything off
	for act in Data.more.deeds.own.acts:
		sim.tune["allow_" + act] = 0.0
		t.check(Deeds.why_not_do(sim, act, sim.living()[0]) != "", "%s is still offered" % act)
