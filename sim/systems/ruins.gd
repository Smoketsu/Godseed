class_name Ruins
extends RefCounted
## When nobody is left. The god waits among the graves and finds its own food, or the egg waits, while weeds and weather take the village back.
## After a season or more a few wanderers come, and the game goes on with them in the same place. It is lost only when the god is dead as well.
## Then the whole story is told, and a new game can begin in the same country, where this village is a ruin that a party can visit.
##
## sim.state.ruins holds
##   since  day the last person died or left, -1 while anyone lives here
##   due    day wanderers come
##   began  day the people here now, or those before them, came: 0, or when wanderers last came
##   times  how often people have started again here
##   over   true once the game is lost
## In every function here `sim` is the game.

## Fewest and most days until someone comes. Nobody comes in winter. Unit: days.
const WAITS := [5, 9]
## Fewest and most who come. Unit: people.
const COME := [1, 3]
## What each brings: an item and how many. Unit: pieces.
const BRINGS := {"meal": 8, "wood": 20}
## Chance each day that something made of wood falls down. Unit: share.
const FALLS := 0.05
## Chance each day that a weed comes up on a bare tile near the village, and how far from the egg. Unit: share, tiles.
const WEEDS := [0.02, 25]
## Hunger it never falls below while it is alone, as it finds its own food. Unit: need points.
const FORAGES := 0.35
## How well it looks after its own wounds. Unit: care, as a healer's.
const LICKS := 0.4
## Days without raiders and wolves from any day on which nobody lives here: there is nothing to take. Unit: days.
const PEACE := 4.0
## How gentle it must be to welcome them, and how cruel to frighten them. Unit: score.
const KIND := 0.0
## See KIND. Unit: score.
const CRUEL := -0.35
## Food a kind one brings, in pieces for each of them.
const GIVES := 6
## What they think of it then: after a welcome, and after a fright. Unit: opinion points.
const FIRST := [25, -35]
## What that does to their mood, and how long. Unit: mood points, days.
const FELT := [8.0, -10.0, 5.0]


## People live here.
static func start(_sim: Sim) -> Dictionary:
	return {"since": -1, "due": -1, "began": 0, "times": 0, "over": false}


## True while nobody lives here.
static func empty(sim: Sim) -> bool:
	return sim.state.has("ruins") and sim.state.ruins.since >= 0


## Days since the first of the people here came. What gets harder over the years goes by this, so that wanderers get a fresh start. Unit: days.
static func lived(sim: Sim) -> int:
	return sim.day - (sim.state.ruins.began if sim.state.has("ruins") else 0)


## The last person has gone. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind not in ["all_dead", "all_gone"] or not sim.state.has("ruins") or empty(sim):
		return
	var own: Dictionary = sim.state.ruins # shorthand
	own.since = sim.day
	own.due = sim.day + sim.rng("ruins").randi_range(WAITS[0], WAITS[1])
	for p in sim.people.values(): # nobody is left to hold a wake, and strangers won't
		p.mourned = p.mourned or not p.alive
	sim.state.lineage.last = sim.day # whoever comes next are not the founders
	sim.state.migrants.merge({"due": -1, "group": []}, true)
	sim.state.squads.wolves = -1.0
	for c in Prisoners.all(sim).filter(func(one: Creature) -> bool: return Prisoners.held(one)): # nobody holds them now
		Prisoners._walk_off(sim, c)
	if Mortal.gone(sim):
		_end(sim)
		return
	_peace(sim)
	sim.note("alone", null, null, "%s waits among the graves. It has brought something to each of them." % sim.god.name if sim.god else "The fires burn down. The egg is still warm, on the side where people used to sit.")


## Nobody attacks an empty village, or those who have just come to it.
static func _peace(sim: Sim) -> void:
	sim.state.squads.mercy = maxf(sim.state.squads.mercy, sim.day + PEACE)


## The god is dead and nobody is left: the story is told for the last time.
static func _end(sim: Sim) -> void:
	sim.state.ruins.over = true
	sim.note("the_end")
	Lineage.write(sim, "The whole story")


## A god that is alone finds its own food and licks its wounds, and one that dies then ends the game.
static func update(sim: Sim) -> void:
	if not empty(sim) or sim.state.ruins.over:
		return
	if sim.god:
		sim.god.hunger = maxf(FORAGES, sim.god.hunger)
		for w in sim.god.wounds:
			if w.care == 0.0:
				w.care = LICKS
				w.bad = false
				w.bleeding *= 1.0 - LICKS
	elif Mortal.gone(sim):
		_end(sim)


## What was built falls down, weeds come up, and one day somebody comes.
static func new_day(sim: Sim) -> void:
	var own: Dictionary = sim.state.ruins # shorthand
	if not empty(sim) or own.over:
		return
	_peace(sim)
	var stream := sim.rng("ruins") # random numbers for it
	for b in sim.buildings.values():
		if b.kind not in Data.more.ruins.own.lasts and (not b.built or stream.randf() < FALLS):
			b.rebuild = false
			sim.remove_building(b)
	for y in range(-WEEDS[1], WEEDS[1] + 1):
		for x in range(-WEEDS[1], WEEDS[1] + 1):
			var c := sim.egg.cell + Vector3i(x, y, 0) # one tile
			if WorldMap.inside(c) and stream.randf() < WEEDS[0] and _bare(sim, c):
				sim.map.set_feature(WorldMap.index(c), WorldMap.Feature.BUSH if stream.randf() < 0.6 else WorldMap.Feature.TREE)
	if sim.day % Sim.DAYS_PER_SEASON == 0 and sim.day > own.since:
		sim.note("overgrown", null, null, "%d graves, and young trees between the houses." % sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == "grave").size())
	if sim.day >= own.due and sim.season() != 3:
		arrive(sim)


## True if a weed can come up on tile `c`: open ground outdoors with nothing on it. Old fields count, and paved roads don't.
static func _bare(sim: Sim, c: Vector3i) -> bool:
	var i := WorldMap.index(c) # the tile
	return sim.map.terrain[i] in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL] and sim.map.feature[i] in [WorldMap.Feature.NONE, WorldMap.Feature.CROP] and sim.map.building_at[i] == 0 and sim.map.floor_at[i] == 0 and sim.map.item_at[i] == 0 and sim.map.room_of(i) < 0 and WorldMap.distance(c, sim.egg.cell) > 4.0 and not sim.beings().any(func(p: Person) -> bool: return p.cell == c)


## Wanderers come, and the god greets them in its own way. They start again with what is left, as a Hearth.
static func arrive(sim: Sim) -> void:
	var own: Dictionary = sim.state.ruins # shorthand
	var stream := sim.rng("ruins") # random numbers for it
	own.since = -1
	own.due = -1
	own.times += 1
	own.began = sim.day
	sim.state.growing.stage = 0
	for i in sim.map.zone_cells(WorldMap.Zone.FIELD).keys(): # the old fields have gone wild
		sim.map.set_zone(i, 0)
	var from := Migrants.edge(sim) # where they walk in
	var group: Array = [] # who they are
	for k in stream.randi_range(COME[0], COME[1]):
		var p := Founding.newcomer(sim) # one of them
		p.hunger = 0.6
		p.rest = 0.6
		for q in group:
			p.opinion[q.id] = Sim.FELLOW_OPINION
			q.opinion[p.id] = Sim.FELLOW_OPINION
		sim.add_person(p, from)
		group.append(p)
		for kind in BRINGS:
			sim.drop(kind, BRINGS[kind], from)
	var names := Tale.list(group.map(func(p: Person) -> String: return p.name)) # what they are called
	sim.note("wanderers", null, null, "%s came over the edge of the crater, %s, and stopped at the first grave." % [names, "looking for the god people talk about" if sim.god else "following a light that turned out to be an egg"])
	if sim.god == null:
		return
	var nice: float = sim.god.temper.gentle + Deeds.rule(sim) / 200.0 # its nature, and what it was taught here
	sim.god.caretaker = 0
	for p in group:
		sim.god.opinion[p.id] = 10 if nice > CRUEL else -10
		if nice > KIND:
			GodMind.feels(p, FIRST[0], "brought us food when we came")
			p.remember("welcome", "%s brought us food" % sim.god.name, FELT[0], sim.tick + sim.ticks(FELT[2]))
		elif nice < CRUEL:
			GodMind.feels(p, FIRST[1], "was waiting between the graves")
			p.remember("welcome", "It was waiting for us", FELT[1], sim.tick + sim.ticks(FELT[2]))
	if nice > KIND:
		sim.drop("berries", GIVES * group.size(), from)
		sim.note("welcome")
	elif nice < CRUEL:
		sim.note("unwelcome")


## What a new game can find of this one: the country around it, its heirlooms, and a few words.
static func legacy(sim: Sim) -> Dictionary:
	var left: Array = Heirlooms.list(sim).values().filter(func(one: Dictionary) -> bool: return one.place == "").map(func(one: Dictionary) -> Dictionary: return {"kind": one.kind, "name": one.name, "quality": one.quality, "story": one.story.duplicate(true)}) # its heirlooms
	@warning_ignore("integer_division")
	return {"biome": sim.map.biome, "country": sim.state.country.duplicate(true), "left": left, "text": "Walls, and %d graves. People lived here for %d years. Somebody had planted flowers by the door." % [sim.people.values().filter(func(p: Person) -> bool: return not p.alive).size(), sim.day / Sim.DAYS_PER_YEAR + 1]}


## Puts the village that `old`, from legacy(), describes into the country of the new game `sim`, as a place a party can visit.
static func remember(sim: Sim, old: Dictionary) -> void:
	var country: Dictionary = old.country.duplicate(true) # the same lands and settlements
	for key in country.get("found", {}).keys():
		if key.begins_with("lost_"): # places that only mattered to the old village
			country.found.erase(key)
			country.spots.erase(key)
	country.get_or_add("found", {})
	country.last = 0
	sim.state.country = country
	var finds := {"scrap": 15, "cloth": 6} # what is still there
	for one in old.left:
		var id := Heirlooms.adopt(sim, one) # the heirloom in this game
		finds[Heirlooms._key(Heirlooms.list(sim)[id], id)] = 1
	country.found.old_home = {"kind": "lost", "name": "the old village", "sign": "a crater where people used to live", "text": old.text, "days": 3, "finds": finds, "study": 20, "recruit": 0.0, "meets": ["cellar", "storm"], "left": 1}
	country.spots.old_home = Country._spot(sim.rng("ruins"), country, [], 3.0)


## Says that nobody lives here, or that it is over.
static func alerts(sim: Sim) -> Array:
	if not empty(sim):
		return []
	return [["Nobody is left. The Menu has the whole story, and a way to begin again", {"window": "menu"}]] if sim.state.ruins.over else [["Nobody lives here. Let time pass: someone may come", {"speed": 1}]]
