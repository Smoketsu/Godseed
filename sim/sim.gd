class_name Sim
extends SimRecord
## The whole simulation. It knows nothing about graphics: the view reads it and sends commands to it.
## step() moves everything one equal tick. The same seed and commands always give the same result.

## Save format. Raise it when saved data changes shape, and add a step to _upgrade().
const SAVE_VERSION := 2
## Ticks in one real second at normal speed. Unit: ticks per second.
const TICKS_PER_SECOND := 10
## Days in a year. Unit: days.
const DAYS_PER_YEAR := DAYS_PER_SEASON * 4
## Days in one season. Unit: days.
const DAYS_PER_SEASON := 5
## Season names in order.
const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]
## Ticks between slow updates: plants, rooms, spoiling and the egg. Unit: ticks.
const SLOW := 20
## About how many people may plan what to do in the same tick. In a larger village they take turns over a few ticks, as all of them at once, such as at bedtime, stopped the picture. Unit: people.
const CROWD := 16.0
## Independent random streams. Every system in Data.SYSTEMS has one of its own name too, so none can disturb the others.
const STREAMS: Array[String] = ["map", "weather", "people", "social", "egg", "traits", "god"]
## Most routine events kept. Chronicle events stay, except those that fade. Unit: events.
const ROUTINE_EVENTS := 1500
## Years after which everyday events leave the Chronicle and nobody remembers what the dead thought. Unit: years.
const FADES := 3
## Fewest of the newest spoken lines kept for the Chronicle. Unit: lines.
const TALK := 400
## Food for each mouth that a village should have by winter: the season itself, and two days of spring before anything ripens. Unit: days.
const WINTER_FOOD := 7.0
## Wood for fewer days than this is an emergency: a warning shows, and people chop marked trees before other work. Unit: days.
const LOW_WOOD := 2.0
## With food for fewer days than this, people see to the fields before other work. Unit: days.
const LOW_FOOD := 5.0
## Most living people the player can pin. Unit: people.
const MAX_PINS := 3
## How much founders like each other after walking here together. Unit: opinion points.
const FELLOW_OPINION := 10
## How much family like each other at the start. Unit: opinion points.
const KIN_OPINION := 60
## How the two who arrive disliking each other feel. Unit: opinion points.
const RIVAL_OPINION := -30
## Most people at a wake. Unit: people.
const MOURNERS := 4
## Of several deaths on one day the worst hurts in full, and each further one this much as much as the one before. Unit: share.
const NEXT_GRIEF := 0.5

## Seed the world was made from. Unit: none. Range: any whole number. Changed by: set once.
var world_seed: int = 0
## Ticks since the start. Unit: ticks. Range: 0 upward. Changed by: step().
var tick: int = 0
## Whole days since the start. Unit: days. Range: 0 upward. Changed by: day_time passing 1.
var day: int = 0
## How far through the day it is; 0 is midnight and 0.5 is noon. Unit: share of a day. Range: 0 to 1. Changed by: step().
var day_time: float = 0.27
## Next permanent ID to give out. Unit: none. Range: 1 upward. Changed by: new_id().
var next_id: int = 1
## Current value of every tuning variable; see data/tuning.json. Unit: see that file. Range: see that file. Changed by: the tuning panel.
var tune: Dictionary = {}
## Random streams, name -> [seed, state]. Unit: none. Range: names in STREAMS. Changed by: saving; the live streams are in _rng.
var rng_state: Dictionary = {}
## Everyone who has ever lived here, ID -> Person. Unit: none. Range: any number. Changed by: the start of the game.
var people: Dictionary = {}
## Animals and strangers on the map, ID -> Creature. Unit: none. Range: any number. Changed by: Sim.add_creature(), their deaths, leaving the map.
var creatures: Dictionary = {}
## Every stack on the map, ID -> Item. Unit: none. Range: any number. Changed by: work, eating, spoiling.
var items: Dictionary = {}
## Every plan and building, ID -> Building. Unit: none. Range: any number. Changed by: planning, building, removal.
var buildings: Dictionary = {}
## The egg. Unit: none. Range: one. Changed by: never replaced.
var egg := Egg.new()
## The hatchling. Unit: none. Range: one, or null while it is still in the egg. Changed by: hatching.
var god: God
## The one small prayer now open: who (person ID), kind, want, words, tick, season and key (what the hatchling should stop, if that is it). Unit: see each field. Range: one, or empty. Changed by: Prayers.
var small_prayer: Dictionary = {}
## Tick before which nobody prays again. Unit: ticks. Range: 0 upward. Changed by: a prayer ending.
var next_prayer: int = 0
## The last thing anyone prayed for, so the next prayer is about something else. Unit: none. Range: any text. Changed by: Prayers.open().
var last_prayer: String = ""
## Since when each person has gone without something, "person ID|kind" -> tick. Unit: ticks. Range: 0 upward. Changed by: Prayers.update().
var needs_since: Dictionary = {}
## The tiles. Unit: none. Range: one map in the first game. Changed by: never replaced.
var map := WorldMap.new()
## Things promised to one person, key -> person ID. Keys are "c" and a tile index, "b" and a building ID, or "egg0" and "egg1". Unit: person ID. Range: any number. Changed by: tasks starting and ending.
var held: Dictionary = {}
## Event log. Each entry has id, tick, day, kind, who, whom, what, cell, map_id, notable, saw (IDs) and heard (IDs). Unit: see each field. Range: notable events plus ROUTINE_EVENTS others. Changed by: note(), gossip.
var events: Array = []
## How often each kind of event has happened. Unit: times. Range: 0 upward. Changed by: note().
var tally: Dictionary = {}
## What people said, oldest first: "tick", "day", "who" and "to" (person IDs, 0 for nobody in particular) and "text". Unit: none. Range: up to twice TALK. Changed by: _write_down().
var talk: Array = []
## Player commands with the tick each was given at, since the last checkpoint. Unit: none. Range: any number. Changed by: command(), checkpoints.
var commands: Array = []
## Meals the cooks try to keep in store. Unit: meals. Range: 0 to 200. Changed by: the Work panel.
var meal_target: int = 16
## Outdoor temperature. Unit: degrees C. Range: -60 to 60. Changed by: season, time of day, storms.
var outdoor: float = 12.0
## Day on which this winter's storm starts. Unit: days. Range: 16.5 to 18 in the first year. Changed by: the weather stream each winter.
var storm_start: float = 16.5
## Day on which the storm ends. Unit: days. Range: storm_start plus 0.5 to 0.8. Changed by: the weather stream each winter.
var storm_end: float = 17.0
## True during a storm. Unit: none. Range: true or false. Changed by: the calendar.
var storm: bool = false
## True once people have been warned of the coming storm. Unit: none. Range: true or false. Changed by: the hours before a storm, planning the next one.
var storm_warned: bool = false
## Meals eaten since the first one was cooked here. Unit: meals. Range: 0 upward. Changed by: eating.
var meals_eaten: int = 0
## IDs of people singing now. Unit: person ID. Range: any living people. Changed by: evenings at the fire.
var singers: Array = []
## Tick at which the song ends. Unit: ticks. Range: 0 upward. Changed by: starting a song.
var song_until: int = 0
## Tick at which mourners stop listening and sing. Unit: ticks. Range: 0 when no wake is on, or a tick soon. Changed by: _hold_wake(), _socialise().
var wake_song_at: int = 0

## The god's form, before and after it hatches; saves from before there was a choice have a canine. Unit: none. Range: a key of "forms" in data/more/forms.json. Changed by: set once, by the player or chance.
var god_form: String = "canine"

## What each system in Data.SYSTEMS remembers, system -> plain data. Unit: see each system. Range: one entry for each that has any. Changed by: those systems.
var state: Dictionary = {}

## Live random streams, name -> generator. Rebuilt from rng_state on load. Unit: none. Range: names in STREAMS. Changed by: every random choice.
var _rng: Dictionary = {}
## Finds people things to do. Unit: none. Range: one. Changed by: never.
var _brain := Brain.new()
## Carries out what people decided. Unit: none. Range: one. Changed by: never.
var _doer := Doer.new()
## Carries out what the hatchling decided. Unit: none. Range: one. Changed by: never.
var _god_doer := GodDoer.new()


## Starts a new game from `seed_value` with `count` people. Counts above 8 are for speed tests. `biome` is the land, a key of data/biomes.json.
## `form` is what hatches, a key of "forms" in data/more/forms.json.
static func start(seed_value: int, count: int = 8, biome: String = "forest", form: String = "canine") -> Sim:
	var sim := Sim.new() # the new game
	sim.world_seed = seed_value
	sim.god_form = form
	for key in Data.tuning:
		sim.tune[key] = float(Data.tuning[key].value)
	for name in STREAMS + Data.SYSTEMS:
		var stream := RandomNumberGenerator.new() # one system's own random numbers
		stream.seed = hash([seed_value, name])
		sim._rng[name] = stream
	MapMaker.make(sim.map, sim._rng.map, biome)
	sim.map.rebuild()
	sim.egg.id = sim.new_id()
	for step in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0)]:
		var i := WorldMap.index(sim.egg.cell + step) # a tile under the egg
		sim.map.blocked[i] = 1
		sim.map.touch(i)
	sim._settle_founders(count)
	for load in [["wood", 60], ["wood", 40], ["meal", 16], ["berries", 40], ["scrap", 12]]:
		sim.drop(load[0], load[1], sim.egg.cell + Vector3i(-3, 3, 0))
	sim._plan_storm(DAYS_PER_YEAR - DAYS_PER_SEASON)
	sim._update_weather()
	sim.map.refresh()
	sim.note("arrive")
	Systems.begin(sim)
	return sim


## Puts `count` new people around the egg.
func _settle_founders(count: int) -> void:
	var group := Founding.make(self, count) # the new people
	for k in group.size():
		var p: Person = group[k] # one of them
		@warning_ignore("integer_division")
		p.cell = map.nearest_where(egg.cell + Vector3i(k % 4 * 2 - 3, 4 + k % 8 / 4 * 2, 0), 12, func(c: Vector3i) -> bool: return map.can_stand(c) and living().all(func(q: Person) -> bool: return q.cell != c))
		p.hunger = 0.75
		p.rest = 0.8
		p.warmth = 0.7
		p.company = 0.6
		people[p.id] = p


## Gives out the next permanent ID.
func new_id() -> int:
	next_id += 1
	return next_id - 1


## The random stream called `stream`, one of STREAMS or Data.SYSTEMS.
func rng(stream: String) -> RandomNumberGenerator:
	return _rng[stream]


## Ticks in one day at the current year length.
func day_ticks() -> float:
	return tune.year_minutes * 60.0 * TICKS_PER_SECOND / DAYS_PER_YEAR


## Ticks in `days` of a day, as a whole number.
func ticks(days: float) -> int:
	return int(days * day_ticks())


## Season number now, 0 for spring to 3 for winter.
func season() -> int:
	@warning_ignore("integer_division")
	return day % DAYS_PER_YEAR / DAYS_PER_SEASON


## Day number `on_day` in words, such as "Year 1, spring, day 3".
static func date(on_day: int) -> String:
	@warning_ignore("integer_division")
	return "Year %d, %s, day %d" % [on_day / DAYS_PER_YEAR + 1, SEASONS[on_day % DAYS_PER_YEAR / DAYS_PER_SEASON].to_lower(), on_day % DAYS_PER_SEASON + 1]


## True from nine at night to six in the morning.
func is_night() -> bool:
	return day_time > 0.875 or day_time < 0.25


## True in the hours before night, when people gather.
func is_evening() -> bool:
	return day_time > 0.77 and day_time <= 0.875


## Everyone living here who is on the map now, in ID order.
func living() -> Array:
	return people.values().filter(func(p: Person) -> bool: return p.here())


## Everyone who lives here, with those who are away for now, in ID order.
func residents() -> Array:
	return people.values().filter(func(p: Person) -> bool: return p.alive and not p.gone)


## Person `p`, new to the village, joins it near tile `c`. Founding.newcomer() makes one.
func add_person(p: Person, c: Vector3i) -> void:
	Skills.give(p)
	people[p.id] = p
	for q in residents():
		if q != p:
			p.opinion[q.id] = p.opinion.get(q.id, 0)
			q.opinion[p.id] = q.opinion.get(p.id, 0)
	if god:
		god.opinion[p.id] = 0
	come_back(p, c)


## Person `p` leaves for good. The Chronicle needs its own note of why.
func leave(p: Person) -> void:
	go_away(p)
	p.gone = true
	for b in buildings.values():
		if b.owner == p.id:
			b.owner = 0
	if residents().is_empty():
		note("all_gone")


## Person `p` is off the map until come_back(): they don't eat, work or age by the tick, and nobody can reach them.
func go_away(p: Person) -> void:
	_doer.stop(self, p)
	p.away = true


## Person `p` is back on the map, near tile `c`.
func come_back(p: Person, c: Vector3i) -> void:
	p.away = false
	p.cell = map.nearest_where(c, 30, func(t: Vector3i) -> bool: return map.can_reach(doorstep(), t))
	if p.cell == Vector3i.MAX:
		p.cell = doorstep()


## True if `p` can get to tile `c`. A big god doesn't fit everywhere, and need only come within reach.
func can_get(p: Person, c: Vector3i) -> bool:
	return Giant.spot(self, c) != Vector3i.MAX if Giant.big(self, p) else map.can_reach(p.cell, c)


## The best tile for `p` to stand on to use tile `c`: next to it, or on it if `on_it` allows. Vector3i.MAX when there is none.
func spot_by(p: Person, c: Vector3i, on_it: bool = false) -> Vector3i:
	return Giant.spot(self, c) if Giant.big(self, p) else map.spot_beside(p.cell, c, on_it)


## Everyone alive, and the hatchling.
func beings() -> Array:
	return living() + ([god] if god else [])


## The person, hatchling or creature with ID `id`, alive or dead, or null.
func being(id: int) -> Person:
	return god if god and god.id == id else people.get(id, creatures.get(id, Mortal.ghost(self, id)))


## Moves the whole simulation forward one tick.
func step() -> void:
	tick += 1
	day_time += 1.0 / day_ticks()
	if day_time >= 1.0:
		day_time -= 1.0
		day += 1
		_new_day()
	if tick % SLOW == 0 and day_time > 0.26 and day_time - SLOW / day_ticks() <= 0.26:
		_dawn()
	if tick % SLOW == 0:
		_update_weather()
		_update_fires()
		_update_rooms()
		map.grow(SLOW / day_ticks(), outdoor, tune.crop_days, tune.bush_days, func(i: int) -> float: return Systems.times("grows", [self, i]))
		_spoil()
		_update_egg()
		_socialise()
		Systems.ask("update", [self])
	var all := living() # everyone at home
	var turns := ceili(all.size() / CROWD) # ticks it takes for everyone to have a turn at planning
	for p in all:
		if p.alive: # not killed a moment ago by someone else
			_update_person(p, (tick + p.id) % turns == 0)
	if god:
		GodMind.update(self)
	Systems.ask("tick", [self])
	if tick % (SLOW * 6) == 0:
		Prayers.update(self)
	_write_down()
	map.refresh()


## Keeps what people have just said for the Chronicle, in the order they said it. Songs aren't words.
func _write_down() -> void:
	var said := living().filter(func(p: Person) -> bool: return p.say_new) # who spoke
	said.sort_custom(func(a: Person, b: Person) -> bool: return a.say_until < b.say_until or (a.say_until == b.say_until and a.id < b.id)) # an answer ends after what it answers
	for p in said:
		p.say_new = false
		if not p.say.contains("♪"):
			talk.append({"tick": tick, "day": day, "who": p.id, "to": p.say_to, "text": p.say})
	if talk.size() > TALK * 2:
		talk = talk.slice(-TALK)


## Things that happen as people wake: from the second year, an egg that is warm enough hatches.
func _dawn() -> void:
	if god:
		GodMind.morning(self)
	if god == null and day >= DAYS_PER_YEAR and (egg.lessons.has("winter") or egg.warmth > 0.5) and not living().is_empty() and Mortal.ready(self):
		GodMind.hatch(self)
	Systems.ask("dawn", [self])


## Things that happen at midnight: seasons, frost, storm plans and the end of the year.
func _new_day() -> void:
	if day % DAYS_PER_YEAR == 0:
		_end_year()
	if day % DAYS_PER_SEASON == 0:
		note("season", null, null, SEASONS[season()])
		if season() == 3:
			egg.winter_warmth = 0.0
			_plan_storm(day)
			if map.frost() > 0:
				note("frost")
	Systems.ask("new_day", [self])
	if day % DAYS_PER_SEASON == 0:
		Systems.ask("new_season", [self])


## Picks when the storm comes in the winter that starts on `winter_day`.
func _plan_storm(winter_day: int) -> void:
	storm_warned = false
	storm_start = winter_day + rng("weather").randf_range(1.5, 3.0)
	storm_end = storm_start + rng("weather").randf_range(0.5, 0.8)


## Works out the outdoor temperature and starts or ends the storm.
func _update_weather() -> void:
	var temps: Array[float] = [tune.spring_temp, tune.summer_temp, tune.autumn_temp, tune.winter_temp] # season averages
	var at := fposmod((day % DAYS_PER_YEAR + day_time) / DAYS_PER_SEASON - 0.5, 4.0) # seasons since mid spring
	var blend := smoothstep(0.25, 0.75, at - floorf(at)) # share of the next season
	outdoor = lerpf(temps[int(at)], temps[(int(at) + 1) % 4], blend) - 4.0 * cos((day_time - 0.08) * TAU) + Systems.total("weather", [self])
	var now := day + day_time # days since the start
	var was := storm # whether it was storming before
	storm = now >= storm_start and now < storm_end
	if storm:
		outdoor -= tune.storm_drop
	if not storm_warned and now >= storm_start - 0.3 and now < storm_start:
		storm_warned = true
		note("storm_near")
	if storm and not was:
		note("storm")
		if god == null:
			egg.feel("afraid", tick, tick + ticks(0.2))
	elif was and not storm:
		note("storm_end")
		Ties.share_danger(self, living(), "storm")


## Burns fuel, and lights or puts out each fire. Fires rest on warm days, except while someone cooks.
func _update_fires() -> void:
	for b in buildings.values():
		if not b.built or not Data.buildings[b.kind].has("fuel"):
			continue
		var needed: bool = outdoor < 16.0 or is_night() or is_evening() or held.has("b%d" % b.id) # worth burning now
		var burn: bool = needed and b.fuel > 0.0 # whether it burns this turn
		if burn:
			b.fuel = maxf(0.0, b.fuel - tune.fuel_per_day * Workplaces.burns(self) * SLOW / day_ticks())
		if burn != b.lit:
			b.lit = burn
			map.live.redraw[WorldMap.index(b.cell)] = true


## Moves each room's temperature toward what its walls, fires and surroundings give it.
func _update_rooms() -> void:
	var heat := {} # room -> degrees times tiles from fires inside it
	for b in buildings.values():
		if b.lit:
			var room := map.room_of(WorldMap.index(b.cell)) # room this fire heats
			heat[room] = heat.get(room, 0.0) + Data.buildings[b.kind].heat
			if Data.buildings[b.kind].has("shares"):
				var beside := _room_beside(b.cell, room) # the room behind it
				if beside >= 0:
					heat[beside] = heat.get(beside, 0.0) + Data.buildings[b.kind].heat * Data.buildings[b.kind].shares
	for room in map.all_rooms():
		var layer := WorldMap.cell_of(room).z # layer it is on
		var target: float = tune.cellar_temp if layer == -1 else outdoor + tune.insulation # where it settles unheated
		if layer == 1:
			var under := map.room_of(room - WorldMap.AREA) # heated room below, if any
			if under >= 0 and map.room_temp.has(under):
				target = maxf(target, lerpf(target, map.room_temp[under], 0.6))
		if heat.has(room):
			target = maxf(target, minf(22.0, target + heat[room] / map.all_rooms()[room].size()))
		var old: float = map.room_temp.get(room, outdoor) # temperature before
		map.room_temp[room] = lerpf(old, target, 0.06)




## Another room than `room` within two tiles of `c`, straight through a wall, or -1. The largest if there are several.
func _room_beside(c: Vector3i, room: int) -> int:
	var best := -1 # largest so far
	for side in WorldMap.SIDES:
		var t: Vector3i = c + side * 2 # the tile behind the wall
		var other := map.room_of(WorldMap.index(t)) if WorldMap.inside(t) else -1 # its room
		if other >= 0 and other != room and (best < 0 or map.all_rooms()[other].size() > map.all_rooms()[best].size()):
			best = other
	return best


## Air temperature at tile `c`: its room, or outdoors with nearby open fires.
func temp_at(c: Vector3i) -> float:
	var room := map.room_of(WorldMap.index(c)) # room here, -1 outdoors
	if room >= 0:
		return map.room_temp.get(room, outdoor)
	var warmest := 0.0 # degrees added by the best fire in reach
	for b in fires():
		if b.cell.z == c.z and map.room_of(WorldMap.index(b.cell)) < 0: # walls keep a fire's warmth in
			var near := 1.0 - maxf(0.0, WorldMap.distance(c, b.cell) - 1.0) / WorldMap.FIRE_REACH # 1 beside it, 0 out of reach
			warmest = maxf(warmest, near * tune.fire_reach_heat)
	return (outdoor if c.z >= 0 else float(tune.cellar_temp)) + warmest


## Temperature of the warmest air touching the egg, on any of its four sides.
func egg_air() -> float:
	var sides := [Vector3i(0, 2, 0), Vector3i(0, -1, 0), Vector3i(-1, 0, 0), Vector3i(2, 0, 0)] # one tile on each side
	return sides.map(func(side: Vector3i) -> float: return temp_at(egg.cell + side)).max()


## Fires burning now.
func fires() -> Array:
	return buildings.values().filter(func(b: Building) -> bool: return b.lit)


## Ages food by its temperature and removes what has gone bad.
func _spoil() -> void:
	for item in items.values():
		var kind: Dictionary = Data.items[item.kind] # what it is
		if not kind.has("spoils"):
			continue
		var rate := clampf(temp_at(item.cell) / 15.0, 0.02, 2.0) # 1 at 15 degrees, almost 0 when frozen
		if on_shelf(item.cell):
			rate *= 0.6
		if item.keeper:
			rate *= Traits.HOARD_SPOILS
		item.fresh -= rate * kind.spoils * Systems.times("spoils", [self, item]) / tune.spoil_days * SLOW / day_ticks()
		if item.fresh <= 0.0:
			note("spoiled", null, null, kind.name)
			remove_item(item, item.count)


## True if tile `c` has a finished shelf.
func on_shelf(c: Vector3i) -> bool:
	var b: Building = buildings.get(map.building_at[WorldMap.index(c)]) # building there, if any
	return b != null and b.built and Data.buildings[b.kind].has("store")


## Updates the egg's warmth, company, feelings and lessons, until it hatches.
func _update_egg() -> void:
	if god:
		return
	var days := SLOW / day_ticks() # share of a day since the last update
	egg.warmth = clampf(egg.warmth + (egg_air() - 10.0) * tune.egg_cool_rate * days, 0.0, 1.0)
	egg.attention = clampf(egg.attention - 0.7 * days, 0.0, 1.0)
	if season() == 3:
		egg.winter_warmth += egg.warmth * days
	if not egg.cold and egg.warmth < 0.2:
		egg.cold = true
		note("egg_cold")
	elif egg.cold and egg.warmth > 0.5:
		egg.cold = false
		note("egg_warm")
	if tick >= egg.feeling_until:
		egg.feeling = "cold" if egg.cold else "calm"
	if is_night() and day_time > 0.9 and egg.warmth > 0.4:
		for b in fires():
			if WorldMap.distance(b.cell, egg.cell) <= 5.5:
				_learn("night")
	if meals_eaten >= 8:
		_learn("meals")


## Finishes the egg's lesson `key` once: it wakes a little, shows it and the Chronicle records it.
func _learn(key: String) -> void:
	if egg.lessons.has(key):
		return
	egg.lessons[key] = tick
	egg.wake = minf(1.0, egg.wake + 1.0 / Data.lessons.size())
	egg.feel("stir", tick, tick + ticks(0.1))
	note("egg_" + {"night": "night", "meals": "meals", "songs": "songs", "wound": "wound", "winter": "crack"}.get(key, key))


## Closes the year: the egg cracks if it was kept warm enough through the winter.
func _end_year() -> void:
	_fade()
	if living().is_empty():
		return
	if god == null and (day == DAYS_PER_YEAR or (Mortal.gone(self) and not Mortal.cold(self) and not egg.lessons.has("winter"))):
		if egg.winter_warmth > 0.35 * DAYS_PER_SEASON and egg.warmth > 0.2:
			_learn("winter")
		else:
			note("egg_still")
	note("year", null, null, str(residents().size()))


## Keeps old games short: everyday events of more than FADES years ago are dropped, others no longer say who heard of them or list witnesses who are dead or gone,
## and those dead as long lose their wounds, memories and opinions. What they did, their skills and their family stay.
func _fade() -> void:
	var before := day - FADES * DAYS_PER_YEAR # older than this
	var fades: Array = Data.more.lineage.own.fades # kinds of everyday events
	events = events.filter(func(e: Dictionary) -> bool: return e.day >= before or e.kind not in fades)
	var here := func(id: int) -> bool: return people.has(id) and people[id].alive and not people[id].gone # whether they live here
	for event in events:
		if event.day >= before:
			break
		if event.kind == "death":
			var p: Person = people[event.who] # who died
			p.memories = []
			p.wounds = []
			p.opinion = {}
			p.asked = []
		if event.kind != "arrive": # that one says who the founders were
			event.saw = event.saw.filter(here)
			event.heard = []


## Talking, singing and the comfort of not being alone.
func _socialise() -> void:
	var awake := living().filter(func(p: Person) -> bool: return p.awake()) # who can talk
	var stream := rng("social") # random numbers for talk
	for a in awake.size():
		for b in range(a + 1, awake.size()):
			var p: Person = awake[a] # one of the pair
			var q: Person = awake[b] # the other
			if absi(p.cell.x - q.cell.x) > 3 or absi(p.cell.y - q.cell.y) > 3 or p.cell.z != q.cell.z:
				continue
			p.company = minf(1.0, p.company + 0.012)
			q.company = minf(1.0, q.company + 0.012)
			if tick > p.say_until + 60 and tick > q.say_until + 60 and stream.randf() < 0.06:
				_chat(p, q)
	if wake_song_at and tick >= wake_song_at:
		wake_song_at = 0
		for id in singers:
			if people[id].alive and not Traits.has(people[id], "loner"):
				people[id].speak(Data.people.common_lines.song[stream.randi() % 3], song_until)
	if tick >= song_until:
		singers = []
	if not singers.is_empty() or not is_evening():
		return
	var gathered := awake.filter(func(p: Person) -> bool: return p.task.get("job", "") == "gather" and p.path.is_empty()) # people already at a fire
	var unmourned := people.values().filter(func(p: Person) -> bool: return not p.alive and not p.mourned) # the dead still waiting for a wake
	if not unmourned.is_empty() and not storm:
		if not gathered.is_empty() and (gathered.size() >= mini(3, living().size()) or day_time > 0.84): # give people time to arrive
			_hold_wake(unmourned, gathered)
		return
	if gathered.size() >= 3 and stream.randf() < 0.12:
		_sing(gathered)


## `p` says something to `q`, and each passes on news the other has not heard.
func _chat(p: Person, q: Person) -> void:
	var stream := rng("social") # random numbers for talk
	var common: Dictionary = Data.people.common_lines # lines anyone may say
	var choices: Array = p.lines if god == null else p.lines.filter(func(line: String) -> bool: return not "egg" in line.to_lower()) # what they might say
	if god and stream.randf() < 0.3: # everyone has something to say about it
		choices = Data.god.loves if p.god_opinion > 20 else (Data.god.dislikes if p.god_opinion < -10 else Data.god.neutral)
	if p.warmth < 0.35:
		choices = [p.urgent.cold] if p.urgent.has("cold") else common.cold
	elif p.hunger < 0.3:
		choices = [p.urgent.hungry] if p.urgent.has("hungry") else common.hungry
	elif p.rest < 0.25:
		choices = [p.urgent.tired] if p.urgent.has("tired") else common.tired
	if Ties.sour(p, q):
		Ties.quarrel(self, p, q)
		return
	var news := Ties.gossip(self, p, q) # something someone did, if that is what they talk about
	p.speak(news if news else Forms.say(self, choices[stream.randi() % choices.size()]), tick + 45, q.id)
	for pair in [[p, q], [q, p]]:
		Ties.warm_to(pair[0], pair[1], 1)
		for k in range(events.size() - 1, maxi(-1, events.size() - 60), -1):
			var event: Dictionary = events[k] # a recent event
			if event.notable and knows(pair[0], event) and not knows(pair[1], event):
				event.heard.append(pair[1].id)
				break
	note("chat", p, q)


## True if person `p` saw `event` or has heard of it.
func knows(p: Person, event: Dictionary) -> bool:
	return p.id in event.saw or p.id in event.heard or p.id == event.who


## Starts a song among the people in `group`.
func _sing(group: Array) -> void:
	var stream := rng("social") # random numbers for talk
	song_until = tick + 80
	singers = group.map(func(p: Person) -> int: return p.id)
	var near_egg := false # whether the egg can hear it
	for p in group:
		p.company = 1.0
		p.remember("song", "Sang by the fire", 8, tick + ticks(1.0))
		if not Traits.has(p, "loner"): # they listen
			p.speak(Data.people.common_lines.song[stream.randi() % 3], song_until)
		near_egg = near_egg or WorldMap.distance(p.cell, egg.cell) < 14.0
		for q in group:
			if p != q:
				Ties.warm_to(p, q, 2)
	var voices := group.filter(func(p: Person) -> bool: return not Traits.has(p, "loner")) # who might have started it
	note("song", voices[stream.randi() % voices.size()] if voices else group[0])
	if near_egg and god == null:
		egg.attention = 1.0
		_learn("songs")
		egg.feel("glow", tick, song_until + 20)


## Holds one wake for everyone in `dead`, among people from `gathered` who share a fire. The closest friend says one true thing,
## then all sing. Going halves the grief each has left. It gives no good mood, so a death can never pay.
func _hold_wake(dead: Array, gathered: Array) -> void:
	var speaker: Person = null # the closest friend here
	var lost: Person = null # who they speak about
	for p in gathered:
		for d in dead:
			if speaker == null or p.opinion.get(d.id, 0) > speaker.opinion.get(lost.id, 0):
				speaker = p
				lost = d
	var near := gathered.filter(func(p: Person) -> bool: return p != speaker and p.cell.z == speaker.cell.z and WorldMap.distance(p.cell, speaker.cell) < 9.0) # others at the same fire
	near.sort_custom(func(a: Person, b: Person) -> bool: return a.opinion.get(lost.id, 0) > b.opinion.get(lost.id, 0) or (a.opinion.get(lost.id, 0) == b.opinion.get(lost.id, 0) and a.id < b.id))
	var group: Array = [speaker] + near.slice(0, MOURNERS - 1) # everyone at the wake
	var line := _recall(speaker, lost) # what the friend says
	wake_song_at = tick + 60
	song_until = tick + 140
	singers = group.map(func(p: Person) -> int: return p.id)
	speaker.speak(line, wake_song_at, 0 if near.is_empty() else near[0].id)
	lost.eulogy = "%s said: “%s”" % [speaker.name, line]
	if god and god.cell.z == speaker.cell.z and map.can_reach(god.cell, speaker.cell) and not god.task.get("ordered", false):
		_god_doer.stop(self, god)
		GodMind.start(self, god, {"act": "grave", "key": GodMind.situation("grave"), "urge": 1.0, "who": lost, "steps": [["go", GodMind._near(self, speaker, god)], ["stay", 14]]})
		note("god_wake", god, lost)
	for d in dead:
		d.mourned = true
		var event := note("wake", speaker, d) # the Chronicle's record
		if d == lost:
			event.text += " “%s”" % line
		for p in group:
			for m in p.memories:
				if m.key == "grief%d" % d.id:
					m.value *= 0.5


## Something true that `p` and the dead `lost` lived through together, as `p` would say it.
func _recall(p: Person, lost: Person) -> String:
	var own := {} # lines about what `lost` did while `p` watched; as keys, so a common event is no likelier than a rare one
	var shared := {} # lines about what both of them saw
	for event in events:
		var template: Dictionary = Data.events[event.kind] # how people speak of it
		if not p.id in event.saw:
			continue
		if event.who == lost.id and template.has("recall"):
			own[template.recall.format({"dead": lost.name, "what": event.what})] = true
		elif lost.id in event.saw and event.who != p.id and template.has("recall_both"):
			shared[template.recall_both.format({"dead": lost.name, "who": being(event.who).name if being(event.who) else ""})] = true
	if own.size() < 3: # too few to choose among, so wakes would all sound alike
		own.merge(shared)
	return own.keys()[rng("social").randi() % own.size()] if not own.is_empty() else "I wish I had known %s better." % lost.name


## Living people the player has pinned, in ID order.
func pinned() -> Array:
	return living().filter(func(p: Person) -> bool: return p.pinned)


## What person `p` is to their family, such as "Joren's sister", or "".
func kin_line(p: Person) -> String:
	return ", ".join(p.kin.keys().map(func(id: int) -> String: return "%s's %s" % [people[id].name, p.kin[id]]))


## How and when the dead person `p` died, and who they left behind.
func obituary(p: Person) -> String:
	for event in events:
		if event.kind == "death" and event.who == p.id:
			return "%s (%s)" % [event.text, date(event.day)]
	return ""


## The last `count` Chronicle events that happened to person `p`, newest first.
func story(p: Person, count: int = 8) -> Array:
	var mine := events.filter(func(e: Dictionary) -> bool: return e.notable and (p.id in [e.who, e.whom] or (e.kind == "arrive" and p.id in e.saw))) # their own events
	mine.reverse()
	return mine.slice(0, count)


## Updates person `p`'s needs, mood, health and current task. With `turn` false they wait to plan the next one, as others are planning.
func _update_person(p: Person, turn: bool = true) -> void:
	var days := 1.0 / day_ticks() # share of a day in one tick
	var asleep: bool = p.task.get("job", "") == "sleep" and p.task.at > 0 # already lying down
	p.hunger = maxf(0.0, p.hunger - tune.hunger_per_day * days * (0.6 if asleep else 1.0) * Trials.share(p, "hunger"))
	p.company = maxf(0.0, p.company - (0.0 if asleep else tune.company_per_day * days))
	if not asleep:
		p.rest = maxf(0.0, p.rest - tune.rest_per_day * days)
	if (tick + p.id) % SLOW == 0:
		_update_body(p, asleep)
		if not p.alive:
			return
	if p.task.is_empty():
		if turn and tick >= p.think_at:
			p.think_at = tick + 8 + p.id % 5
			_brain.think(self, p)
	else:
		_doer.run(self, p)


## Slower changes for person `p`: warmth, health, mood, breakdowns and urgent needs. `asleep` is true in bed.
func _update_body(p: Person, asleep: bool) -> void:
	var days := SLOW / day_ticks() # share of a day since the last update
	var felt := temp_at(p.cell) + (4.0 if asleep else 0.0) + Systems.total("warm", [self, p]) # air temperature, helped by blankets
	p.warmth = clampf(p.warmth + clampf((felt - tune.comfort_temp) * tune.warmth_rate * (Craft.cold_share(p) if felt < tune.comfort_temp else 1.0), -5.0, 5.0) * days, 0.0, 1.0)
	var harm := 0.0 # condition lost per day
	if p.hunger <= 0.0:
		harm += tune.starve_harm
		if not _remembers(p, "hungry"):
			note("hungry", p)
		p.remember("hungry", "Nothing to eat", -14, tick + ticks(0.5))
		for item in items.values():
			if people.has(item.keeper) and item.keeper != p.id and not _remembers(p, "hoard"):
				Traits.wrong(self, p, people[item.keeper], "hoard", "%s has food hidden" % people[item.keeper].name)
		if p.condition < Traits.FAMINE:
			Traits.open_hoards(self) # nobody dies beside hidden food
	if p.warmth <= 0.0:
		harm += tune.cold_harm
		if not _remembers(p, "freezing"):
			note("freezing", p)
		p.remember("freezing", "Couldn't get warm", -12, tick + ticks(0.5))
	harm += Body.harm(self, p, days)
	p.condition = minf(1.0, p.condition - harm * days if harm > 0.0 else p.condition + 0.3 * days)
	if p.condition <= 0.0:
		_die(p, "hunger" if p.hunger <= 0.0 else ("cold" if p.warmth <= 0.0 else ("a wound that went bad" if p.wounds.any(func(w: Dictionary) -> bool: return w.bad) else Body.ailment(p) if p.illness.get("sick", 0.0) > 0.7 else "their wounds")))
		return
	Body.stand_or_fall(self, p)
	Ties.fade(self, p)
	p.memories = p.memories.filter(func(m: Dictionary) -> bool: return m.until > tick)
	var aim := mood_parts(p).reduce(func(sum: float, part: Array) -> float: return sum + part[1], 50.0) as float # mood they are heading for
	p.mood = clampf(lerpf(p.mood, clampf(aim, 0.0, 100.0), minf(1.0, tune.mood_speed * days)), 0.0, 100.0)
	Strain.watch(self, p)
	var job: String = p.task.get("job", "") # what they are doing now
	if job != "" and not p.task.get("ordered", false) and job not in ["eat", "sleep", "warm", "down", "heal", "gear", "mend"]:
		if (p.hunger < 0.15 and _brain.food_for(self, p) != null) or (p.warmth < 0.2 and felt < tune.comfort_temp) or p.rest < 0.05:
			_doer.stop(self, p)
		elif Body.patient(self, p):
			_doer.stop(self, p)
			p.think_at = tick
		elif job == "rest":
			pass # nothing else gets them out of bed
		elif job == "gather" and Traits.wants(self, p):
			_doer.stop(self, p)
			p.think_at = tick
		elif job not in ["help", "trait"] and Ties.friend_in_need(self, p):
			_doer.stop(self, p)
			p.think_at = tick
		elif Traits.has(p, "loner") and tick >= p.trait_at.get("loner", 0) and Traits.crowder(self, p):
			Traits.down_tools(self, p, Traits.crowder(self, p))
			_doer.stop(self, p)
			_brain.begin(self, p, _brain._wander(self, p, "Waiting to be left alone", 6))


## True if person `p` has a memory with key `key`.
func _remembers(p: Person, key: String) -> bool:
	return p.memories.any(func(m: Dictionary) -> bool: return m.key == key)


## What moves person `p`'s mood away from 50, as [reason, mood points] pairs. The person panel shows the same list.
func mood_parts(p: Person) -> Array:
	var parts := [ # needs first, then the egg
		["Food", (p.hunger - 0.5) * 26.0], ["Rest", (p.rest - 0.5) * 20.0],
		["Warmth", (p.warmth - 0.5) * 24.0], ["Company", (p.company - 0.5) * 20.0],
		["The egg is cold" if egg.cold else "The egg is alive", 0.0 if Mortal.cold(self) else (-8.0 if egg.cold else 4.0 * egg.warmth)] if god == null else ["%s is hungry" % god.name if god.hunger < 0.1 else "%s is well" % god.name, -8.0 if god.hunger < 0.1 else 4.0],
	]
	var i := WorldMap.index(p.cell) # where they are
	if map.room_of(i) >= 0 and map.dirt[i] > 0.6:
		parts.append(["Filthy floor", -5.0])
	parts.append_array(Systems.lines("mood", [self, p]))
	for k in p.memories.size():
		var m: Dictionary = p.memories[k] # one memory
		var worse := 0 # deaths of the same day that hurt more
		for j in p.memories.size():
			var other: Dictionary = p.memories[j] # another
			if m.has("lost_on") and other.get("lost_on", -1) == m.lost_on and (other.value < m.value or (other.value == m.value and j < k)):
				worse += 1
		parts.append([m.text, m.value * pow(NEXT_GRIEF, worse)])
	return parts


## Person `p` dies of `cause`. Others grieve, the egg goes dark and a grave marks the place.
func _die(p: Person, cause: String) -> void:
	_doer.stop(self, p)
	p.alive = false
	Traits.open_hoards(self, p)
	var closest: Person = null # who they leave behind
	for q in living():
		var fondness: int = q.opinion.get(p.id, 0) # how much this person will miss them
		if Trials.share(q, "grief") > 0.0:
			q.remember("grief%d" % p.id, "%s died" % p.name, -12.0 - minf(12.0, fondness * 0.3), tick + ticks(2.5 * Trials.share(q, "grief")))
			q.memories[-1].lost_on = day # so that several deaths of one day don't all weigh in full
		if closest == null or fondness > closest.opinion.get(p.id, 0):
			closest = q
	var event := note("death", p, closest, cause) # the obituary
	Ties.share_danger(self, living().filter(func(q: Person) -> bool: return q.id in event.saw), "death")
	event.text = event.text.replace("{left}", closest.name + " is" if closest else "Nobody is")
	if god:
		GodMind.lost(self, p)
	else:
		egg.feel("grief", tick, tick + ticks(0.5))
		note("egg_grief", null, p)
	for b in buildings.values():
		if b.owner == p.id:
			b.owner = 0
	var spot := map.nearest_where(p.cell, 6, func(c: Vector3i) -> bool: return map.can_stand(c) and map.building_at[WorldMap.index(c)] == 0) # free tile for the grave
	if spot != Vector3i.MAX:
		var grave := _add_building("grave", spot) # their grave
		grave.built = true
		grave.owner = p.id
	if residents().is_empty():
		note("all_dead")


## Records an event of `kind` (a key of data/events.json) done by `who` to `whom`; `what` fills {what} in its text.
## Everyone awake within 9 tiles saw it. Returns the event.
func note(kind: String, who: Person = null, whom: Person = null, what: String = "") -> Dictionary:
	var template: Dictionary = Data.events[kind] # its text and importance
	tally[kind] = tally.get(kind, 0) + 1
	var at := who.cell if who else egg.cell # where it happened
	var saw: Array = [] # IDs of witnesses
	if template.notable:
		for p in living():
			if who == null or (p.cell.z == at.z and WorldMap.distance(p.cell, at) < 9.0 and p.awake()):
				saw.append(p.id)
	var event := { # the record
		"id": new_id(), "tick": tick, "day": day, "kind": kind, "who": who.id if who else 0, "whom": whom.id if whom else 0, "what": what,
		"text": Forms.say(self, template.text).format({"who": who.name if who else "", "whom": whom.name if whom else "", "what": what, "egg": god.name if god else "the egg"}),
		"map_id": map.map_id, "cell": at, "notable": template.notable, "saw": saw, "heard": [],
	}
	events.append(event)
	if events.size() > ROUTINE_EVENTS * 2:
		var drop_before: int = events[events.size() - ROUTINE_EVENTS].id # routine events older than this are dropped
		events = events.filter(func(e: Dictionary) -> bool: return e.notable or e.id >= drop_before)
	if god and who and who != god:
		GodMind.watch(self, kind, who, whom)
	Systems.ask("event", [self, event])
	return event


## Records `kind`, using the "first" version of the event the first time person `p` or anyone does it with `what`. `whom` is who it was done to.
func note_first(kind: String, p: Person, what: String = "", whom: Person = null) -> void:
	var key := "first_%s_%s" % [kind, what] # remembers that it has happened
	note(kind if tally.has(key) else kind + "_first", p, whom, what)
	tally[key] = 1


## How many pieces of `kind` may lie on tile `c`.
func stack_limit(kind: String, c: Vector3i) -> int:
	return int(Data.items[kind].stack) * (2 if on_shelf(c) else 1)


## How many more pieces of `kind` fit on tile `c`; 0 if something else lies there, or the same thing kept by anyone but `keeper` or with another `mark`.
func space_for(kind: String, c: Vector3i, keeper: int = 0, mark: Dictionary = {}) -> int:
	var id := map.item_at[WorldMap.index(c)] # stack there, 0 for none
	if id == 0:
		return stack_limit(kind, c)
	var item: Item = items[id] # that stack
	return maxi(0, stack_limit(kind, c) - item.count) if item.kind == kind and item.keeper == keeper and item.mark == mark else 0


## Puts `count` pieces of `kind` on or near tile `c`. `fresh` is their freshness from 0 to 1, `keeper` who is hiding them, if anyone, and `mark` what sets them apart; see Quality.
func drop(kind: String, count: int, c: Vector3i, fresh: float = 1.0, keeper: int = 0, mark: Dictionary = {}) -> void:
	while count > 0:
		var spot := map.nearest_where(c, 25, func(t: Vector3i) -> bool: return map.can_stand(t) and space_for(kind, t, keeper, mark) > 0) # where some of it fits
		if spot == Vector3i.MAX:
			return
		var i := WorldMap.index(spot) # that tile
		var amount := mini(count, space_for(kind, spot, keeper, mark)) # pieces that fit
		if map.item_at[i]:
			var item: Item = items[map.item_at[i]] # stack already there
			item.fresh = (item.fresh * item.count + fresh * amount) / (item.count + amount)
			item.count += amount
		else:
			var item := Item.new() # new stack
			item.id = new_id()
			item.kind = kind
			item.count = amount
			item.cell = spot
			item.fresh = fresh
			item.keeper = keeper
			item.mark = mark
			items[item.id] = item
			map.item_at[i] = item.id
		map.live.redraw[i] = true
		count -= amount


## Takes `count` pieces off the stack `item`, removing it when empty.
func remove_item(item: Item, count: int) -> void:
	item.count -= count
	var i := WorldMap.index(item.cell) # where it lies
	if item.count <= 0:
		items.erase(item.id)
		map.item_at[i] = 0
	map.live.redraw[i] = true


## Pieces of food lying anywhere that nobody has hidden. With `raw` true, only what still has to be cooked.
func food_stock(raw: bool = false) -> int:
	return Data.items.keys().reduce(func(sum: int, kind: String) -> int: return sum + (stock(kind) if Data.items[kind].food > 0 and (not raw or Data.items[kind].has("cook")) else 0), 0)


## A new creature of `kind` on tile `c`, belonging to attack `party`, or 0 for wild animals.
func add_creature(kind: String, c: Vector3i, party: int = 0) -> Creature:
	var out := Creature.new() # the creature
	out.id = new_id()
	out.kind = kind
	out.name = Data.creatures[kind].name
	out.cell = c
	out.party = party
	creatures[out.id] = out
	return out


## Pieces of `kind` lying anywhere that nobody has hidden.
func stock(kind: String) -> int:
	var total := 0 # pieces counted so far
	for item in items.values():
		if item.kind == kind and item.keeper == 0:
			total += item.count
	return total


## Adds a plan for a building of `kind` on tile `c` and returns it.
func _add_building(kind: String, c: Vector3i) -> Building:
	var b := Building.new() # the plan
	b.id = new_id()
	b.kind = kind
	b.cell = c
	buildings[b.id] = b
	var i := WorldMap.index(c) # its tile
	if Data.buildings[kind].has("floor"):
		map.floor_plan_at[i] = b.id
	else:
		map.building_at[i] = b.id
	map.live.redraw[i] = true
	return b


## Pieces of each material plan `b` still needs, kind -> pieces.
func missing(b: Building) -> Dictionary:
	var out := {} # what is left to bring
	for kind in Data.buildings[b.kind].cost:
		var left: int = int(Data.buildings[b.kind].cost[kind]) - b.delivered.get(kind, 0) # still to bring
		if left > 0:
			out[kind] = left
	return out


## Turns plan `b` into a finished building, built by `p`.
func finish_building(b: Building, p: Person) -> void:
	var kind: Dictionary = Data.buildings[b.kind] # what it is
	var i := WorldMap.index(b.cell) # its tile
	b.built = true
	note_first("built", p, kind.name.to_lower())
	if Quality.furniture(b.kind):
		b.more.mark = Quality.judge(self, p, "building", b.cell, false, true)
		if Quality.grade(b.more.mark) == 4:
			note("masterwork", p, null, "a " + kind.name.to_lower())
	if kind.has("floor"):
		map.floor_at[i] = WorldMap.PAVED if kind.has("paved") else 1
		map.floor_plan_at[i] = 0
		map.pave(i)
		buildings.erase(b.id)
		map.rooms_changed()
	if kind.has("seals"):
		map.sealed[i] = 1
		map.rooms_changed()
	if kind.has("stairs"):
		var end := b.cell + Vector3i(0, 0, int(kind.stairs)) # tile on the other layer
		var e := WorldMap.index(end) # its grid position
		if end.z == -1:
			map.set_feature(e, WorldMap.Feature.NONE)
			map.set_terrain(e, WorldMap.Terrain.CAVE)
		else:
			map.floor_at[e] = 1
		map.touch(e)
		map.stairs.append([b.cell, end])
		map.live.stale_group = true
		map.rooms_changed()
	if kind.has("solid"):
		map.blocked[i] = 1
		map.touch(i)
		_clear_tile(b.cell)
	map.touch(i)


## Pushes people and items off tile `c` after it was filled.
func _clear_tile(c: Vector3i) -> void:
	var i := WorldMap.index(c) # the tile
	if map.item_at[i]:
		var item: Item = items[map.item_at[i]] # stack in the way
		var spot := map.nearest_where(c, 25, func(t: Vector3i) -> bool: return map.can_stand(t) and map.item_at[WorldMap.index(t)] == 0) # where it goes
		map.item_at[i] = 0
		if spot == Vector3i.MAX:
			items.erase(item.id)
		else:
			item.cell = spot
			map.item_at[WorldMap.index(spot)] = item.id
			map.live.redraw[WorldMap.index(spot)] = true
	for p in beings():
		if p.cell == c:
			p.cell = map.nearest_where(c, 25, map.can_stand)
			p.path = []


## Takes down building `b`, giving back half its materials. `p` did the work, or is null when a plan was cancelled.
func remove_building(b: Building, p: Person = null) -> void:
	var kind: Dictionary = Data.buildings[b.kind] # what it is
	var i := WorldMap.index(b.cell) # its tile
	buildings.erase(b.id)
	held.erase("b%d" % b.id)
	if map.floor_plan_at[i] == b.id:
		map.floor_plan_at[i] = 0
	if map.building_at[i] == b.id:
		map.building_at[i] = 0
	if b.built:
		map.blocked[i] = 0
		map.sealed[i] = 0
		map.rooms_changed()
		if kind.has("stairs"):
			map.stairs = map.stairs.filter(func(pair: Array) -> bool: return pair[0] != b.cell)
			map.live.stale_group = true
		if p:
			note("removed", p, null, kind.name.to_lower())
	map.touch(i)
	for material in kind.cost:
		var back: int = ceili(kind.cost[material] * 0.5) if b.built else b.delivered.get(material, 0) # pieces returned
		if back > 0:
			drop(material, back, b.cell)
	if b.rebuild:
		_add_building(b.kind, b.cell).more.mend = true # what broke comes before other plans


## Why `kind` can't be planned on tile `c`, or "" if it can. The view shows this text.
func why_not_build(kind: String, c: Vector3i) -> String:
	if not WorldMap.inside(c):
		return "Outside the map"
	var i := WorldMap.index(c) # the tile
	var info: Dictionary = Data.buildings[kind] # what it is
	var ground := map.terrain[i] # what is underfoot
	if not Research.knows(self, info.get("idea", "")):
		return "Study %s first" % Data.more.research.get("own", {}).get("ideas", {}).get(info.idea, {}).get("name", info.idea)
	if _under_egg(c):
		return "The egg is there"
	if map.stairs.any(func(pair: Array) -> bool: return pair[1] == c) and not info.has("floor"):
		return "Stairs arrive here"
	if ground in [WorldMap.Terrain.WATER, WorldMap.Terrain.ROCK, WorldMap.Terrain.EARTH]:
		return "Dig here first" if ground != WorldMap.Terrain.WATER else "Water is in the way"
	if map.feature[i] == WorldMap.Feature.RUIN:
		return "Salvage the ruin first"
	if info.has("floor"):
		if map.floor_at[i] or map.floor_plan_at[i]:
			return "There is a floor already"
		if c.z == 1 and not _supported(c):
			return "Upper floors need a wall or stairs within two tiles below"
		return ""
	if ground == WorldMap.Terrain.AIR and map.floor_at[i] == 0 and map.floor_plan_at[i] == 0:
		return "Plan a floor here first"
	if map.building_at[i]:
		return "Something is there already"
	if info.has("stairs"):
		if c.z != 0:
			return "Stairs start on the ground layer"
		var end := WorldMap.index(c + Vector3i(0, 0, int(info.stairs))) # tile on the other layer
		if map.terrain[end] == WorldMap.Terrain.WATER or map.building_at[end]:
			return "Something is in the way on the other layer"
	return ""


## True if tile `c` is one of the egg's four tiles.
func _under_egg(c: Vector3i) -> bool:
	var d := c - egg.cell # offset from the egg's corner
	return d.z == 0 and d.x in [0, 1] and d.y in [0, 1]


## True if upper tile `c` has a finished or planned wall, or stairs, within two tiles on the ground.
func _supported(c: Vector3i) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			var under := Vector3i(c.x + x, c.y + y, 0) # a ground tile nearby
			if WorldMap.inside(under):
				var b: Building = buildings.get(map.building_at[WorldMap.index(under)]) # building there, if any
				if b and (Data.buildings[b.kind].get("solid", false) or b.kind in ["stairs_up", "door"]):
					return true
	return false


## Carries out a player command and records it, so a report can replay it. `order` holds "do" and that command's fields:
## build (kind, cells), zone (zone, cells), mark (mark, cells), remove (cells), cancel (cells),
## priority (person, job, level), order (person, cell), tune (name, value), meals (count), pin (person, on),
## hand (act, cell: see GodMind.hand), caretaker (person), hatch (start with an egg that breaks at the next dawn).
func command(order: Dictionary) -> void:
	commands.append({"tick": tick, "order": order.duplicate(true)})
	if order.do not in ["tune", "hatch"]: # playtests compare how much play goes to each half of the game
		var half := "played_god" if order.do in ["hand", "caretaker"] else "played_colony" # which half this is
		tally[half] = tally.get(half, 0) + 1
	match order.do:
		"build":
			for c in order.cells:
				if why_not_build(order.kind, c) == "":
					_add_building(order.kind, c)
					var i := WorldMap.index(c) # planned tile
					if map.feature[i] == WorldMap.Feature.TREE:
						map.set_mark(i, WorldMap.Mark.CHOP)
					elif map.feature[i] != WorldMap.Feature.NONE and not Data.buildings[order.kind].has("floor"):
						map.set_feature(i, WorldMap.Feature.NONE)
						map.set_mark(i, 0)
		"zone":
			for c in order.cells:
				if can_zone(order.zone, c):
					map.set_zone(WorldMap.index(c), order.zone)
		"mark":
			for c in order.cells:
				if can_mark(order.mark, c):
					map.set_mark(WorldMap.index(c), order.mark)
		"remove":
			for c in order.cells:
				_remove_at(c, true)
		"cancel":
			for c in order.cells:
				_remove_at(c, false)
				map.set_mark(WorldMap.index(c), 0)
				map.set_zone(WorldMap.index(c), 0)
		"priority":
			people[order.person].priorities[order.job] = clampi(order.level, 0, 4)
			Crews.by_hand(self, people[order.person], order.job)
		"order":
			var p: Person = people[order.person] # who is being told
			if p.alive and not p.fallen and Growing.no_orders(self) == "":
				_doer.stop(self, p)
				_brain.obey(self, p, order.cell)
		"pin":
			var p: Person = people[order.person] # who to follow or let go
			p.pinned = order.on and (p.pinned or pinned().size() < MAX_PINS)
		"tune":
			tune[order.name] = clampf(order.value, Data.tuning[order.name].min, Data.tuning[order.name].max)
		"meals":
			meal_target = clampi(order.count, 0, 200)
		"hand":
			if god:
				tally["hand_" + order.act] = tally.get("hand_" + order.act, 0) + 1
				GodMind.hand(self, order.act, order.get("cell", Vector3i.MAX))
		"caretaker":
			if god and people[order.person].here():
				god.caretaker = order.person
				note("god_keeper", god, people[order.person])
		"hatch":
			_skip_egg()
		_:
			for pair in Systems.having("command"):
				if pair[1].command(self, order):
					break


## Ends the egg's year at once, for players who have done it before: it hatches beside the camp.
func _skip_egg() -> void:
	if god == null:
		for lesson in Data.lessons:
			egg.lessons[lesson.id] = tick
		egg.wake = 1.0
		GodMind.hatch(self)


## Cancels plans on tile `c`, or marks a finished building there for removal when `built` is true.
func _remove_at(c: Vector3i, built: bool) -> void:
	if not WorldMap.inside(c):
		return
	var i := WorldMap.index(c) # the tile
	for id in [map.floor_plan_at[i], map.building_at[i]]:
		var b: Building = buildings.get(id) # plan or building there
		if b == null or b.kind == "grave":
			continue
		if not b.built:
			remove_building(b)
		elif built:
			b.removing = true
			b.rebuild = false
		else:
			b.removing = false
			b.rebuild = false
		map.live.redraw[i] = true


## True if zone `kind` can be painted on tile `c`.
func can_zone(kind: int, c: Vector3i) -> bool:
	if not WorldMap.inside(c):
		return false
	var i := WorldMap.index(c) # the tile
	if map.is_solid(i) and map.feature[i] != WorldMap.Feature.TREE:
		return false
	if kind >= WorldMap.Zone.DEN and kind != WorldMap.Zone.HERBS:
		return c.z == 0
	return kind not in [WorldMap.Zone.FIELD, WorldMap.Zone.HERBS] or (c.z == 0 and map.floor_at[i] == 0 and map.terrain[i] in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL, WorldMap.Terrain.ASH])


## True if tile `c` holds something that mark `kind` applies to.
func can_mark(kind: int, c: Vector3i) -> bool:
	if not WorldMap.inside(c):
		return false
	var i := WorldMap.index(c) # the tile
	match kind:
		WorldMap.Mark.CHOP:
			return map.feature[i] == WorldMap.Feature.TREE
		WorldMap.Mark.PICK:
			return map.feature[i] == WorldMap.Feature.BUSH
		WorldMap.Mark.MINE:
			return map.feature[i] == WorldMap.Feature.RUIN or map.terrain[i] in [WorldMap.Terrain.ROCK, WorldMap.Terrain.EARTH]
	return false


## Days of wood below which autumn brings a warning. Unit: days.
const WINTER_WOOD := 6.0


## Problems the player should know about, most urgent first, in words.
func alerts() -> Array[String]:
	var out: Array[String] = [] # the words alone
	out.assign(warnings().map(func(one: Array) -> String: return one[0]))
	return out


## Problems the player should know about, most urgent first, as [words, way] pairs. The words say what to do about it, and the way leads there; see ui/guide.gd.
func warnings() -> Array:
	var out: Array = [] # the pairs
	var alive := living() # everyone here
	var campfire := {"group": "Build", "tool": "Campfire", "near": "egg"} # where a fire is built
	var trees := {"group": "Marks", "tool": "Chop trees", "near": "tree"} # where wood comes from
	var bushes := {"group": "Marks", "tool": "Pick berries", "near": "bush"} # where food comes from soonest
	var trapped := alive.filter(func(p: Person) -> bool: return not map.can_reach(p.cell, doorstep())) # cut off from the egg
	if not trapped.is_empty():
		out.append(["%s can't get back to the egg. Take down or dig away what is between" % _names(trapped), {"person": trapped[0].id}])
	var cut_off := buildings.values().filter(func(b: Building) -> bool: return b.built and not b.removing and (b.is_a("bed") or Data.buildings[b.kind].has("fuel")) and map.spot_beside(doorstep(), b.cell, true) == Vector3i.MAX) # fires and beds nobody can use
	if trapped.is_empty() and not alive.is_empty() and not cut_off.is_empty():
		out.append(["Nobody can get to the %s. Clear a way in, or build a door" % Data.buildings[cut_off[0].kind].name.to_lower(), {"cell": cut_off[0].cell}])
	var food := Data.items.keys().reduce(func(sum: float, kind: String) -> float: return sum + stock(kind) * Data.items[kind].food, 0.0) as float # days of food for one person
	var starving := alive.filter(func(p: Person) -> bool: return p.hunger < 0.05) # nothing in their belly
	if not starving.is_empty():
		out.append(["%s: starving. %s" % [_names(starving), "Mark berries to pick, or trade for food" if food < 1.0 else "Right-click food to send them to eat"], bushes if food < 1.0 else {"person": starving[0].id}])
	var freezing := alive.filter(func(p: Person) -> bool: return p.warmth < 0.1) # dangerously cold
	if not freezing.is_empty():
		out.append(["%s: freezing. They need a fire in a closed room" % _names(freezing), {"person": freezing[0].id}])
	for pair in Systems.having("alerts"):
		for line in pair[1].alerts(self):
			out.append(line if line is Array else [line, {"page": pair[0]}])
	if egg.cold:
		out.append(["The egg is cold. Keep a campfire burning within four tiles of it", campfire])
	if god and god.hunger < 0.1:
		out.append(["%s is starving. Feed it (F), and have more food in store" % god.name, {"person": god.id}])
	if food < alive.size() and not alive.is_empty():
		out.append(["Less than a day of food left. Mark berries to pick, or trade for food", bushes])
	elif season() == 2 and food < (alive.size() + (Growing.appetite(self) if god else 0.0)) * WINTER_FOOD:
		out.append(["Food for %d days, and winter lasts %d. Mark berries to pick, or trade for food" % [floori(food / (alive.size() + (Growing.appetite(self) if god else 0.0))), DAYS_PER_SEASON], bushes])
	if outdoor < 10.0 and fires().is_empty():
		var built := buildings.values().any(func(b: Building) -> bool: return b.built and Data.buildings[b.kind].has("fuel")) # whether there is somewhere to burn wood
		var planned := buildings.values().any(func(b: Building) -> bool: return Data.buildings[b.kind].has("fuel")) # whether one is on its way
		out.append(["No fire is burning. %s" % ("The fires need wood: mark trees to chop" if built and stock("wood") == 0 else ("Keep someone free to haul wood to it" if built else ("People build it as soon as they can" if planned else "Build a campfire"))), trees if built and stock("wood") == 0 else ({"window": "work"} if built else campfire)])
	var marked := map.mark_cells(WorldMap.Mark.CHOP).size() # trees to chop
	var in_reach := reachable(WorldMap.Mark.CHOP) # those someone can get to
	if in_reach.size() < marked:
		out.append(["Nobody can get to %d of the marked trees. Mark others" % (marked - in_reach.size()), trees])
	var burning := fuel_a_day() # wood the fires eat in a day
	var wood_days := (stock("wood") + in_reach.size() * Doer.TREE_WOOD) / maxf(burning, 1.0) # how long the wood lasts, with the marked trees in reach
	if burning > 0.0 and wood_days < (WINTER_WOOD if season() == 2 else LOW_WOOD):
		out.append(["Winter is coming and there is wood for %d days. Mark trees to chop" % int(wood_days) if season() == 2 else "Less than two days of wood left. Mark trees to chop", trees])
	var fields := map.zone_cells(WorldMap.Zone.FIELD) # field tiles
	if season() == 0 and not fields.is_empty() and fields.keys().reduce(func(sum: float, i: int) -> float: return sum + map.tired.get(i, 0.0), 0.0) > fields.size() * 0.3:
		out.append(["The fields are tired. Mark new ones, and clear the old ones to let them rest", {"group": "Zones", "tool": "Field", "near": "soil"}])
	var beds := buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed") and not b.removing and b.owner >= 0).size() # beds for people, planned or built; those of a prison have owner -1
	if season() >= 2 and beds > 0 and alive.size() > beds:
		out.append(["%d people have no bed this winter. Build more in a room with a fire" % (alive.size() - beds) if alive.size() - beds > 1 else "One person has no bed this winter. Build one in a room with a fire", {"group": "Build", "tool": "Bed", "near": "room"}])
	if season() == 2 and map.all_rooms().keys().all(func(r: int) -> bool: return WorldMap.cell_of(r).z != 0):
		out.append(["Winter is coming and there is no closed room. Build walls all round, with a door", {"group": "Build", "tool": "Wooden wall"}])
	return out


## Wood that the burning fires eat in a day. Unit: pieces.
func fuel_a_day() -> float:
	return fires().size() * tune.fuel_per_day * Workplaces.burns(self)


## Wood that every finished fire would eat in the days WINTER_WOOD stands for. Unit: pieces.
func winter_wood() -> float:
	return buildings.values().filter(func(b: Building) -> bool: return b.built and Data.buildings[b.kind].has("fuel")).size() * tune.fuel_per_day * Workplaces.burns(self) * WINTER_WOOD


## Tiles marked `mark` that people can get to from the egg.
func reachable(mark: int) -> Array:
	var from := doorstep() # where they come from
	return map.mark_cells(mark).keys().map(WorldMap.cell_of).filter(func(c: Vector3i) -> bool: return map.spot_beside(from, c) != Vector3i.MAX)


## Tile just below the egg, used as the heart of the settlement.
func doorstep() -> Vector3i:
	return map.nearest_where(egg.cell + Vector3i(0, 2, 0), 6, map.can_stand)


## Names of the people in `group`, joined for reading.
func _names(group: Array) -> String:
	return ", ".join(group.map(func(p: Person) -> String: return p.name))


## Everything needed to continue this game, as plain data with a version number.
func snapshot() -> Dictionary:
	for stream in _rng:
		rng_state[stream] = [_rng[stream].seed, _rng[stream].state]
	var out := to_dict() # plain values
	for skip in ["_rng", "_brain", "_doer", "_god_doer"]:
		out.erase(skip)
	out.egg = egg.to_dict()
	out.god = god.to_dict() if god else {}
	out.map = map.to_dict()
	for group in ["people", "creatures", "items", "buildings"]:
		out[group] = get(group).values().map(func(r: SimRecord) -> Dictionary: return r.to_dict())
	out.version = SAVE_VERSION
	return out


## Rebuilds a game from `data`, made by snapshot(). Returns null if it came from a newer version of the game.
static func restore(data: Dictionary) -> Sim:
	if data.get("version", 0) > SAVE_VERSION or data.get("version", 0) < 1:
		return null
	data = _upgrade(data.duplicate(true))
	data.erase("version")
	var sim := Sim.new() # the game being rebuilt
	sim.egg.from_dict(data.egg)
	if data.get("god", {}): # older saves have none
		sim.god = God.new()
		sim.god.from_dict(data.god)
	sim.map.from_dict(data.map)
	for group in [["people", Person], ["creatures", Creature], ["items", Item], ["buildings", Building]]:
		var records := {} # ID -> record
		for plain in data.get(group[0], []): # an older save may not have the group
			var record: SimRecord = group[1].new() # one person, stack or building
			record.from_dict(plain)
			if group[0] == "people":
				for job in Data.jobs: # jobs newer than the save
					record.priorities[job] = record.priorities.get(job, 3)
			records[plain.id] = record
		sim.set(group[0], records)
	for key in ["egg", "god", "map", "people", "creatures", "items", "buildings"]:
		data.erase(key)
	sim.from_dict(data)
	if not sim.tune.has("ageing"): # people aged with the calendar then
		sim.tune.ageing = 1.0
	for key in Data.tuning:
		if not sim.tune.has(key):
			sim.tune[key] = float(Data.tuning[key].value)
	for stream in STREAMS + Data.SYSTEMS:
		var generator := RandomNumberGenerator.new() # one live stream
		generator.seed = hash([sim.world_seed, stream]) # for a stream newer than the save
		if sim.rng_state.has(stream):
			generator.seed = sim.rng_state[stream][0]
			generator.state = sim.rng_state[stream][1]
		sim._rng[stream] = generator
	sim.map.rebuild()
	Systems.begin(sim)
	Expeditions.mend(sim)
	return sim


## Brings `data` from an older version up to SAVE_VERSION, one version at a time.
static func _upgrade(data: Dictionary) -> Dictionary:
	if data.version == 1: # seasons were two days long
		var moved := func(old: float) -> float: # the same season and day of the season in the longer year
			var whole := floori(old) # its day number
			@warning_ignore("integer_division")
			return whole / 2 * DAYS_PER_SEASON + whole % 2 + old - whole if old > 0.0 else old
		data.day = int(moved.call(data.day))
		for key in ["storm_start", "storm_end"]:
			data[key] = moved.call(data[key])
		for event in data.events:
			event.day = int(moved.call(event.day))
		data.tune.year_minutes *= DAYS_PER_SEASON / 2.0 # each day stays as long as it was
		data.version = 2
	return data


## A number that differs if any saved value differs. Tests and replays compare it.
func fingerprint() -> int:
	var state := snapshot() # everything saved
	state.erase("commands")
	return hash(var_to_bytes(state))
