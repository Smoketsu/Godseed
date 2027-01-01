extends RefCounted
## Tests of the things the player decides. `t` is the test runner, tests/run_tests.gd.


## The scripted player's orders each morning in `sim`: it answers whatever waits, with a different answer from one day to the next. `_bot` is the player.
func play(sim: Sim, _bot: Bot) -> void:
	var matter: Dictionary = sim.state.matters.open # what waits
	if matter.is_empty():
		return
	var options: Array = Matters.list()[matter.key].options # the answers
	var can := range(options.size()).filter(func(k: int) -> bool: return Matters.why_not_choose(sim, matter, options[k]) == "") # those it can give
	sim.command({"do": "decide", "option": can[hash([sim.day, matter.key]) % can.size()]})


## A village in its seventh year with everything a matter can be about: a feud, a couple, a leader, a god with a bad habit, full stores, and a past.
func village(t: SceneTree) -> Sim:
	var sim: Sim = t.flat(8) # the game
	var people := sim.living() # everyone
	for p in people:
		p.age_years = 50
	GodMind.hatch(sim)
	sim.god.habits[GodMind.situation("dig")] = {"value": 0.5, "count": 1, "by": ""}
	for kind in ["turnip", "meal", "stone", "scrap", "cloth"]:
		sim.drop(kind, 300, t.at(3, 3))
	sim.command({"do": "study", "idea": "bows"})
	sim.day = 30
	Feuds.begin(sim, people[0], people[1], "hit them")
	Families.join(sim, people[2], people[3])
	sim.state.government.leader = people[4].id
	sim.note("banished", people[5], null, "stealing")
	sim.leave(people[5])
	sim.note("gift_sent", null, null, Factions.list().sealed.name)
	sim.note("newcomers_refused", null, null, "Two strangers")
	sim._die(people[6], "the cold")
	for way in ["freed", "worked"]:
		sim.state.matters.held.append({"id": sim.new_id(), "name": "Someone " + way, "age": 30, "look": people[0].look, "from": "sealed", "way": way, "day": 30})
	for one in ["kept", "sold"]: # one that is carried, and one that has left the village
		var p: Person = people[0 if one == "kept" else 1] # whose it is
		p.gear.weapon = {"kind": "spear", "wear": 0.0, "heirloom": Heirlooms.name_it(sim, "spear", "raid", {"owner": p.name}, 0, p.id, "For the test")}
	Heirlooms.sold(sim, people[1].gear.weapon.heirloom, "sealed")
	people[1].gear.erase("weapon")
	sim.state.reckonings.wrongs = [{"id": 9999, "kind": "deed_sacrifice", "day": 30, "victim": people[6].id, "name": people[6].name, "by": people[2].id, "settled": "", "tried": -1}]
	sim.state.reckonings.heirs = [{"who": people[7].id, "wrong": 9999, "child": true, "step": 3}]
	sim.state.reckonings.revolt = {"who": people[7].id, "wrong": 9999, "due": 125, "with": [people[1].id, people[3].id], "fight": false, "against": [], "until": 0}
	sim.day = 125
	return sim


## Puts matter `key` before the player in `sim`, a village(); Reckonings says what the ones it brings are about.
static func bring(sim: Sim, key: String) -> bool:
	return Matters.open(sim, key, {"who": sim.people.values()[7].id, "wrong": 9999} if Matters.list()[key].has("called") else {})


func test_every_matter_and_answer_works(t: SceneTree) -> void:
	var list := Matters.list() # every matter
	t.check(list.values().filter(func(info: Dictionary) -> bool: return info.after < Matters.LATE).size() >= 12, "there are too few")
	for key in list:
		t.check(not list[key].options[list[key].silent].has("cost"), "%s costs something if nobody answers" % key)
		for k in list[key].options.size():
			var sim := village(t) # a fresh village
			var where := "%s, answer %d: " % [key, k] # shown with each problem
			if not bring(sim, key):
				t.check(false, where + "it can't come up")
				continue
			var matter: Dictionary = sim.state.matters.open # what came up
			var option: Dictionary = list[key].options[k] # the answer
			var texts := [Matters.words(matter, list[key].text), Matters.words(matter, list[key].name), Matters.words(matter, option.name), Matters.words(matter, option.does), Matters.words(matter, option.said)] # what the player reads
			t.check(texts.all(func(text: String) -> bool: return "{" not in text and text.length() > 3), where + "a name is missing in %s" % [texts])
			t.check(Matters.why_not_choose(sim, matter, option) == "", where + Matters.why_not_choose(sim, matter, option))
			var food := sim.stock("turnip") + sim.stock("meal") # before
			var residents := sim.residents().size() # before
			var folk := Factions.relation(sim, matter.folk) if matter.folk else 0.0 # before
			var cost := Matters.price(sim, option) # what it takes
			sim.command({"do": "decide", "option": k})
			t.check(sim.state.matters.open.is_empty() and sim.tally.get("decided", 0) >= 1, where + "nothing was decided")
			t.check(sim.residents().size() == residents + int(option.effects.has("join") or option.effects.has("return")), where + "%d live here, from %d" % [sim.residents().size(), residents])
			if option.effects.has("folk"):
				t.check(signf(Factions.relation(sim, matter.folk) - folk) == signf(option.effects.folk), where + "the faction doesn't mind")
			if option.get("cost", {}).has("food") or option.get("cost", {}).has("each"):
				t.check(not cost.is_empty() and sim.stock("turnip") + sim.stock("meal") < food, where + "it was free")
			t.check(sim.events.all(func(event: Dictionary) -> bool: return "{" not in event.text), where + "a name is missing in the Chronicle")
			for step in 60:
				sim.step()


func test_answers_change_the_village(t: SceneTree) -> void:
	var sim := village(t) # the game
	var people := sim.people.values() # everyone, ever
	Matters.open(sim, "leader_tired")
	sim.command({"do": "decide", "option": 0})
	t.check(sim.state.government.leader != people[4].id and Government.leader(sim) != null, "the same person leads")
	Matters.open(sim, "feud_side")
	sim.command({"do": "decide", "option": 0})
	t.check(sim._remembers(people[0], "matter_feud_side") and sim._remembers(people[1], "matter_feud_side"), "the two sides don't care")
	Matters.open(sim, "banished_back")
	sim.command({"do": "decide", "option": 0})
	t.check(people[5].here() and people[5].age_years > 53, "they aren't home, or no older")
	t.check(not Matters.open(sim, "banished_child") and not Matters.open(sim, "banished_back"), "they came back twice")
	Matters.open(sim, "wedding")
	sim.command({"do": "decide", "option": 1})
	t.check(not Matters.open(sim, "wedding"), "they marry twice")
	sim.state.raids.next = -1.0
	Matters.open(sim, "worked_back")
	sim.command({"do": "decide", "option": 2})
	t.check(sim.state.raids.next > sim.day and sim.state.raids.from == "sealed", "nobody comes for what they are owed")
	Matters.open(sim, "neighbours_hungry")
	for kind in ["turnip", "meal", "berries"]:
		Factions.take(sim, kind, Factions.spare(sim, kind))
	sim.command({"do": "decide", "option": 0})
	t.check(not sim.state.matters.open.is_empty(), "food nobody has was given away")
	sim.day += Matters.WAIT
	sim.state.matters.due = -1
	Matters.new_day(sim)
	t.check(sim.state.matters.open.is_empty(), "it waits forever")


func test_answers_move_heirlooms(t: SceneTree) -> void:
	for case in [["heirloom_offer", 0], ["heirloom_claim", 0], ["heirloom_claim", 2], ["heirloom_home", 0]]: # [matter, answer]
		var sim := village(t) # a fresh village
		var where := "%s, answer %d: " % case # shown with each problem
		t.check(Matters.open(sim, case[0]), where + "it can't come up")
		var matter: Dictionary = sim.state.matters.open # what came up
		var one: Dictionary = Heirlooms.list(sim)[matter.heirloom] # the heirloom
		sim.command({"do": "decide", "option": case[1]})
		var right: bool = {"heirloom_offer": one.place == matter.folk and sim.stock("cloth") == 330, "heirloom_claim": one.place == "" and (one.owner == matter.whom if case[1] == 0 else one.kept), "heirloom_home": one.place == ""}[case[0]] # whether it went where it should
		t.check(right, where + "%s" % one)
		Heirlooms.new_day(sim)
		t.check(one.place != "gone", where + "it is lost")
	var other := village(t) # one where it is lost before the answer
	Matters.open(other, "heirloom_offer")
	other.people[other.state.matters.open.who].gear.erase("weapon")
	Matters.update(other)
	t.check(other.state.matters.open.is_empty(), "an heirloom nobody has can be sold")


func test_a_prisoner_let_go_is_remembered(t: SceneTree) -> void:
	var sim: Sim = load("res://tests/systems/prisoners.gd").locked(t, "sealed") # a village with a prisoner
	var c: Creature = Prisoners.all(sim)[0] # who it is
	sim.command({"do": "prisoner", "id": c.id, "way": "free"})
	t.check(sim.state.matters.held.size() == 1 and not Matters.open(sim, "freed_back"), "they are forgotten, or back at once")
	sim.day += Matters.AGO + 5
	t.check(Matters.open(sim, "freed_back") and sim.state.matters.open.guest.name == c.name, "somebody else came")
	sim.command({"do": "decide", "option": 0})
	t.check(sim.living().any(func(p: Person) -> bool: return p.name == c.name and p.look == c.more.look), "they don't live here")


func test_matters_come_every_season_in_later_years(t: SceneTree) -> void:
	var sim := village(t) # the game
	var past := 0 # how many went back to something
	sim.day = 0
	for day in range(1, 300):
		sim.day = day
		for p in sim.living(): # nobody starves in this test
			p.hunger = 1.0
		Matters.new_day(sim)
		if day % Sim.DAYS_PER_SEASON == 0:
			Matters.new_season(sim)
		if day == 99:
			t.check(sim.tally.matter >= 8 and sim.tally.matter <= 16, "%d in the first five years" % sim.tally.matter)
	for key in sim.state.matters.used:
		past += 1
	t.check(sim.tally.matter >= 45, "only %d in fifteen years" % sim.tally.matter)
	t.check(past >= 4, "only %d go back to anything" % past)


func test_a_matter_ends_with_who_it_is_about(t: SceneTree) -> void:
	var sim := village(t) # the game
	Matters.open(sim, "feud_fight")
	sim.leave(sim.people[sim.state.matters.open.who])
	Matters.update(sim)
	t.check(sim.state.matters.open.is_empty() and Matters.alerts(sim).is_empty(), "it is still there")


func test_the_page_gives_the_answer(t: SceneTree) -> void:
	var sim := village(t) # the game
	var page: GDScript = load("res://ui/pages/matters.gd") # the page
	var box := VBoxContainer.new() # where it is drawn
	var given: Array = [] # orders the page gave
	t.root.add_child(box)
	Matters.open(sim, "wedding")
	Factions.take(sim, "meal", Factions.spare(sim, "meal"))
	Factions.take(sim, "turnip", Factions.spare(sim, "turnip"))
	page.fill(box, sim, func(order: Dictionary) -> void: given.append(order))
	var buttons := box.find_children("*", "Button", true, false) # one for each answer
	t.check(buttons.size() == 3 and buttons[0].disabled and not buttons[1].disabled, "a feast without food can be chosen")
	buttons[1].pressed.emit()
	t.check(given == [{"do": "decide", "option": 1}] and page.status(sim)[1], "the page gave %s" % [given])
	box.queue_free()
