class_name Giant
extends RefCounted
## Living with a god too big for the village: where its body fits, and what it does when it can't get to something it badly wants.
## A dog-sized god goes wherever people do. A horse-sized one is three tiles wide and a house-sized one five, so doors and narrow gaps stop it.
## That is so for a canine. Some forms fit through any way: see "roads" in Forms. Their bodies are as large, but none of the rest here is about them.
## Its cell is the middle of its body. It can use anything outdoors that is within reach of a place it fits.
##
## sim.state.giant holds
##   want       what it can't get to: {} or "why" ("hungry", "lonely" or "shut in"), "cell" (where that is), "since" (tick it began) and, once there is no way to push through, "hopeless"
##   mild_until tick until which it breaks nothing: it has just grown, or this game is from before it could
## In every function here `sim` is the game, `g` is the god and `c` is a tile.

## Width of its body, for each size. Unit: tiles.
const WIDTHS: Array[int] = [1, 3, 5]
## How much faster than a raider it breaks something, for each size. Unit: multiplier.
const MIGHT: Array[float] = [0.5, 1.5, 4.0]
## How far past its body it can reach. Unit: tiles.
const REACH := 1.5
## How long it whines before it pushes through. Unit: days.
const PATIENCE := 0.5
## How long after growing it breaks nothing. Unit: days.
const MILD := 2.0
## An area with fewer tiles than this shuts it in. Unit: tiles its middle can be on.
const PEN := 60
## Food in its belly below which it badly wants food. Unit: need points.
const HUNGRY := 0.3
## Company below which it badly wants its caretaker. Unit: need points.
const LONELY := 0.1
## How hard a tree is to push over, beside a wall's 10. Unit: seconds for a raider.
const TREE := 5.0


## What to remember, for a new game or a save from before it could break things.
static func start(sim: Sim) -> Dictionary:
	return {"want": {}, "mild_until": sim.tick + sim.ticks(MILD)}


## Tiles from the middle of its body to its side: 0, 1 or 2.
static func half(sim: Sim) -> int:
	@warning_ignore("integer_division")
	return WIDTHS[Growing.size(sim)] / 2


## The same if the god is `p` or `q`, else 0: how much farther apart two beings can be and still touch.
static func girth(sim: Sim, p: Person, q: Person) -> int:
	return half(sim) if p is God or q is God else 0


## How wide a way it needs. Unit: tiles.
static func road(sim: Sim) -> int:
	return int(Forms.of(sim).roads[Growing.size(sim)])


## True if `p` is a god too big to go where people go.
static func big(sim: Sim, p: Person) -> bool:
	return p is God and road(sim) > 1


## Where its body fits, as WorldMap.wide() gives it.
static func _room(sim: Sim) -> Dictionary:
	return sim.map.wide(road(sim))


## The area its middle can walk in from tile `c`, or -1 where it doesn't fit.
static func area(sim: Sim, c: Vector3i) -> int:
	return _room(sim).area[c.y * WorldMap.SIZE + c.x] if c.z == 0 and WorldMap.inside(c) else -1


## The place nearest to `c` where it fits, can get to, and can reach `c` from. Vector3i.MAX when there is none.
static func spot(sim: Sim, c: Vector3i) -> Vector3i:
	var here := area(sim, sim.god.cell) # the area it is in
	if here < 0 or c.z != 0 or not WorldMap.inside(c):
		return Vector3i.MAX
	var room := sim.map.room_of(WorldMap.index(c)) # it can't reach into a room, unless it is in there too
	if room >= 0 and room != sim.map.room_of(WorldMap.index(sim.god.cell)):
		return Vector3i.MAX
	var far := half(sim) + REACH # how far its middle may be
	return sim.map.nearest_where(c, int(far), func(t: Vector3i) -> bool: return area(sim, t) == here and WorldMap.distance(t, c) <= far and Squads.clear_line(sim, t, c))


## True if someone at `at` is where they can use tile `c`; the god `p` need only be in reach.
static func at(sim: Sim, p: Person, c: Vector3i) -> bool:
	return p.cell == c or (p is God and Growing.size(sim) > 0 and p.cell.z == c.z and WorldMap.distance(p.cell, c) <= half(sim) + REACH)


## Its body has just grown: it breaks nothing for a while, and wakes to a village that no longer fits.
static func grew(sim: Sim) -> void:
	sim.state.giant.mild_until = sim.tick + sim.ticks(MILD)
	sim.state.giant.want = {}
	sim._god_doer.stop(sim, sim.god)


## Keeps its body where it fits, and notices what it can't get to.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null or not big(sim, g):
		return
	if area(sim, g.cell) < 0: # it grew indoors, or something was built where it stood
		var way := sim.map.nearest_where(Vector3i(g.cell.x, g.cell.y, 0), WorldMap.SIZE, func(c: Vector3i) -> bool: return area(sim, c) >= 0 and _room(sim).size[area(sim, c)] >= PEN) # the nearest place with some room
		if way == Vector3i.MAX:
			return # nowhere on the whole map fits it
		sim._god_doer.stop(sim, g)
		g.cell = way
	var state: Dictionary = sim.state.giant # shorthand
	var now := _wants(sim, g) # what it can't get to
	if now.is_empty() or now.why != state.want.get("why", ""):
		if not now.is_empty():
			now.since = sim.tick
			sim.note("god_whines", null, null, Data.more.giant.own.wants[now.why])
		state.want = now


## What it badly wants and can't get to: "why" and "cell", or empty.
static func _wants(sim: Sim, g: God) -> Dictionary:
	if _room(sim).size[area(sim, g.cell)] < PEN:
		return {"why": "shut in", "cell": sim.doorstep()}
	if g.hunger < HUNGRY and g.carry_count == 0 and g.doing.get("act", "") not in GodMind.EATS and sim._brain.food_for(sim, g) == null:
		var best := nearest_food(sim) # behind whatever wall
		if best:
			return {"why": "hungry", "cell": best.cell}
	var keeper := sim.being(g.caretaker) # who it misses
	if g.company < LONELY and keeper and keeper.here() and keeper.cell.z == 0 and not sim.can_get(g, keeper.cell):
		return {"why": "lonely", "cell": keeper.cell}
	return {}


## The nearest stack of food on the ground that anyone may take, whether it can get there or not, or null.
static func nearest_food(sim: Sim) -> Item:
	var best: Item = null # best so far
	for item in sim.items.values():
		if item.cell.z == 0 and Data.items[item.kind].food > 0 and item.keeper == 0 and item.count > item.reserved and (best == null or WorldMap.distance(item.cell, sim.god.cell) < WorldMap.distance(best.cell, sim.god.cell)):
			best = item
	return best


## Tick at which it stops whining and pushes through.
static func pushes_at(sim: Sim) -> int:
	return maxi(sim.state.giant.want.since + sim.ticks(PATIENCE), sim.state.giant.mild_until)


## A chance to push through the weakest thing in its way, once it has whined long enough, else {}.
static func barge(sim: Sim, g: God) -> Dictionary:
	var want: Dictionary = sim.state.giant.want # what it can't get to
	if want.is_empty() or want.has("hopeless") or sim.tick < pushes_at(sim) or area(sim, g.cell) < 0:
		return {}
	var before := g.cell # the last place on the way where it fits
	for c in _easiest(sim, g.cell, want.cell):
		if area(sim, c) < 0:
			return {"urge": 1.3, "steps": [["go", before], ["shove", c], ["deed", _names(sim, c)]]}
		before = c
	want.hopeless = true
	return {}


## The way from `from` to `to` with the least to break. Rock, water and ruins can't be broken.
static func _easiest(sim: Sim, from: Vector3i, to: Vector3i) -> Array:
	var map := sim.map # shorthand
	var side := half(sim) # tiles each side of its middle
	var grid := AStarGrid2D.new() # every place its middle could be, each as hard as what stands there
	grid.region = Rect2i(0, 0, WorldMap.SIZE, WorldMap.SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	grid.fill_solid_region(grid.region)
	grid.fill_solid_region(grid.region.grow(-side), false)
	var hard := {} # place -> how hard it is
	for i in range(WorldMap.AREA, WorldMap.AREA * 2):
		if map.live.region[i] >= 0 and map.sealed[i] == 0:
			continue
		var c := WorldMap.cell_of(i) # what is in the way
		var cost := _holds(sim, i) # how hard it is to break
		var body := Rect2i(c.x - side, c.y - side, side * 2 + 1, side * 2 + 1).intersection(grid.region) # places it is in the way of
		if cost < 0.0:
			grid.fill_solid_region(body)
			continue
		for y in range(body.position.y, body.end.y):
			for x in range(body.position.x, body.end.x):
				hard[Vector2i(x, y)] = hard.get(Vector2i(x, y), 1.0) + cost
	for place in hard:
		grid.set_point_weight_scale(place, hard[place])
	return Array(grid.get_id_path(Vector2i(from.x, from.y), Vector2i(clampi(to.x, side, WorldMap.SIZE - 1 - side), clampi(to.y, side, WorldMap.SIZE - 1 - side)), true)).map(func(c: Vector2i) -> Vector3i: return Vector3i(c.x, c.y, 0))


## How hard what blocks grid position `i` is to break, in seconds for a raider, or -1 if it can't be broken.
static func _holds(sim: Sim, i: int) -> float:
	var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
	if b and b.built and not Data.buildings[b.kind].has("stairs"):
		return Raids.holds(b.kind)
	return TREE if sim.map.feature[i] == WorldMap.Feature.TREE else -1.0


## Grid positions its body would cover at `c` that something blocks.
static func _in_the_way(sim: Sim, c: Vector3i) -> Array:
	var out: Array = [] # the positions
	for y in range(-half(sim), half(sim) + 1):
		for x in range(-half(sim), half(sim) + 1):
			var i := WorldMap.index(c + Vector3i(x, y, 0)) # a tile under it
			if sim.map.live.region[i] < 0 or sim.map.sealed[i]:
				out.append(i)
	return out


## What it would break at `c`, in words: the hardest thing there.
static func _names(sim: Sim, c: Vector3i) -> String:
	var name := "a tree" # the words
	var hardest := TREE # the hardest so far
	for i in _in_the_way(sim, c):
		var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stands there
		if b and _holds(sim, i) > hardest:
			hardest = _holds(sim, i)
			name = "a " + Data.buildings[b.kind].name.to_lower()
	return name


## Step ["shove", tile]: leans on whatever keeps its body from tile until all of it gives way. People plan broken walls again. `p` is the god, `step` the step.
static func do_shove(sim: Sim, p: Person, step: Array) -> int:
	var blocks := _in_the_way(sim, step[1]) # what is there now
	p.task.work += Doer.TICK * MIGHT[Growing.size(sim)]
	if blocks.any(func(i: int) -> bool: return p.task.work < _holds(sim, i)):
		return Doer.RUNNING
	for i in blocks:
		if _holds(sim, i) < 0.0:
			return Doer.FAILED
		smash(sim, i)
	sim.map.refresh()
	p.cell = step[1]
	return Doer.DONE


## Breaks what stands on grid position `i`: a tree falls and leaves its wood, and a building is planned again.
static func smash(sim: Sim, i: int) -> void:
	var b: Building = sim.buildings.get(sim.map.building_at[i]) # what stood there
	if b:
		b.rebuild = true
		sim.remove_building(b)
	elif sim.map.feature[i] == WorldMap.Feature.TREE:
		sim.map.set_feature(i, WorldMap.Feature.NONE)
		sim.map.set_mark(i, WorldMap.Mark.NONE)
		sim.drop("wood", Doer.TREE_WOOD, WorldMap.cell_of(i))


## Ground tiles its body can cover from where it is, tile index -> true, for showing the player. Kept until something opens or closes.
static func covers(sim: Sim) -> Dictionary:
	var room := _room(sim) # where it fits
	var here := area(sim, sim.god.cell) # the area it is in
	if room.get("covers_from", -2) != here:
		room.covers_from = here
		room.covers = {}
		var side := half(sim) # tiles each side of its middle
		for k in WorldMap.AREA if here >= 0 else 0:
			if room.area[k] == here:
				for y in range(-side, side + 1):
					for x in range(-side, side + 1):
						room.covers[WorldMap.AREA + k + y * WorldMap.SIZE + x] = true
	return room.covers


## A warning while it whines, with what to do about it.
static func alerts(sim: Sim) -> Array:
	var want: Dictionary = sim.state.giant.want # what it can't get to
	if sim.god == null or want.is_empty():
		return []
	var hours := (pushes_at(sim) - sim.tick) / sim.ticks(1.0 / 24.0) as float # until it has had enough
	return [["%s %s. %s" % [sim.god.name, Data.more.giant.own.wants[want.why], "There is no way through. Cut trees or take something down" if want.has("hopeless") else ("It is about to push through" if hours <= 0.0 else "Clear a way %d tiles wide, or it will push through in %d hours" % [road(sim), ceili(hours)])], {"person": sim.god.id}]]


## How much room it needs, for its panel.
static func god_lines(sim: Sim, _g: God) -> Array:
	if Growing.size(sim) == 0:
		return []
	return [["Needs ways %d tiles wide, and can't use doors. Red ground is too narrow" % road(sim) if road(sim) > 1 else Forms.of(sim).ways, "plain"]]
