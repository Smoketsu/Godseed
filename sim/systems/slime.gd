class_name Slime
extends RefCounted
## What only a slime does: it puts out fires, takes illness out of people, dissolves what it lies on, and turns into what it eats.
## It also fills broken walls when enemies come: see Strength. Its words are in data/more/forms.json, and what each food does to it in data/more/slime.json.
##
## sim.state.slime holds
##   sick  how much illness it has taken in, 0 to 1; it wears off
##   diet  what it is made of lately, food -> share from 0 to 1
## In every function here `sim` is the game, `g` is the god, `p` is a being and `step` is a step of a task.

## Illness that passes into it from one person, of their own and as its own. Unit: share, as in Body.
const DRAWS := 0.4
## See DRAWS: how much sicker that makes it. Unit: share.
const TAKES := 0.3
## Illness in it above which it takes no more, and that spoils its temper. Unit: share.
const SOUR := 0.5
## Illness it gets rid of in a day. Unit: share a day.
const CLEARS := 0.25
## How ill someone must be before it comes. Unit: share, as in Body.
const TASTES := 0.2
## How far it goes to someone ill, to a burning tree and to a fire it means to sit on. Unit: tiles.
const FAR := [30.0, 60.0, 20.0]
## Time it takes to put out trees or a fire, and to draw an illness out. Unit: seconds.
const TIMES := [4.0, 2.0, 5.0]
## Burning trees it covers past its body. Unit: tiles.
const COVERS := 3.5
## Most pieces it dissolves at once, for each size. Unit: pieces.
const BITES: Array[int] = [3, 8, 20]
## How much longer food keeps near it, and how near. Unit: multiplier of how fast it spoils, tiles.
const KEEPS := 0.5
## See KEEPS. Unit: tiles.
const NEAR := 6.0
## Share of it that one day's food replaces, and how far that day's food moves its nature. Unit: share, temperament points.
const BECOMES := 0.5
## See BECOMES. Unit: temperament points.
const SHAPES := 0.015


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"sick": 0.0, "diet": {}}


## True if this game's god is a slime.
static func here(sim: Sim) -> bool:
	return sim.god != null and sim.god_form == "slime"


## Illness wears off, and it dissolves what it lies on.
static func update(sim: Sim) -> void:
	if not here(sim):
		return
	sim.state.slime.sick = maxf(0.0, sim.state.slime.sick - CLEARS * Sim.SLOW / sim.day_ticks())
	_dissolve(sim, sim.god)


## Whatever lies under it may dissolve while it lies still: part of a stack, which feeds it if it is food, or something light that people built. Nothing does in its own den, and self-control makes it rarer.
static func _dissolve(sim: Sim, g: God) -> void:
	if not g.path.is_empty() or g.task.get("job", "") in ["", "block", "shelter"] or sim.map.zone[WorldMap.index(g.cell)] == WorldMap.Zone.DEN or sim.tick < sim.state.giant.mild_until or sim.rng("slime").randf() > sim.tune.god_clumsy * (1 + Growing.size(sim)) * (1.0 - sim.state.temper.control):
		return
	var side := Giant.half(sim) # how far its body reaches
	var under: Array = [] # grid positions with something to dissolve
	for y in range(-side, side + 1):
		for x in range(-side, side + 1):
			var c := g.cell + Vector3i(x, y, 0) # a tile under it
			if WorldMap.inside(c):
				var item: Item = sim.items.get(sim.map.item_at[WorldMap.index(c)]) # what lies there
				if (item and item.count > item.reserved) or (side > 0 and Temper.light(sim, WorldMap.index(c))):
					under.append(WorldMap.index(c))
	if under.is_empty():
		return
	var i: int = under[sim.rng("slime").randi() % under.size()] # what goes
	var stack: Item = sim.items.get(sim.map.item_at[i]) # if it is a stack
	if stack and stack.count > stack.reserved:
		var count := mini(BITES[Growing.size(sim)], stack.count - stack.reserved) # pieces lost
		var worth: float = Data.items[stack.kind].food * count # food in them
		sim.note("god_dissolves", null, null, Data.items[stack.kind].name)
		if worth > 0.0:
			g.hunger = minf(1.0, g.hunger + worth / Growing.appetite(sim))
			Strength.fed(sim, stack.kind, count)
		sim.remove_item(stack, count)
		return
	sim.note("god_dissolves", null, null, Data.buildings[sim.buildings[sim.map.building_at[i]].kind].name.to_lower())
	Giant.smash(sim, i)
	sim.map.refresh()
	sim.state.temper.broke += 1


## It ate `portions` people's days of food `kind`: it takes on some of its colour and nature.
static func ate(sim: Sim, kind: String, portions: float) -> void:
	var takes: Dictionary = Data.more.slime.own.takes # what each food does
	if not here(sim) or not takes.has(kind):
		return
	var share := clampf(portions / Growing.appetite(sim), 0.0, 1.0) # how much of a day's food it was
	var diet: Dictionary = sim.state.slime.diet # shorthand
	for key in diet:
		diet[key] *= 1.0 - share * BECOMES
	diet[kind] = diet.get(kind, 0.0) + share * BECOMES
	for axis in takes[kind].temper:
		GodMind.shift(sim.god, axis, takes[kind].temper[axis] * SHAPES * share)


## The food it is mostly made of lately, or "".
static func made_of(sim: Sim) -> String:
	var diet: Dictionary = sim.state.slime.diet # shorthand
	var best := "" # the most so far
	for key in diet:
		if diet[key] > diet.get(best, 0.2):
			best = key
	return best


## Its colour: that of its food, and cloudy when it has taken in illness.
static func colour(sim: Sim) -> Color:
	var own: Dictionary = sim.state.slime # shorthand
	var tint := Color.WHITE # the colour it is drawn with
	for key in own.diet:
		tint = tint.lerp(Color(Data.more.slime.own.takes[key].colour), minf(0.7, own.diet[key]))
	return tint.lerp(Color("8a8f6a"), own.sick * 0.7)


## Food near a slime keeps longer: it draws the rot out. `item` is the stack.
static func spoils(sim: Sim, item: Item) -> float:
	return KEEPS if here(sim) and item.cell.z == sim.god.cell.z and WorldMap.distance(item.cell, sim.god.cell) < NEAR else 1.0


## A broken wall it can get to, for it to fill, or Vector3i.MAX.
static func breach(sim: Sim, g: God) -> Vector3i:
	var best := Vector3i.MAX # the nearest to the egg so far
	for b in sim.buildings.values():
		if not b.built and b.more.has("mend") and Data.buildings[b.kind].has("seals") and sim.can_get(g, b.cell) and (best == Vector3i.MAX or WorldMap.distance(b.cell, sim.egg.cell) < WorldMap.distance(best, sim.egg.cell)):
			best = b.cell
	return best


## A chance to put out burning trees.
static func douse(sim: Sim, g: God) -> Dictionary:
	if not Happenings.troubled(sim, "forest_fire"):
		return {}
	var best := Vector3i.MAX # the nearest one
	for i in sim.state.happenings.blight:
		var c := WorldMap.cell_of(i) # a burning tree
		if WorldMap.distance(c, g.cell) < minf(FAR[1], INF if best == Vector3i.MAX else WorldMap.distance(best, g.cell)) and sim.spot_by(g, c, true) != Vector3i.MAX:
			best = c
	return {} if best == Vector3i.MAX else {"urge": 1.0, "steps": [["near", best], ["smother"], ["deed"]]}


## Step ["smother"]: every burning tree near `p` goes out. When none is left, the fire is over.
static func do_smother(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	if p.task.work < TIMES[0]:
		return Doer.RUNNING
	var mine: Dictionary = sim.state.happenings # where the fire is kept
	mine.blight = mine.blight.filter(func(i: int) -> bool: return WorldMap.distance(WorldMap.cell_of(i), p.cell) > COVERS + Giant.half(sim))
	if mine.blight.is_empty() and mine.trouble == "forest_fire":
		mine.trouble = ""
		sim.note("fire_out")
	return Doer.DONE


## A chance to sit on somebody's fire, when it is bored and nobody would freeze for it.
static func snuff(sim: Sim, g: God) -> Dictionary:
	if g.play > 0.5 or sim.outdoor < 0.0 or sim.storm:
		return {}
	var best: Building = null # the nearest fire
	for b in sim.fires():
		if WorldMap.distance(b.cell, g.cell) < (FAR[2] if best == null else WorldMap.distance(best.cell, g.cell)) and sim.spot_by(g, b.cell, true) != Vector3i.MAX:
			best = b
	return {} if best == null else {"urge": (1.0 - g.play) * 0.8, "steps": [["near", best.cell], ["snuff", best.id], ["deed"]]}


## Step ["snuff", building ID]: the fire goes out, and its wood is wet.
static func do_snuff(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # the fire
	if b == null or b.fuel <= 0.0:
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < TIMES[1]:
		return Doer.RUNNING
	b.fuel = 0.0
	(p as God).play = minf(1.0, (p as God).play + 0.35)
	return Doer.DONE


## A chance to go to someone ill and take it from them, unless it is too ill itself.
static func draw(sim: Sim, g: God) -> Dictionary:
	if sim.state.slime.sick >= SOUR:
		return {}
	var p := GodMind._nearest(sim, g, FAR[0], func(q: Person) -> bool: return q.illness.get("sick", 0.0) > TASTES) # who
	return {} if p == null else {"urge": 0.5 + 0.4 * p.illness.sick, "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["draw", p.id], ["deed"]]}


## Step ["draw", person ID]: part of their illness passes into `p`, and their body gets ahead of the rest.
static func do_draw(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim._god_doer._touch(sim, p, step) # who is ill
	if q == null or q.illness.is_empty():
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < TIMES[2]:
		return Doer.RUNNING
	q.illness.sick = maxf(0.01, q.illness.sick - DRAWS)
	q.illness.fight += DRAWS
	var before: float = sim.state.slime.sick # illness in it until now
	sim.state.slime.sick = minf(1.0, before + TAKES)
	if before < SOUR and sim.state.slime.sick >= SOUR:
		sim.note("god_sour")
	return Doer.DONE


## What it is made of and has taken in, for its panel. `_g` is the god.
static func god_lines(sim: Sim, _g: God) -> Array:
	if not here(sim):
		return []
	var out: Array = [] # the lines
	if made_of(sim):
		var nature: Dictionary = Data.more.slime.own.takes[made_of(sim)].temper # where that food moves it
		out.append(["Mostly made of %s lately, which makes it %s" % [Data.more.slime.own.takes[made_of(sim)].of, " and ".join(nature.keys().map(func(axis: String) -> String: return Data.god.tempers[axis][1 if nature[axis] > 0 else 0].to_lower()))], "plain"])
	if sim.state.slime.sick > 0.05:
		out.append(["Illness in it: %d of 100. %s" % [roundi(sim.state.slime.sick * 100), "It can take no more until that wears off" if sim.state.slime.sick >= SOUR else "It wears off"], "bad" if sim.state.slime.sick >= SOUR else "quiet"])
	return out
