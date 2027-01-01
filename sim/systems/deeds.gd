class_name Deeds
extends RefCounted
## Good and evil: the village's rule, dread, and the dark acts. data/more/deeds.json holds the acts and the words.
## Colonists carry the acts out and may refuse. Nobody under ADULT can ever be chosen for one, or be made to do one, and tuning can take each act out of the game.
##
## sim.state.deeds holds
##   rule    from -100 (evil) to 100 (good)
##   why     what last moved it, newest last: day, by and text
##   dread   how far fear keeps people quiet, 0 to 100
##   shown   true once the player asked to see the dark acts on people's cards
##   open    the act ordered and not yet done: act, victim (person ID or 0), who (person ID of whoever does it) and until (tick); or empty
##   grudges what fear is holding back: who (person ID), by (person ID of whoever did it) and name (of the victim)
##   turns   people whom an act will change: who, name and day
##   trust_cap  the most the god can ever trust the player, 0 to 1
##   bled    season in which its blood was last drawn, counted from the start, or -1
##   tithe   true while everyone gives blood each season
##   taste   people it has been fed
##   full_until, bite_at  ticks until which it isn't hungry, and from which it may bite someone
## Person.more.deeds may hold victim (true for someone killed or driven out this way), quiet_until (day until which they won't worship) and
## weak_until (tick until which giving blood makes them weak).
## In every function here `sim` is the game, `p` is a person and `act` is a key of "acts".

## Age from which someone can be chosen for an act, or carry one out. Unit: years. Never lower it.
const ADULT := 16
## How willing someone must be to do it. Unit: share.
const OBEYS := 0.3
## Dread that each witness adds. Unit: dread points.
const DREAD_EACH := 6.0
## The most dread from one act. Unit: dread points.
const DREAD_MOST := 30.0
## How near someone must be to see it. Unit: tiles.
const SEES := 9.0
## Opinion above which someone misses the victim even if they saw nothing. Unit: opinion points.
const LOVED := 20
## Longest an order waits to be carried out. Unit: days.
const PATIENCE := 1.0
## Days within which a named person changes because of an act. Unit: days.
const TURNS := 10
## Opinion of the god below which that person leaves instead of only staying away from the shrine. Unit: opinion points.
const LEAVES := -30
## Ichor from feeding someone to the god. Unit: ichor.
const FEED_ICHOR := 10.0
## How long the god isn't hungry after it. Unit: days.
const FULL_DAYS := 3.0
## Faith from a sacrifice. Unit: faith.
const SACRIFICE_FAITH := 60.0
## Ichor from a sacrifice. Unit: ichor.
const SACRIFICE_ICHOR := 10.0
## Ichor from drawing the god's blood. Unit: ichor.
const BLOOD_ICHOR := 3.0
## Trust lost by it at once. Unit: share.
const BLOOD_TRUST := 0.1
## How much it lowers the most the god can ever trust again. Unit: share.
const BLOOD_CAP := 0.05
## How long giving blood makes someone weak. Unit: days.
const WEAK_DAYS := 2.0
## How fast they work while weak. Unit: multiplier.
const WEAK_PACE := 0.75
## Health that giving blood costs. Unit: share.
const TITHE_HEALTH := 0.15
## Meat in a grave. Unit: pieces.
const GRAVE_MEAT := 8
## Age at which a grave is too old to open. Unit: days.
const GRAVE_DAYS := 3
## Rule beyond which people notice what kind of place this is. Unit: rule points.
const KNOWN := 25.0
## What that does to their mood. Unit: mood points.
const PRIDE := 3.0
## Most entries kept in "why". Unit: entries.
const KEPT := 12


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"rule": 0.0, "why": [], "dread": 0.0, "shown": false, "open": {}, "grudges": [], "turns": [], "trust_cap": 1.0, "bled": -1, "tithe": false, "taste": 0, "full_until": 0, "bite_at": 0}


## The rule of the village, from -100 (evil) to 100 (good).
static func rule(sim: Sim) -> float:
	return sim.state.deeds.rule


## Moves the rule of `sim` by `by` points toward good (above 0) or evil (below 0), because of `why`.
static func add_rule(sim: Sim, by: float, why: String) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	state.rule = clampf(state.rule + by, -100.0, 100.0)
	state.why = (state.why + [{"day": sim.day, "by": by, "text": why}]).slice(-KEPT)


## How far fear keeps people quiet, from 0 to 100.
static func dread(sim: Sim) -> float:
	return sim.state.deeds.dread


## What kind of ruler the player is, in words.
static func words(sim: Sim) -> String:
	for step in Data.more.deeds.own.scale:
		if rule(sim) >= step[0]:
			return step[1]
	return ""


## True if `p` may be chosen for an act or asked to do one: an adult who is here.
static func adult(p: Person) -> bool:
	return p.here() and p.age_years >= ADULT and not p is God and not p is Creature


## The adult or child who most needs a new organ, or null. `donor` is who it would come from.
static func patient(sim: Sim, donor: Person) -> Person:
	var best: Person = null # the worst off so far
	for q in sim.living():
		if q != donor and (q.condition < 0.6 or Body.pain(q) > 0.5) and (best == null or q.condition < best.condition):
			best = q
	return best


## Why `act` can't be done to `p` (null for acts without a victim), or "".
static func why_not_do(sim: Sim, act: String, p: Person) -> String:
	var state: Dictionary = sim.state.deeds # shorthand
	if sim.tune["allow_" + ("vats" if act == "silence" or Vats.is_one(p) else act)] == 0.0 or sim.tune.get("allow_" + act, 1.0) == 0.0:
		return "Turned off in the tuning panel"
	if not state.open.is_empty():
		return "Something is already being done"
	if act in ["harvest", "feed", "sacrifice"] and (p == null or not (adult(p) or Prisoners.held(p) or Vats.is_one(p))):
		return "Not a child"
	if act == "silence" and (not Vats.is_one(p) or Vats.asleep(p)):
		return "Nobody there is awake"
	if act != "silence" and Vats.is_one(p) and not Vats.asleep(p):
		return "They are awake"
	if act in ["feed", "blood"] and sim.god == null:
		return "There is no god yet"
	if act in ["feed", "blood", "sacrifice", "tithe"] and Worship.shrines(sim).is_empty():
		return "Ichor needs a shrine to be kept in"
	if act == "harvest" and patient(sim, p) == null:
		return "Nobody is hurt badly enough"
	if act == "blood" and state.bled == Prayers.season_number(sim):
		return "It has been cut this season already"
	return ""


## How willing `p` is to do `act` to `victim` (null for the god): devotion, fear, habit and a custom they grew up with against love and kindness.
static func willing(sim: Sim, p: Person, victim: Person, act: String) -> float:
	var love: float = p.opinion.get(victim.id, 0) if victim else p.god_opinion # what they feel for the victim
	var out := 0.35 + dread(sim) / 200.0 - rule(sim) / 250.0 + (Worship.devotion(p) - 0.5) * 0.4 - love / 100.0 # the sum
	out += (1.0 - Vats.harm(sim, victim)) * Vats.EASIER
	return out + Customs.used_to(sim, p, act) + (0.15 if Traits.has(p, "hot_tempered") else 0.0) - (0.3 if Traits.has(p, "generous") else 0.0)


## The player orders `act`, on `victim` if it has one. Someone willing sets out to do it, or nobody does. Returns true if someone will.
static func order_act(sim: Sim, act: String, victim: Person) -> bool:
	if why_not_do(sim, act, victim) != "":
		return false
	var own: Dictionary = Data.more.deeds.own # the words
	var stream := sim.rng("deeds") # random numbers for deeds
	var able := sim.living().filter(func(p: Person) -> bool: return adult(p) and p != victim and not p.fallen) # who could do it
	able.sort_custom(func(a: Person, b: Person) -> bool: return willing(sim, a, victim, act) > willing(sim, b, victim, act))
	if able.is_empty() or willing(sim, able[0], victim, act) < OBEYS:
		if not able.is_empty():
			able[0].speak(own.no[stream.randi() % own.no.size()], sim.tick + 60)
		for p in able:
			GodMind.feels(p, -5, "What we were asked to do")
		sim.note("deed_refused", victim if victim else sim.god)
		return false
	var p: Person = able[0] # who will do it
	sim.state.deeds.open = {"act": act, "victim": victim.id if victim else 0, "who": p.id, "until": sim.tick + sim.ticks(PATIENCE)}
	if p.awake():
		sim._doer.stop(sim, p)
		p.think_at = sim.tick
	return true


## Task: whoever agreed goes and does it. `_brain` is not needed.
static func urgent(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	var open: Dictionary = sim.state.deeds.open # what was ordered
	if open.is_empty() or open.who != p.id:
		return {}
	var target := sim.being(open.victim) if open.victim else sim.god # who it is done to
	var steps := [["meet", target.id], ["dark"]] # what they do
	if open.act == "sacrifice":
		var spot := sim.spot_by(p, Worship.shrines(sim)[0].cell) if not Worship.shrines(sim).is_empty() else Vector3i.MAX # beside the shrine
		if spot != Vector3i.MAX:
			steps.insert(1, ["go", spot])
	return Brain.task("deed", Data.more.deeds.own.acts[open.act].label.format({"who": target.name}), steps)


## Step ["dark"]: does what was ordered. `p` is who does it.
static func do_dark(sim: Sim, p: Person, _step: Array) -> int:
	var open: Dictionary = sim.state.deeds.open # what was ordered
	if open.is_empty() or open.who != p.id:
		return Doer.FAILED
	sim.state.deeds.open = {}
	var victim: Person = sim.being(open.victim) # who it is done to, or null for the god
	if why_not_do(sim, open.act, victim) != "":
		return Doer.FAILED
	call_act(sim, open.act, p, victim)
	return Doer.DONE


## Does `act` now, by `p`'s hand, to `victim` (null for the god), and lets everyone who saw it feel it.
static func call_act(sim: Sim, act: String, p: Person, victim: Person) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	var own: Dictionary = Data.more.deeds.own # the words
	var g := sim.god # shorthand
	var event := {} # the Chronicle's record
	match act:
		"harvest":
			var q := patient(sim, victim) # whom it saves
			event = sim.note("deed_harvest", victim, p, q.name)
			q.wounds = []
			q.condition = maxf(q.condition, 0.8)
			Body.stand_or_fall(sim, q)
			Body.hurt(sim, victim, "cut", "torso", 0.7, "")
			victim.scars.torso = 0.5
			victim.condition -= 0.35
			if Vats.is_one(victim): # nobody mends them
				_kill(sim, victim, "")
		"feed":
			event = sim.note("deed_feed", victim, p)
			Worship.add(sim, 0.0, FEED_ICHOR)
			state.taste += 1
			state.full_until = sim.tick + sim.ticks(FULL_DAYS)
			_teach(sim, "snatch", "give")
			_kill(sim, victim, "being given to the god")
		"sacrifice":
			event = sim.note("deed_sacrifice", victim, p)
			Worship.add(sim, SACRIFICE_FAITH, SACRIFICE_ICHOR)
			_teach(sim, "growl", "comfort")
			_kill(sim, victim, "a knife at the shrine")
		"blood":
			event = sim.note("deed_blood", p)
			Worship.add(sim, 0.0, BLOOD_ICHOR)
			state.bled = Prayers.season_number(sim)
			state.trust_cap = maxf(0.0, state.trust_cap - BLOOD_CAP)
			Mortal.drain(sim)
			GodMind.trusts(g, -BLOOD_TRUST, "the blood you took")
			g.opinion[p.id] = -80
			g.safety = 0.1
			_teach(sim, "growl", "follow")
		"silence":
			event = sim.note("deed_silence", victim, p)
			_teach(sim, "growl", "comfort")
			Vats.silenced(sim, victim)
			_kill(sim, victim, "")
	add_rule(sim, own.acts[act].rule * Vats.harm(sim, victim), event.text)
	if Vats.felt(sim, victim):
		Trials.dark(sim, p)
	p.speak(own.done[sim.rng("deeds").randi() % own.done.size()], sim.tick + 60)
	if victim and Vats.felt(sim, victim):
		_witnessed(sim, act, event, p, victim)


## The god learns from what was done, as strongly as from three lessons: to do `more` and not `less`, both keys of its actions.
static func _teach(sim: Sim, more: String, less: String) -> void:
	if sim.god == null:
		return
	GodMind.shift(sim.god, "gentle", -0.3)
	for _k in 3:
		GodMind.lesson(sim, sim.god, GodMind.situation(more), 1.0, 1.0, "what we did")
		GodMind.lesson(sim, sim.god, GodMind.situation(less), -1.0, 1.0, "what we did")


## Kills `victim`, of `cause`. They still count in what the others' faith is worth.
static func _kill(sim: Sim, victim: Person, cause: String) -> void:
	mine(victim).victim = true
	if Vats.is_one(victim):
		Vats.gone(sim, victim)
	elif victim is Creature:
		Prisoners.die(sim, victim, cause, "dark")
	else:
		sim._die(victim, cause)


## What this system knows of `p`.
static func mine(p: Person) -> Dictionary:
	if not p.more.has("deeds"):
		p.more.deeds = {}
	return p.more.deeds


## People saw `p` do `act` to `victim`, as `event` records. Those who grew up with it as a custom only mind if they loved the victim. Fear keeps them quiet for now, and one of them will change within days.
static func _witnessed(sim: Sim, act: String, event: Dictionary, p: Person, victim: Person) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	var saw := sim.living().filter(func(q: Person) -> bool: return q != p and q != victim and q.id in event.saw) # who saw it
	var mourn := sim.living().filter(func(q: Person) -> bool: return q != p and q != victim and ((q in saw and Customs.used_to(sim, q, act) == 0.0) or q.opinion.get(victim.id, 0) > LOVED)) # who holds it against them
	state.dread = minf(100.0, state.dread + minf(DREAD_MOST, saw.size() * DREAD_EACH))
	for q in mourn:
		var grudge := {"who": q.id, "by": p.id, "name": victim.name} # what they would say
		if state.dread > 0.0:
			state.grudges.append(grudge)
		else:
			_speak_out(sim, grudge)
	if not mourn.is_empty():
		mourn.sort_custom(func(a: Person, b: Person) -> bool: return a.opinion.get(victim.id, 0) > b.opinion.get(victim.id, 0))
		state.turns.append({"who": mourn[0].id, "name": victim.name, "day": sim.day + sim.rng("deeds").randi_range(2, TURNS)})


## Somebody says what fear kept in: `grudge` is an entry of "grudges".
static func _speak_out(sim: Sim, grudge: Dictionary) -> void:
	var p: Person = sim.people[grudge.who] # who says it
	if not p.here():
		return
	var by: Person = sim.people[grudge.by] # who did it
	var broke: Array = Data.more.deeds.own.broke # the words
	if by.alive:
		Ties.feel(sim, p, by, "dark", true)
		if p.kin.values().size() > 0 or p.opinion.get(by.id, 0) <= Feuds.BLOOD:
			Feuds.begin(sim, p, by, "did it to %s" % grudge.name)
	GodMind.feels(p, -20, "What was done to %s" % grudge.name)
	Worship.move(p, -0.15)
	p.remember("dark", "What was done to %s" % grudge.name, -14.0, sim.tick + sim.ticks(Sim.DAYS_PER_YEAR / 2.0))
	p.speak(broke[sim.rng("deeds").randi() % broke.size()], sim.tick + 60)


## Keeps the god's trust under its limit, its belly full, and lets it bite when it is hungry and knows how people taste. Drops orders nobody carried out.
static func update(sim: Sim) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	if not state.open.is_empty() and (sim.tick > state.open.until or not sim.people[state.open.who].here()):
		state.open = {}
	var g := sim.god # shorthand
	if g == null:
		return
	if g.trust > state.trust_cap:
		GodMind.trusts(g, state.trust_cap - g.trust, "the blood you took")
	if sim.tick < state.full_until:
		g.hunger = maxf(g.hunger, 0.9)
	if state.taste > 0 and g.hunger < 0.15 and g.awake() and sim.tick >= state.bite_at:
		var near := sim.living().filter(func(p: Person) -> bool: return adult(p) and p.cell.z == g.cell.z and WorldMap.distance(p.cell, g.cell) < 6.0) # who it could reach
		if not near.is_empty():
			var p: Person = near[sim.rng("deeds").randi() % near.size()] # whom it chooses
			state.bite_at = sim.tick + sim.ticks(1.5)
			g.hunger = 0.5
			sim.note("deed_bite", p)
			Squads.hit(sim, p, 0.5, "bite", "")
			GodMind.feels(p, -40, "It tried to eat me")


## Anyone whom an act changed shows it on their day: they stop worshipping for a season, or leave.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	for turn in state.turns.filter(func(one: Dictionary) -> bool: return sim.day >= one.day):
		var p: Person = sim.people[turn.who] # who
		if not p.here():
			continue
		GodMind.feels(p, -15, "What was done to %s" % turn.name)
		if p.god_opinion <= LEAVES and adult(p) and sim.residents().size() > 4:
			sim.note("deed_turned", p, null, "packed before dawn and left, because of %s." % turn.name)
			sim.leave(p)
		else:
			mine(p).quiet_until = sim.day + Sim.DAYS_PER_SEASON
			sim.note("deed_turned", p, null, "won't go to the shrine any more, because of %s." % turn.name)
	state.turns = state.turns.filter(func(one: Dictionary) -> bool: return sim.day < one.day)


## Each season fear wears off a little. One grievance comes out even so, and all of them once it is gone. The blood tithe is taken.
static func new_season(sim: Sim) -> void:
	var state: Dictionary = sim.state.deeds # shorthand
	if state.tithe and sim.tune.allow_tithe > 0.0 and not Worship.shrines(sim).is_empty():
		var givers := sim.living().filter(adult) # everyone who gives
		for p in givers:
			p.condition = maxf(0.3, p.condition - TITHE_HEALTH)
			mine(p).weak_until = sim.tick + sim.ticks(WEAK_DAYS)
			GodMind.feels(p, -4, "The blood it takes")
		Worship.add(sim, 0.0, givers.size())
		_teach(sim, "snatch", "comfort")
		add_rule(sim, Data.more.deeds.own.acts.tithe.rule, sim.note("deed_tithe").text)
	var feared: bool = state.dread > 0.0 # whether anything was being held back
	state.dread = maxf(0.0, state.dread - sim.tune.dread_fades)
	if state.grudges.is_empty():
		return
	if state.dread > 0.0:
		_speak_out(sim, state.grudges.pop_at(sim.rng("deeds").randi() % state.grudges.size()))
		return
	if feared:
		sim.note("reckoning")
	for grudge in state.grudges:
		_speak_out(sim, grudge)
	state.grudges = []


## Graves fresh enough to open, newest last.
static func fresh_graves(sim: Sim) -> Array:
	var died := {} # person ID -> day of death, for the last few days
	for event in sim.events:
		if event.kind == "death" and sim.day - event.day <= GRAVE_DAYS:
			died[event.who] = event.day
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "grave" and died.has(b.owner) and sim.people[b.owner].age_years >= ADULT and not mine(sim.people[b.owner]).has("eaten"))


## The village eats what is in grave `b`. Everyone knows.
static func eat_dead(sim: Sim, b: Building) -> void:
	var dead: Person = sim.people[b.owner] # whose grave
	mine(dead).eaten = true
	sim.drop("meat", GRAVE_MEAT, b.cell)
	add_rule(sim, Data.more.deeds.own.acts.eat.rule, sim.note("deed_eat", dead).text)
	for p in sim.living():
		p.remember("ate_dead", "We ate %s" % dead.name, -10.0, sim.tick + sim.ticks(Sim.DAYS_PER_YEAR))


## The player's orders: {"do": "deed", "act": act} with "person" for a victim, "building" for a grave or "on" for the tithe; and "deeds_shown" with "on". `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	match order.do:
		"deeds_shown":
			sim.state.deeds.shown = order.on
		"deed":
			match order.act:
				"tithe":
					sim.state.deeds.tithe = order.on and why_not_do(sim, "tithe", null) == ""
				"eat":
					if sim.tune.allow_eat > 0.0 and sim.buildings.get(order.building) in fresh_graves(sim):
						eat_dead(sim, sim.buildings[order.building])
				"blood":
					order_act(sim, "blood", null)
				_:
					order_act(sim, order.act, sim.being(order.person))
		_:
			return false
	return true


## Someone whom an act turned away won't worship for a season. `job` is a kind of work.
static func can_work(sim: Sim, p: Person, job: String) -> bool:
	return job != "worship" or sim.day >= p.more.get("deeds", {}).get("quiet_until", 0)


## Giving blood makes people weak for a while.
static func pace(sim: Sim, p: Person) -> float:
	return WEAK_PACE if sim.tick < p.more.get("deeds", {}).get("weak_until", 0) else 1.0


## People feel what kind of place they live in.
static func mood(sim: Sim, _p: Person) -> Array:
	if absf(rule(sim)) < KNOWN:
		return []
	return [["We look after people here", PRIDE]] if rule(sim) > 0.0 else [["The things we do here", -PRIDE]]


## Warns while something dark is about to be done, and about the vats, which are on this system's page.
static func alerts(sim: Sim) -> Array:
	var open: Dictionary = sim.state.deeds.open # what was ordered
	return ([] if open.is_empty() else [["%s has agreed to do it" % sim.people[open.who].name, {"person": open.who}]]) + Vats.notices(sim)


## What an act did to `p`, for their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab == "thoughts" and not can_work(sim, p, "worship"):
		return [["Won't go to the shrine, after what was done", "bad"]]
	if tab == "health" and pace(sim, p) < 1.0:
		return [["Weak from giving blood", "bad"]]
	return []


## The dark acts that could be done to `p`, for the Work tab, once the player has asked to see them. `tab` is the open tab.
static func person_buttons(sim: Sim, p: Person, tab: String) -> Array:
	return act_buttons(sim, p) if tab == "work" and adult(p) else []


## The dark acts that could be done to `p`, a grown villager, a prisoner or a vatborn, once the player has asked to see them.
static func act_buttons(sim: Sim, p: Person) -> Array:
	if not sim.state.deeds.shown:
		return []
	var out: Array = [] # the buttons
	for act in ["harvest", "feed", "sacrifice"]:
		if why_not_do(sim, act, p) == "":
			var info: Dictionary = Data.more.deeds.own.acts[act] # what it is
			out.append([info.name, {"do": "deed", "act": act, "person": p.id}, "%s Rule %d. It can't be undone." % [info.does, roundi(info.rule * Vats.harm(sim, p))]])
	return out


## Its trust in the player, for the panel of the god `g`: what changed it, what raises it, and the limit that taking its blood set.
static func trust_lines(sim: Sim, g: God) -> Array:
	var out := GodMind.trust_lines(g) # the lines
	if sim.state.deeds.trust_cap < 1.0:
		out.append(["It can never trust you beyond %d again, because you took its blood." % roundi(sim.state.deeds.trust_cap * 100), "bad"])
	return out
