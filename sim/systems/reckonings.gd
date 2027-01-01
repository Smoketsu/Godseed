class_name Reckonings
extends RefCounted
## Old acts come back. The children of someone who was killed, maimed or sent away, and the children who watched, grow up knowing. Once they are
## ADULT they ask for the truth, a season later they stay away from the shrine, and from the season after that they look for others for a revolt. If too
## few would follow them for a year, they leave. If they die first, someone who would have followed them takes it up.
## Grandchildren remember more faintly: they ask, and may follow someone else. The village can say sorry, raise a memorial or hold a trial, which ends it, or frighten them, which only delays it.
## A revolt is talked about for a season before it comes, and ends in talk, in a new leader or in blood. Nobody under ADULT takes part in any of it.
## It adds its warnings and lines to the Customs page.
##
## sim.state.reckonings holds
##   wrongs  what was done: id, kind (the event, or "revolt"), day, victim (person ID), name (of the victim), by (person ID of whoever did it, or 0),
##           settled ("" or what ended it, a key of "ends") and tried (day someone last said sorry, -1 for never)
##   heirs   who remembers: who (person ID), wrong (its id), child (true for a child of the victim, false for others), grand (true for a grandchild;
##           not there in older saves), after (only for someone who took it up when another died: that one's name), waits (seasons they have looked for others) and step: 0 not yet grown or silent, 1 has asked, 2 stays away from
##           the shrine and looks for others, 3 has gathered them. A grandchild only asks, and follows others.
##   revolt  the one that is brewing or being fought, or empty: who (person ID), wrong, due (day it comes), with (IDs of those who would follow),
##           fight (true once it came to blows), against (IDs of those who stand in their way), until (tick by which the fight is over)
##   fallen  who fought in the last fight, as IDs, and day; empty before the first
## In every function here `sim` is the game, `p` is a person, `wrong`, `heir` and `revolt` are entries as above.

## Age from which someone asks, follows or fights. Unit: years. Never lower it.
const ADULT := 16
## Days after the act before anyone speaks of it. Unit: days.
const SILENT := 10
## Dread at which nobody dares to. Unit: dread points.
const FEAR := 25.0
## Dread from frightening them. Unit: dread points.
const FRIGHT := 50.0
## Rule lost by it. Unit: rule points.
const CRUEL := -5.0
## Rule gained by telling the truth. Unit: rule points.
const HONEST := 2.0
## Approval that telling the truth, or a trial, costs. Unit: points.
const ADMITS := -3.0
## Chance that saying sorry is enough, with a leader of middling speech. Unit: share.
const SORRY := 0.6
## What each level of the leader's speech above or below 5 adds to it. Unit: share.
const SPEECH := 0.04
## How long before someone can say sorry for the same thing again. Unit: days.
const AGAIN := Sim.DAYS_PER_YEAR
## How much less often saying sorry is enough for each time the village has done the same again since. Unit: share.
const HOLLOW := 0.2
## Stone for a memorial. Unit: pieces.
const STONE := 30
## How long whoever stands trial is shut away. Unit: days.
const SHUT := 3.0
## How long a revolt brews. Unit: days.
const BREWS := Sim.DAYS_PER_SEASON
## Fewest people who make a revolt, with whoever leads it. Unit: people.
const CROWD := 3
## Share of the adults it takes, if that is more. Unit: share.
const MANY := 0.2
## How far someone must be moved to follow. Unit: share.
const FOLLOWS := 0.2
## What remembering an old wrong oneself adds to it, and having seen a dark act within the last half year. Unit: share.
const HEIRS := 0.4
## See HEIRS. Unit: share.
const SAW := 0.2
## What it adds to be a grandchild of a victim, close family of one, or at feud with the leader. Unit: share.
const FAINT := 0.2
## See FAINT. Unit: share.
const FAMILY := 0.4
## See FAINT. Unit: share.
const FEUD := 0.4
## What approval near 0 adds for someone unhappy, and less the nearer it is to 50. Unit: share.
const SOUR := 0.5
## How much the village's rule at its worst adds, and at its best takes away. Unit: share.
const RULED := 0.5
## Seasons someone looks for others before they leave. Unit: seasons.
const PATIENT := 4
## Longest that a fight lasts. Unit: days.
const FIGHT := 0.2
## Health below which someone gives up in it. Unit: share.
const YIELDS := 0.6
## Share of a side still standing below which it has lost. Unit: share.
const BROKEN := 0.5
## Dread and rule from putting a revolt down. Unit: dread points, rule points.
const CRUSHED := 30.0
## See CRUSHED. Unit: rule points.
const BLOODY := -10.0
## Days within which a death counts as caused by the fight. Unit: days.
const WOUNDED := 2
## How long a wrong is kept once nobody here remembers it or it was settled. Unit: days.
const KEPT := Sim.DAYS_PER_YEAR * 2
## Mood of someone whose wrong was settled, and for how long. Unit: mood points, days.
const RELIEF := 8.0
## See RELIEF. Unit: days.
const RELIEF_DAYS := 6.0


## Nothing has been done yet.
static func start(_sim: Sim) -> Dictionary:
	return {"wrongs": [], "heirs": [], "revolt": {}, "fallen": {}}


## The wrong with ID `id`, or empty.
static func wrong_of(sim: Sim, id: int) -> Dictionary:
	for wrong in sim.state.reckonings.wrongs:
		if wrong.id == id:
			return wrong
	return {}


## `wrong` in words that follow "because of", such as "what happened to Ann (Year 2, spring, day 3)".
static func words(wrong: Dictionary) -> String:
	return "what happened to %s in year %d" % [wrong.name, year(wrong)]


## The year of `wrong`, counted from 1.
static func year(wrong: Dictionary) -> int:
	@warning_ignore("integer_division")
	return wrong.day / Sim.DAYS_PER_YEAR + 1


## Those who remember `wrong` and live here.
static func heirs(sim: Sim, wrong: Dictionary) -> Array:
	return sim.state.reckonings.heirs.filter(func(heir: Dictionary) -> bool: return heir.wrong == wrong.id and sim.people[heir.who].alive and not sim.people[heir.who].gone)


## The entry that weighs most on `p`: one of a wrong that isn't settled, or empty.
static func burden(sim: Sim, p: Person) -> Dictionary:
	var best := {} # the furthest along so far
	for heir in sim.state.get("reckonings", {"heirs": []}).heirs:
		if heir.who == p.id and wrong_of(sim, heir.wrong).settled == "" and (best.is_empty() or heir.step > best.step):
			best = heir
	return best


## Something of kind `kind`, a key of "kinds", was done to `victim` by `by`, who may be null. `saw` has the IDs of those who watched. It is kept if a child will remember it.
static func _keep(sim: Sim, kind: String, victim: Person, by: Person, saw: Array) -> void:
	var mine: Dictionary = sim.state.reckonings # shorthand
	var id := sim.new_id() # the new entry's
	var found: Array = [] # those who will remember
	for p in sim.residents():
		if p == by: # they know well enough
			continue
		var child: bool = p != victim and p.kin.get(victim.id, "") == "child" # whether it was their parent
		var grand := not child and _grandchild(sim, p, victim.id) # whether it was a grandparent
		if child or grand or (p != victim and p.age_years < ADULT and p.id in saw and kind != "banished"):
			found.append({"who": p.id, "wrong": id, "child": child, "grand": grand, "waits": 0, "step": 0})
	if not found.is_empty():
		mine.wrongs.append({"id": id, "kind": kind, "day": sim.day, "victim": victim.id, "name": victim.name, "by": by.id if by else 0, "settled": "", "tried": -1})
		mine.heirs.append_array(found)


## True if `p` is a grandchild of person `id`.
static func _grandchild(sim: Sim, p: Person, id: int) -> bool:
	return p.kin.keys().any(func(parent: int) -> bool: return p.kin[parent] == "child" and sim.people.has(parent) and sim.people[parent].kin.get(id, "") == "child")


## `p` has died after asking for the truth: whoever would follow them and is moved most takes it up where they left it, and the revolt too if it was theirs.
static func _pass_on(sim: Sim, p: Person) -> void:
	var mine: Dictionary = sim.state.reckonings # shorthand
	var old := burden(sim, p) # what they wanted answered
	if old.is_empty() or old.step < 1 or old.get("grand", false) or mine.revolt.get("fight", false):
		return
	var lead := Government.leader(sim) # whom it is against
	var next: Person = null # who takes it up
	for q in followers(sim, p, wrong_of(sim, old.wrong)):
		if (next == null or moved(sim, q, lead) > moved(sim, next, lead)) and burden(sim, q).get("step", 0) == 0:
			next = q
	if next == null:
		return
	mine.heirs.append({"who": next.id, "wrong": old.wrong, "child": false, "after": p.name, "waits": 0, "step": old.step})
	if mine.revolt.get("who", 0) == p.id:
		mine.revolt.who = next.id
	sim.note("reckoning_passed", next, p, words(wrong_of(sim, old.wrong)))


## Dark acts, banishing and deaths in a revolt are remembered, and a child born after its parent or grandparent was wronged hears of it. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if not sim.state.has("reckonings"):
		return
	var mine: Dictionary = sim.state.reckonings # shorthand
	var who := sim.being(event.who) if event.who else null # who it happened to
	if who == null or not Vats.felt(sim, who): # nobody minds what is done to a vatborn, until one says a name
		return
	if event.kind == "death":
		if not mine.fallen.is_empty() and who.id in mine.fallen.ids and sim.day - mine.fallen.day <= WOUNDED:
			_keep(sim, "revolt", who, null, [])
		_pass_on(sim, who)
	elif event.kind == "born":
		for wrong in mine.wrongs:
			var child: bool = who.kin.get(wrong.victim, "") == "child" # whether it was their parent
			if wrong.settled == "" and (child or _grandchild(sim, who, wrong.victim)):
				mine.heirs.append({"who": who.id, "wrong": wrong.id, "child": child, "grand": not child, "waits": 0, "step": 0})
	elif Data.more.reckonings.own.kinds.has(event.kind):
		_keep(sim, event.kind, who, sim.people.get(event.whom), event.saw)


## Each season those who are grown take the next step, unless they are afraid or lead the village, and what nobody remembers is forgotten.
static func new_season(sim: Sim) -> void:
	var mine: Dictionary = sim.state.reckonings # shorthand
	mine.wrongs = mine.wrongs.filter(func(wrong: Dictionary) -> bool: return sim.day - wrong.day < KEPT or (wrong.settled == "" and not heirs(sim, wrong).is_empty()))
	mine.heirs = mine.heirs.filter(func(heir: Dictionary) -> bool: return not wrong_of(sim, heir.wrong).is_empty() and sim.people[heir.who].alive and not sim.people[heir.who].gone)
	if Deeds.dread(sim) >= FEAR:
		return
	for heir in mine.heirs.duplicate():
		var p: Person = sim.people[heir.who] # who remembers
		var wrong := wrong_of(sim, heir.wrong) # what
		if p.here() and p != Government.leader(sim) and p.age_years >= ADULT and wrong.settled == "" and sim.day - wrong.day >= SILENT and burden(sim, p) == heir:
			_step(sim, p, heir, wrong)


## `p` takes the next step over `wrong`.
static func _step(sim: Sim, p: Person, heir: Dictionary, wrong: Dictionary) -> void:
	match heir.step:
		0:
			if not sim.state.matters.open.is_empty(): # the player has something else to decide; next season, then
				return
			heir.step = 1
			sim.note("reckoning_asks", p, null, wrong.name)
			Matters.open(sim, "old_wrong", {"who": p.id, "wrong": wrong.id})
		1:
			if heir.get("grand", false): # it is too long ago for more than asking
				return
			heir.step = 2
			sim.note("reckoning_shrine", p, null, words(wrong))
		2:
			if not sim.state.reckonings.revolt.is_empty(): # they wait to see what comes of it
				return
			if sim.tune.allow_revolts > 0.0 and followers(sim, p, wrong).size() + 1 >= crowd(sim):
				heir.step = 3
				sim.state.reckonings.revolt = {"who": p.id, "wrong": wrong.id, "due": sim.day + BREWS, "with": [], "fight": false, "against": [], "until": 0}
				_gather(sim)
				sim.note("revolt_brews", p, null, words(wrong))
			else:
				heir.waits = heir.get("waits", 0) + 1
				if heir.waits >= PATIENT or sim.tune.allow_revolts == 0.0:
					_leave(sim, p, wrong)
		3:
			if sim.state.reckonings.revolt.get("who", 0) != p.id: # else it is still to come
				_leave(sim, p, wrong)


## `p` leaves the village over `wrong`, unless they are too badly hurt to walk.
static func _leave(sim: Sim, p: Person, wrong: Dictionary) -> void:
	if p.here() and not p.fallen and sim.residents().size() > 2:
		sim.note("reckoning_leaves", p, null, words(wrong))
		sim.leave(p)


## How many people it takes to make a revolt.
static func crowd(sim: Sim) -> int:
	return maxi(CROWD, ceili(Government.adults(sim).size() * MANY))


## True if the village wronged someone close to `p` and hasn't made up for it: a partner, a parent, a child, a brother or a sister.
static func _bereaved(sim: Sim, p: Person) -> bool:
	return sim.state.reckonings.wrongs.any(func(wrong: Dictionary) -> bool: return wrong.settled == "" and p.kin.get(wrong.victim, "") in Feuds.CLOSE)


## How much `p` wants someone other than `lead`, who may be null, to lead: their mood, what they think of the leader, how the village is ruled, and
## what was done to them and theirs. From FOLLOWS on they would rise, if they think as well of whoever calls them as of the leader.
static func moved(sim: Sim, p: Person, lead: Person) -> float:
	var sad := (50.0 - p.mood) / 100.0 # how unhappy they are; below 0 if they are happy
	var out: float = sad - Deeds.rule(sim) / 100.0 * RULED # the sum
	if sad > 0.0:
		out += maxf(0.0, 50.0 - sim.state.government.approval) / 50.0 * SOUR
	var own := burden(sim, p) # what they remember themselves
	if not own.is_empty():
		out += FAINT if own.get("grand", false) else HEIRS
	elif _bereaved(sim, p):
		out += FAMILY
	if sim._remembers(p, "dark"):
		out += SAW
	if lead and not Feuds.between(sim, p, lead).is_empty():
		out += FEUD
	return out


## The adults who would follow `p` over `wrong`: see moved(). Whoever leads, or did it, never does.
static func followers(sim: Sim, p: Person, wrong: Dictionary) -> Array:
	var lead := Government.leader(sim) # whom it is against
	return Government.adults(sim).filter(func(q: Person) -> bool: return q != p and q != lead and q.id != wrong.by and moved(sim, q, lead) + (q.opinion.get(p.id, 0) - (q.opinion.get(lead.id, 0) if lead else 0)) / 100.0 >= FOLLOWS)


## Counts again who would follow.
static func _gather(sim: Sim) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	revolt.with = followers(sim, sim.people[revolt.who], wrong_of(sim, revolt.wrong)).map(func(p: Person) -> int: return p.id)


## A revolt that is brewing gathers people and grumbles, until it comes or comes to nothing.
static func new_day(sim: Sim) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if revolt.is_empty() or revolt.fight:
		return
	var p: Person = sim.people[revolt.who] # who leads it
	var wrong := wrong_of(sim, revolt.wrong) # what it is about
	if not p.alive or p.gone or wrong.is_empty() or wrong.settled != "":
		_fade(sim)
		return
	if p == Government.leader(sim): # the village chose them in the meantime
		_take_over(sim, p, wrong)
		return
	_gather(sim)
	if p.away or Deeds.dread(sim) >= FEAR: # they aren't there, or nobody dares today
		revolt.due = maxi(revolt.due, sim.day + 1)
	var lines: Array = Data.more.reckonings.own.grumbles # what they say
	for id in revolt.with.slice(0, 2):
		sim.people[id].speak(lines[sim.rng("reckonings").randi() % lines.size()].format({"past": wrong.name, "who": p.name}), sim.tick + 60)
	if sim.day < revolt.due or sim.state.matters.open.get("key", "") == "revolt":
		return
	if revolt.with.size() + 1 < crowd(sim):
		_fade(sim)
		_leave(sim, p, wrong)
	elif sim.state.matters.open.is_empty(): # else it comes as soon as the player has answered that
		Matters.open(sim, "revolt", {"who": p.id, "wrong": wrong.id})


## The revolt comes to nothing.
static func _fade(sim: Sim) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	sim.note("revolt_fades", sim.people[revolt.who], null, words(wrong_of(sim, revolt.wrong)))
	sim.state.reckonings.revolt = {}


## Why `way`, a key of "ways", can't answer `wrong` now, or "".
static func why_not(sim: Sim, wrong: Dictionary, way: String) -> String:
	if wrong.is_empty() or wrong.settled != "":
		return "That is over"
	match way:
		"sorry":
			if wrong.tried >= 0 and sim.day - wrong.tried < AGAIN:
				return "Someone said sorry less than a year ago, and it wasn't enough"
		"memorial":
			if Factions.spare(sim, "stone") < STONE:
				return "It takes %d stone" % STONE
		"trial":
			var by: Person = sim.people.get(wrong.by) # who did it
			if by == null or not by.here():
				return "Whoever did it isn't here any more" if by else "It was the whole village's doing"
	return ""


## Answers `wrong` in the way called `way`. `heir` is the ID of whoever asked, or 0. Returns true if that ended it.
static func atone(sim: Sim, wrong: Dictionary, way: String, heir: int = 0) -> bool:
	if why_not(sim, wrong, way) != "":
		return false
	var state: Dictionary = sim.state.government # shorthand
	match way:
		"sorry":
			wrong.tried = sim.day
			Deeds.add_rule(sim, HONEST, "The truth was told about %s" % words(wrong))
			state.approval = maxf(0.0, state.approval + ADMITS)
			var lead := Government.leader(sim) # who says it
			var since := sim.events.filter(func(event: Dictionary) -> bool: return event.kind == wrong.kind and event.day > wrong.day).size() # times the village has done it again
			if sim.rng("reckonings").randf() >= SORRY + (((Skills.level(lead, "speech") if lead else 0.0) - 5.0) * SPEECH) - since * HOLLOW:
				var ids := heirs(sim, wrong).map(func(one: Dictionary) -> int: return one.who) # those who heard it
				sim.note("reckoning_unmoved", sim.people[heir if heir else ids[0]] if heir or not ids.is_empty() else null, null, words(wrong))
				return false
		"memorial":
			Factions.take(sim, "stone", STONE)
		"trial":
			var by: Person = sim.people[wrong.by] # who did it
			Government._mine(by).confined = sim.tick + sim.ticks(SHUT)
			sim._doer.stop(sim, by)
			by.think_at = sim.tick
			by.remember("trial", "They put me on trial for what I was told to do", -10.0, sim.tick + sim.ticks(Sim.DAYS_PER_SEASON))
			state.approval = maxf(0.0, state.approval + ADMITS)
			sim.note("reckoning_trial", by, null, words(wrong))
		"fear":
			sim.state.deeds.dread = minf(100.0, Deeds.dread(sim) + FRIGHT)
			Deeds.add_rule(sim, CRUEL, "People were frightened out of asking about %s" % words(wrong))
			sim.note("reckoning_fear", null, null, words(wrong))
			return false
	if way != "trial":
		sim.note("reckoning_" + way, null, null, words(wrong))
	settle(sim, wrong, way)
	return true


## `wrong` is over, ended by `how`, a key of "ends". Those who remember it are relieved.
static func settle(sim: Sim, wrong: Dictionary, how: String) -> void:
	wrong.settled = how
	for heir in heirs(sim, wrong):
		sim.people[heir.who].remember("reckoning", "%s wasn't forgotten" % wrong.name, RELIEF, sim.tick + sim.ticks(RELIEF_DAYS))
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if not revolt.is_empty() and revolt.wrong == wrong.id:
		sim.state.reckonings.revolt = {}


## Ends the waiting revolt in `way`: "talk", "lead" or "blood".
static func answer(sim: Sim, way: String) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if revolt.is_empty():
		return
	var p: Person = sim.people[revolt.who] # who leads it
	var wrong := wrong_of(sim, revolt.wrong) # what it is about
	match way:
		"talk":
			wrong.tried = -1 # this time it is asked for
			if not atone(sim, wrong, "sorry", p.id):
				_take_over(sim, p, wrong)
		"lead":
			_take_over(sim, p, wrong)
		"blood":
			var lead := Government.leader(sim) # whom it is against
			var able := Government.adults(sim).filter(func(q: Person) -> bool: return not q.fallen and q.condition >= YIELDS) # who can fight
			revolt.with = [p.id] + revolt.with.filter(func(id: int) -> bool: return sim.people[id] in able)
			revolt.against = able.filter(func(q: Person) -> bool: return q.id not in revolt.with and (q == lead or q.id == wrong.by or q.squad > 0 or (lead and q.opinion.get(lead.id, 0) > q.opinion.get(p.id, 0)))).map(func(q: Person) -> int: return q.id)
			revolt.fight = true
			sim.note("revolt_blood", p, null, words(wrong))
			_alarm(sim)


## The fight begins, at once or in the morning: everyone in it drops what they are doing.
static func _alarm(sim: Sim) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if sim.is_night():
		return
	revolt.until = sim.tick + sim.ticks(FIGHT)
	sim.state.reckonings.fallen = {"ids": revolt.with + revolt.against, "day": sim.day}
	for id in revolt.with + revolt.against:
		if sim.people[id].here() and not sim.people[id].fallen:
			sim._doer.stop(sim, sim.people[id])
			sim.people[id].think_at = sim.tick


## `p` leads the village from now on, and `wrong` is over.
static func _take_over(sim: Sim, p: Person, wrong: Dictionary) -> void:
	sim.state.government.leader = p.id
	sim.note("revolt_lead", p, null, words(wrong))
	settle(sim, wrong, "lead")


## Those of `ids` who still fight.
static func _standing(sim: Sim, ids: Array) -> Array:
	return ids.filter(func(id: int) -> bool: return sim.people[id].here() and not sim.people[id].fallen and sim.people[id].condition >= YIELDS)


## A fight that was put off until morning begins, and one that is decided ends.
static func update(sim: Sim) -> void:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if revolt.is_empty() or not revolt.fight:
		return
	if revolt.until == 0:
		_alarm(sim)
		return
	var ours := _standing(sim, revolt.with).size() / maxf(1.0, revolt.with.size()) # share of those who rose
	var theirs := _standing(sim, revolt.against).size() / maxf(1.0, revolt.against.size()) # share of the others
	if ours >= BROKEN and theirs >= BROKEN and sim.tick < revolt.until:
		return
	var p: Person = sim.people[revolt.who] # who leads it
	var wrong := wrong_of(sim, revolt.wrong) # what it was about
	sim.state.reckonings.revolt = {}
	for id in revolt.with + revolt.against:
		if sim.people[id].here() and sim.people[id].task.get("job", "") == "fight":
			sim._doer.stop(sim, sim.people[id])
	if p.alive and ours > theirs:
		sim.note("revolt_won", p)
		_take_over(sim, p, wrong)
		return
	sim.note("revolt_lost", p)
	sim.state.deeds.dread = minf(100.0, Deeds.dread(sim) + CRUSHED)
	Deeds.add_rule(sim, BLOODY, "A revolt over %s was put down" % words(wrong))
	_leave(sim, p, wrong)


## Task: in a revolt that came to blows, the nearest one of the other side who still stands. `_brain` isn't needed.
static func first(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if revolt.is_empty() or revolt.until == 0 or p.fallen or p.condition < YIELDS or p.age_years < ADULT or not (p.id in revolt.with or p.id in revolt.against) or Squads.threat(sim, p.cell, Squads.NOTICE):
		return {}
	var best: Person = null # the nearest so far
	for id in _standing(sim, revolt.against if p.id in revolt.with else revolt.with):
		var q: Person = sim.people[id] # one of the others
		if sim.map.can_reach(p.cell, q.cell) and (best == null or WorldMap.distance(p.cell, q.cell) < WorldMap.distance(p.cell, best.cell)):
			best = q
	return Brain.task("fight", "Fighting %s" % best.name, [["clash", best.id]]) if best else {}


## Step ["clash", person ID]: goes after them until they give up or it is over. `step` is the step.
static func do_clash(sim: Sim, p: Person, step: Array) -> int:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	p.task.work += Doer.TICK
	if revolt.is_empty() or p.condition < YIELDS or p.task.work > Squads.CHASE or _standing(sim, [step[1]]).is_empty():
		return Doer.DONE
	return Squads.chase(sim, p, sim.people[step[1]])


## Those who stay away from the shrine, and those who would rise, don't worship. `job` is a kind of work.
static func can_work(sim: Sim, p: Person, job: String) -> bool:
	if job != "worship":
		return true
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	return burden(sim, p).get("step", 0) < 2 and not (not revolt.is_empty() and p.id in revolt.with)


## The player's order {"do": "atone", "wrong": ID, "way": key of "ways"}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "atone":
		return false
	atone(sim, wrong_of(sim, order.wrong), order.way)
	return true


## What the player should know: a revolt that brews or is fought, for the Customs page's warnings.
static func warnings(sim: Sim) -> Array:
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if revolt.is_empty():
		return []
	var p: Person = sim.people[revolt.who] # who leads it
	var wrong := wrong_of(sim, revolt.wrong) # what it is about
	if revolt.fight:
		return ["The village is fighting over %s. The Customs page says what can still be done" % words(wrong)]
	if sim.day >= revolt.due:
		return []
	return ["%s is gathering people over %s. %d would follow, and it takes %d. They come in %d days. Answer them on the Customs page" % [p.name, words(wrong), revolt.with.size(), crowd(sim) - 1, revolt.due - sim.day]]


## What `p` remembers and where it came from, on the Thoughts tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts":
		return []
	var out: Array = [] # the lines
	for heir in sim.state.reckonings.heirs:
		if heir.who == p.id:
			var wrong := wrong_of(sim, heir.wrong) # what
			var by: Person = sim.people.get(wrong.by) # who did it
			var why: String = "Their parent" if heir.child else ("Their grandparent" if heir.get("grand", false) else "Saw it as a child") # what it is to them
			if heir.has("after"):
				why = "Took it up when %s died" % heir.after
			var text := "%s: %s, who %s in year %d%s" % [why, wrong.name, Data.more.reckonings.own.kinds[wrong.kind], year(wrong), ", by %s's hand" % by.name if by else ""] # the line
			if wrong.settled:
				out.append(["%s. It is over: %s" % [text, Data.more.reckonings.own.ends[wrong.settled]], "quiet"])
			else:
				out.append(["%s. %s" % [text, ["They say nothing about it yet", "They have asked for the truth", "They stay away from the shrine", "They are gathering others"][heir.step]], "bad"])
	var revolt: Dictionary = sim.state.reckonings.revolt # shorthand
	if not revolt.is_empty() and p.id in revolt.with and p.id != revolt.who:
		out.append(["Would follow %s over %s" % [sim.people[revolt.who].name, words(wrong_of(sim, revolt.wrong))], "bad"])
	return out
