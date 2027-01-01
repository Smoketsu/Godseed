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
		p.kin = {}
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
	for p in sim.living():
		p.opinion = {sim.state.government.leader: 90}
	for _k in Reckonings.PATIENT:
		t.check(not child.gone, "they leave without looking for others")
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


func test_someone_takes_it_up_when_they_die(t: SceneTree) -> void:
	var sim := haunted(t, 8) # the game
	var child: Person = sim.living()[-1] # who leads the revolt
	for p in sim.living():
		p.opinion = {child.id: 80}
	for _k in 3:
		sim.state.matters.open = {}
		Reckonings.new_season(sim)
	sim._die(child, "a knife at the shrine")
	var next: Person = sim.people[sim.state.reckonings.revolt.who] # who leads it now
	t.check(next.here() and next.age_years >= 16 and next != Government.leader(sim) and next.id != wrong(sim).by, "nobody takes it up")
	t.check(Reckonings.burden(sim, next).step == 3 and child.name in Reckonings.person_lines(sim, next, "thoughts")[0][0], "their card doesn't say so")
	t.check(sim.events.any(func(event: Dictionary) -> bool: return event.kind == "reckoning_passed" and "{" not in event.text), "the Chronicle doesn't say so")


func test_the_leader_does_not_rise_against_themselves(t: SceneTree) -> void:
	var sim := haunted(t, 8) # the game
	sim.state.government.leader = sim.living()[-1].id
	Reckonings.new_season(sim)
	t.check(sim.state.matters.open.is_empty() and sim.state.reckonings.heirs[0].step == 0, "the leader asks the leader")


## The day a revolt is due is also the first of a season, and whoever leads it may be away on a trip before.
func test_whoever_leads_a_revolt_stays_for_it(t: SceneTree) -> void:
	var sim := haunted(t, 8) # the game
	var child: Person = sim.living()[-1] # who leads it
	for p in sim.living():
		p.opinion = {child.id: 80}
	for _k in 3:
		sim.state.matters.open = {}
		Reckonings.new_season(sim)
	child.away = true
	sim.day += Reckonings.BREWS
	Reckonings.new_day(sim)
	t.check(not sim.state.reckonings.revolt.is_empty() and sim.state.matters.open.is_empty(), "it comes or ends without them: %s" % sim.state.reckonings.revolt)
	child.away = false
	sim.day += 1
	Reckonings.new_day(sim)
	Reckonings.new_season(sim)
	t.check(not child.gone and sim.state.matters.open.get("key", "") == "revolt", "they left on the day it was due")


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


func test_grandchildren_only_ask(t: SceneTree) -> void:
	var sim := haunted(t, 6) # the game
	var people := sim.people.values() # everyone, ever
	var grand: Person = people[3] # the child of the victim's child
	grand.age_years = 18
	grand.kin[people[-1].id] = "child"
	people[0].alive = true # the same again, now that there is a grandchild
	sim.note("deed_sacrifice", people[0], people[1])
	people[0].alive = false
	var heir: Dictionary = sim.state.reckonings.heirs.filter(func(one: Dictionary) -> bool: return one.who == grand.id)[0] # what they remember
	t.check(heir.grand and not heir.child, "%s" % heir)
	sim.day += Reckonings.SILENT
	people[-1].gone = true
	for _k in 4:
		sim.state.matters.open = {}
		Reckonings.new_season(sim)
	t.check(heir.step == 1 and not grand.gone and Reckonings.can_work(sim, grand, "worship"), "they go further than asking: %s" % heir)
	t.check("grandparent" in Reckonings.person_lines(sim, grand, "thoughts")[0][0], "their card doesn't say so")
	sim.state.reckonings.heirs = []
	sim.state.reckonings.wrongs = []
	var before := Reckonings.moved(sim, grand, null) # without it
	sim.state.reckonings.wrongs = [{"id": 9999, "kind": "deed_sacrifice", "day": 30, "victim": people[0].id, "name": "X", "by": 0, "settled": "", "tried": -1}]
	sim.state.reckonings.heirs = [{"who": grand.id, "wrong": 9999, "child": false, "grand": true, "waits": 0, "step": 0}]
	t.check(is_equal_approx(Reckonings.moved(sim, grand, null) - before, Reckonings.FAINT), "it doesn't move them")


func test_who_follows(t: SceneTree) -> void:
	var sim := haunted(t, 6) # the game
	var p: Person = sim.living()[3] # one of the others
	var lead := Government.leader(sim) # who leads
	p.mood = 60.0
	sim.state.government.approval = 70.0
	sim.state.deeds.rule = 60.0
	t.check(Reckonings.moved(sim, p, lead) < 0.0, "a happy person in a kind village would rise")
	sim.state.deeds.rule = -90.0
	t.check(Reckonings.moved(sim, p, lead) >= Reckonings.FOLLOWS, "nobody minds a cruel rule")
	sim.state.deeds.rule = 0.0
	p.mood = 40.0
	var calm := Reckonings.moved(sim, p, lead) # with approval high
	sim.state.government.approval = 20.0
	var sour := Reckonings.moved(sim, p, lead) # and low
	t.check(sour > calm, "low approval changes nothing")
	Feuds.begin(sim, p, lead, "took their bed")
	t.check(Reckonings.moved(sim, p, lead) > sour, "a feud with the leader changes nothing")
	var wife: Person = sim.living()[2] # who was with the victim
	var alone := Reckonings.moved(sim, wife, lead) # before that is known
	wife.kin[wrong(sim).victim] = "partner"
	t.check(Reckonings.moved(sim, wife, lead) > alone, "their partner doesn't mind")


func test_saying_sorry_wears_out(t: SceneTree) -> void:
	var worked := 0 # times it was enough
	for k in 12:
		var sim := haunted(t, 5) # the game
		sim.rng("reckonings").seed = k
		for _j in 5:
			sim.day += 1
			sim.note("deed_sacrifice", sim.living()[3], sim.living()[0])
		worked += int(Reckonings.atone(sim, wrong(sim), "sorry"))
	t.check(worked == 0, "it was enough %d times of 12, though it went on" % worked)
