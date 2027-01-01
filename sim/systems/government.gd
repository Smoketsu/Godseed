class_name Government
extends RefCounted
## The village's leader, its three laws and how far people approve of it all. data/more/government.json holds the laws and their settings.
##
## sim.state.government holds
##   leader     ID of who leads, 0 for nobody
##   favourite  ID of who the adults would choose, as of the last vote
##   laws       law -> its setting
##   approval   how willing people are to be governed this way, 0 to 100
##   short      true while food is short, so the food law applies
##   accused    [person ID, what they did] pairs still to be judged
## Person.more.government holds confined, the tick until which they are kept from work, and struck, the tick before which they won't hit anyone again.
## In every function here `sim` is the game, `p` is a person and `brain` makes plans.

## Age from which people vote, lead and may leave by themselves. Unit: years.
const ADULT := 16
## Age from which people no longer count as workers under the food law. Unit: years.
const OLD := 60
## Approval below which people leave. Unit: points.
const UNREST := 25.0
## Approval lost by putting someone in charge whom people didn't choose. Unit: points.
const IMPOSED := 15.0
## Approval lost each time someone goes without food. Unit: points.
const HUNGER_COST := 4.0
## How much of the way approval moves in a day toward what mood, laws and leader give. Unit: share.
const SETTLES := 0.25
## Approval for each level of the leader's speech above or below a middling 5. Unit: points.
const SPEECH := 1.5
## Practice in speaking that leading gives each day. Unit: seconds.
const TALKS := 40.0
## Food below which the food law applies. Unit: days for everyone.
const SHORT_DAYS := 1.5
## How much hungrier those who eat last must be before they eat. Unit: multiplier.
const WAITS := 0.4
## Time of day when work stops under short hours. Unit: share of a day.
const EARLY := 0.66
## Time of day when work stops under long hours. Unit: share of a day.
const LATE := 0.85
## How long someone is confined. Unit: days.
const CONFINED := 1.0
## Opinion below which an argument may end in a blow, and below which a hot temper needs less. Unit: opinion points.
const HATES := -35
## Chance that such an argument does. Unit: share.
const BLOW := 0.05


## Nobody leads yet, and the laws are at their first settings.
static func start(_sim: Sim) -> Dictionary:
	return {"leader": 0, "favourite": 0, "laws": {"food": "everyone", "hours": "normal", "crime": "forgive"}, "approval": 50.0, "short": false, "accused": []}


## The setting of law `key` in `sim`: "food" is "everyone", "workers" or "children"; "hours" is "short", "normal" or "long"; "crime" is "forgive", "confine" or "banish".
static func law(sim: Sim, key: String) -> String:
	return sim.state.government.laws[key]


## The leader, or null if nobody leads or they aren't in the village.
static func leader(sim: Sim) -> Person:
	var p: Person = sim.people.get(sim.state.government.leader) # who was chosen
	return p if p and p.here() else null


## Days the stored food would feed everyone, leaving out what is hidden.
static func food_days(sim: Sim) -> float:
	var total := 0.0 # days for one person
	for item in sim.items.values():
		if item.keeper == 0:
			total += Data.items[item.kind].food * item.count
	return total / maxf(1.0, sim.living().size())


## The adults living here now.
static func adults(sim: Sim) -> Array:
	return sim.living().filter(func(p: Person) -> bool: return p.age_years >= ADULT)


## Checks the stores, and judges whoever has been accused.
static func update(sim: Sim) -> void:
	var mine: Dictionary = sim.state.government # shorthand
	mine.short = food_days(sim) < SHORT_DAYS
	var accused: Array = mine.accused # who is judged now
	mine.accused = []
	for pair in accused:
		if sim.people[pair[0]].here():
			_judge(sim, sim.people[pair[0]], pair[1])


## A leader who has died or left is replaced, and approval moves.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.government # shorthand
	var lead: Person = sim.people.get(mine.leader) # who leads, wherever they are
	if lead == null or not lead.alive or lead.gone:
		_vote(sim)
	if leader(sim):
		Skills.practise(sim, leader(sim), "speech", TALKS)
	mine.approval = clampf(lerpf(mine.approval, aim(sim), SETTLES), 0.0, 100.0)


## Each spring the adults choose again. While approval is low, one unhappy person leaves each season.
static func new_season(sim: Sim) -> void:
	if sim.season() == 0:
		_vote(sim)
	if sim.state.government.approval >= UNREST:
		return
	var unhappy := adults(sim).filter(func(p: Person) -> bool: return p.id != sim.state.government.leader) # who might go
	unhappy.sort_custom(func(a: Person, b: Person) -> bool: return a.mood < b.mood or (a.mood == b.mood and a.id < b.id))
	if not unhappy.is_empty() and sim.residents().size() > 2:
		sim.note("left_unhappy", unhappy[0])
		sim.leave(unhappy[0])


## What moves approval, as [reason, points] pairs added to 50. The Government page shows the same list.
static func reasons(sim: Sim) -> Array:
	var out: Array = [] # the pairs
	var people := sim.living() # everyone here
	if not people.is_empty():
		var mood: float = people.reduce(func(sum: float, p: Person) -> float: return sum + p.mood, 0.0) / people.size() # their average
		out.append(["How people feel", (mood - 50.0) * 0.8])
	for key in Data.more.government.own.laws:
		var setting: Dictionary = Data.more.government.own.laws[key].settings[law(sim, key)] # as it stands
		if setting.approval:
			out.append(["Law: " + setting.name.to_lower(), setting.approval * (1.0 - Customs.share(sim, key + "_" + law(sim, key))) if setting.approval < 0 else float(setting.approval)]) # those who grew up with a harsh law don't mind it
	var lead := leader(sim) # who leads
	out.append(["Nobody leads", -5.0] if lead == null else ["%s speaks for the village" % lead.name, (Skills.level(lead, "speech") - 5.0) * SPEECH])
	return out


## Where approval is heading, from 0 to 100.
static func aim(sim: Sim) -> float:
	return clampf(reasons(sim).reduce(func(sum: float, pair: Array) -> float: return sum + pair[1], 50.0), 0.0, 100.0)


## Every adult votes for the other adult they like most. The most votes win, then the most liked, then whoever has been here longest.
static func _vote(sim: Sim) -> void:
	var voters := adults(sim) # who votes
	var votes := {} # person ID -> [votes, opinions added up]
	for p in voters:
		votes[p.id] = [0, voters.reduce(func(sum: int, q: Person) -> int: return sum + q.opinion.get(p.id, 0), 0)]
	for p in voters:
		var best: Person = null # who they like most
		for q in voters:
			if q != p and (best == null or p.opinion.get(q.id, 0) > p.opinion.get(best.id, 0)):
				best = q
		if best:
			votes[best.id][0] += 1
	var first := 0 # who is ahead
	for id in votes:
		if first == 0 or votes[id][0] > votes[first][0] or (votes[id][0] == votes[first][0] and votes[id][1] > votes[first][1]):
			first = id
	var mine: Dictionary = sim.state.government # shorthand
	mine.favourite = first
	if first and first != mine.leader:
		sim.note("leader_chosen", sim.people[first])
	mine.leader = first


## The player's orders: {"do": "law", "law": key, "setting": key} and {"do": "appoint", "person": ID}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	var mine: Dictionary = sim.state.government # shorthand
	match order.do:
		"law":
			if Data.more.government.own.laws[order.law].settings.has(order.setting) and law(sim, order.law) != order.setting:
				mine.laws[order.law] = order.setting
				sim.note("law_set", null, null, Data.more.government.own.laws[order.law].settings[order.setting].said)
		"appoint":
			var p: Person = sim.people[order.person] # the new leader
			if p.here() and p.age_years >= ADULT and p.id != mine.leader:
				mine.leader = p.id
				if p.id != mine.favourite:
					mine.approval = maxf(0.0, mine.approval - IMPOSED)
				sim.note("leader_imposed", p)
		_:
			return false
	return true


## Hunger costs approval, and hiding food while others starve or hitting someone is judged. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if not sim.state.has("government"):
		return
	if event.kind == "hungry":
		sim.state.government.approval = maxf(0.0, sim.state.government.approval - HUNGER_COST)
	elif Data.more.government.own.crimes.has(event.kind):
		accuse(sim, sim.people[event.who], Data.more.government.own.crimes[event.kind])


## `p` has stolen from or attacked someone here, and will be judged by the law in a moment. `what` says what they did, as in "hitting someone".
static func accuse(sim: Sim, p: Person, what: String) -> void:
	sim.state.government.accused.append([p.id, what])


## Does what the law says to `p` for `what`.
static func _judge(sim: Sim, p: Person, what: String) -> void:
	var setting := law(sim, "crime") # what the law says
	if setting == "banish" and sim.residents().size() > 2:
		for q in sim.living():
			if q != p and q.opinion.get(p.id, 0) > Ties.TALK_LIMIT:
				q.remember("banished", "%s was sent away" % p.name, -8, sim.tick + sim.ticks(2.0))
		sim.note("banished", p, null, what)
		sim.leave(p)
	elif setting == "confine":
		_mine(p).confined = sim.tick + sim.ticks(CONFINED)
		sim._doer.stop(sim, p)
		p.think_at = sim.tick
		sim.note("confined", p, null, what)
	else:
		sim.state.government.approval = maxf(0.0, sim.state.government.approval - 2.0)
		sim.note("forgiven", p, null, what)


## What this system keeps about `p`.
static func _mine(p: Person) -> Dictionary:
	if not p.more.has("government"):
		p.more.government = {"confined": 0, "struck": 0}
	return p.more.government


## True while `p` is confined.
static func confined(sim: Sim, p: Person) -> bool:
	return p.more.has("government") and sim.tick < p.more.government.confined


## An argument may end with `p` hitting `q`, if `p` hates them enough. Nobody hits someone already weak, and nobody does it twice in a season.
static func blow(sim: Sim, p: Person, q: Person) -> void:
	var hates: int = Ties.SOUR if Traits.has(p, "hot_tempered") else HATES # how little `p` must think of them
	if p.opinion.get(q.id, 0) >= hates or q.condition < 0.7 or p.age_years < ADULT or q.age_years < ADULT or sim.tick < _mine(p).struck or sim.rng("government").randf() >= BLOW:
		return
	_mine(p).struck = sim.tick + sim.ticks(Sim.DAYS_PER_SEASON)
	Body.hurt(sim, q, "crush", Body.pick_part(sim, ["head", "torso", "arms"]), 0.12, "")
	Ties.feel(sim, q, p, "struck")
	sim.note("brawl", p, q)


## The confined stay by their bed, short hours end with everyone at the fire, and long ones go on into the evening.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if sim.is_night():
		return {}
	if confined(sim, p):
		var bed: Array = sim.buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed") and b.built and b.owner == p.id and sim.map.can_reach(p.cell, b.cell)) # where they are kept
		return Brain.task("confined", "Confined", [["go", bed[0].cell if not bed.is_empty() else p.cell], ["wait", 15]])
	if p.break_until > sim.tick or p.rest < 0.2:
		return {}
	if law(sim, "hours") == "short" and sim.day_time > EARLY and not sim.is_evening():
		var out := brain._gather(sim, p) # by the fire, if one burns
		return out if not out.is_empty() else brain._wander(sim, p, "Done for the day", 8)
	if law(sim, "hours") == "long" and sim.is_evening() and sim.day_time < LATE:
		return brain._work(sim, p) # more of the same
	return {}


## How hungry `p` must be before eating, as a multiplier. While food is short, the law makes some wait.
static func hungry_at(sim: Sim, p: Person) -> float:
	var first := law(sim, "food") # who eats first
	if not sim.state.government.short or first == "everyone":
		return 1.0
	var child := p.age_years < ADULT # whether they are a child
	var eats: bool = child if first == "children" else (not child and p.age_years < OLD and not Body.needs_bed(p)) # whether they are among the first
	return 1.0 if eats else WAITS


## The hours and the leader please people or don't.
static func mood(sim: Sim, p: Person) -> Array:
	var out: Array = [] # the reasons
	var hours: Dictionary = Data.more.government.own.laws.hours.settings[law(sim, "hours")] # as they stand
	if hours.mood:
		out.append([hours.name, float(hours.mood)])
	var lead := leader(sim) # who leads
	if lead and lead != p and absi(p.opinion.get(lead.id, 0)) > 20:
		out.append(["%s leads us" % lead.name, 3.0 if p.opinion[lead.id] > 0 else -4.0])
	return out


## Warns before people start to leave.
static func alerts(sim: Sim) -> Array:
	return ["People are ready to leave. The Government page says why"] if sim.state.government.approval < UNREST else []


## Says that `p` leads or is confined, on the Work tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab == "work" and sim.state.government.leader == p.id:
		out.append(["Leads the village", "good"])
	if tab == "work" and confined(sim, p):
		out.append(["Confined until tomorrow", "bad"])
	return out


## Lets the player put `p` in charge, on the Work tab. `tab` is the open tab.
static func person_buttons(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "work" or not p.here() or p.age_years < ADULT or sim.state.government.leader == p.id:
		return []
	return [["Make leader", {"do": "appoint", "person": p.id}, "They lead until next spring. " + ("They are who people would choose" if sim.state.government.favourite == p.id else "People chose someone else, so approval falls by %d" % IMPOSED)]]
