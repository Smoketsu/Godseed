extends RefCounted
## Tests of old acts that come back, and of revolts. `t` is the test runner, tests/run_tests.gd.


## A village of `count` adults where the first was given to the shrine by the second when the last, their child, was ten. That was 30 days ago, and
## the child is 17 now.
static func haunted(t: SceneTree, count: int) -> Sim:
	var sim: Sim = t.flat(count) # the game
	var people := sim.living() # everyone
	for p in people:
		p.age_years = 30
		p.opinion = {}
	people[-1].age_years = 10
	people[-1].kin[people[0].id] = "child"
	people[0].kin[people[-1].id] = "parent"
	sim.note("deed_sacrifice", people[0], people[1])
	sim._die(people[0], "a knife at the shrine")
	sim.state.government.leader = people[2].id
	sim.day = 30
	people[-1].age_years = 17
	return sim


## The only wrong in `sim`.
static func wrong(sim: Sim) -> Dictionary:
	return sim.state.reckonings.wrongs[0]


## Brings `sim`, a haunted village, to a revolt at the door.
static func rising(sim: Sim) -> void:
	for p in sim.living():
		p.opinion = {sim.people.values()[-1].id: 80}
	for _k in 3:
		sim.state.matters.open = {}
		Reckonings.new_season(sim)
	sim.day += Reckonings.BREWS
	Reckonings.new_day(sim)


func test_a_child_grows_up_and_asks(t: SceneTree) -> void:
	var sim := haunted(t, 5) # the game
	var child: Person = sim.living()[-1] # who remembers
	t.check(sim.state.reckonings.wrongs.size() == 1 and sim.state.reckonings.heirs.size() == 1, "%s" % sim.state.reckonings)
	child.age_years = 15
	Reckonings.new_season(sim)
	t.check(sim.state.matters.open.is_empty() and sim.state.reckonings.heirs[0].step == 0, "a child asks")
	child.age_years = 16
	Reckonings.new_season(sim)
	t.check(sim.state.matters.open.get("key", "") == "old_wrong", "nobody asks")
	t.check(wrong(sim).name in Reckonings.person_lines(sim, child, "thoughts")[0][0] and "year 1" in Reckonings.person_lines(sim, child, "thoughts")[0][0], "their card doesn't say where it came from")
	sim.command({"do": "decide", "option": 4})
	Reckonings.new_season(sim)
	t.check(not Reckonings.can_work(sim, child, "worship"), "they kneel as before")
	Reckonings.new_season(sim)
	t.check(child.gone and sim.tally.get("reckoning_leaves", 0) == 1, "with nobody behind them they should leave")


func test_it_can_be_settled(t: SceneTree) -> void:
	for way in ["sorry", "memorial", "trial"]:
		var sim := haunted(t, 5) # the game
		Reckonings.new_season(sim)
		if way == "memorial":
			t.check(Reckonings.why_not(sim, wrong(sim), way) != "", "a memorial needs no stone")
			sim.drop("stone", 40, t.at(4, 4))
		if way == "sorry":
			Skills.practise(sim, Government.leader(sim), "speech", 0.0)
			Government.leader(sim).skills.speech = {"level": 20.0, "used": 30}
		sim.command({"do": "atone", "wrong": wrong(sim).id, "way": way})
		t.check(wrong(sim).settled == way, "%s didn't end it" % way)
		Matters.update(sim)
		t.check(sim.state.matters.open.is_empty(), "they still ask after %s" % way)
		t.check(way != "memorial" or sim.stock("stone") == 10, "the memorial was free")
		t.check(way != "trial" or Government.confined(sim, sim.people.values()[1]), "nobody was shut away")
		Reckonings.new_season(sim)
		t.check(Reckonings.can_work(sim, sim.living()[-1], "worship"), "they stay away after %s" % way)


func test_fear_only_delays_it(t: SceneTree) -> void:
	var sim := haunted(t, 5) # the game
	Reckonings.new_season(sim)
	sim.command({"do": "atone", "wrong": wrong(sim).id, "way": "fear"})
	Reckonings.new_season(sim)
	t.check(wrong(sim).settled == "" and sim.state.reckonings.heirs[0].step == 1, "they aren't afraid")
	sim.state.deeds.dread = 0.0
	Reckonings.new_season(sim)
	t.check(sim.state.reckonings.heirs[0].step == 2, "fear lasts forever")


func test_a_revolt_is_seen_coming(t: SceneTree) -> void:
	var sim := haunted(t, 8) # the game
	for p in sim.living():
		p.opinion = {sim.people.values()[-1].id: 80}
	for _k in 3:
		sim.state.matters.open = {}
		Reckonings.new_season(sim)
	var revolt: Dictionary = sim.state.reckonings.revolt # what brews
	t.check(not revolt.is_empty() and revolt.due == sim.day + Reckonings.BREWS, "nothing brews")
	t.check(sim.alerts().any(func(line: String) -> bool: return wrong(sim).name in line and "gathering" in line), "nobody is warned: %s" % [sim.alerts()])
	t.check(revolt.with.size() >= 3 and not Reckonings.can_work(sim, sim.people[revolt.with[0]], "worship"), "the shrine is as full as ever")
	t.check(wrong(sim).by not in revolt.with and sim.state.government.leader not in revolt.with, "they follow against themselves")
	sim.command({"do": "atone", "wrong": wrong(sim).id, "way": "trial"})
	t.check(sim.state.reckonings.revolt.is_empty(), "it goes on over something that was settled")


func test_a_revolt_ends_in_talk_or_a_new_leader(t: SceneTree) -> void:
	for k in [0, 1]:
		var sim := haunted(t, 8) # the game
		rising(sim)
		t.check(sim.state.matters.open.get("key", "") == "revolt", "they never come")
		sim.command({"do": "decide", "option": k})
		t.check(sim.state.reckonings.revolt.is_empty() and wrong(sim).settled in ["sorry", "lead"], "answer %d didn't end it: %s" % [k, sim.state.reckonings])
		t.check((sim.state.government.leader == sim.people.values()[-1].id) == (wrong(sim).settled == "lead"), "the wrong person leads")


func test_a_revolt_can_end_in_blood_among_adults(t: SceneTree) -> void:
	var sim := haunted(t, 10) # the game
	var child: Person = sim.living()[3] # one who may not take part
	child.age_years = 15
	rising(sim)
	for p in sim.living().slice(4, 7):
		p.squad = 1
		p.opinion = {}
	Reckonings._gather(sim)
	sim.command({"do": "decide", "option": 2})
	var revolt: Dictionary = sim.state.reckonings.revolt # the fight
	t.check(revolt.fight and child.id not in revolt.with and child.id not in revolt.against, "a child is in it: %s" % revolt)
	t.check(revolt.against.size() >= 3, "nobody stands in the way: %s" % revolt)
	var fought := [] # IDs of those seen fighting
	t.check(t.until(sim, 20000, func() -> bool:
		for p in sim.living():
			if p.task.get("job", "") == "fight" and p.id not in fought:
				fought.append(p.id)
		return sim.state.reckonings.revolt.is_empty()), "it never ends")
	t.check(fought.size() >= 4 and child.id not in fought and sim.living().any(func(p: Person) -> bool: return not p.wounds.is_empty()), "nobody fought: %s" % [fought])
	t.check(child.wounds.is_empty(), "the child was hurt")
	t.check(sim.tally.get("revolt_won", 0) + sim.tally.get("revolt_lost", 0) == 1, "nobody won")


func test_revolts_can_be_turned_off(t: SceneTree) -> void:
	var sim := haunted(t, 8) # the game
	sim.tune.allow_revolts = 0.0
	rising(sim)
	t.check(sim.state.reckonings.revolt.is_empty() and sim.people.values()[-1].gone, "they gather all the same")
