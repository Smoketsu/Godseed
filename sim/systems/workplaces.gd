class_name Workplaces
extends RefCounted
## The kiln, the forge and the herb bench: what the land gives for them, and what their goods do.
## What each makes, and from what, is in data/more/workplaces.json; the making itself is in sim/systems/craft.gd.
##
## Clay lies in a few places beside water, and herbs grow wild in others; each land has its own number, "clay" and "herbs" in data/biomes.json.
## Someone with the Craft job fetches them when a standing order needs them.
##
## sim.state.workplaces holds
##   spots  tile index -> [item kind, first day it can be gathered again]
##   jars   share of the food in store that is kept in jars, 0 to 1
##   tools  share of the people here who have iron tools and no better ones, 0 to 1
## In every function here `sim` is the game, `p` is a person, `kind` is an item and `brain` plans tasks.

## Pieces found in one place each time.
const YIELD := {"clay": 5, "herb": 3}
## How long it takes to gather them. Unit: seconds.
const TIME := 4.0
## How long a place takes to give more. Unit: days.
const RENEWS := 5
## How far from the egg places are looked for first. Unit: tiles.
const NEAR := 42.0
## How far from the egg herbs begin to grow. Unit: tiles.
const WILD := 12.0
## Pieces of food that one jar holds. Unit: pieces.
const HOLDS := 10.0
## How fast food in jars spoils, beside other food. Unit: multiplier.
const JARRED := 0.5
## How much faster someone with iron tools works. Old-world ones give Trade.TOOLS. Unit: share.
const IRON := 0.08
## How much wood fires burn once people know charcoal. Unit: multiplier.
const EMBERS := 0.5
## How much of an illness the right medicine fights off at once. Unit: share.
const CURES := 0.35
## What a calming draught does to a mood, for a day. Unit: mood points.
const CALMS := 14.0
## Herbs from one ripe tile of a herb field. Unit: pieces.
const HERB_CROP := 2


## Finds places for clay and herbs. A village that knew brick walls before there were kilns knows how to build a kiln.
static func start(sim: Sim) -> Dictionary:
	var known: Array = sim.state.research.known # ideas they have
	if "brick" in known and "kilns" not in known:
		known.append("kilns")
	var spots := {} # what to remember
	for pair in [["clay", _bank.bind(sim)], ["herb", _wild.bind(sim)]]:
		var land: int = int(sim.map.land()["clay" if pair[0] == "clay" else "herbs"]) # how many there should be
		var near: Array = [] # places not too far away
		var far: Array = [] # the rest
		for i in range(WorldMap.AREA, WorldMap.AREA * 2):
			if pair[1].call(i):
				(near if WorldMap.distance(WorldMap.cell_of(i), sim.egg.cell) < NEAR else far).append(i)
		for i in (Founding.shuffled(sim.rng("workplaces"), near) + Founding.shuffled(sim.rng("workplaces"), far)).slice(0, land):
			spots[i] = [pair[0], 0]
	return {"spots": spots, "jars": 0.0, "tools": 0.0}


## True if ground tile `i` is dry and beside water.
static func _bank(i: int, sim: Sim) -> bool:
	return sim.map.terrain[i] in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL] and _bare(sim, i) and WorldMap.SIDES.any(func(side: Vector3i) -> bool: return WorldMap.inside(WorldMap.cell_of(i) + side) and sim.map.terrain[WorldMap.index(WorldMap.cell_of(i) + side)] == WorldMap.Terrain.WATER)


## True if herbs could grow on ground tile `i`.
static func _wild(i: int, sim: Sim) -> bool:
	return sim.map.terrain[i] in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL] and _bare(sim, i) and WorldMap.distance(WorldMap.cell_of(i), sim.egg.cell) > WILD and not _bank(i, sim)


## True if nothing stands, grows or is planted on tile `i`.
static func _bare(sim: Sim, i: int) -> bool:
	return sim.map.feature[i] == WorldMap.Feature.NONE and sim.map.building_at[i] == 0 and sim.map.floor_at[i] == 0 and sim.map.zone[i] == 0


## What can be gathered on tile `i` now, "clay" or "herb", or "". Herbs die back in winter.
static func ready(sim: Sim, i: int) -> String:
	var spot: Array = sim.state.workplaces.spots.get(i, []) # what is there
	return spot[0] if not spot.is_empty() and sim.day >= spot[1] and _bare(sim, i) and not (spot[0] == "herb" and sim.season() == 3) else ""


## Task: gather `kind`, clay or wild herbs, at the nearest place that has some. Empty if none has.
static func forage(sim: Sim, p: Person, brain: Brain, kind: String) -> Dictionary:
	var i := brain._nearest_cell(sim, p, sim.state.workplaces.spots, false, func(k: int) -> bool: return ready(sim, k) == kind) # where
	return {} if i < 0 else Brain.task("craft", "Digging clay" if kind == "clay" else "Gathering herbs", [["near", WorldMap.cell_of(i)], ["forage", i]], ["c%d" % i])


## Step ["forage", tile index]: gathers what is there. `step` is the step.
static func do_forage(sim: Sim, p: Person, step: Array) -> int:
	var kind := ready(sim, step[1]) # what there is
	if kind == "":
		return Doer.FAILED
	if not sim._doer._work(sim, p, TIME):
		return Doer.RUNNING
	sim.state.workplaces.spots[step[1]][1] = sim.day + RENEWS
	sim.map.live.redraw[step[1]] = true
	sim.drop(kind, YIELD[kind], WorldMap.cell_of(step[1]))
	return Doer.DONE


## Places that have rested, and herbs in spring and winter, look different.
static func new_day(sim: Sim) -> void:
	for i in sim.state.workplaces.spots:
		if sim.state.workplaces.spots[i][1] == sim.day or sim.day % Sim.DAYS_PER_SEASON == 0:
			sim.map.live.redraw[i] = true


## Counts jars and tools now and then, so that spoils() and pace() needn't.
static func update(sim: Sim) -> void:
	var mine: Dictionary = sim.state.workplaces # shorthand
	mine.jars = minf(1.0, Quality.count(sim, "jar") * HOLDS / maxf(1.0, sim.food_stock()))
	mine.tools = minf(1.0 - sim.state.trade.tools, Quality.count(sim, "iron_tools") / float(maxi(1, sim.living().size())))


## Food keeps longer in jars, as far as they go round.
static func spoils(sim: Sim, _item: Item) -> float:
	return lerpf(1.0, JARRED, sim.state.workplaces.jars)


## Iron tools make everyone's work faster, as far as they go round.
static func pace(sim: Sim, _p: Person) -> float:
	return 1.0 + IRON * sim.state.workplaces.tools


## How much wood fires burn, as a multiplier.
static func burns(sim: Sim) -> float:
	return EMBERS if Research.knows(sim, "charcoal") else 1.0


## The medicine in reach of `p` that would help `q`, or null. A salve also closes a wound that has gone bad.
static func medicine(sim: Sim, p: Person, brain: Brain, q: Person) -> Item:
	var ill: String = q.illness.get("kind", "") if not q.illness.get("dosed", false) else "" # what it must be good for
	if ill == "" and q.wounds.any(func(w: Dictionary) -> bool: return w.bad):
		ill = "fever"
	return null if ill == "" else brain._nearest_item(sim, p, func(kind: String) -> bool: return ill in Data.items[kind].get("cures", []))


## True if `q` is ill, has been seen to without medicine, and there is some in store that would help.
static func waits(sim: Sim, q: Person) -> bool:
	return q.illness.get("sick", 0.0) > Body.SHOWS and not q.illness.get("dosed", false) and Data.items.keys().any(func(kind: String) -> bool: return q.illness.kind in Data.items[kind].get("cures", []) and sim.stock(kind) > 0)


## Task: drink a calming draught, for someone close to a breakdown. Empty if they are well or there is none.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if not p.more.has("strain") or p.more.strain.broke or p.fallen or p.memories.any(func(m: Dictionary) -> bool: return m.key == "draught"):
		return {}
	var cup := brain._nearest_item(sim, p, func(kind: String) -> bool: return kind == "draught") # what to drink
	return {} if cup == null else Brain.task("rest", "Drinking a calming draught", [["go", cup.cell], ["take", cup.id, 1], ["drink"]], [], [[cup.id, 1]])


## Step ["drink"]: drinks the draught they carry, which lifts their mood for a day. `_step` is the step.
static func do_drink(sim: Sim, p: Person, _step: Array) -> int:
	if not sim._doer._work(sim, p, 2.0):
		return Doer.RUNNING
	p.carry_kind = ""
	p.carry_count = 0
	var lift := CALMS * Quality.effect(p.carry_mark) # what it does
	p.mood = minf(100.0, p.mood + lift)
	p.remember("draught", "Calmed by a draught", lift, sim.tick + sim.ticks(1.0))
	sim.note_first("draught", p)
	return Doer.DONE
