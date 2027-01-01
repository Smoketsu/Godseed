class_name Expeditions
extends RefCounted
## Two to four people go to one of five places, or one they heard of later (see Country), and come back days later, after one written choice on the way.
## data/more/expeditions.json holds the places and what may be met ("meets"). A place has days (how far away Country puts it), finds (item -> pieces for a pair), study (seconds of work
## on the idea being studied) and maybe recruit (chance that someone joins) and please (faction -> points). A meeting has options, each with a chance of
## "good" rather than "bad", and maybe a skill or a trait someone needs. The first option is always safe. What an outcome may hold:
##   said     what happened, with {who} for the person it happened to
##   items    item -> pieces          study    seconds of work      please   faction -> points      recruit  true: someone comes home with them
##   hurt     size of a wound         part     where it is          deadly   chance that they die of it on the way
##   loses    share of the finds      late     days added           hungry   true: they come home starving
##
## sim.state.expeditions holds
##   trip     the party away now, or empty: place, people (IDs), back (day), asks (day of the choice), meet (key, "" until then), chosen (option, -1 until then),
##            items, study, hurt ([person ID, part, size, whether it kills them] lists), recruits, hungry and said
##   visited  place -> times someone has come back from there
## In every function here `sim` is the game and `place` is a key of "places".

## Fewest and most people in a party. Unit: people.
const PARTY := [2, 4]
## Fewest people who must stay at home. Unit: people.
const HOME := 2
## Worth of the food each person takes for each day. Unit: value points.
const FOOD := 5.0
## How much each level of skill above or below a middling 5 changes the chance that a choice goes well. Unit: share.
const SKILL := 0.04


## Nobody is away.
static func start(_sim: Sim) -> Dictionary:
	return {"trip": {}, "visited": {}}


## Every place a party can go, key -> what it is: the five in the data, then those the village has heard of since.
static func places(sim: Sim) -> Dictionary:
	return Data.more.expeditions.own.places.merged(sim.state.get("country", {}).get("found", {}))


## True if `place` is only a rumour: the village has heard of it, and nobody has come back from there.
static func rumour(sim: Sim, place: String) -> bool:
	return places(sim)[place].has("sign") and not sim.state.expeditions.visited.has(place)


## What people call `place`: by its name, or while it is a rumour by what they heard.
static func title(sim: Sim, place: String) -> String:
	return places(sim)[place]["sign" if rumour(sim, place) else "name"]


## Worth of the food `count` people need for a trip to `place`.
static func food_for(sim: Sim, place: String, count: int) -> float:
	return Country.days(sim, place) * count * FOOD


## Why the people with IDs `ids` can't set out for `place`, or "" if they can. The page shows this text.
static func refusal(sim: Sim, place: String, ids: Array) -> String:
	if not sim.state.expeditions.trip.is_empty():
		return "A party is already out"
	if ids.size() < PARTY[0] or ids.size() > PARTY[1]:
		return "Choose two to four people"
	for id in ids:
		if not sim.people.has(id) or not fit(sim, sim.people[id]):
			return "Someone chosen can't go"
	if sim.living().size() - ids.size() < HOME:
		return "At least two people must stay"
	return "" if not Factions.parcel(sim, food_for(sim, place, ids.size())).is_empty() else "Not enough food in store for the trip"


## True if person `p` is well enough and old enough to go.
static func fit(_sim: Sim, p: Person) -> bool:
	return p.here() and not p.fallen and not Body.needs_bed(p) and p.age_years >= Government.ADULT


## The player's orders: {"do": "expedition", "place": key, "people": IDs} and {"do": "choose", "option": number}. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	match order.do:
		"expedition":
			if places(sim).has(order.place) and refusal(sim, order.place, order.people) == "":
				_leave(sim, order.place, order.people)
		"choose":
			var trip: Dictionary = sim.state.expeditions.trip # the party away
			if trip.get("meet", "") and trip.chosen < 0 and order.option >= 0 and order.option < meeting(trip).options.size() and chooser(sim, meeting(trip).options[order.option]) != null:
				_choose(sim, order.option)
		_:
			return false
	return true


## The people with IDs `ids` take food and set out for `place`.
static func _leave(sim: Sim, place: String, ids: Array) -> void:
	for pair in Factions.parcel(sim, food_for(sim, place, ids.size())):
		Factions.take(sim, pair[0], pair[1])
	var days := Country.days(sim, place) # length of the trip
	sim.note("trip_out", null, null, "%s set out for %s" % [_names(sim, ids), title(sim, place)])
	for id in ids:
		sim.go_away(sim.people[id])
	sim.state.expeditions.trip = {"place": place, "people": ids.duplicate(), "back": sim.day + days, "asks": sim.day + 1, "meet": "", "chosen": -1, "items": {}, "study": 0.0, "hurt": [], "recruits": 0, "hungry": false, "said": ""}


## Names of the people with IDs `ids`, joined for reading.
static func _names(sim: Sim, ids: Array) -> String:
	var names := ids.map(func(id: int) -> String: return sim.people[id].name) # each name
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]


## What the party in `trip` has met.
static func meeting(trip: Dictionary) -> Dictionary:
	return Data.more.expeditions.own.meets[trip.meet]


## Who in the party would carry out `option`: the best at its skill, someone with its trait, or anyone. Null if nobody can.
static func chooser(sim: Sim, option: Dictionary) -> Person:
	var best: Person = null # best so far
	for id in sim.state.expeditions.trip.people:
		var p: Person = sim.people[id] # one of them
		if option.has("trait") and not Traits.has(p, option.trait):
			continue
		if best == null or (option.has("skill") and Skills.level(p, option.skill) > Skills.level(best, option.skill)):
			best = p
	return best


## Chance from 0 to 1 that `option` goes well.
static func chance(sim: Sim, option: Dictionary) -> float:
	return clampf(option.chance + ((Skills.level(chooser(sim, option), option.skill) - 5.0) * SKILL if option.has("skill") else 0.0), 0.1, 1.0)


## The party meets something, or comes home.
static func new_day(sim: Sim) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	if trip.is_empty():
		return
	if trip.meet == "" and sim.day >= trip.asks:
		var meets: Array = places(sim)[trip.place].meets # what may be met there
		trip.meet = meets[sim.rng("expeditions").randi() % meets.size()]
		sim.note("trip_meet", null, null, meeting(trip).text)
	if sim.day >= trip.back:
		if trip.chosen < 0:
			_choose(sim, 0)
		if sim.day >= trip.back: # the choice may have cost them a day
			_return(sim)


## Repairs a game saved while a party couldn't come home, because the place they went to had been forgotten: they, and anyone else who is away
## with no party, caravan or mission to bring them back, are home at once. `sim` has just been loaded.
static func mend(sim: Sim) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	if not trip.is_empty() and not places(sim).has(trip.place):
		sim.state.expeditions.trip = {}
	var expected: Array = sim.state.expeditions.trip.get("people", []) + sim.state.trade.caravan.get("people", []) + sim.state.missions.trips.map(func(one: Dictionary) -> int: return one.who) # IDs of those who will come back by themselves
	var lost := sim.residents().filter(func(p: Person) -> bool: return p.away and p.id not in expected) # those who wouldn't
	for p in lost:
		sim.come_back(p, sim.doorstep())
	if not lost.is_empty():
		sim.note("trip_found", null, null, _names(sim, lost.map(func(p: Person) -> int: return p.id)))


## The party takes option number `number`, and it goes well or badly.
static func _choose(sim: Sim, number: int) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	var option: Dictionary = meeting(trip).options[number] # what they do
	var p := chooser(sim, option) # who does it
	var out: Dictionary = option.good if sim.rng("expeditions").randf() < chance(sim, option) else option.bad # how it goes
	trip.chosen = number
	trip.said = out.said.format({"who": p.name})
	for kind in out.get("items", {}):
		trip.items[kind] = trip.items.get(kind, 0) + int(out.items[kind])
	trip.study += out.get("study", 0.0)
	trip.back += int(out.get("late", 0))
	trip.recruits += int(out.get("recruit", false))
	trip.hungry = out.get("hungry", false)
	trip.keeps = 1.0 - out.get("loses", 0.0)
	for key in out.get("please", {}):
		Factions.please(sim, key, out.please[key])
	if out.has("hurt"):
		trip.hurt.append([p.id, out.part, out.hurt, sim.rng("expeditions").randf() < out.get("deadly", 0.0)])


## The party comes home with what it found, and what it cost.
static func _return(sim: Sim) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party that was away
	var place: Dictionary = places(sim)[trip.place] # where they were
	var mine: Dictionary = sim.state.expeditions # shorthand
	mine.trip = {}
	mine.visited[trip.place] = mine.visited.get(trip.place, 0) + 1
	for key in place.get("please", {}):
		Factions.please(sim, key, place.please[key])
	var from := Migrants.edge(sim) # where they walk in
	var party: Array = trip.people.map(func(id: int) -> Person: return sim.people[id]) # who went
	var dead: Array = trip.hurt.filter(func(h: Array) -> bool: return h[3]).map(func(h: Array) -> int: return h[0]) # who didn't live
	var back := party.filter(func(p: Person) -> bool: return p.id not in dead) # who did
	for p in back:
		sim.come_back(p, from)
		p.hunger = 0.1 if trip.hungry else 0.5
		p.rest = 0.4
		p.company = 1.0
		p.warmth = maxf(p.warmth, 0.6)
		for q in back:
			if p != q:
				Ties.feel(sim, p, q, "travelled")
	var loot: Dictionary = trip.items.duplicate() # everything they carry
	for kind in place.finds:
		loot[kind] = loot.get(kind, 0) + ceili(place.finds[kind] * party.size() / 2.0)
	var brought: Array = [] # it, in words
	for kind in loot:
		var count := mini(1 if Quality.mark(kind).has("heirloom") else loot[kind], floori(loot[kind] * trip.keeps)) # pieces that got home
		if Data.items.has(Quality.kind(kind)) and count > 0:
			Factions.bring(sim, kind, count, from)
			brought.append(Factions.goods([kind, count]))
	sim.note("trip_back", null, null, "%s came back from %s with %s. %s" % [_names(sim, back.map(func(p: Person) -> int: return p.id)) if not back.is_empty() else "Nobody", place.name, ", ".join(brought) if not brought.is_empty() else "nothing", trip.said])
	if not back.is_empty() and place.study + trip.study > 0.0:
		Research.add(sim, back[0], place.study + trip.study)
	if sim.rng("expeditions").randf() < place.get("recruit", 0.0):
		trip.recruits += 1
	for k in trip.recruits:
		var p := Founding.newcomer(sim) # who came along
		sim.add_person(p, from)
		sim.note("joined", p)
	for p in back:
		Body.ruins(sim, p)
	for h in trip.hurt:
		if h[3]:
			sim.come_back(sim.people[h[0]], from)
			sim._die(sim.people[h[0]], "what happened at %s" % place.name)
		else:
			Body.hurt(sim, sim.people[h[0]], "crush", h[1], h[2], "")
	Country.searched(sim, trip.place)
	if not back.is_empty():
		Vats.searched(sim, place.get("kind", trip.place))


## Asks for the choice while there is still time.
static func alerts(sim: Sim) -> Array:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	return ["The party has a decision to make. Answer on the Expeditions page"] if trip.get("meet", "") and trip.chosen < 0 else []
