class_name Comfort
extends RefCounted
## How well people live, what the colony owns, and what people expect because of it. data/more/comfort.json holds the steps and what counts.
##
## Every room has a comfort from 0 to 100, the sum of its "parts": being one proper type, a floor, space, warmth, clean floors and something cosy.
## Someone's comfort is mostly the room they sleep in, then the best room with a table, then how many kinds of workplace the village has.
## What people expect follows the colony's wealth, in "steps". Everything here moves over days, so nothing hits a village at once.
##
## sim.state.comfort holds
##   felt     the wealth that people have got used to, in value points as Factions.worth()
##   step     place in "steps" that it has reached
##   rooms    first tile of each room -> its comfort
## Person.more.comfort holds
##   has      the comfort they have got used to, 0 to 100
##   expects  the comfort they expect, 0 to 100
##   short    how long they have had less than they expect, in days
## In every function here `sim` is the game, `p` is a person and `room` is the first tile of a room, as WorldMap.room_of() gives it.

## Time between two looks at everyone's comfort. Unit: ticks.
const EVERY := Sim.SLOW * 5
## Share of the way that felt wealth moves toward the real one in a day, when that is higher. Unit: share.
const RICHER := 0.1
## The same when it is lower. Unit: share.
const POORER := 0.3
## A step is lost only when wealth falls below this much of what it took. Unit: share.
const KEEPS := 0.85
## Share of the way that people get used to a change in their comfort in a day. Unit: share.
const SETTLES := 0.3
## How fast what someone expects rises. Unit: comfort points a day.
const HOPES := 2.0
## How fast it falls. Unit: comfort points a day.
const MAKES_DO := 5.0
## People also get used to what they have: they come to expect this much less than it. Unit: comfort points.
const USED_TO := 15.0
## What someone who sleeps anywhere expects, beside others. Unit: share.
const EASY := 0.6
## Mood for each point of comfort above what they expect. Unit: mood points.
const PLEASED := 0.3
## Mood lost for each point below it. Unit: mood points.
const MISSED := 0.15
## Days short of what they expect until the loss of mood has doubled. Unit: days.
const TIRES := 10.0
## The most mood it can give. Unit: mood points.
const BEST := 5.0
## The most it can take, too little to break anyone by itself. Unit: mood points.
const WORST := -12.0
## Mood at which falling short stops hurting, as people have worse worries. A breakdown takes a lower mood still. Unit: mood points.
const WORRIED := 15.0
## Mood from which it hurts in full. Unit: mood points.
const SETTLED := 40.0
## Mood below which the player is warned, averaged over everyone. Unit: mood points.
const GRUMBLE := -4.0
## How much of someone's comfort comes from where they sleep, where they eat, and the village's workplaces. Unit: share.
const SHARES := {"bed": 0.6, "table": 0.25, "facilities": 0.15}
## Comfort of a bed or table out of doors. Unit: comfort points.
const OUTDOORS := 8.0
## Tiles each piece of furniture needs for a room to feel roomy. Unit: tiles.
const ROOMY := 5.0
## Air at which a room is as warm as anyone wants; the loss is even down to freezing. Unit: degrees C.
const SNUG := 14.0


## Nobody expects anything yet, also in a save from before comfort.
static func start(_sim: Sim) -> Dictionary:
	return {"felt": 0.0, "step": 0, "rooms": {}}


## What `p` keeps about comfort. Someone new has got used to nothing.
static func mine(p: Person) -> Dictionary:
	if not p.more.has("comfort"):
		p.more.comfort = {"has": 0.0, "expects": 0.0, "short": 0.0}
	return p.more.comfort


## Everything the colony owns: its stores, the gear people carry and what it has built. Unit: value points; one piece of wood is worth 1.
static func wealth(sim: Sim) -> float:
	var out := 0.0 # value so far
	for item in sim.items.values():
		out += item.count * Factions.worth(Quality.key(item.kind, item.mark))
	for p in sim.residents():
		for slot in p.gear:
			out += Factions.worth(p.gear[slot].kind) * Quality.life(p.gear[slot])
	for b in sim.buildings.values():
		if b.built:
			var cost: Dictionary = Data.buildings[b.kind].cost # what went into it
			for kind in cost:
				out += cost[kind] * Factions.worth(kind) * Quality.life(b.more.get("mark", {}))
	return out + sim.map.floor_at.count(1) * Factions.worth("wood") + sim.map.floor_at.count(2) * Factions.worth("brick")


## The step people have reached: its name, wealth, expects and hopes.
static func step(sim: Sim) -> Dictionary:
	return Data.more.comfort.own.steps[sim.state.comfort.step]


## People slowly notice that the village is richer, and sooner that it is poorer.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.comfort # shorthand
	var now := wealth(sim) # what there is
	state.felt = lerpf(state.felt, now, RICHER if now > state.felt else POORER)
	var steps: Array = Data.more.comfort.own.steps # shorthand
	if state.step + 1 < steps.size() and state.felt >= steps[state.step + 1].wealth * sim.tune.expect_wealth:
		state.step += 1
		sim.note("expect_more", null, null, step(sim).hopes)
	elif state.step > 0 and state.felt < steps[state.step].wealth * sim.tune.expect_wealth * KEEPS:
		state.step -= 1
		sim.note("expect_less", null, null, step(sim).hopes)


## Everyone gets a little more used to how they live, and what they expect moves with it.
static func update(sim: Sim) -> void:
	if sim.tick % EVERY:
		return
	var days := EVERY / sim.day_ticks() # share of a day since the last look
	var rooms := {} # first tile -> comfort
	for room in sim.map.all_rooms():
		rooms[room] = of_room(sim, room)
	sim.state.comfort.rooms = rooms
	var common := shared(sim) # what is the same for everyone
	for p in sim.living():
		var state := mine(p) # shorthand
		state.has = lerpf(state.has, around(sim, p, common), minf(1.0, SETTLES * days))
		var aim := maxf(float(step(sim).expects), state.has - USED_TO) * (EASY if Traits.has(p, "sleeps_anywhere") else 1.0) # what they will come to expect
		state.expects = move_toward(state.expects, aim, (HOPES if aim > state.expects else MAKES_DO) * days)
		state.short = state.short + days if state.has < state.expects else maxf(0.0, state.short - days * 3.0)


## Each part of the comfort of `room`, part -> share of the most it can give, from 0 to 1.
static func parts(sim: Sim, room: int) -> Dictionary:
	var tiles: PackedInt32Array = sim.map.all_rooms()[room] # its tiles
	var floors := 0 # tiles with a floor
	var dirt := 0.0 # dirt on all of them
	var pieces := 0 # furniture that takes up space
	var cosy := 0.0 # what rugs and armchairs give
	for i in tiles:
		floors += int(sim.map.floor_at[i] > 0)
		dirt += sim.map.dirt[i]
		var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
		if b and b.built:
			var gives: float = Data.buildings[b.kind].get("cosy", 0.0) # 0 for ordinary furniture
			cosy += gives
			pieces += int(gives == 0.0 or Data.buildings[b.kind].has("as"))
	var key := Rooms.kind(sim, room) # its type
	return {
		"proper": Data.more.comfort.own.proper.get(key, 0.0),
		"floor": float(floors) / tiles.size(),
		"space": minf(1.0, tiles.size() / (ROOMY * maxi(1, pieces))),
		"warmth": 1.0 if key == "storeroom" else clampf(sim.map.room_temp.get(room, sim.outdoor) / SNUG, 0.0, 1.0),
		"clean": 1.0 - dirt / tiles.size(),
		"cosy": minf(1.0, cosy / Data.more.comfort.own.parts.cosy.most),
	}


## How well the furniture in `room` is made, as a multiplier: the average of what its grades do.
static func made(sim: Sim, room: int) -> float:
	var total := 0.0 # what they add up to
	var pieces := 0 # furniture counted
	for i in sim.map.all_rooms()[room]:
		var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
		if b and b.built and Quality.furniture(b.kind):
			total += Quality.effect(b.more.get("mark", {}))
			pieces += 1
	return total / pieces if pieces else 1.0


## The comfort of `room`, from 0 to 100: its parts, and how well its furniture is made.
static func of_room(sim: Sim, room: int) -> float:
	var found := parts(sim, room) # shares
	return minf(100.0, made(sim, room) * found.keys().reduce(func(sum: float, part: String) -> float: return sum + found[part] * Data.more.comfort.own.parts[part].most, 0.0))


## The bed of `p`, or null.
static func bed(sim: Sim, p: Person) -> Building:
	for b in sim.buildings.values():
		if b.is_a("bed") and b.built and b.owner == p.id:
			return b
	return null


## The table in the most comfortable room, or null.
static func table(sim: Sim) -> Building:
	var best: Building = null # best so far
	for b in sim.buildings.values():
		if b.is_a("table") and b.built and (best == null or near(sim, b) > near(sim, best)):
			best = b
	return best


## The comfort around building `b`: that of its room at the last look, little out of doors, and none if `b` is null.
static func near(sim: Sim, b: Building) -> float:
	return sim.state.comfort.rooms.get(sim.map.room_of(WorldMap.index(b.cell)), OUTDOORS) if b else 0.0


## Kinds of workplace the village doesn't have, as room types.
static func missing(sim: Sim) -> Array:
	return Data.more.comfort.own.facilities.filter(func(key: String) -> bool: return key not in sim.state.rooms.types.values())


## The part of everyone's comfort that comes from the table and the workplaces of the village.
static func shared(sim: Sim) -> float:
	var all: Array = Data.more.comfort.own.facilities # every kind of workplace
	return near(sim, table(sim)) * SHARES.table + 100.0 * (all.size() - missing(sim).size()) / all.size() * SHARES.facilities


## The comfort `p` lives in now, from 0 to 100, before they have got used to it. `common` is shared(), asked once for everyone.
static func around(sim: Sim, p: Person, common: float) -> float:
	return near(sim, bed(sim, p)) * SHARES.bed + common


## What would help `room` most, as [comfort points, words]. `use` is "bed" or "table", or "" for no use in particular.
static func lacks(sim: Sim, room: int, use: String) -> Array:
	var best := [0.0, ""] # the most helpful so far
	var found := parts(sim, room) # shares
	for part in found:
		var info: Dictionary = Data.more.comfort.own.parts[part] # its size and words
		var gain: float = (1.0 - found[part]) * info.most # what is left to win
		if gain > best[0] + 0.01 and (info.has("words") or info.has(use)):
			best = [gain, info[use] if info.has(use) else info.words]
	return best


## What would make `p` most comfortable, in words, or "" if nothing would.
static func wish(sim: Sim, p: Person) -> String:
	var best := [0.0, ""] # the most helpful so far
	for pair in [["bed", bed(sim, p), "where they sleep"], ["table", table(sim), "where people eat"]]:
		var b: Building = pair[1] # what they use
		var room := sim.map.room_of(WorldMap.index(b.cell)) if b else -1 # where it is
		var one := [40.0, "a %s in a closed room" % pair[0] if b else "a %s" % pair[0]] # what it needs
		if room >= 0:
			one = lacks(sim, room, pair[0])
			if one[1] and not Data.more.comfort.own.parts.proper.values().has(one[1]):
				one[1] += " " + pair[2]
		if one[0] * SHARES[pair[0]] > best[0]:
			best = [one[0] * SHARES[pair[0]], one[1]]
	var none := missing(sim) # workplaces to build
	if not none.is_empty() and 100.0 / Data.more.comfort.own.facilities.size() * SHARES.facilities > best[0]:
		best = [0.0, "a " + Data.more.rooms.own.types[none[0]].name.to_lower()]
	return best[1]


## Mood points that comfort gives or takes from `p` now.
static func feels(sim: Sim, p: Person) -> float:
	var state: Dictionary = p.more.get("comfort", {}) # what they are used to
	if state.is_empty():
		return 0.0
	var gap: float = state.has - state.expects # above 0 if they live better than they expect
	if gap > 0.0:
		return minf(BEST, gap * PLEASED) * sim.tune.comfort_mood
	return maxf(WORST, gap * MISSED * (1.0 + minf(1.0, state.short / TIRES))) * clampf(inverse_lerp(WORRIED, SETTLED, p.mood), 0.0, 1.0) * sim.tune.comfort_mood


## Living better than they expect cheers people, and worse wears on them.
static func mood(sim: Sim, p: Person) -> Array:
	var points := feels(sim, p) # what it does
	return [] if absf(points) < 0.5 else [["Comfortable here" if points > 0.0 else "Expects to live better", points]]


## The mood that comfort gives or takes, averaged over everyone.
static func average(sim: Sim) -> float:
	return sim.living().reduce(func(sum: float, p: Person) -> float: return sum + feels(sim, p), 0.0) / maxi(1, sim.living().size())


## What would help the most people, in words.
static func common_wish(sim: Sim) -> String:
	var votes := {} # wish -> how many have it
	for p in sim.living():
		var one := wish(sim, p) # theirs
		votes[one] = votes.get(one, 0) + 1
	return votes.keys().reduce(func(best: String, one: String) -> String: return one if votes[one] > votes.get(best, 0) else best, "")


## What `p` has, expects and would like, for the Thoughts tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts" or not p.more.has("comfort") or p is God:
		return []
	var state := mine(p) # shorthand
	var out := [["Comfort %d, expects %d" % [roundi(state.has), roundi(state.expects)], "good" if state.has >= state.expects else "bad"]] # the lines
	var hope := wish(sim, p) # what would help
	if hope:
		out.append(["Would like %s" % hope, "quiet"])
	return out
