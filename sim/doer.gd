class_name Doer
extends RefCounted
## Carries out tasks one step at a time. Each step function returns RUNNING, DONE or FAILED.
## In every function here `sim` is the game, `p` is the person, and `step` is the step: its name, then its details.

## The step needs more ticks.
const RUNNING := 0
## The step is finished; go on to the next.
const DONE := 1
## The step can't be done; give the task up.
const FAILED := 2
## Seconds in one tick at normal speed. Unit: seconds.
const TICK := 1.0 / Sim.TICKS_PER_SECOND
## How fast someone walks while carrying another person. Unit: multiplier.
const LOADED := 0.6
## Seconds of work for each tile job, before mood and work_speed.
const SECONDS := {"chop": 4.0, "mine": 5.0, "sow": 1.2, "harvest": 1.2, "pick": 3.0, "clean": 1.5}
## Wood from one tree. Unit: pieces.
const TREE_WOOD := 12


## Moves `p`'s task in `sim` forward one tick.
func run(sim: Sim, p: Person) -> void:
	var step: Array = p.task.steps[p.task.at] # what to do now
	Skills.practise(sim, p, Skills.in_use(p), TICK)
	var result: int = _walk(sim, p, step) if step[0] in ["go", "near"] else (call("_do_" + step[0], sim, p, step) if has_method("_do_" + step[0]) else Systems.step(sim, p, step)) # how it went
	if result == DONE:
		p.task.at += 1
		p.task.work = 0.0
		if p.task.at >= p.task.steps.size():
			stop(sim, p)
			p.think_at = sim.tick + 1
	elif result == FAILED:
		stop(sim, p)
		p.think_at = sim.tick + 10


## Ends `p`'s task, finished or not: lets go of what it held and puts down what they carry.
func stop(sim: Sim, p: Person) -> void:
	if p.task.is_empty():
		return
	for key in p.task.held:
		if sim.held.get(key, 0) == p.id:
			sim.held.erase(key)
	_release_items(sim, p)
	if p.carry_count > 0:
		_put_down(sim, p)
	p.task = {}
	p.path = []
	p.move = 0.0


## Gives back the pieces promised to `p`'s task.
func _release_items(sim: Sim, p: Person) -> void:
	for pair in p.task.promised:
		if sim.items.has(pair[0]):
			sim.items[pair[0]].reserved -= pair[1]
	p.task.promised = []


## Leaves whatever `p` carries on the ground here.
func _put_down(sim: Sim, p: Person) -> void:
	var count := p.carry_count # pieces to leave
	p.carry_count = 0
	sim.drop(p.carry_kind, count, p.cell, p.carry_fresh, 0, p.carry_mark)
	p.carry_kind = ""


## Adds one tick of work by `p` and returns true once `seconds` of it are done. Mood, cold and tiredness change the pace.
func _work(sim: Sim, p: Person, seconds: float) -> bool:
	var pace: float = sim.tune.work_speed * lerpf(0.7, 1.15, p.mood / 100.0) # seconds of work done per second
	if p.warmth < 0.3 or p.rest < 0.2 or p.hunger < 0.1:
		pace *= 0.7
	p.task.work += pace * Traits.pace(sim, p) * Body.work_pace(p) * TICK * Systems.times("pace", [sim, p])
	return p.task.work >= seconds


## Walks `p` to the tile in `step`; "near" stops beside it when it can't be stood on.
func _walk(sim: Sim, p: Person, step: Array) -> int:
	var goal: Vector3i = step[1] # where to go
	var big := Giant.big(sim, p) # whether it is a god too wide for doors
	if big:
		goal = Giant.spot(sim, goal) if p.path.is_empty() else p.path.back()
		if goal == Vector3i.MAX:
			return FAILED
	elif step[0] == "near":
		if p.path.is_empty():
			goal = sim.map.spot_beside(p.cell, goal, true)
			if goal == Vector3i.MAX:
				return FAILED
		else:
			goal = p.path.back()
	if p.cell == goal:
		p.path = []
		p.move = 0.0
		return DONE
	if p.path.is_empty() or p.path.back() != goal:
		p.path = sim.map.find_wide_path(p.cell, goal, Giant.road(sim)) if big else sim.map.find_path(p.cell, goal)
		if p.path.is_empty():
			return FAILED
	p.move += sim.tune.walk_speed * Body.walk_pace(p) * _speed(sim, p) * Serpent.slows(sim, p) * (WorldMap.PAVED_PACE if sim.map.floor_at[WorldMap.index(p.cell)] == WorldMap.PAVED else 1.0) * TICK * (LOADED if step.size() > 2 else 1.0)
	while not p.path.is_empty():
		var next: Vector3i = p.path[0] # next tile
		if p is Creature and Strength.blocks(sim, next): # the god lies across the way
			p.path = []
			p.move = 0.0
			return FAILED
		var length := minf(1.42, WorldMap.distance(p.cell, next)) if next.z == p.cell.z else 1.0 # how far it is
		if p.move < length:
			break
		if not sim.map.can_stand(next) or (big and Giant.area(sim, next) < 0) or (p is Creature and sim.map.sealed[WorldMap.index(next)] and (Data.creatures[p.kind].has("beast") or not p.more.has("leaving"))): # beasts don't open doors, and raiders have to break them
			p.path = []
			p.move = 0.0
			return RUNNING
		p.move -= length
		p.cell = next
		p.path.pop_front()
		if p is Creature:
			Raids.trod(sim, p)
			if not sim.creatures.has(p.id): # the spikes killed it
				return RUNNING
		var i := WorldMap.index(next) # tile stepped on
		if sim.map.floor_at[i] or sim.map.room_of(i) >= 0:
			sim.map.add_dirt(i, 0.012)
	return RUNNING


## How fast `p` moves beside a person, as a multiplier.
func _speed(sim: Sim, p: Person) -> float:
	return Data.creatures[p.kind].speed if p is Creature else (Mortal.pace_of(sim, p) if p is God else 1.0)


## Step ["take", item ID, pieces]: picks up from a stack underfoot, or within reach of a big god.
func _do_take(sim: Sim, p: Person, step: Array) -> int:
	_release_items(sim, p)
	var item: Item = sim.items.get(step[1]) # the stack
	if item == null or not Giant.at(sim, p, item.cell) or item.count - item.reserved <= 0:
		return FAILED
	var amount := mini(step[2], item.count - item.reserved) # pieces taken
	p.carry_kind = item.kind
	p.carry_count = amount
	p.carry_fresh = item.fresh
	p.carry_mark = item.mark
	sim.remove_item(item, amount)
	if p.task.job == "eat" and sim.food_stock() == 0:
		Traits.took_last(sim, p)
	return DONE


## Step ["put"]: puts down what they carry.
func _do_put(sim: Sim, p: Person, _step: Array) -> int:
	_put_down(sim, p)
	return DONE


## Step ["deliver", building ID]: adds what they carry to a plan, then carries any extra to another plan close by.
func _do_deliver(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # the plan
	if b == null or b.built:
		return FAILED
	var amount := mini(p.carry_count, sim.missing(b).get(p.carry_kind, 0)) # pieces it can use
	b.delivered[p.carry_kind] = b.delivered.get(p.carry_kind, 0) + amount
	p.carry_count -= amount
	sim.map.live.redraw[WorldMap.index(b.cell)] = true
	if p.carry_count <= 0:
		p.carry_kind = ""
		return DONE
	var best: Building = null # nearest other plan that needs the same thing
	for other in sim.buildings.values():
		if other.built or other == b or sim.held.has("d%d" % other.id) or not sim.missing(other).has(p.carry_kind):
			continue
		if WorldMap.distance(p.cell, other.cell) < (10.0 if best == null else WorldMap.distance(p.cell, best.cell)) and sim.map.spot_beside(p.cell, other.cell, true) != Vector3i.MAX:
			best = other
	if best:
		sim.held["d%d" % best.id] = p.id
		p.task.held.append("d%d" % best.id)
		p.task.steps.append_array([["near", best.cell], ["deliver", best.id]])
	return DONE


## Step ["fuel", building ID]: puts the wood they carry on a fire.
func _do_fuel(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # the fire
	if b == null:
		return FAILED
	b.fuel = minf(Data.buildings[b.kind].fuel, b.fuel + p.carry_count)
	p.carry_count = 0
	p.carry_kind = ""
	return DONE


## Step ["build", building ID]: works on a plan until it is finished.
func _do_build(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # the plan
	if b == null or b.built or not sim.missing(b).is_empty():
		return FAILED
	if not _work(sim, p, Data.buildings[b.kind].work):
		return RUNNING
	sim.finish_building(b, p)
	Body.risk(sim, p, "build")
	return DONE


## Step ["remove", building ID]: takes a building down.
func _do_remove(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # the building
	if b == null or not b.removing:
		return FAILED
	if not _work(sim, p, Data.buildings[b.kind].work * 0.5):
		return RUNNING
	sim.remove_building(b, p)
	return DONE


## Step ["chop", tile]: fells a tree.
func _do_chop(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the tree's tile
	if sim.map.feature[i] != WorldMap.Feature.TREE:
		return FAILED
	if not _work(sim, p, SECONDS.chop):
		return RUNNING
	sim.map.set_feature(i, WorldMap.Feature.NONE)
	sim.map.set_mark(i, 0)
	sim.map.refresh()
	sim.drop("wood", TREE_WOOD, step[1])
	Body.risk(sim, p, "chop")
	return DONE


## Step ["mine", tile]: digs out rock or earth, or salvages a ruin.
func _do_mine(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the tile
	var ruin: bool = sim.map.feature[i] == WorldMap.Feature.RUIN # true for salvage
	if not ruin and sim.map.terrain[i] not in [WorldMap.Terrain.ROCK, WorldMap.Terrain.EARTH]:
		return FAILED
	var earth: bool = sim.map.terrain[i] == WorldMap.Terrain.EARTH and not ruin # earth is quicker and gives nothing
	if not _work(sim, p, SECONDS.mine * (0.4 if earth else 1.0)):
		return RUNNING
	sim.map.set_mark(i, 0)
	if ruin:
		sim.map.set_feature(i, WorldMap.Feature.NONE)
		sim.note("salvage", p)
	else:
		sim.map.set_terrain(i, WorldMap.Terrain.CAVE if step[1].z == -1 else WorldMap.Terrain.STONY)
	sim.map.refresh()
	if not earth:
		sim.drop("stone", 2 if ruin else 6, step[1])
	if ruin:
		Body.ruins(sim, p)
		Vats.dug(sim)
		sim.drop("scrap", 3, step[1])
		sim.drop("cloth", 1, step[1])
	Body.risk(sim, p, "mine")
	return DONE


## Step ["sow", tile]: plants a field tile.
func _do_sow(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the tile
	if sim.map.feature[i] != WorldMap.Feature.NONE:
		return FAILED
	if not _work(sim, p, SECONDS.sow):
		return RUNNING
	sim.map.set_feature(i, WorldMap.Feature.CROP)
	return DONE


## Step ["harvest", tile]: pulls up a ripe crop.
func _do_harvest(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the tile
	if sim.map.feature[i] != WorldMap.Feature.CROP:
		return FAILED
	if not _work(sim, p, SECONDS.harvest):
		return RUNNING
	sim.map.set_feature(i, WorldMap.Feature.NONE)
	sim.map.tire(i, sim.tune.soil_tires)
	if sim.map.zone[i] == WorldMap.Zone.HERBS:
		sim.drop("herb", Workplaces.HERB_CROP, step[1])
		return DONE
	Strength.harvested(sim, i)
	sim.drop("turnip", int(sim.tune.crop_yield), step[1])
	sim.note_first("harvest", p)
	return DONE


## Step ["pick", tile]: strips a berry bush, which grows back.
func _do_pick(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the bush's tile
	if sim.map.feature[i] != WorldMap.Feature.BUSH or sim.map.growth[i] < 1.0:
		return FAILED
	if not _work(sim, p, SECONDS.pick):
		return RUNNING
	sim.map.set_feature(i, WorldMap.Feature.BUSH, 0.0)
	sim.drop("berries", 6, step[1])
	return DONE


## Step ["clean", tile]: sweeps a tile.
func _do_clean(sim: Sim, p: Person, step: Array) -> int:
	if not _work(sim, p, SECONDS.clean):
		return RUNNING
	sim.map.add_dirt(WorldMap.index(step[1]), -1.0)
	return DONE


## Step ["cook", building ID]: turns the raw food they carry into meals, five for every eight pieces.
func _do_cook(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # stove or campfire
	if b == null or b.fuel <= 0.0:
		return FAILED
	if not _work(sim, p, 8.0 / Data.buildings[b.kind].cook):
		return RUNNING
	var meals := maxi(1, roundi(p.carry_count * 5.0 / 8.0)) # meals made
	p.carry_count = meals
	p.carry_kind = "meal"
	p.carry_fresh = 1.0
	sim.note("cooked", p, null, str(meals))
	Body.risk(sim, p, "cook")
	return DONE


## Step ["eat", table ID, or 0 or false without one]: eats what they carry. In saves from before rooms the ID is true.
func _do_eat(sim: Sim, p: Person, step: Array) -> int:
	if p.carry_count <= 0:
		return FAILED
	if not _work(sim, p, 2.5):
		return RUNNING
	var worth: float = Data.items[p.carry_kind].food * p.carry_count / (Growing.belly(sim) if p is God else 1.0) # hunger it restores
	var other := Traits.hungriest_near(sim, p) if Traits.has(p, "generous") else null # who gets half of it
	p.hunger = minf(1.0, p.hunger + (worth * 0.5 if other else worth))
	if p is God:
		Strength.fed(sim, p.carry_kind, p.carry_count)
	if p.carry_kind == "meal":
		if sim.tally.has("cooked"): # the meals they arrived with teach the egg nothing
			sim.meals_eaten += p.carry_count
		p.remember("food", "Ate a hot meal", 6, sim.tick + sim.ticks(0.6))
	else:
		p.remember("food", "Ate raw " + Data.items[p.carry_kind].name, -5, sim.tick + sim.ticks(0.6))
	if step[1]:
		var felt: Array = Rooms.around(sim, sim.buildings.get(step[1]), "eat", ["Ate at a table", 3]) # memory and mood points
		p.remember("table", felt[0], felt[1], sim.tick + sim.ticks(0.6))
	if other:
		p.carry_count = maxi(1, floori(p.carry_count / 2.0))
		p.task.label = "Taking %s half a meal" % other.name
		p.task.steps.append_array([["meet", other.id], ["give", other.id, worth * 0.5, "shared"]])
		return DONE
	p.carry_count = 0
	p.carry_kind = ""
	return DONE


## Step ["sleep", bed ID or 0]: sleeps until rested, or until hunger or cold wakes them.
func _do_sleep(sim: Sim, p: Person, step: Array) -> int:
	var bed: Building = sim.buildings.get(step[1]) # their bed, or null on the ground
	p.rest = minf(1.0, p.rest + sim.tune.sleep_per_day / sim.day_ticks() * (1.0 if bed or Traits.has(p, "sleeps_anywhere") else 0.7) * Trials.share(p, "sleep"))
	var late := p.memories.any(func(m: Dictionary) -> bool: return m.key == "tale") # up half the night with a story, so slow to rise
	var rested := p.rest >= 1.0 or (p.rest > (0.97 if late else 0.8) and not sim.is_night()) # ready to get up
	if not rested and p.hunger > 0.04 and (p.warmth > 0.12 or sim.temp_at(p.cell) > sim.tune.comfort_temp - 4.0):
		return RUNNING
	if bed or not Traits.has(p, "sleeps_anywhere"):
		var felt: Array = Rooms.around(sim, bed, "sleep", ["Slept in a bed", 4]) if bed else ["Slept on the ground", -5] # memory and mood points
		p.remember("sleep", felt[0], felt[1], sim.tick + sim.ticks(0.8))
	if sim.temp_at(p.cell) < 2.0:
		p.remember("coldbed", "Slept in the cold", -7, sim.tick + sim.ticks(0.8))
	if sim.egg.lessons.has("songs") and sim.tally.get("dream", 0) == 0 and not sim.is_night():
		_dream(sim)
	return DONE


## Everyone wakes from the same dream, once, after the first songs.
func _dream(sim: Sim) -> void:
	if sim.god: # there is no egg left to dream
		return
	for p in sim.living():
		p.remember("dream", "Dreamed what the egg dreamed", 7, sim.tick + sim.ticks(1.5))
	sim.note("dream")


## Step ["warm"]: stays until warm again, or gives up if this place doesn't help.
func _do_warm(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += TICK
	if p.warmth > 0.8 or p.hunger < 0.1 or (p.task.work > 4.0 and sim.temp_at(p.cell) + Shelter.warm(sim, p) <= sim.tune.comfort_temp and not (sim.storm and Shelter.at_side(sim, p))):
		return DONE
	return RUNNING


## Step ["gather"]: sits by the fire until the evening ends or, by day, until they have had company.
func _do_gather(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += TICK
	if p.id in sim.singers:
		return RUNNING
	if sim.is_evening():
		return DONE if p.hunger < 0.3 and p.task.work > 3.0 else RUNNING
	return DONE if p.company > 0.6 or p.task.work > 12.0 else RUNNING


## Step ["tend"]: sits with the egg, warming it and keeping it company.
func _do_tend(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += TICK
	var share: float = sim.tune.egg_tend_rate / sim.day_ticks() # warmth and company given this tick
	if sim.god:
		return _sit_with_god(sim, p, share)
	sim.egg.sitters[p.id] = sim.egg.sitters.get(p.id, 0) + 1
	sim.egg.warmth = minf(1.0, sim.egg.warmth + share)
	sim.egg.attention = minf(1.0, sim.egg.attention + share * 1.5)
	return DONE if p.task.work > 10.0 or (sim.egg.warmth > 0.95 and sim.egg.attention > 0.95) else RUNNING


## `p` strokes and talks to the hatchling, giving it `share` of a need each tick, for as long as it stays.
func _sit_with_god(sim: Sim, p: Person, share: float) -> int:
	var g := sim.god # shorthand
	if g.cell.z != p.cell.z or WorldMap.distance(g.cell, p.cell) > 4.0:
		return DONE
	g.company = minf(1.0, g.company + share * 1.5)
	p.company = minf(1.0, p.company + share)
	if p.task.work > 10.0 and p.task.work <= 10.0 + TICK: # once a visit, however long it lasts
		g.opinion[p.id] = mini(100, g.opinion.get(p.id, 0) + 3)
		p.god_opinion = mini(100, p.god_opinion + 2)
		p.god_reason = p.god_reason if p.god_reason else "likes company"
	return DONE if p.task.work > 10.0 else RUNNING


## Step ["pray", kind]: asks the hatchling for something, and stays a moment.
func _do_pray(sim: Sim, p: Person, step: Array) -> int:
	if p.task.work == 0.0 and not Prayers.open(sim, p, step[1]):
		return FAILED
	p.task.work += TICK
	return DONE if p.task.work > 5.0 else RUNNING


## Step ["feed_god"]: puts down food for the hatchling.
func _do_feed_god(sim: Sim, p: Person, _step: Array) -> int:
	var g := sim.god # shorthand
	if p.carry_count <= 0 or g.cell.z != p.cell.z or WorldMap.distance(g.cell, p.cell) > 2.5 + Giant.half(sim):
		return FAILED
	g.hunger = minf(1.0, g.hunger + Data.items[p.carry_kind].food * p.carry_count / Growing.belly(sim))
	Strength.fed(sim, p.carry_kind, p.carry_count)
	g.opinion[p.id] = mini(100, g.opinion.get(p.id, 0) + 4)
	p.carry_count = 0
	p.carry_kind = ""
	return DONE


## Step ["wait", seconds]: stands still.
func _do_wait(_sim: Sim, p: Person, step: Array) -> int:
	p.task.work += TICK
	return DONE if p.task.work >= step[1] else RUNNING


## Step ["meet", person ID]: catches up with someone, wherever they go.
func _do_meet(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who to reach
	p.task.work += TICK
	if not q.here() or p.task.work > 20.0:
		return FAILED
	if q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < 1.6 + Giant.girth(sim, p, q):
		p.path = []
		p.move = 0.0
		return DONE
	if not p.path.is_empty() and WorldMap.distance(p.path.back(), q.cell) > 1.5:
		p.path = [] # they have moved
	return FAILED if _walk(sim, p, ["near", q.cell]) == FAILED else RUNNING


## Step ["give", person ID, hunger restored, reason]: hands over food. The reason is "shared" for half a meal or "fed" for food brought to a friend.
func _do_give(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people[step[1]] # who eats
	p.carry_count = 0
	p.carry_kind = ""
	q.hunger = minf(1.0, q.hunger + step[2])
	q.remember("shared", "%s %s" % [p.name, Data.ties[step[3]].text.to_lower()], 5, sim.tick + sim.ticks(0.8))
	Ties.feel(sim, q, p, step[3])
	Traits.say(sim, p, "generous")
	Traits.say(sim, q, "generous", "thanks")
	sim.note_first(step[3], p, str(p.id), q)
	return DONE


## Step ["fetch", person ID]: gets a friend to stop what they are doing and come to a fire.
func _do_fetch(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people[step[1]] # who is cold
	stop(sim, q)
	sim._brain.begin(sim, q, sim._brain._warm(sim, q))
	if q.task.is_empty():
		return FAILED
	q.remember("fetched", "%s fetched me out of the cold" % p.name, 5, sim.tick + sim.ticks(0.8))
	Ties.feel(sim, q, p, "fetched")
	var lines: Dictionary = Data.people.fetch_lines # what each says
	p.speak(lines.say[sim.rng("traits").randi() % lines.say.size()], sim.tick + 45, q.id)
	q.speak(lines.thanks[sim.rng("traits").randi() % lines.thanks.size()], sim.tick + 46, p.id)
	sim.note_first("fetched", p, str(p.id), q)
	return DONE


## Step ["hide"]: puts food down where only they know of it.
func _do_hide(sim: Sim, p: Person, _step: Array) -> int:
	var count := p.carry_count # pieces hidden
	p.carry_count = 0
	sim.drop(p.carry_kind, count, p.cell, p.carry_fresh, p.id, p.carry_mark)
	p.carry_kind = ""
	p.trait_at.hoarder = sim.tick + sim.ticks(5.0)
	Traits.say(sim, p, "hoarder")
	sim.note_first("hoard", p, str(p.id))
	return DONE


## Step ["roam"]: searches far from home until afternoon, then picks up something worth carrying.
func _do_roam(sim: Sim, p: Person, _step: Array) -> int:
	if sim.day_time < 0.6 and p.hunger > 0.3 and p.warmth > 0.4:
		return RUNNING
	var finds: Array = Data.people.finds # what may turn up
	var find: Dictionary = finds[sim.rng("traits").randi() % finds.size()] # what did
	p.carry_kind = find.item
	p.carry_count = int(find.count)
	p.carry_fresh = 1.0
	p.carry_mark = {}
	p.task.label = "Bringing something home"
	p.task.steps[p.task.at + 2].append(find.text)
	return DONE


## Step ["show", words]: puts down what they found and tells everyone.
func _do_show(sim: Sim, p: Person, step: Array) -> int:
	_put_down(sim, p)
	Traits.say(sim, p, "wanderer", "show")
	sim.note("roam_back", p, null, step[1])
	for q in sim.living():
		if q != p and q.cell.z == p.cell.z and WorldMap.distance(q.cell, p.cell) < 9.0:
			Ties.feel(sim, q, p, "gift")
	return DONE


## Step ["vigil"]: sits with the egg until an hour after midnight, or until too cold or tired.
func _do_vigil(sim: Sim, p: Person, step: Array) -> int:
	if p.task.work == 0.0:
		p.task.label = "Sitting up with %s" % (sim.god.name if sim.god else "the egg")
		Traits.say(sim, p, "egg_drawn")
		sim.note_first("vigil", p, str(p.id))
	_do_tend(sim, p, step)
	if sim.is_night() and (sim.day_time > 0.5 or sim.day_time < 0.04) and p.warmth > 0.25 and p.rest > 0.1:
		return RUNNING
	p.remember("vigil", "Up half the night", -5, sim.tick + sim.ticks(0.8))
	return DONE


## Step ["tale"]: tells one story, a line at a time. Everyone at the fire stays up for it, and hears all the news.
func _do_tale(sim: Sim, p: Person, step: Array) -> int:
	if p.task.work == 0.0:
		step.append(sim.tally.get("tale", 0) % Data.people.tales.size()) # which story
		_open_tale(sim, p, Data.people.tales[step[1]].title)
	var lines: Array = Data.people.tales[step[1]].lines # tonight's story
	var line := floori(p.task.work / 5.0) # which line they are on
	if line < lines.size() and (p.task.work == 0.0 or floori((p.task.work - TICK) / 5.0) != line):
		p.speak(lines[line], sim.tick + 48)
	p.task.work += TICK
	return RUNNING if sim.tick < sim.song_until or line < lines.size() else DONE


## Everyone at the fire turns to `p`, who begins the story called `title`.
func _open_tale(sim: Sim, p: Person, title: String) -> void:
	var crowd := Traits.gathered(sim).filter(func(q: Person) -> bool: return q.cell.z == p.cell.z and WorldMap.distance(q.cell, p.cell) < 12.0) # who listens
	sim.singers = crowd.map(func(q: Person) -> int: return q.id)
	sim.song_until = sim.tick + sim.ticks(0.95 - sim.day_time)
	p.company = 1.0
	for q in crowd:
		q.company = 1.0
		Ties.feel(sim, q, p, "tale")
		q.remember("tale", "Heard %s's story" % p.name, 5, sim.tick + sim.ticks(1.0))
		for event in sim.events:
			if event.notable and sim.knows(p, event) and not sim.knows(q, event):
				event.heard.append(q.id)
	sim.note("tale", p, null, title)
