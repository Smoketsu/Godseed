class_name Belief
extends RefCounted
## What people think the god is, and what that slowly does to it. The game never says so: the idol only looks like a portrait.
##
## sim.state.belief holds
##   lead      the belief that leads now, a key of "beliefs" in data/more/belief.json, or ""
##   days      days it has led without a break
##   turning   the belief the god is changing toward, or ""
##   change    how far that has gone, 0 to 1
##   fixed     the belief its body has kept for good, or ""
##   idol      the belief the shrine's idol shows, or "" for half-carved
##   carver, words   who carved it (person ID) and what they did, such as "gave it teeth"
##   history   moments when belief showed itself, for when the truth comes out: day, belief and text
## Person.more.belief holds scores (belief -> points) and holds (the belief they have, or "").
## In every function here `sim` is the game, `p` is a person and `key` is a belief.

## Points a belief needs before someone holds it. Unit: points.
const HOLDS := 2.0
## How far another belief must pass the one they hold to take its place. Unit: multiplier.
const SWAY := 1.15
## Share of every score forgotten each day. Unit: share.
const FORGETS := 0.03
## Share of residents who must hold a belief for it to lead. Unit: share.
const LEADS := 0.4
## Points a chat adds toward what the other person believes. Unit: points.
const TALK := 0.12
## Share a belief takes off the price of its own miracle once the god has fully become it. Unit: share.
const POWER := 0.25
## Years a new belief must lead to change a god that has its largest body. Unit: years.
const RELEARN := 10
## Change at which the god's looks alter. Unit: share.
const SHOWS := 0.5


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"lead": "", "days": 0, "turning": "", "change": 0.0, "fixed": "", "idol": "", "carver": 0, "words": "", "history": []}


## The belief `p` holds, or "".
static func held(p: Person) -> String:
	return p.more.get("belief", {}).get("holds", "")


## `p` sees or hears something that speaks for belief `key`, worth `points`.
static func add(p: Person, key: String, points: float) -> void:
	if not p.more.has("belief"):
		p.more.belief = {"scores": {}, "holds": ""}
	var mine: Dictionary = p.more.belief # shorthand
	mine.scores[key] = mine.scores.get(key, 0.0) + points
	if mine.scores[key] >= HOLDS and key != mine.holds and (mine.holds == "" or mine.scores[key] > mine.scores[mine.holds] * SWAY):
		mine.holds = key


## Everything that happens may tell its witnesses something about the god, and talk spreads what people believe. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind == "chat":
		var p: Person = sim.people[event.who] # one of the two
		var q: Person = sim.people[event.whom] # the other
		var theirs := [held(p), held(q)] # what each believed before they spoke
		if theirs[1]:
			add(p, theirs[1], TALK)
		if theirs[0]:
			add(q, theirs[0], TALK)
		return
	var own: Dictionary = Data.more.belief.own # shorthand
	var says: Dictionary = own.acts.get(sim.god.deeds[-1].act, {}) if event.kind.begins_with("god_did") else own.events.get(event.kind, {}) # belief -> points
	for key in says:
		for p in sim.living():
			if p.id in [event.who, event.whom] or p.id in event.saw or (event.saw.is_empty() and p.cell.z == event.cell.z and WorldMap.distance(p.cell, event.cell) < 9.0 and p.awake()):
				add(p, key, says[key])


## The belief that leads now: held by at least LEADS of the residents, and by more than any other. "" if none does.
static func leading(sim: Sim) -> String:
	var count := {} # belief -> people who hold it
	for p in sim.residents():
		if held(p):
			count[held(p)] = count.get(held(p), 0) + 1
	for key in count:
		if count[key] >= sim.residents().size() * LEADS and count.keys().all(func(other: String) -> bool: return other == key or count[other] < count[key]):
			return key
	return ""


## Each morning old impressions fade, and the way wrongdoers are treated leaves new ones.
static func dawn(sim: Sim) -> void:
	var harsh: float = {"forgive": 0.0, "confine": 0.06, "banish": 0.12}[Government.law(sim, "crime")] # what the law says about their god
	for p in sim.living():
		if harsh > 0.0:
			add(p, "judge", harsh)
		var scores: Dictionary = p.more.get("belief", {}).get("scores", {}) # their impressions
		for key in scores:
			scores[key] *= 1.0 - FORGETS


## Once a belief has led for a year the god turns toward it over the next. If it stops leading, the change fades the same way.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.belief # shorthand
	var now := leading(sim) # what leads today
	state.days = state.days + 1 if now == state.lead else 0
	state.lead = now
	if sim.god == null:
		return
	var step: float = 1.0 / sim.tune.belief_days # how far it moves in a day
	if now and state.days >= sim.tune.belief_days and (state.turning in ["", now]) and now != state.fixed:
		var before: float = state.change # change until now
		state.turning = now
		state.change = minf(1.0, state.change + step)
		if before < SHOWS and state.change >= SHOWS:
			_show(sim, now)
	elif state.turning and now != state.turning:
		state.change = maxf(0.0, state.change - step)
		if state.change == 0.0:
			state.turning = ""
	if state.turning and state.change >= 1.0 and Growing.size(sim) == 2 and state.days >= Sim.DAYS_PER_YEAR * RELEARN:
		settle(sim)


## The god's looks change to those of `key`. People remark on it, and nothing explains it.
static func _show(sim: Sim, key: String) -> void:
	var event := sim.note("god_changed", sim.god, null, Forms.say(sim, Data.more.belief.own.beliefs[key].feature)) # the Chronicle's record
	sim.state.belief.history.append({"day": sim.day, "belief": key, "text": event.text})
	var awake := sim.living().filter(func(p: Person) -> bool: return p.awake()) # who might say something
	if not awake.is_empty():
		var p: Person = awake[sim.rng("belief").randi() % awake.size()] # who does
		p.speak(Forms.say(sim, Data.more.belief.own.beliefs[key].remark).format({"god": sim.god.name}), sim.tick + 60)


## The god's body has just grown, or has long been full-sized: a change that shows becomes permanent.
static func settle(sim: Sim) -> void:
	var state: Dictionary = sim.state.belief # shorthand
	if state.turning and state.change >= SHOWS:
		state.fixed = state.turning
		state.turning = ""
		state.change = 0.0


## The belief the god's looks show, or "".
static func looks(sim: Sim) -> String:
	var state: Dictionary = sim.state.belief # shorthand
	return state.turning if state.change >= SHOWS else state.fixed


## How far the god has become `key`, from 0 to 1.
static func power(sim: Sim, key: String) -> float:
	var state: Dictionary = sim.state.belief # shorthand
	return state.change if state.turning == key else (1.0 - state.change if state.fixed == key else 0.0)


## Each season one resident carves the shrine's idol again, to look like whatever they all think the god is.
static func new_season(sim: Sim) -> void:
	var state: Dictionary = sim.state.belief # shorthand
	var able := sim.living().filter(func(p: Person) -> bool: return p.age_years >= 16 and not p.fallen) # who could carve
	if Worship.shrines(sim).is_empty() or able.is_empty():
		return
	var lead := leading(sim) # what it will show
	if lead != state.idol:
		var p: Person = able[sim.rng("belief").randi() % able.size()] # the carver
		state.idol = lead
		state.carver = p.id
		state.words = Forms.say(sim, Data.more.belief.own.beliefs[lead].carved) if lead else "cut its face away and didn't start another"
		var event := sim.note("carved", p, null, state.words) # the Chronicle's record
		if lead:
			state.history.append({"day": sim.day, "belief": lead, "text": event.text})
	for b in Worship.shrines(sim):
		b.kind = "shrine_" + lead if lead else "shrine"
		sim.map.live.redraw[WorldMap.index(b.cell)] = true


## What `p` says the god is, for the Thoughts tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts" or held(p) == "":
		return []
	return [["“%s”" % Data.more.belief.own.beliefs[held(p)].says.format({"god": sim.god.name if sim.god else "The egg"}), "quiet"]]


## What shapes the god, for its pop-out. One line stays unexplained until the truth is known. `g` is the god.
static func god_lines(sim: Sim, g: God) -> Array:
	var keeper := sim.being(g.caretaker) # who it copies most
	var out := [["Shaped by your hand, %s and %s" % [keeper.name if keeper else "nobody", "what they believe" if Missions.truth(sim) else "something unknown"], "quiet"]] # the lines
	if looks(sim):
		out.append(["It has " + Forms.say(sim, Data.more.belief.own.beliefs[looks(sim)].feature), "plain"])
	return out


## Who carved the idol of the shrine, building `b`, and how.
static func building_lines(sim: Sim, b: Building) -> Array:
	if not b.built or not Data.buildings[b.kind].has("shrine"):
		return []
	return [[idol_line(sim), "quiet"]]


## The idol in words, such as "Oda gave it teeth".
static func idol_line(sim: Sim) -> String:
	var state: Dictionary = sim.state.belief # shorthand
	return "The idol is half-carved. Nobody agrees on its face." if state.carver == 0 else "%s %s." % [sim.people[state.carver].name, state.words]
