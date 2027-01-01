class_name Matters
extends RefCounted
## Things the player has to decide: about one a season from the second year, and one every season from the sixth. data/more/matters.json holds them.
## They are put together from what the village has: its feuds, its leader, its god, its neighbours. From the sixth year most pick up something that
## happened before, such as a prisoner who was let go. Whoever comes from outside is made up as a newcomer is.
##
## A matter there has name, about (who it needs, see cast()), after (years that must have passed), text, options and silent (the option that
## stands if nobody answers, which costs nothing), and called (true for one that only comes when Reckonings brings it). An option has name, does, said and maybe
##   cost     item -> pieces, "food" -> worth of food in value points, "each" -> the same for each person living here
##   effects  each done by _do():
##     mood [[group, words, points, days], ...], where a later entry takes the place of an earlier one for the same person
##     rule, approval, trust, faith, god_opinion    points added; trust is a share, and god_opinion is that of `who`
##     folk, other, worst, folk_KEY                 relation points with those factions; worst is whoever hates the village most
##     hurt [[role, kind of wound, size, cause], ...], sick_guest (an illness), habit (1 to praise, -1 to scold)
##     heirloom_sold, heirloom_given (to `whom`), heirloom_kept (in the store), heirloom_home (comes back from the faction that has it)
##     atone (a way to answer an old wrong), revolt ("talk", "lead" or "blood"): see Reckonings
##     end_feud (what ended it), step_down, wed, join (the guest stays), return (the one who left is back), raid
##     and those of Happenings.do_effect()
##   chance   [share, effects, said, other effects, other said]: the first pair that often, else the second
##
## sim.state.matters holds
##   due    day the next one comes, -1 for none this season
##   open   the one waiting for an answer, or empty: key, until (day it lapses), who, whom (person IDs, or 0), folk, other (factions, or ""),
##          habit (a situation, see GodMind), heirloom (its ID, or 0), wrong (the ID of an old wrong, or 0), guest (someone from outside as plain data, or empty), past (ID of the event or person it goes back to, or 0)
##          and words (what fills the text)
##   last   keys of the last REST, which don't come again yet
##   used   IDs of the past events and prisoners already picked up, each of which comes back once
##   held   prisoners who left alive: id, name, age, look, from (faction), way ("freed" or "worked") and day
## Person.more.matters holds wed, true once they have had their wedding.
## In every function here `sim` is the game and `matter` is the open one.

## Days the player has to answer. Unit: days.
const WAIT := 2
## Matters that must pass before one can come again. Unit: matters.
const REST := 8
## Years after which something comes up every season, and the past comes back. Unit: years.
const LATE := 5
## Chance that it is something from the past then, if there is anything. Unit: share.
const PAST := 0.6
## How long ago that must have been. Unit: days.
const AGO := 30
## Opinion of `about` "folk" below which they don't come to talk. Unit: relation points.
const TALKS := -50.0


## Nothing to decide yet.
static func start(_sim: Sim) -> Dictionary:
	return {"due": -1, "open": {}, "last": [], "used": [], "held": []}


## Every matter, key -> what it is.
static func list() -> Dictionary:
	return Data.more.matters.own.matters


## Decides whether something comes up this season, and on which day.
static func new_season(sim: Sim) -> void:
	var stream := sim.rng("matters") # random numbers for matters
	var comes: bool = stream.randf() < (1.0 if sim.day >= LATE * Sim.DAYS_PER_YEAR and sim.tune.matter_rate > 0.0 else sim.tune.matter_rate) # whether anything does
	sim.state.matters.due = sim.day + stream.randi_range(1, Sim.DAYS_PER_SEASON - WAIT) if comes and sim.day >= Sim.DAYS_PER_YEAR else -1


## Brings the matter that is due, and settles one that nobody answered.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.matters # shorthand
	if not mine.open.is_empty() and sim.day >= mine.open.until:
		decide(sim, list()[mine.open.key].silent)
	if sim.day == mine.due and mine.open.is_empty():
		mine.due = -1
		bring(sim)


## Something comes up: one of the matters that have who they need, more likely one from the past in later years.
static func bring(sim: Sim) -> void:
	var stream := sim.rng("matters") # random numbers for matters
	var keys := Founding.shuffled(stream, list().keys()).filter(func(key: String) -> bool: return not list()[key].has("called") and key not in sim.state.matters.last and sim.day >= list()[key].after * Sim.DAYS_PER_YEAR) # what may come
	var old := keys.filter(func(key: String) -> bool: return list()[key].after >= LATE) # those from the past
	var fresh := keys.filter(func(key: String) -> bool: return key not in old) # the others
	for key in (old + fresh if stream.randf() < PAST else fresh + old):
		if open(sim, key):
			return


## Puts matter `key` before the player. Returns false if the village has nobody it could be about. Reckonings says with `given` who remembers which wrong.
static func open(sim: Sim, key: String, given: Dictionary = {}) -> bool:
	var matter := cast(sim, list()[key].about, given) # who it is about
	if matter.is_empty():
		return false
	if "{who}" not in str(list()[key]): # it isn't about them
		matter.who = 0
	matter.key = key
	matter.until = sim.day + WAIT
	sim.state.matters.open = matter
	sim.state.matters.last = (sim.state.matters.last + [key]).slice(-REST)
	if matter.past:
		sim.state.matters.used.append(matter.past)
	sim.note("matter", sim.people.get(matter.who), sim.people.get(matter.whom), words(matter, list()[key].text))
	return true


## `text` with the names of `matter` filled in.
static func words(matter: Dictionary, text: String) -> String:
	var out := text.format(matter.words) # with the names
	return out.left(1).to_upper() + out.substr(1)


## One of `from`, chosen by chance, or null if it is empty.
static func _any(sim: Sim, from: Array) -> Variant:
	return null if from.is_empty() else from[sim.rng("matters").randi() % from.size()]


## Finds who a matter can be about now, or returns empty. `about` is
##   anyone, leader, god                  a grown person; the leader; a grown person, once the god has hatched
##   feud, couple                         the two who began a feud; two partners who have had no wedding
##   habit                                a bad habit of the god, and whoever likes it least
##   heirloom, heirloom_claim             whoever carries an heirloom, and a faction; the same, and someone else who might
##   heirloom_lost                        a grown person, and the faction that has an heirloom of the village's
##   stranger, runaway                    someone from outside; the same, from one of the factions
##   old_wrong, revolt                    whoever remembers an old wrong, and whoever did it; whoever leads a revolt: both come from Reckonings, in `given`
##   folk, folks, god_folk                a faction that still talks to the village; two of them; one, once the god has hatched
##   freed, worked, banished, banished_child, gift, refused, grave    someone or something from the past, at least AGO days old
static func cast(sim: Sim, about: String, given: Dictionary = {}) -> Dictionary:
	var out := {"who": 0, "whom": 0, "folk": "", "other": "", "habit": "", "heirloom": 0, "wrong": 0, "guest": {}, "past": 0, "words": {}} # the matter
	var who: Person = null # the first person
	var whom: Person = null # the second
	var guest: Person = null # whoever comes from outside
	var past: Person = null # whoever left or died
	var event := {} # what it goes back to
	var folks := Factions.list().keys().filter(func(key: String) -> bool: return Factions.relation(sim, key) > TALKS) # factions that talk to the village
	match about:
		"anyone":
			who = _any(sim, Government.adults(sim))
		"leader":
			who = Government.leader(sim)
		"god", "god_folk":
			who = _any(sim, Government.adults(sim)) if sim.god else null
		"habit":
			var bad: Array = Data.god.acts.keys().filter(func(act: String) -> bool: return Data.god.acts[act].has("naughty") and sim.god and sim.god.habits.get(GodMind.situation(act), {"value": 0.0}).value > 0.05) # what it does and shouldn't
			if not bad.is_empty():
				var act: String = _any(sim, bad) # the one that is too much
				out.habit = GodMind.situation(act)
				out.words.habit = "%s %s" % [sim.god.name, Data.god.acts[act].name.left(1).to_lower() + Data.god.acts[act].name.substr(1)]
				who = Government.adults(sim).reduce(func(a: Person, b: Person) -> Person: return b if a == null or b.god_opinion < a.god_opinion else a, null)
		"feud":
			var feud: Variant = _any(sim, sim.state.feuds.list.filter(func(one: Dictionary) -> bool: return one.from.all(func(id: int) -> bool: return sim.people[id].here() and sim.people[id].age_years >= Government.ADULT))) # one whose two are here
			if feud:
				who = sim.people[feud.from[0]]
				whom = sim.people[feud.from[1]]
		"couple":
			who = _any(sim, sim.living().filter(func(p: Person) -> bool: return Families.partner(sim, p) != null and Families.partner(sim, p).here() and not p.more.get("matters", {}).get("wed", false)))
			whom = Families.partner(sim, who) if who else null
		"heirloom", "heirloom_claim", "heirloom_lost":
			var lost := about == "heirloom_lost" # whether it is one that is far away
			var id: Variant = _any(sim, Heirlooms.list(sim).keys().filter(func(one: int) -> bool: return Factions.list().has(Heirlooms.list(sim)[one].place) if lost else _carried(sim, one))) # which one
			if id:
				var one: Dictionary = Heirlooms.list(sim)[id] # its entry
				out.heirloom = id
				out.words.thing = one.name
				who = _any(sim, Government.adults(sim)) if lost else sim.people[one.owner]
				if lost:
					out.folk = one.place
				elif about == "heirloom_claim":
					whom = _any(sim, Government.adults(sim).filter(func(p: Person) -> bool: return p != who and Heirlooms._free(sim, p, Data.items[one.kind].slot)))
					if whom == null:
						return {}
		"old_wrong", "revolt":
			var wrong := Reckonings.wrong_of(sim, given.get("wrong", 0)) # what they remember
			if not wrong.is_empty():
				who = sim.people[given.who]
				out.wrong = wrong.id
				var by: Person = sim.people.get(wrong.by) # whoever did it
				whom = by if about == "old_wrong" and by and by.here() else null
				out.words = {"past": wrong.name, "done": Data.more.reckonings.own.kinds[wrong.kind], "year": Reckonings.year(wrong), "count": sim.state.reckonings.revolt.get("with", []).size()}
				if whom == null:
					out.words.whom = "whoever did it"
		"folk", "folks", "stranger", "runaway":
			who = _any(sim, Government.adults(sim))
		"freed", "worked":
			var back: Variant = _any(sim, sim.state.matters.held.filter(func(one: Dictionary) -> bool: return one.way == about and one.from and one.day <= sim.day - AGO and one.id not in sim.state.matters.used)) # who comes
			if back:
				who = _any(sim, Government.adults(sim))
				guest = Founding.newcomer(sim)
				guest.name = back.name
				@warning_ignore("integer_division")
				guest.age_years = back.age + (sim.day - back.day) / Sim.DAYS_PER_YEAR
				guest.look = back.look
				guest.bio = Data.more.matters.own.bio
				out.folk = back.from
				out.past = back.id
				event = back
		"banished", "banished_child":
			event = _before(sim, ["banished", "left_unhappy"], func(one: Dictionary) -> bool: return sim.people[one.who].gone and sim.people[one.who].alive and (about == "banished" or sim.people[one.who].age_years >= 38))
			who = _any(sim, Government.adults(sim)) if event else null
			if who:
				past = sim.people[event.who]
				out.words.wrong = Data.more.matters.own.wrongs[event.kind]
				if about == "banished_child":
					guest = Founding.newcomer(sim)
					guest.age_years = mini(guest.age_years, clampi(past.age_years - 18, 18, 26))
					guest.look.skin = past.look.skin
					guest.kin[past.id] = "child"
		"gift":
			event = _before(sim, ["gift_sent"], func(one: Dictionary) -> bool: return Factions.list().values().any(func(faction: Dictionary) -> bool: return faction.name == one.what))
			who = _any(sim, Government.adults(sim)) if event else null
			if who:
				out.folk = Factions.list().keys().filter(func(key: String) -> bool: return Factions.list()[key].name == event.what)[0]
		"refused":
			event = _before(sim, ["newcomers_refused"], func(_one: Dictionary) -> bool: return true)
			who = _any(sim, Government.adults(sim)) if event else null
			if who:
				out.words.past = event.what
				guest = Founding.newcomer(sim)
				guest.age_years = 18
		"grave":
			event = _before(sim, ["death"], func(one: Dictionary) -> bool: return sim.people[one.who].age_years >= Government.ADULT)
			who = _any(sim, Government.adults(sim)) if event else null
			if who:
				past = sim.people[event.who]
				guest = Founding.newcomer(sim)
				guest.kin[past.id] = "cousin"
				out.words.how = event.what
	if who == null:
		return {}
	if about in ["folk", "folks", "god_folk", "runaway", "heirloom"]:
		if folks.size() < (2 if about == "folks" else 1):
			return {}
		folks = Founding.shuffled(sim.rng("matters"), folks)
		out.folk = folks[0]
		out.other = folks[1] if about == "folks" else ""
	if about in ["stranger", "runaway"]:
		guest = Founding.newcomer(sim)
	if event:
		@warning_ignore("integer_division")
		out.words.year = event.day / Sim.DAYS_PER_YEAR + 1
		out.past = event.id
	if past:
		out.words.past = past.name
	for pair in [["folk", out.folk], ["other", out.other]]:
		if pair[1]:
			out.words[pair[0]] = Factions.list()[pair[1]].name
	if guest:
		guest.hunger = 0.5
		out.guest = guest.to_dict()
		out.words.guest = guest.name
	out.who = who.id
	out.whom = whom.id if whom else 0
	out.words.merge({"who": who.name, "whom": whom.name if whom else "", "god": sim.god.name if sim.god else "the egg"})
	return out


## An event of one of `kinds`, at least AGO days old, that passes `test` (event -> bool) and hasn't come back yet, or empty.
static func _before(sim: Sim, kinds: Array, test: Callable) -> Dictionary:
	var found: Variant = _any(sim, sim.events.filter(func(one: Dictionary) -> bool: return one.kind in kinds and one.day <= sim.day - AGO and one.id not in sim.state.matters.used and test.call(one))) # one of them
	return found if found else {}


## True if whoever owns heirloom `id` is here and carries it.
static func _carried(sim: Sim, id: int) -> bool:
	var one: Dictionary = Heirlooms.list(sim)[id] # its entry
	var p: Person = sim.people.get(one.owner) # whose it is
	return p != null and p.here() and p.gear.get(Data.items[one.kind].slot, {}).get("heirloom", 0) == id


## True while everyone `matter` is about is still here, and the heirloom it is about is where it was.
static func _stands(sim: Sim, matter: Dictionary) -> bool:
	var id: int = matter.get("heirloom", 0) # none in a save from before heirlooms
	if id and not (Heirlooms.list(sim)[id].place == matter.folk if list()[matter.key].about == "heirloom_lost" else _carried(sim, id) and Heirlooms.list(sim)[id].owner == matter.who):
		return false
	if matter.get("wrong", 0) and Reckonings.wrong_of(sim, matter.wrong).get("settled", "over") != "":
		return false
	return [matter.who, matter.whom].all(func(id: int) -> bool: return id == 0 or sim.people[id].here())


## A matter lapses once someone it is about has died, left or gone on a trip, or its heirloom is elsewhere.
static func update(sim: Sim) -> void:
	var matter: Dictionary = sim.state.matters.open # shorthand
	if not matter.is_empty() and not _stands(sim, matter):
		sim.state.matters.open = {}


## What `option` of a matter costs now, as [item, pieces] pairs, or empty if the village hasn't got it.
static func price(sim: Sim, option: Dictionary) -> Array:
	var cost: Dictionary = option.get("cost", {}) # what it takes
	var food: float = cost.get("food", 0) + cost.get("each", 0) * sim.living().size() # worth of food
	var out := Factions.parcel(sim, food) if food else [] # what is paid
	if food and out.is_empty():
		return []
	for kind in cost:
		if kind not in ["food", "each"]:
			if Factions.spare(sim, kind) < int(cost[kind]):
				return []
			out.append([kind, int(cost[kind])])
	return out


## Why `option` of `matter` can't be chosen, or "".
static func why_not_choose(sim: Sim, matter: Dictionary, option: Dictionary) -> String:
	if option.has("cost") and price(sim, option).is_empty():
		var items: Array = option.cost.keys().filter(func(kind: String) -> bool: return kind not in ["food", "each"]) # what it takes beside food
		return "There isn't enough food to spare" if items.is_empty() else "It takes %s" % " and ".join(items.map(func(kind: String) -> String: return Factions.goods([kind, int(option.cost[kind])])))
	if (option.effects.has("join") or option.effects.has("return")) and sim.residents().size() >= Migrants.FULL:
		return "There is no room for %s here" % matter.words.get("guest", matter.words.get("past", ""))
	if option.effects.has("atone"):
		return Reckonings.why_not(sim, Reckonings.wrong_of(sim, matter.wrong), option.effects.atone)
	return ""


## The player's answer: {"do": "decide", "option": its place in the list}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "decide":
		return false
	var matter: Dictionary = sim.state.matters.open # shorthand
	if not matter.is_empty() and order.option in range(list()[matter.key].options.size()) and why_not_choose(sim, matter, list()[matter.key].options[order.option]) == "":
		decide(sim, order.option)
	return true


## The open matter ends with option number `k`: it is paid for, and everything it says happens.
static func decide(sim: Sim, k: int) -> void:
	var matter: Dictionary = sim.state.matters.open # shorthand
	var option: Dictionary = list()[matter.key].options[k] # what was chosen
	sim.state.matters.open = {}
	if not _stands(sim, matter):
		return
	for pair in price(sim, option):
		Factions.take(sim, pair[0], pair[1])
	_tell(sim, matter, option.said)
	var why := "%s: %s" % [words(matter, list()[matter.key].name), words(matter, option.name)] # for the record of the village's rule
	for effect in option.effects:
		_do(sim, matter, effect, option.effects[effect], why)
	if option.has("chance"):
		var at := 1 if sim.rng("matters").randf() < option.chance[0] else 3 # which of the two ways it goes
		_tell(sim, matter, option.chance[at + 1])
		for effect in option.chance[at]:
			_do(sim, matter, effect, option.chance[at][effect], why)


## Records `text` about `matter` in the Chronicle.
static func _tell(sim: Sim, matter: Dictionary, text: String) -> void:
	sim.note("decided", sim.people.get(matter.who), sim.people.get(matter.whom), words(matter, text))


## The people `group` of `matter` means: "all", "who", "whom", or "side_who" and "side_whom", their sides of the feud.
static func _group(sim: Sim, matter: Dictionary, group: String) -> Array:
	if group == "all":
		return sim.living()
	var p: Person = sim.people[matter[group.trim_prefix("side_")]] # the one it is named after
	if not group.begins_with("side_"):
		return [p]
	var feud := Feuds.between(sim, sim.people[matter.who], sim.people[matter.whom]) # the feud
	return [] if feud.is_empty() else Feuds._here(sim, feud.a if p.id in feud.a else feud.b)


## Carries out `effect` of `matter`, with `size` as described at the top. `why` says what was decided.
static func _do(sim: Sim, matter: Dictionary, effect: String, size: Variant, why: String) -> void:
	var who: Person = sim.people.get(matter.who) # the first person
	match effect:
		"mood":
			for one in size:
				for p in _group(sim, matter, one[0]):
					p.remember("matter_" + matter.key, words(matter, one[1]), one[2], sim.tick + sim.ticks(one[3]))
		"rule":
			Deeds.add_rule(sim, size, why)
		"approval":
			sim.state.government.approval = clampf(sim.state.government.approval + size, 0.0, 100.0)
		"faith":
			Worship.add(sim, size, 0.0)
		"trust":
			if sim.god:
				GodMind.trusts(sim.god, size, "what was decided about it")
		"god_opinion":
			GodMind.feels(who, int(size), "it was let off")
		"habit":
			if sim.god:
				GodMind.lesson(sim, sim.god, matter.habit, size, 1.0, "you")
		"folk", "other":
			Factions.please(sim, matter[effect], size)
		"folk_oath", "folk_husbandry", "folk_sealed", "folk_lambent":
			Factions.please(sim, effect.trim_prefix("folk_"), size)
		"worst":
			var least: Array = Factions.list().keys() # factions, the angriest first
			least.sort_custom(func(a: String, b: String) -> bool: return Factions.relation(sim, a) < Factions.relation(sim, b))
			Factions.please(sim, least[0], size)
		"hurt":
			for one in size:
				Body.hurt(sim, sim.people[matter[one[0]]], one[1], Body.pick_part(sim, ["arms", "torso", "hands"]), one[2], words(matter, one[3]).left(1).to_lower() + words(matter, one[3]).substr(1))
		"end_feud":
			var feud := Feuds.between(sim, who, sim.people[matter.whom]) # the feud
			if not feud.is_empty():
				Feuds.end(sim, feud, size)
		"step_down":
			var others := Government.adults(sim).filter(func(p: Person) -> bool: return p != who) # who could lead
			if not others.is_empty():
				var liked := func(p: Person) -> int: return others.reduce(func(sum: int, q: Person) -> int: return sum + q.opinion.get(p.id, 0), 0) # what the others think of someone, added up
				var next: Person = others.reduce(func(a: Person, b: Person) -> Person: return b if liked.call(b) > liked.call(a) else a) # who they like most
				sim.state.government.leader = next.id
				sim.note("leader_chosen", next)
		"wed":
			who.more.matters = {"wed": true}
			sim.people[matter.whom].more.matters = {"wed": true}
		"heirloom_sold", "heirloom_given":
			var one: Dictionary = Heirlooms.list(sim)[matter.heirloom] # its entry
			var slot: String = Data.items[one.kind].slot # where they carry it
			var gear: Dictionary = who.gear[slot] # the thing itself
			who.gear.erase(slot)
			if effect == "heirloom_sold":
				Heirlooms.sold(sim, matter.heirloom, matter.folk)
			else:
				var whom: Person = sim.people[matter.whom] # who has it now
				Craft.leave(sim, who, gear)
				one.owner = whom.id
				one.owners.append(whom.id)
				Heirlooms.tell(sim, matter.heirloom, "The village took it from %s and gave it to %s" % [who.name, whom.name])
				sim.note("heirloom_passed", whom, null, one.name)
		"atone":
			Reckonings.atone(sim, Reckonings.wrong_of(sim, matter.wrong), size, matter.who)
		"revolt":
			Reckonings.answer(sim, size)
		"heirloom_kept":
			Heirlooms.command(sim, {"do": "heirloom", "id": matter.heirloom, "kept": true})
		"heirloom_home":
			Factions.bring(sim, Heirlooms._key(Heirlooms.list(sim)[matter.heirloom], matter.heirloom), 1, Migrants.edge(sim))
		"join":
			var p := Person.new() # whoever stays
			p.from_dict(matter.guest)
			for job in Data.jobs: # jobs newer than the save they waited in
				p.priorities[job] = p.priorities.get(job, 3)
			sim.add_person(p, Migrants.edge(sim))
			for id in p.kin:
				sim.people[id].kin[p.id] = "parent" if p.kin[id] == "child" else p.kin[id]
			sim.note("joined", p)
		"sick_guest":
			Body.sicken(sim, sim.people[matter.guest.id], size)
		"return":
			var event: Dictionary = sim.events.filter(func(one: Dictionary) -> bool: return one.id == matter.past)[0] # when they left
			var p: Person = sim.people[event.who] # who is back
			p.gone = false
			@warning_ignore("integer_division")
			p.age_years += (sim.day - event.day) / Sim.DAYS_PER_YEAR
			p.hunger = 0.5
			p.rest = 0.6
			p.warmth = 1.0
			var old: Person = sim.people.get(Families.mine(p).partner) # who they were with
			if old and Families.mine(old).partner != p.id: # and who has somebody else now
				Families.mine(p).partner = 0
				p.kin.erase(old.id)
				old.kin.erase(p.id)
			for q in sim.residents(): # they may never have met
				if q != p:
					p.opinion[q.id] = p.opinion.get(q.id, 0)
					q.opinion[p.id] = q.opinion.get(p.id, 0)
			sim.come_back(p, Migrants.edge(sim))
			sim.note("joined", p)
		"raid":
			var raids: Dictionary = sim.state.raids # shorthand
			if raids.next < 0.0:
				raids.merge({"next": sim.day + 1.45, "want": "food", "from": matter.folk, "seen": false}, true)
		_:
			Happenings.do_effect(sim, effect, size)


## Remembers prisoners who leave alive, so that they can come back. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	var c: Creature = sim.creatures.get(event.who) # who it happened to
	if c == null or not c.more.has("prisoner") or not sim.state.has("matters"):
		return
	if event.kind == "made_to_work":
		c.more.matters = true
	elif event.kind == "freed" or (event.kind in ["prisoner_fled", "ransomed"] and c.more.has("matters")):
		sim.state.matters.held.append({"id": c.id, "name": c.name, "age": c.more.prisoner.age, "look": c.more.look, "from": c.more.prisoner.from, "way": "worked" if c.more.has("matters") else "freed", "day": sim.day})


## Tells the player that something waits for an answer.
static func alerts(sim: Sim) -> Array:
	var matter: Dictionary = sim.state.matters.open # shorthand
	if matter.is_empty():
		return []
	return ["To decide by the end of %s: %s" % ["today" if matter.until - sim.day <= 1 else "tomorrow", words(matter, list()[matter.key].name)]]
