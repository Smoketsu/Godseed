class_name Brain
extends RefCounted
## Decides what each person does next. It only makes plans; Doer carries them out.
##
## A plan is a task: a dictionary with
##   job      key of the work or need, such as "chop" or "eat"
##   label    words shown to the player
##   steps    list of steps for Doer, such as ["near", tile]
##   at       number of the current step
##   work     seconds spent on the current step
##   held     things held so nobody else takes them (see Sim.held)
##   promised pieces promised to this task, as [item ID, pieces] pairs
##   ordered  true when the player asked for it directly
##
## In every function here `sim` is the game and `p` is the person being planned for.

## Most pieces one person carries. Unit: pieces.
const CARRY := 20
## Priority levels, tried in this order.
const LEVELS := [1, 2, 3, 4]
## Most people tending the egg at once. Unit: people.
const TENDERS := 2
## Room people leave between themselves and someone they can't stand. Unit: tiles.
const APART := 4.0
## Share of its fuel below which an indoor fire is fed before anyone rests, in frost. Unit: share.
const DYING := 0.2
## Warmth someone needs to go out in the frost for wood. Unit: need points.
const OUT_AGAIN := 0.3


## Makes a task. `job`, `label`, `steps`, `keys` and `promised` (item pairs) fill the fields described above.
static func task(job: String, label: String, steps: Array, keys: Array = [], promised: Array = []) -> Dictionary:
	return {"job": job, "label": label, "steps": steps, "at": 0, "work": 0.0, "held": keys, "promised": promised, "ordered": false}


## Gives idle person `p` something to do in `sim`: urgent needs first, then the hour, then work.
func think(sim: Sim, p: Person) -> void:
	var plan := Systems.first_task("first", [sim, p, self]) # the task chosen; danger comes before anything else
	var hungry := (0.2 if sim.is_night() else 0.42) * Systems.times("hungry_at", [sim, p]) # eat when hunger falls below this
	if plan.is_empty() and p.hunger < hungry:
		plan = _eat(sim, p)
	if plan.is_empty() and sim.outdoor < 0.0 and p.warmth > OUT_AGAIN and p.priorities.get("haul", 0) > 0 and false not in Systems.ask("can_work", [sim, p, "haul"]):
		plan = _refuel(sim, p, DYING, func(b: Building) -> bool: return sim.map.room_of(WorldMap.index(b.cell)) >= 0) # or all sit round it until it goes out
	if plan.is_empty() and p.warmth < 0.35 and sim.temp_at(p.cell) < sim.tune.comfort_temp + 4.0:
		plan = _warm(sim, p)
	if plan.is_empty():
		plan = Systems.first_task("urgent", [sim, p, self])
	if plan.is_empty():
		plan = Ties.plan(sim, p, self)
	var urge := Traits.wants(sim, p) if plan.is_empty() else "" # trait they would act on
	if urge:
		plan = Traits.plan(sim, p, self, urge)
	var late := Traits.up_late(sim, p) # whether they work on after dark
	if plan.is_empty() and not late and (p.rest < 0.15 or (sim.is_night() and p.rest < 0.85)):
		plan = _sleep(sim, p)
	if plan.is_empty() and sim.tick < p.break_until:
		plan = _wander(sim, p, "Keeping to themself", 12)
	if plan.is_empty() and (sim.is_evening() or p.company < 0.12):
		plan = _gather(sim, p)
	if plan.is_empty():
		plan = _break_out(sim, p)
	if plan.is_empty():
		plan = _work(sim, p)
		if late and not plan.is_empty() and sim.tick >= p.trait_at.get("night_owl", 0):
			p.trait_at.night_owl = sim.tick + sim.ticks(0.6) # one remark a night
			Traits.say(sim, p, "night_owl")
			sim.note_first("night_work", p, str(p.id))
	if plan.is_empty():
		plan = _wander(sim, p, "Nothing to do", 5)
	begin(sim, p, plan)


## Task: take down the nearest wall, for someone shut in by building work with no door. Empty if they can walk to the egg.
func _break_out(sim: Sim, p: Person) -> Dictionary:
	if sim.can_get(p, sim.doorstep()):
		return {}
	var wall := _nearest_building(sim, p, func(b: Building) -> bool: return b.kind in ["wall", "stone_wall", "fence"] and not sim.held.has("b%d" % b.id)) # way out
	if wall == null:
		return {}
	wall.removing = true
	wall.rebuild = true
	sim.note("wall_in", p)
	return _build_task(sim, wall)


## Starts task `plan` for `p` in `sim` and reserves what it needs.
func begin(sim: Sim, p: Person, plan: Dictionary) -> void:
	p.task = plan
	p.path = []
	p.move = 0.0
	for key in plan.held:
		sim.held[key] = p.id
	for pair in plan.promised:
		sim.items[pair[0]].reserved += pair[1]


## The first job `p` can do in `sim`, by priority level and then in the order of data/jobs.json.
## What keeps everyone alive comes first for all who do that job at all, or their other jobs would keep them busy until they froze or starved:
## in autumn and winter bringing felled wood home until the fires have enough for the winter, as the way to it kills in the cold,
## felling when there is hardly wood for the fires, or for one if they are all out, and fieldwork when food is short. Those who would rather cook go on cooking.
func _work(sim: Sim, p: Person) -> Dictionary:
	var pressing: Array[String] = [] # jobs that can't wait
	if sim.season() >= 2 and _wood_home(sim) < sim.winter_wood():
		pressing.append("haul")
	if sim.stock("wood") < maxf(sim.fuel_a_day(), sim.tune.fuel_per_day) * Sim.LOW_WOOD:
		pressing.append("chop")
	if sim.season() != 3 and Government.food_days(sim) < Sim.LOW_FOOD and p.priorities.get("cook", 0) != 1:
		pressing.append("farm")
	for job in pressing:
		if p.priorities.get(job, 0) > 0 and false not in Systems.ask("can_work", [sim, p, job]):
			var plan: Dictionary = _job_chop(sim, p) if job == "chop" else (_job_farm(sim, p) if job == "farm" else _store(sim, p, _nearest_loose(sim, p, "wood"))) # a marked tree, the fields, or wood left where it fell
			if not plan.is_empty():
				return plan
	for level in LEVELS:
		for job in Data.jobs:
			if p.priorities.get(job, 0) == level and false not in Systems.ask("can_work", [sim, p, job]):
				var plan: Dictionary = call("_job_" + job, sim, p) if has_method("_job_" + job) else Systems.first_task("job", [sim, p, self, job]) # a task for this job, or empty
				if not plan.is_empty():
					return plan
	return {}


## Nearest unpromised stack for `p` whose kind passes `wanted` (kind -> bool) and has at least `least` pieces, or null.
func _nearest_item(sim: Sim, p: Person, wanted: Callable, least: int = 1) -> Item:
	var best: Item = null # best stack so far
	var best_distance := INF # its distance
	for item in sim.items.values():
		if item.count - item.reserved < least or item.keeper or not wanted.call(item.kind) or Den.keeps(sim, p, item):
			continue
		var d := WorldMap.distance(p.cell, item.cell) # how far it is
		if d < best_distance and sim.can_get(p, item.cell):
			best = item
			best_distance = d
	return best


## Nearest tile for `p` from `cells` (tile index -> anything) that nobody holds and that passes `test` (index -> bool).
## With `beside` true the person only has to reach a tile next to it. Returns -1 when there is none.
func _nearest_cell(sim: Sim, p: Person, cells: Dictionary, beside: bool, test: Callable) -> int:
	var best := -1 # best tile index so far
	var best_distance := INF # its distance
	for i in cells:
		var c := WorldMap.cell_of(i) # the tile
		var d := WorldMap.distance(p.cell, c) # how far it is
		if d > best_distance or (d == best_distance and i > best) or sim.held.has("c%d" % i) or not test.call(i): # ties go to the lower index, as lists change order when a save is loaded
			continue
		if sim.can_get(p, c) if not beside else sim.spot_by(p, c, true) != Vector3i.MAX:
			best = i
			best_distance = d
	return best


## Food `p` would eat now: a meal if there is one, else the nearest raw food. Null when there is none in reach.
func food_for(sim: Sim, p: Person) -> Item:
	var meal := _nearest_item(sim, p, func(kind: String) -> bool: return kind == "meal") # cooked food
	var found := meal if meal else _nearest_item(sim, p, func(kind: String) -> bool: return Data.items[kind].food > 0) # anything else to eat
	if found == null:
		for item in sim.items.values():
			if item.keeper == p.id and item.count > item.reserved and sim.can_get(p, item.cell):
				return item # what they hid
	return found


## Task: fetch food and eat it, at a table if one is near. Empty when there is no food.
func _eat(sim: Sim, p: Person) -> Dictionary:
	var food := food_for(sim, p) # what to eat
	if food == null:
		return {}
	var each: float = Data.items[food.kind].food # hunger restored by one piece
	var amount := mini(clampi(roundi((1.0 - p.hunger) / each), 1, 6), food.count - food.reserved) # pieces to eat
	var steps := [["go", food.cell], ["take", food.id, amount]] # what to do
	var table := _nearest_building(sim, p, func(b: Building) -> bool: return b.is_a("table") and b.cell.z == food.cell.z and WorldMap.distance(b.cell, food.cell) < 20.0) # where to sit
	if table:
		steps.append(["near", table.cell])
	steps.append(["eat", table.id if table else 0])
	return task("eat", "Eating", steps, [], [[food.id, amount]])


## Nearest finished building for `p` that passes `test` (building -> bool) and can be walked up to, or null.
func _nearest_building(sim: Sim, p: Person, test: Callable) -> Building:
	var best: Building = null # best so far
	var best_distance := INF # its distance
	for b in sim.buildings.values():
		if not b.built or not test.call(b):
			continue
		var d := WorldMap.distance(p.cell, b.cell) # how far it is
		if d < best_distance and sim.spot_by(p, b.cell, true) != Vector3i.MAX:
			best = b
			best_distance = d
	return best


## Task: go to the nearest fire, light one, or shelter in the warmest room.
func _warm(sim: Sim, p: Person) -> Dictionary:
	if _best_fire(sim, p):
		return task("warm", "Warming up", [["go", _by_fire(sim, p, 1)], ["warm"]])
	var plan := _refuel(sim, p, 1.0, func(_b: Building) -> bool: return true) # feed a cold fire
	if not plan.is_empty():
		plan.job = "warm"
		return plan
	var here := sim.temp_at(p.cell) # how cold it is where they stand
	var best := -1 # warmest room's first tile
	for room in sim.map.all_rooms():
		if sim.map.room_temp.get(room, -99.0) > here + 1.0 and sim.can_get(p, WorldMap.cell_of(room)):
			best = room
			here = sim.map.room_temp[room]
	return {} if best < 0 else task("warm", "Sheltering", [["go", WorldMap.cell_of(best)], ["warm"]])


## Task: sleep in their own bed, a free one, or beside a fire.
func _sleep(sim: Sim, p: Person) -> Dictionary:
	var bed: Building = null # where to sleep
	var anywhere := Traits.has(p, "sleeps_anywhere") and not sim.storm # whether any empty bed will do
	for b in sim.buildings.values():
		if anywhere and b.owner == p.id and b.is_a("bed"):
			b.owner = 0
		if b.built and b.is_a("bed") and not b.removing and sim.can_get(p, b.cell):
			var other := Traits.sleeper(sim, p, b) # someone already in it
			if other:
				if b.owner == p.id:
					_find_taken(sim, p, other)
				continue
			if b.owner == p.id:
				bed = b
				break
			if (b.owner == 0 or (anywhere and b.owner > 0)) and (bed == null or WorldMap.distance(p.cell, b.cell) < WorldMap.distance(p.cell, bed.cell)):
				bed = b
	if bed and sim.temp_at(bed.cell) > -4.0:
		if not anywhere and not sim.buildings.values().any(func(b: Building) -> bool: return b.is_a("bed") and b.owner == p.id):
			bed.owner = p.id
		return task("sleep", "Sleeping", [["go", bed.cell], ["sleep", bed.id]])
	var spot := _by_fire(sim, p, 1) # a tile beside a fire
	return task("sleep", "Sleeping rough", [["go", spot], ["sleep", 0]])


## `p` finds `other` in their bed, and says so.
func _find_taken(sim: Sim, p: Person, other: Person) -> void:
	p.speak(Data.people.bed_lines[sim.rng("traits").randi() % Data.people.bed_lines.size()], sim.tick + 45)
	if other is God:
		if sim.tick >= p.trait_at.get("god_bed", 0): # it counts once a night
			p.trait_at.god_bed = sim.tick + sim.ticks(0.5)
			GodMind.feels(p, -8, "slept in my bed")
			p.god_wrong = {"key": GodMind.situation("sleep_bed"), "stop": Forms.acts(sim).sleep_bed.stop, "tick": sim.tick}
			p.remember("bed", "%s was in my bed" % other.name, -6, sim.tick + sim.ticks(0.8))
			GodMind.lesson(sim, sim.god, GodMind.situation("sleep_bed"), -1.0, GodMind.PEOPLE_TEACH, p.name)
		return
	if Traits.has(other, "sleeps_anywhere"):
		Traits.say(sim, other, "sleeps_anywhere")
	sim.note_first("bed_taken", p, str(other.id), other)
	Traits.wrong(sim, p, other, "bed", "%s took my bed" % other.name)


## The nearest burning fire `p` can reach that is warm enough beside, or the warmest if none is. Null when no fire burns.
func _best_fire(sim: Sim, p: Person) -> Building:
	var best: Building = null # best fire so far
	var best_score := -INF # comfort first, then nearness
	for fire in sim.fires():
		var spot := sim.spot_by(p, fire.cell, true) # where to stand
		if spot == Vector3i.MAX:
			continue
		var score := minf(sim.temp_at(spot), sim.tune.comfort_temp + 5.0) * 10.0 - WorldMap.distance(p.cell, fire.cell) # ten tiles of walking are worth one degree
		if score > best_score:
			best = fire
			best_score = score
	return best


## Tile person `q` is walking to, or about to, or standing on.
func _headed(q: Person) -> Vector3i:
	if not q.path.is_empty():
		return q.path.back()
	return q.task.steps[q.task.at][1] if not q.task.is_empty() and q.task.steps[q.task.at][0] == "go" else q.cell


## A free tile for `p` about `gap` tiles from the nearest fire, or where they stand if no fire burns.
func _by_fire(sim: Sim, p: Person, gap: int) -> Vector3i:
	var fire := _best_fire(sim, p) # fire to sit by
	if fire == null:
		return p.cell
	var room := sim.map.room_of(WorldMap.index(fire.cell)) # stay on the fire's side of any wall
	var taken := {} # tiles others are on or heading to
	for q in sim.living():
		if q != p:
			taken[_headed(q)] = true
	var foes := sim.living().filter(func(q: Person) -> bool: return q != p and Ties.sour(p, q)) # people they won't sit with
	var seat := func(c: Vector3i) -> bool: return sim.can_get(p, c) and not taken.has(c) and maxi(absi(c.x - fire.cell.x), absi(c.y - fire.cell.y)) >= gap and sim.map.building_at[WorldMap.index(c)] == 0 and maxi(-1, sim.map.room_of(WorldMap.index(c))) == maxi(-1, room) # whether a tile is a free seat
	var spot := sim.map.nearest_where(fire.cell, 5, func(c: Vector3i) -> bool: return seat.call(c) and foes.all(func(q: Person) -> bool: return WorldMap.distance(_headed(q), c) > APART)) # a seat away from them
	if spot == Vector3i.MAX:
		spot = sim.map.nearest_where(fire.cell, 5, seat) # better a bad seat than the cold
	return p.cell if spot == Vector3i.MAX else spot


## Task: sit with others at the fire until their need for company is met. Empty when no fire burns.
func _gather(sim: Sim, p: Person) -> Dictionary:
	if sim.fires().is_empty() or (p.company > 0.97 and not sim.is_evening()):
		return {}
	return task("gather", "By the fire", [["go", _by_fire(sim, p, 4 if Traits.has(p, "loner") else 2)], ["gather"]])


## Task: walk somewhere near the egg and stay `seconds`. `label` says why.
func _wander(sim: Sim, p: Person, label: String, seconds: int) -> Dictionary:
	var stream := sim.rng("people") # random numbers for people
	var home := sim.egg.cell if sim.tick >= p.break_until else p.cell # centre of the walk
	var aim := home + Vector3i(stream.randi_range(-7, 7), stream.randi_range(-7, 7), 0) # where they might go
	if not sim.can_get(p, aim):
		aim = p.cell
	return task("idle", label, [["go", aim], ["wait", seconds]])


## Task: carry wood to a fire holding less than `level` of its fuel and passing `test` (building -> bool). Empty if none.
func _refuel(sim: Sim, p: Person, level: float, test: Callable) -> Dictionary:
	var fire := _nearest_building(sim, p, func(b: Building) -> bool: return Data.buildings[b.kind].has("fuel") and not b.removing and b.fuel < Data.buildings[b.kind].fuel * level and not sim.held.has("f%d" % b.id) and test.call(b)) # fire that needs wood
	if fire == null:
		return {}
	var wood := _nearest_item(sim, p, func(kind: String) -> bool: return kind == "wood") # wood to bring
	if wood == null:
		return {}
	var amount := mini(mini(CARRY, ceili(Data.buildings[fire.kind].fuel - fire.fuel)), wood.count - wood.reserved) # pieces to bring
	return task("haul", "Feeding the fire", [["go", wood.cell], ["take", wood.id, amount], ["near", fire.cell], ["fuel", fire.id]], ["f%d" % fire.id], [[wood.id, amount]])


## True if building `b` stands close enough to warm the egg.
func _warms_egg(sim: Sim, b: Building) -> bool:
	return b.cell.z == 0 and WorldMap.distance(b.cell, sim.egg.cell) < 6.0


## Job: feed the fires beside the egg, or sit with it when it is cold or lonely. Once it has hatched, feed the hatchling and keep it company.
func _job_tend(sim: Sim, p: Person) -> Dictionary:
	if sim.god:
		return _tend_god(sim, p)
	if Mortal.cold(sim): # nobody is to warm it
		return {}
	var plan := _refuel(sim, p, 0.5, func(b: Building) -> bool: return _warms_egg(sim, b)) # feed its fires first
	if not plan.is_empty():
		plan.job = "tend"
		return plan
	if sim.egg.warmth > 0.75 and sim.egg.attention > 0.4:
		return {}
	for k in TENDERS:
		if not sim.held.has("egg%d" % k):
			return _sit_with_egg(sim, p, k)
	return {}


## Task: bring the hatchling food when it is hungry, or sit with it when it is lonely. Its caretaker comes first, and others only when it needs them badly.
func _tend_god(sim: Sim, p: Person) -> Dictionary:
	var g := sim.god # shorthand
	var slack := 0.0 if p.id == g.caretaker else 0.2 # how much longer others wait
	var crew := Groom.join(sim, p) # it takes several to groom a big one
	if not crew.is_empty():
		return crew
	if sim.held.has("egg0") or g.task.get("job", "").begins_with("sleep_"):
		return {}
	if g.hunger < 0.4 - slack + Customs.sooner(sim):
		var food := food_for(sim, p) # what to bring
		if food:
			var each: float = Data.items[food.kind].food / Growing.belly(sim) # hunger restored by one piece
			var amount := mini(clampi(roundi((1.0 - g.hunger) / each), 1, int(5 * Growing.belly(sim))), food.count - food.reserved) # pieces to bring
			return task("tend", "Feeding %s" % g.name, [["go", food.cell], ["take", food.id, amount], ["meet", g.id], ["feed_god"]], ["egg0"], [[food.id, amount]])
	return _sit_with_egg(sim, p, 0) if g.company < 0.45 - slack else Den.stock(sim, p, self)


## A tile beside the hatchling, or at the side of a big god, that `p` can get to, or Vector3i.MAX.
func side_of_god(sim: Sim, p: Person) -> Vector3i:
	var side := Giant.half(sim) # tiles from its middle to its side
	return sim.spot_by(p, sim.god.cell) if side == 0 else sim.map.nearest_where(sim.god.cell, side + 2, func(c: Vector3i) -> bool: return maxi(absi(c.x - sim.god.cell.x), absi(c.y - sim.god.cell.y)) > side and sim.can_get(p, c))


## Task: sit with the egg, or with the hatchling, in place number `place`. Empty if it can't be reached.
func _sit_with_egg(sim: Sim, p: Person, place: int) -> Dictionary:
	if sim.god:
		var beside := side_of_god(sim, p) # tile next to it
		return {} if beside == Vector3i.MAX else task("tend", "Sitting with %s" % sim.god.name, [["go", beside], ["tend"]], ["egg%d" % place])
	var spot := Vector3i.MAX # tile beside the egg
	for corner in [Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i.ZERO, Vector3i(1, 0, 0)]:
		if spot == Vector3i.MAX:
			spot = sim.spot_by(p, sim.egg.cell + corner)
	return {} if spot == Vector3i.MAX else task("tend", "Sitting with the egg", [["go", spot], ["tend"]], ["egg%d" % place])


## Job: cook a batch when there are fewer meals than the target.
func _job_cook(sim: Sim, p: Person) -> Dictionary:
	if sim.stock("meal") >= sim.meal_target:
		return {}
	return _cook_at(sim, p, _nearest_building(sim, p, func(b: Building) -> bool: return Data.buildings[b.kind].has("cook") and b.fuel > 0.5 and not b.removing and not sim.held.has("b%d" % b.id) and (b.is_a("stove") or not _stove_ready(sim))))


## True if some stove is finished, has fuel and is free, so nobody cooks on a campfire.
func _stove_ready(sim: Sim) -> bool:
	return sim.buildings.values().any(func(b: Building) -> bool: return b.is_a("stove") and b.built and b.fuel > 0.5 and not sim.held.has("b%d" % b.id))


## Task: bring raw food to `station` and cook it. Empty if there is no station or too little food.
func _cook_at(sim: Sim, p: Person, station: Building) -> Dictionary:
	if station == null:
		return {}
	var raw := _nearest_item(sim, p, func(kind: String) -> bool: return Data.items[kind].has("cook"), 3) # what to cook
	if raw == null:
		return {}
	var amount := mini(12, raw.count - raw.reserved) # pieces in this batch
	return task("cook", "Cooking", [["go", raw.cell], ["take", raw.id, amount], ["near", station.cell], ["cook", station.id]], ["b%d" % station.id], [[raw.id, amount]])


## Job: harvest ripe crops, sow empty fields in the growing seasons, and pick marked bushes.
func _job_farm(sim: Sim, p: Person) -> Dictionary:
	var map := sim.map # shorthand
	var fields := map.zone_cells(WorldMap.Zone.FIELD).merged(map.zone_cells(WorldMap.Zone.HERBS)) # field tiles
	var ripe := _nearest_cell(sim, p, fields, false, func(i: int) -> bool: return map.feature[i] == WorldMap.Feature.CROP and map.growth[i] >= 1.0) # ready to pull up
	if ripe >= 0:
		return _tile_task("farm", "Harvesting", "harvest", ripe)
	if sim.outdoor >= 3.0 and (sim.season() < 2 or (sim.season() == 2 and sim.day % Sim.DAYS_PER_SEASON < 2)): # what is sown later in autumn freezes before it is ripe. Before berries, as there are always more of those and the fields would stay bare
		var empty := _nearest_cell(sim, p, fields, false, func(i: int) -> bool: return map.feature[i] == WorldMap.Feature.NONE and map.building_at[i] == 0) # ready to sow
		if empty >= 0:
			return _tile_task("farm", "Sowing", "sow", empty)
	var bush := _nearest_cell(sim, p, map.mark_cells(WorldMap.Mark.PICK), false, func(i: int) -> bool: return map.growth[i] >= 1.0) # berries to pick
	return {} if bush < 0 else _tile_task("farm", "Picking berries", "pick", bush)


## Task for job `job` shown as `label`: walk to tile index `i` and do step `action` there.
func _tile_task(job: String, label: String, action: String, i: int) -> Dictionary:
	var c := WorldMap.cell_of(i) # the tile
	return task(job, label, [["near", c], [action, c]], ["c%d" % i])


## Job: take things down, build plans that have their materials, or bring materials.
func _job_build(sim: Sim, p: Person) -> Dictionary:
	var best: Building = null # nearest plan or removal
	var best_distance := INF # its distance
	for b in sim.buildings.values():
		if b.built != b.removing or sim.held.has("b%d" % b.id):
			continue
		var d := WorldMap.distance(p.cell, b.cell) # how far it is
		if d >= best_distance or (not b.built and (not _tile_clear(sim, b) or not sim.missing(b).is_empty())):
			continue
		if sim.spot_by(p, b.cell, true) != Vector3i.MAX:
			best = b
			best_distance = d
	if best:
		return _build_task(sim, best)
	return _supply(sim, p, "build")


## Task: build plan `b`, or take it down if it is finished.
func _build_task(_sim: Sim, b: Building) -> Dictionary:
	var step := "remove" if b.built else "build" # which work it is
	return task("build", ("Taking down a " if b.built else "Building a ") + Data.buildings[b.kind].name.to_lower(), [["near", b.cell], [step, b.id]], ["b%d" % b.id])


## True if nothing grows on plan `b`'s tile and its floor, if planned, is laid.
func _tile_clear(sim: Sim, b: Building) -> bool:
	var i := WorldMap.index(b.cell) # its tile
	return sim.map.feature[i] in [WorldMap.Feature.NONE, WorldMap.Feature.BUSH] and (sim.map.floor_plan_at[i] == 0 or sim.map.floor_plan_at[i] == b.id)


## Task: bring materials to the nearest plan that lacks them, only plan `only` if given. `job` is the job this counts as.
func _supply(sim: Sim, p: Person, job: String, only: Building = null) -> Dictionary:
	var sources := {} # material kind -> nearest stack, or null
	var best: Building = null # nearest plan that can be supplied
	var best_kind := "" # material to bring it
	var best_distance := INF # its distance
	for b in [only] if only else sim.buildings.values():
		if b.built or sim.held.has("d%d" % b.id):
			continue
		var d := WorldMap.distance(p.cell, b.cell) # how far it is
		if d >= best_distance or not _tile_clear(sim, b):
			continue
		for kind in sim.missing(b):
			if not sources.has(kind):
				sources[kind] = _nearest_item(sim, p, func(k: String) -> bool: return k == kind)
			if sources[kind] and sim.spot_by(p, b.cell, true) != Vector3i.MAX:
				best = b
				best_kind = kind
				best_distance = d
				break
	if best == null:
		return {}
	var item: Item = sources[best_kind] # stack to take from
	var amount := mini(CARRY, item.count - item.reserved) # carry extra; the rest goes to plans nearby
	if only:
		amount = mini(amount, sim.missing(best)[best_kind])
	return task(job, "Bringing " + Data.items[best_kind].name, [["go", item.cell], ["take", item.id, amount], ["near", best.cell], ["deliver", best.id]], ["d%d" % best.id], [[item.id, amount]])


## Job: fell marked trees.
func _job_chop(sim: Sim, p: Person) -> Dictionary:
	var tree := _nearest_cell(sim, p, sim.map.mark_cells(WorldMap.Mark.CHOP), true, func(_i: int) -> bool: return true) # tree to fell
	return {} if tree < 0 else _tile_task("chop", "Chopping", "chop", tree)


## Job: dig marked rock and earth, and salvage marked ruins.
func _job_mine(sim: Sim, p: Person) -> Dictionary:
	var spot := _nearest_cell(sim, p, sim.map.mark_cells(WorldMap.Mark.MINE), true, func(_i: int) -> bool: return true) # tile to dig
	return {} if spot < 0 else _tile_task("mine", "Salvaging" if sim.map.feature[spot] == WorldMap.Feature.RUIN else "Digging", "mine", spot)


## Job: feed fires, bring materials to plans, then put loose things in storage.
func _job_haul(sim: Sim, p: Person) -> Dictionary:
	var plan := _refuel(sim, p, 0.4, func(_b: Building) -> bool: return true) # fires first
	if plan.is_empty():
		plan = _supply(sim, p, "haul")
	return plan if not plan.is_empty() else _store(sim, p, _nearest_loose(sim, p))


## Wood that lies in a store. Unit: pieces.
func _wood_home(sim: Sim) -> int:
	return sim.items.values().reduce(func(sum: int, item: Item) -> int: return sum + (item.count if item.kind == "wood" and store_rank(sim, "wood", item.cell) > 0 else 0), 0)


## Nearest stack for `p` that lies outside its proper store and has somewhere better to go, or null. `only` is the kind to look for, "" for any.
func _nearest_loose(sim: Sim, p: Person, only: String = "") -> Item:
	var room := {} # item with its mark -> whether [the best kind of store, any store] has space
	var tiles := _stores(sim) # every place to store things
	var best: Item = null # best stack so far
	var best_distance := INF # its distance
	for item in sim.items.values():
		if item.count - item.reserved <= 0 or item.keeper or (only and item.kind != only):
			continue
		var d := WorldMap.distance(p.cell, item.cell) # how far it is
		var rank := store_rank(sim, item.kind, item.cell) # how good its place is now
		if d >= best_distance or rank == 2:
			continue
		var key := Quality.key(item.kind, item.mark) # what it is
		if not room.has(key):
			var free := tiles.filter(func(i: int) -> bool: return sim.space_for(item.kind, WorldMap.cell_of(i), 0, item.mark) > 0 and _stores_at(sim, p, item.kind, i, 1)) # places with space for it
			room[key] = [free.any(func(i: int) -> bool: return store_rank(sim, item.kind, WorldMap.cell_of(i)) == 2), not free.is_empty()]
		if (room[key][0] or rank < 1 and room[key][1]) and sim.can_get(p, item.cell):
			best = item
			best_distance = d
	return best


## How well tile `c` suits storing `kind`: 0 not a store, 1 a store, 2 the best kind of store for it.
static func store_rank(sim: Sim, kind: String, c: Vector3i) -> int:
	var zone := sim.map.zone[WorldMap.index(c)] # zone painted there
	var food: bool = Data.items[kind].food > 0 # whether it is eaten
	if zone in [WorldMap.Zone.LARDER, WorldMap.Zone.FEEDING]:
		return 2 if food else 0
	if zone == WorldMap.Zone.STORE or sim.on_shelf(c):
		return 1 if food else 2
	return 0


## Every tile of a store, a food store or a shelf, as tile indexes.
func _stores(sim: Sim) -> Array:
	var tiles: Array = sim.map.zone_cells(WorldMap.Zone.LARDER).keys() + sim.map.zone_cells(WorldMap.Zone.STORE).keys() # the tiles
	for b in sim.buildings.values():
		if b.kind == "shelf" and b.built and not b.removing:
			tiles.append(WorldMap.index(b.cell))
	return tiles


## True if `p` can store `kind` on tile index `i`, a place of a rank of at least `rank` that nobody holds.
func _stores_at(sim: Sim, p: Person, kind: String, i: int, rank: int) -> bool:
	return not sim.held.has("c%d" % i) and store_rank(sim, kind, WorldMap.cell_of(i)) >= rank and sim.can_get(p, WorldMap.cell_of(i))


## Nearest storage tile to `near` that `p` can reach, with space for `kind` with `mark` (see Quality) and a rank of at least `rank`.
## Returns Vector3i.MAX when there is none.
func _store_for(sim: Sim, p: Person, kind: String, near: Vector3i, rank: int, mark: Dictionary = {}) -> Vector3i:
	var best := Vector3i.MAX # best tile so far
	var best_distance := INF # its distance
	for i in _stores(sim):
		var c := WorldMap.cell_of(i) # the tile
		var d := WorldMap.distance(near, c) # how far it is
		if (d < best_distance or (d == best_distance and i < WorldMap.index(best))) and sim.space_for(kind, c, 0, mark) > 0 and _stores_at(sim, p, kind, i, rank):
			best = c
			best_distance = d
	return best


## Task: carry stack `item` to the best store. Empty if `item` is null or there is no space.
func _store(sim: Sim, p: Person, item: Item) -> Dictionary:
	if item == null:
		return {}
	var spot := _store_for(sim, p, item.kind, item.cell, 2, item.mark) # best kind of store
	if spot == Vector3i.MAX:
		spot = _store_for(sim, p, item.kind, item.cell, 1, item.mark)
	if spot == Vector3i.MAX:
		return {}
	var amount := mini(mini(CARRY, item.count - item.reserved), sim.space_for(item.kind, spot, 0, item.mark)) # pieces to move
	return task("haul", "Storing " + Data.items[item.kind].name, [["go", item.cell], ["take", item.id, amount], ["go", spot], ["put"]], ["c%d" % WorldMap.index(spot)], [[item.id, amount]])


## Job: sweep dirty tiles in cleaning zones, or in any room when there are no cleaning zones.
func _job_clean(sim: Sim, p: Person) -> Dictionary:
	var tiles := sim.map.zone_cells(WorldMap.Zone.CLEAN) # places to sweep
	if tiles.is_empty():
		tiles = {}
		for room in sim.map.all_rooms():
			for i in sim.map.all_rooms()[room]:
				if sim.map.dirt[i] > 0.4:
					tiles[i] = true
	var spot := _nearest_cell(sim, p, tiles, false, func(i: int) -> bool: return sim.map.dirt[i] > 0.4) # tile to sweep
	return {} if spot < 0 else _tile_task("clean", "Sweeping", "clean", spot)


## Direct order: `p` does whatever suits tile `c` right now, or walks there.
func obey(sim: Sim, p: Person, c: Vector3i) -> void:
	if not WorldMap.inside(c):
		return
	if p.drafted:
		Squads.command(sim, {"do": "march", "people": [p.id], "cells": [c]})
		return
	var plan := _order_at(sim, p, c) # what was asked for
	if plan.is_empty():
		var spot := sim.map.nearest_where(c, 4, func(t: Vector3i) -> bool: return sim.can_get(p, t)) # closest tile they can stand on
		if spot == Vector3i.MAX:
			p.speak("I can't get there.", sim.tick + 40)
			return
		plan = task("go", "Going where you pointed", [["go", spot], ["wait", 6]])
	plan.ordered = true
	begin(sim, p, plan)


## The task that suits tile `c` for `p`, or empty if there is only ground.
func _order_at(sim: Sim, p: Person, c: Vector3i) -> Dictionary:
	var map := sim.map # shorthand
	var i := WorldMap.index(c) # the tile
	if c.z == 0 and c.x - sim.egg.cell.x in [0, 1] and c.y - sim.egg.cell.y in [0, 1]:
		return _sit_with_egg(sim, p, 0) if not sim.held.has("egg0") else _sit_with_egg(sim, p, 1)
	if sim.held.has("c%d" % i) or (map.is_solid(i) and sim.spot_by(p, c) == Vector3i.MAX):
		return {}
	if map.feature[i] == WorldMap.Feature.TREE:
		return _tile_task("chop", "Chopping", "chop", i)
	if map.feature[i] == WorldMap.Feature.RUIN or map.terrain[i] in [WorldMap.Terrain.ROCK, WorldMap.Terrain.EARTH]:
		return _tile_task("mine", "Digging", "mine", i)
	if map.growth[i] >= 1.0 and map.feature[i] == WorldMap.Feature.BUSH and sim.can_get(p, c):
		return _tile_task("farm", "Picking berries", "pick", i)
	if map.growth[i] >= 1.0 and map.feature[i] == WorldMap.Feature.CROP and sim.can_get(p, c):
		return _tile_task("farm", "Harvesting", "harvest", i)
	var b: Building = sim.buildings.get(map.floor_plan_at[i]) # plan or building there; a planned floor comes first
	if b == null:
		b = sim.buildings.get(map.building_at[i])
	if b and not sim.held.has("b%d" % b.id):
		if not b.built and _tile_clear(sim, b):
			return _build_task(sim, b) if sim.missing(b).is_empty() else _supply(sim, p, "build", b)
		if b.removing:
			return _build_task(sim, b)
		if b.is_a("bed") and b.owner in [0, p.id]:
			b.owner = p.id
			return task("sleep", "Sleeping", [["go", b.cell], ["sleep", b.id]])
		if b.built and Data.buildings[b.kind].has("fuel"):
			var plan := _refuel(sim, p, 0.9, func(f: Building) -> bool: return f == b) # bring it wood
			return plan if not plan.is_empty() else _cook_at(sim, p, b if b.fuel > 0.5 else null)
	var special := Systems.first_task("order_at", [sim, p, self, c]) # what a system makes of it
	if not special.is_empty():
		return special
	var item: Item = sim.items.get(map.item_at[i]) # stack there
	if item and item.count > item.reserved and sim.can_get(p, c):
		if Data.items[item.kind].food > 0 and p.hunger < 0.7:
			var amount := mini(3, item.count - item.reserved) # pieces to eat
			return task("eat", "Eating", [["go", c], ["take", item.id, amount], ["eat", false]], [], [[item.id, amount]])
		return _store(sim, p, item)
	return {}
