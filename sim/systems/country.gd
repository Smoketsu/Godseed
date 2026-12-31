class_name Country
extends RefCounted
## The country around the village: its lands, and where the settlements of Trade and the places of Expeditions lie. The World map page draws it.
## The village hears of more places over the years: kinds of place put together from parts, by chance. Each can be searched a few times and is then gone.
## (WorldMap is something else: the village's own ground.)
## data/biomes.json holds the lands by ID, which are those the village itself can stand in. data/more/country.json holds
##   lands  land -> slow (how much longer a road through it takes, 1 if left out), share (of its cells that have a picture),
##          and what the picture is: "picture", a place in the atlas, or "peak", the height of a mountain in pixels
##   likes  place -> the lands it would rather lie in
##   about  words that go before a new place's noun
##   kinds  kind of new place -> nouns, signs (what is heard of it), texts, likes, finds (item -> [fewest, most] for a pair), meets, and maybe study and recruit
##
## sim.state.country holds
##   lands  land of each cell, row by row; "" is water
##   spots  place -> its cell
##   found  new place -> what it is, as in Expeditions.places(), with sign, kind and left (times it can still be searched)
##   heard  new places heard of so far
##   last   day the last was heard of
## A place is a faction, for its settlement, or a key of Expeditions.places().
## In every function here `sim` is the game and `key` is a place.

## Cells across and down.
const SIZE := Vector2i(25, 13)
## The village's cell.
const HOME := Vector2i(12, 6)
## Patches of land scattered over the country, not counting the village's own. Unit: patches.
const PATCHES := 22
## How high the noise must be for water. Unit: noise, -1 to 1.
const WATER := 0.38
## How far away a place is put for each of the "days" in its data. Unit: cells.
const REACH := 2.5
## Cells of easy land that make a day's journey, there and back.
const PACE := 3.2
## How much longer the way round water takes. Unit: multiplier.
const ROUND := 1.6
## Shortest and longest journey, there and back. Unit: days.
const DAYS := [2, 5]
## Room each place needs for its name, across and down. Unit: cells.
const ROOM := Vector2(5, 2)
## Most new places at one time. Unit: places.
const MOST := 4
## Shortest time between two of them. Unit: days.
const QUIET := 5
## Fewest and most times a new place can be searched.
const SEARCHES := [1, 3]
## Who tells of a new place, event -> the start of the sentence.
const TELLS := {"trader": "The trader spoke of", "caravan_back": "On the road, the caravan heard of", "trip_back": "On the way, the party heard of", "joined": "A newcomer spoke of"}


## Makes the country from the game's own random numbers, around the land the village stands in.
static func start(sim: Sim) -> Dictionary:
	var rng := sim.rng("country") # its random numbers
	var noise := FastNoiseLite.new() # bends the edges of the lands, and makes lakes
	noise.seed = rng.randi()
	noise.frequency = 0.12
	var patches: Array = [[Vector2(HOME), sim.map.biome]] # [middle, land] of each patch
	for k in PATCHES:
		patches.append([Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y), Data.biomes.keys()[rng.randi() % Data.biomes.size()]])
	var out := {"lands": [], "spots": {}, "found": {}, "heard": 0, "last": 0} # what to remember
	for y in SIZE.y:
		for x in SIZE.x:
			var bent := Vector2(x + noise.get_noise_2d(x * 2, y * 2 + 500) * 3.0, y + noise.get_noise_2d(x * 2 + 500, y * 2) * 3.0) # the cell, a little out of place
			var nearest: Array = patches.reduce(func(a: Array, b: Array) -> Array: return b if bent.distance_squared_to(b[0]) < bent.distance_squared_to(a[0]) else a) # its patch
			var near_home := maxi(absi(x - HOME.x), absi(y - HOME.y)) <= 1 # whether it is the village's own land
			out.lands.append(sim.map.biome if near_home else ("" if noise.get_noise_2d(x, y) > WATER else nearest[1]))
	for key in Trade.list():
		out.spots[key] = _spot(rng, out, Data.more.country.own.likes.get(key, []), Trade.list()[key].days)
	for key in Expeditions.places(sim):
		out.spots[key] = _spot(rng, out, Data.more.country.own.likes.get(key, []), Expeditions.places(sim)[key].days)
	return out


## A cell for a place about `far` days away: dry, clear of the names of other places in `country`, and in one of the lands it `likes` if there is one. Uses `rng`.
static func _spot(rng: RandomNumberGenerator, country: Dictionary, likes: Array, far: float) -> Vector2i:
	var best := HOME # best cell so far
	var most := -INF # its score
	for y in SIZE.y - 1:
		for x in range(1, SIZE.x - 1):
			var c := Vector2i(x, y) # one cell
			var land: String = country.lands[y * SIZE.x + x] # its land
			if land == "":
				continue
			var off := maxf(0.0, absf(Vector2(c - HOME).length() - far * REACH) - REACH / 2.0) # cells too near or too far; better than covering a name
			var room := 1.0 # 1 when no other name is in the way
			for other: Vector2i in [HOME] + country.spots.values():
				room = minf(room, maxf(absi(x - other.x) / ROOM.x, absi(y - other.y) / ROOM.y))
			var score := room * 8.0 - off + float(land in likes) + rng.randf() * 0.9 # how well it suits
			if score > most:
				most = score
				best = c
	return best


## Whoever comes from outside may tell of a new place. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	var mine: Dictionary = sim.state.get("country", {}) # shorthand
	if TELLS.has(event.kind) and not mine.is_empty() and mine.get("found", {}).size() < MOST and sim.day >= mine.get("last", 0) + QUIET and sim.rng("country").randf() < sim.tune.rumours:
		sim.note("rumour", null, null, "%s %s" % [TELLS[event.kind], Expeditions.title(sim, hear(sim))])


## Puts together a new place from the parts in the data, of a kind that isn't on the map now if there is one, and puts it there. Returns its key.
static func hear(sim: Sim) -> String:
	var mine: Dictionary = sim.state.country # shorthand
	var rng := sim.rng("country") # its random numbers
	var own: Dictionary = Data.more.country.own # the parts
	var pick := func(choices: Array) -> Variant: return choices[rng.randi() % choices.size()] # one of them, by chance
	var found: Dictionary = mine.get_or_add("found", {}) # the new places there are; a save from before them has none
	var taken := found.values().map(func(place: Dictionary) -> String: return place.kind) # their kinds
	var free: Array = own.kinds.keys().filter(func(name: String) -> bool: return name not in taken) # the other kinds
	var kind: String = pick.call(free if not free.is_empty() else own.kinds.keys()) # what it is
	var parts: Dictionary = own.kinds[kind] # what it is made from
	var place := {"kind": kind, "name": "the %s %s" % [pick.call(own.about), pick.call(parts.nouns)], "sign": pick.call(parts.signs), "text": pick.call(parts.texts), "days": rng.randi_range(2, 4), "finds": {}, "study": parts.get("study", 0), "recruit": parts.get("recruit", 0.0), "meets": Founding.shuffled(rng, parts.meets).slice(0, 3), "left": rng.randi_range(SEARCHES[0], SEARCHES[1])} # the new place
	for item in parts.finds:
		place.finds[item] = rng.randi_range(int(parts.finds[item][0]), int(parts.finds[item][1]))
	mine.heard = mine.get("heard", 0) + 1
	mine.last = sim.day
	var key := "new_%d" % mine.heard # never used twice
	found[key] = place
	mine.spots[key] = _spot(rng, mine, parts.likes, place.days)
	return key


## A party has come back from place `key`. A new place that has been searched often enough leaves the map.
static func searched(sim: Sim, key: String) -> void:
	var place: Dictionary = sim.state.country.get("found", {}).get(key, {}) # it, if it is a new one
	if place.is_empty():
		return
	place.left -= 1
	if place.left <= 0:
		sim.state.country.found.erase(key)
		sim.state.country.spots.erase(key)
		sim.note("emptied", null, null, place.name)


## Land of cell `c`, or "" for water.
static func land(sim: Sim, c: Vector2i) -> String:
	return sim.state.country.lands[c.y * SIZE.x + c.x]


## Lands on the straight way from the village to place `key`, one for each cell of the way, its own last.
static func way(sim: Sim, key: String) -> Array:
	var to: Vector2i = sim.state.country.spots[key] # where it leads
	var steps := maxi(1, ceili(Vector2(to - HOME).length())) # cells on the way
	return range(1, steps + 1).map(func(k: int) -> String: return land(sim, Vector2i(Vector2(HOME).lerp(to, k / float(steps)).round())))


## How long people take to `key` and back: longer for a far place, and through slow land. Unit: days.
static func days(sim: Sim, key: String) -> int:
	var slow := 0.0 # the way, in cells of easy land
	for name in way(sim, key):
		slow += ROUND if name == "" else float(Data.more.country.own.lands.get(name, {}).get("slow", 1.0))
	return clampi(roundi(slow / PACE), DAYS[0], DAYS[1])


## Everyone the village knows to be on a road, as [place, how far from the village (0) to it (1), who]. Who is "party", "caravan" or "raiders".
static func travellers(sim: Sim) -> Array:
	var out: Array = [] # what was found
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	var caravan: Dictionary = sim.state.trade.caravan # the caravan away
	var raids: Dictionary = sim.state.raids # the next attack
	if not trip.is_empty():
		out.append([trip.place, _along(sim, trip.place, trip.back), "party"])
	if not caravan.is_empty():
		out.append([caravan.to, _along(sim, caravan.to, caravan.back), "caravan"])
	if raids.next > 0.0 and raids.seen and raids.from:
		out.append([raids.from, clampf(raids.next - sim.day - sim.day_time, 0.0, 1.0), "raiders"])
	return out


## How far out people are who went to `key` and will be home on day `back`: 0 at the village, 1 when they are there.
static func _along(sim: Sim, key: String, back: int) -> float:
	var left := (back - sim.day - sim.day_time) / float(days(sim, key)) # share of the journey still ahead
	return clampf(1.0 - absf(2.0 * left - 1.0), 0.0, 1.0)
