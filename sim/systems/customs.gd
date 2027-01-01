class_name Customs
extends RefCounted
## Customs: what the village has done for so long that it is expected. data/more/customs.json lists what can become one: a law kept, a yearly feast,
## the god fed first, strangers taken in or turned away, and each dark act.
##
## Each spring the village looks back. What was done all year, or done once in it, counts as another year, and after `custom_years` it is named.
## People who were children here while it was done grow up with it: they object less, and are upset when it is broken. Those who came later question it
## for a while. Ending one divides the two groups for a year.
##
## sim.state.customs holds
##   list    practice -> years (years it was kept, and how strong it is), since (day it began), why (how it began, in words) and named (day it became
##           a custom, -1 before that)
##   laws    law -> [its setting, the day it was set], as far as this system has seen
##   on      what the player has turned on, "feast" or "god_first" -> day it was
##   did     practice -> [the day it was first done this year, how, in words]; an entry "no_" + practice says it was refused
##   split   customs that were ended within the year: key, name, since, until (day the quarrel is over)
## Person.more.customs holds came, the day they came to live here, 0 for founders.
## In every function here `sim` is the game, `p` is a person and `key` is a practice.

## Age below which someone who lives with a custom grows up with it. Unit: years.
const CHILD := 16
## How long someone must have lived with it for that. Unit: days.
const LIVED := Sim.DAYS_PER_YEAR
## How long those who came later go on questioning it. Unit: days.
const STRANGE := Sim.DAYS_PER_YEAR * 2
## Years it loses for each year it is broken in, or not done in. Unit: years.
const LAPSE := 2
## How long ending one divides people. Unit: days.
const DIVIDED := Sim.DAYS_PER_YEAR
## Chance in a day that two of them have words about it. Unit: share.
const WORDS := 0.2
## Mood from a custom someone grew up with, and the most from all of them. Unit: mood points.
const OURS := 1.0
## See OURS. Unit: mood points.
const MOST := 3.0
## Mood of someone who grew up with a custom when it is broken, and for how long. Unit: mood points, days.
const UPSET := -8.0
## See UPSET. Unit: days.
const UPSET_DAYS := 5.0
## Mood of those who questioned it when it ends. Unit: mood points.
const GLAD := 4.0
## Rule gained by ending a dark act that had become a custom. Unit: rule points.
const MENDS := 5.0
## Day of the year on which the yearly feast is held: the third of autumn. Unit: days.
const FEAST_DAY := 12
## Worth of food each person eats at it. Unit: value points.
const FEAST := 2.0
## Food below which there is no feast. Unit: days for everyone.
const PLENTY := 5.0
## What the feast does to everyone's mood, and for how long. Unit: mood points, days.
const MERRY := 6.0
## See MERRY. Unit: days.
const MERRY_DAYS := 4.0
## What it adds to approval. Unit: points.
const THANKS := 2.0
## Food in the god's belly below which people wait for it to eat first, if they feed it first. Unit: share.
const GOD_HUNGRY := 0.5
## How much hungrier they get before they eat anyway. Unit: multiplier.
const WAITS := 0.6
## How much sooner they bring it food then. Unit: share of its belly.
const SOONER := 0.2
## How much more willing someone is to do a dark act they grew up with. Unit: share.
const USED_TO := 0.2


## Nothing is a custom yet.
static func start(sim: Sim) -> Dictionary:
	var laws := {} # as they stand
	for law in sim.state.get("government", {"laws": {}}).laws:
		laws[law] = [Government.law(sim, law), sim.day]
	return {"list": {}, "laws": laws, "on": {}, "did": {}, "split": []}


## Everything that can become a custom, key -> what it is.
static func practices() -> Dictionary:
	return Data.more.customs.own.practices


## The entry of `key`, or empty.
static func entry(sim: Sim, key: String) -> Dictionary:
	return sim.state.get("customs", {}).get("list", {}).get(key, {})


## True if `key` is a custom now.
static func is_custom(sim: Sim, key: String) -> bool:
	return entry(sim, key).get("named", -1) >= 0


## How strong `key` is, from 0 to 1, where 1 is a custom that has lost nothing.
static func strength(sim: Sim, key: String) -> float:
	return clampf(entry(sim, key).get("years", 0) / maxf(1.0, sim.tune.custom_years), 0.0, 1.0)


## The day `p` came to live here.
static func came(p: Person) -> int:
	return p.more.get("customs", {}).get("came", 0)


## How `p` stands to something done here since day `since`: 1 if they grew up with it, -1 if they came later and still find it strange, 0 if neither.
static func stand_since(sim: Sim, p: Person, since: int) -> int:
	var from := maxi(came(p), since) # since when they have lived with it
	var age: float = p.age_years - (sim.day - from) * sim.tune.ageing / Sim.DAYS_PER_YEAR # how old they were then
	if age < CHILD:
		return 1 if sim.day - from >= LIVED else 0
	return -1 if came(p) > since and sim.day - came(p) < STRANGE else 0


## The same for custom `key`; 0 if it isn't one.
static func stand(sim: Sim, p: Person, key: String) -> int:
	return stand_since(sim, p, entry(sim, key).since) if is_custom(sim, key) else 0


## Share of the adults who grew up with custom `key`.
static func share(sim: Sim, key: String) -> float:
	if not is_custom(sim, key):
		return 0.0
	var adults := Government.adults(sim) # everyone who counts
	return adults.filter(func(p: Person) -> bool: return stand(sim, p, key) > 0).size() / maxf(1.0, adults.size())


## Notes that `key` was done today, and `how`, in words, unless it was done before this year.
static func _did(sim: Sim, key: String, how: String) -> void:
	if not sim.state.customs.did.has(key):
		sim.state.customs.did[key] = [sim.day, how]


## Strangers let in or turned away, and dark acts, count for the year. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if not sim.state.has("customs"):
		return
	for key in practices():
		var info: Dictionary = practices()[key] # one of them
		if info.get("event", "") == event.kind:
			_did(sim, key, event.text)
		elif info.get("breaks", "") == event.kind and not sim.state.customs.did.has("no_" + key):
			sim.state.customs.did["no_" + key] = [sim.day, event.text]
			if is_custom(sim, key):
				_upset(sim, key, "")


## Sees who is new, which laws have changed and whether it is the day of the feast, and lets divided people have words.
static func new_day(sim: Sim) -> void:
	var mine: Dictionary = sim.state.customs # shorthand
	for p in sim.residents():
		if not p.more.has("customs"):
			p.more.customs = {"came": sim.day if sim.day > 0 else 0}
	for law in sim.state.government.laws:
		var now := Government.law(sim, law) # its setting
		var old: Array = mine.laws.get(law, ["", sim.day]) # what it was
		if old[0] != now:
			mine.laws[law] = [now, sim.day]
			_end(sim, law + "_" + old[0])
	if mine.on.has("feast") and not sim.living().is_empty() and sim.day % Sim.DAYS_PER_YEAR == FEAST_DAY:
		_feast(sim)
	mine.split = mine.split.filter(func(one: Dictionary) -> bool: return sim.day < one.until)
	for one in mine.split:
		if sim.rng("customs").randf() < WORDS:
			_words(sim, one)


## Each spring the village looks back on the year.
static func new_season(sim: Sim) -> void:
	if sim.season() != 0 or sim.day == 0 or sim.residents().is_empty(): # nobody keeps a custom in an empty village
		return
	var mine: Dictionary = sim.state.customs # shorthand
	for key in practices():
		var kept := _kept(sim, key) # whether it was done
		if kept > 0:
			if not mine.list.has(key):
				mine.list[key] = {"years": 0, "named": -1} .merged(_origin(sim, key))
			var one: Dictionary = mine.list[key] # its entry
			one.years = mini(one.years + 1, int(sim.tune.custom_years))
			if one.named < 0 and one.years >= int(sim.tune.custom_years):
				one.named = sim.day
				sim.note("custom_named", null, null, "%s. %s" % [practices()[key].name, one.why])
		elif kept < 0 and mine.list.has(key):
			var one: Dictionary = mine.list[key] # its entry
			one.years -= LAPSE
			if one.years <= 0:
				mine.list.erase(key)
				if one.named >= 0:
					sim.note("custom_forgotten", null, null, practices()[key].name)
	mine.did = {}


## Whether `key` was done in the year that just ended: 1 if it was, -1 if it was broken or left undone, 0 if there was no occasion.
static func _kept(sim: Sim, key: String) -> int:
	var mine: Dictionary = sim.state.customs # shorthand
	var info: Dictionary = practices()[key] # what it is
	if info.has("law"):
		return 1 if Government.law(sim, info.law[0]) == info.law[1] and sim.day - mine.laws[info.law[0]][1] >= Sim.DAYS_PER_YEAR else -1
	if key == "god_first":
		return 1 if sim.god and mine.on.has(key) and sim.day - mine.on[key] >= Sim.DAYS_PER_YEAR else -1
	if mine.did.has("no_" + key):
		return -1
	if mine.did.has(key):
		return 1
	return 0 if info.has("breaks") else -1


## When `key` began and how, as {since, why}.
static func _origin(sim: Sim, key: String) -> Dictionary:
	var mine: Dictionary = sim.state.customs # shorthand
	var info: Dictionary = practices()[key] # what it is
	if mine.did.has(key):
		return {"since": mine.did[key][0], "why": ("It began in %s: %s" % [Sim.date(mine.did[key][0]), mine.did[key][1]]).trim_suffix(".")}
	var since: int = mine.laws[info.law[0]][1] if info.has("law") else mine.on[key] # the day it was decided
	return {"since": since, "why": "It was decided in %s" % Sim.date(since) if since > 0 else "It has been so since the first day"}


## Those who grew up with custom `key` are upset that it is broken. With `glad`, the words for it, those who question it are pleased.
static func _upset(sim: Sim, key: String, glad: String) -> void:
	for p in sim.living():
		var side := stand(sim, p, key) # how they stand to it
		if side > 0:
			p.remember("custom_" + key, practices()[key].broken, UPSET, sim.tick + sim.ticks(UPSET_DAYS))
		elif side < 0 and glad:
			p.remember("custom_" + key, glad, GLAD, sim.tick + sim.ticks(UPSET_DAYS))


## Nobody does `key` any more, because the player said so. If it was a custom, that divides those who grew up with it from those who question it.
static func _end(sim: Sim, key: String) -> void:
	var mine: Dictionary = sim.state.customs # shorthand
	if is_custom(sim, key):
		var info: Dictionary = practices()[key] # what it was
		_upset(sim, key, info.name + " is over")
		mine.split.append({"key": key, "name": info.name, "since": mine.list[key].since, "until": sim.day + DIVIDED})
		if info.get("dark", false):
			Deeds.add_rule(sim, MENDS, "%s was ended" % info.name)
		sim.note("custom_ended", null, null, info.name)
	mine.list.erase(key)


## Two people who stand on different sides of custom `one`, an entry of "split", have words about it.
static func _words(sim: Sim, one: Dictionary) -> void:
	var adults := Government.adults(sim).filter(func(p: Person) -> bool: return p.awake() and not p.fallen and not p.drafted) # who could
	var old := adults.filter(func(p: Person) -> bool: return stand_since(sim, p, one.since) > 0) # those who grew up with it
	var others := adults.filter(func(p: Person) -> bool: return p not in old) # those who didn't
	if old.is_empty() or others.is_empty():
		return
	var p: Person = old[sim.rng("customs").randi() % old.size()] # who begins
	var q: Person = others[sim.rng("customs").randi() % others.size()] # the other
	Ties.feel(sim, p, q, "custom_split")
	Ties.quarrel(sim, p, q)


## The yearly feast, if there is plenty.
static func _feast(sim: Sim) -> void:
	var food := Factions.parcel(sim, FEAST * sim.living().size()) if Government.food_days(sim) > PLENTY else [] # what is eaten
	if food.is_empty():
		sim.note("feast_missed")
		if is_custom(sim, "feast"):
			_upset(sim, "feast", "")
		return
	for pair in food:
		Factions.take(sim, pair[0], pair[1])
	for p in sim.living():
		p.remember("yearly_feast", "The yearly feast", MERRY, sim.tick + sim.ticks(MERRY_DAYS))
	sim.state.government.approval = minf(100.0, sim.state.government.approval + THANKS)
	_did(sim, "feast", sim.note("feast").text)


## The player's order {"do": "custom", "key": key, "on": whether it is done}: turns the feast or feeding the god first on or off, or ends a custom. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "custom":
		return false
	var info: Dictionary = practices().get(order.key, {}) # what it is about
	if info.is_empty() or info.has("law"): # a law is changed on the Government page
		return true
	if not order.on:
		sim.state.customs.on.erase(order.key)
		sim.state.customs.did.erase(order.key)
		_end(sim, order.key)
		if order.key == "tithe":
			sim.state.deeds.tithe = false
	elif info.has("does"):
		sim.state.customs.on[order.key] = sim.state.customs.on.get(order.key, sim.day)
	return true


## How much sooner the god is brought food, as a share of its belly.
static func sooner(sim: Sim) -> float:
	return SOONER if sim.state.customs.on.has("god_first") else 0.0


## While the god is hungry, adults who feed it first wait a little longer to eat.
static func hungry_at(sim: Sim, p: Person) -> float:
	return WAITS if sim.god and sim.state.customs.on.has("god_first") and sim.god.hunger < GOD_HUNGRY and p.age_years >= CHILD else 1.0


## What `p` thinks of dark act `act`, for who would do it: USED_TO if they grew up with it.
static func used_to(sim: Sim, p: Person, act: String) -> float:
	return USED_TO if practices().has(act) and stand(sim, p, act) > 0 else 0.0


## What people grew up with pleases them, and what they find strange doesn't.
static func mood(sim: Sim, p: Person) -> Array:
	var out: Array = [] # the reasons
	var ours := 0.0 # from all they grew up with
	for key in sim.state.customs.list:
		var side := stand(sim, p, key) # how they stand to it
		var info: Dictionary = practices()[key] # what it is
		if side > 0:
			ours += OURS
			if info.has("eases"):
				out.append(["Used to it since childhood: " + info.name.to_lower(), float(info.eases)])
		elif side < 0 and info.minds > 0:
			out.append(["Can't get used to it: " + info.name.to_lower(), -float(info.minds)])
	if ours > 0.0:
		out.append(["The customs they grew up with", minf(MOST, ours)])
	return out


## Warns of a feast there isn't enough for, and of what Reckonings knows is coming.
static func alerts(sim: Sim) -> Array:
	var out := Reckonings.warnings(sim) # the warnings
	var left := FEAST_DAY - sim.day % Sim.DAYS_PER_YEAR # days until the feast
	if sim.state.customs.on.has("feast") and left in [1, 2, 3] and Government.food_days(sim) <= PLENTY:
		out.append("The yearly feast is in %d days, and there isn't food for more than %d. Store more, or there is no feast" % [left, int(PLENTY)])
	return out


## How `p` stands to each custom, on the Thoughts tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts":
		return []
	var out: Array = [] # the lines
	for pair in [[1, "Grew up with: ", "good"], [-1, "Came later, and finds strange: ", "plain"]]:
		var some: Array = sim.state.customs.list.keys().filter(func(key: String) -> bool: return stand(sim, p, key) == pair[0]) # the customs they feel this way about
		if not some.is_empty():
			out.append([pair[1] + ", ".join(some.map(func(key: String) -> String: return practices()[key].name.to_lower())), pair[2]])
	return out
