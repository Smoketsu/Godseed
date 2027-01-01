class_name Guide
extends RefCounted
## The goals of the first year: which one to show now, and where it points. The words are in data/guide.json, in the order they are shown. Each has
##   id     what is checked, see open()
##   title, goal, help   the heading, what to do, and why or how
##   way    where it points; see below.
##
## A way says where the player can do something about a goal or a warning. Hud.go() takes them there. It has one or more of
##   group, tool  a group of commands ("Build", "Zones", "Marks" or "Orders"), and the name of a tool in it
##   page         a page of the Village window, by the name of its system
##   window       another window, by its name, such as "work"
##   person       ID of a person, an animal or the god
##   cell         a tile
##   speed        a speed of the game
##   near         what to look for on the map, nearest to the egg: a key of place()

## Goals for planting are not shown from this season on. Unit: season. Autumn.
const TOO_LATE := 2


## The goal to show now in `sim`, as an entry of data/guide.json or data/lessons.json, or an empty dictionary when there is none.
static func now(sim: Sim) -> Dictionary:
	if Ruins.lived(sim) < Sim.DAYS_PER_YEAR:
		for step in Data.guide:
			if open(sim, step.id):
				return step
	for lesson in Data.lessons:
		if not sim.egg.lessons.has(lesson.id) and (lesson.id != "wound" or sim.living().any(func(p: Person) -> bool: return not p.wounds.is_empty())): # nobody should be hurt for a lesson
			return lesson
	return {}


## Whether goal `id` is still to be done in `sim`. A plan counts as done, as people will build it.
static func open(sim: Sim, id: String) -> bool:
	var has := func(kind: String) -> Array: return sim.buildings.values().filter(func(b: Building) -> bool: return b.kind == kind and not b.removing) # plans and buildings of a kind
	var rooms := sim.map.all_rooms().keys().filter(func(r: int) -> bool: return WorldMap.cell_of(r).z == 0) # closed rooms above ground
	match id:
		"fire":
			return not has.call("campfire").any(func(b: Building) -> bool: return b.cell.z == sim.egg.cell.z and WorldMap.distance(b.cell, sim.egg.cell) <= 4.0)
		"wood":
			return sim.stock("wood") + sim.map.mark_cells(WorldMap.Mark.CHOP).size() * Doer.TREE_WOOD < (180 if sim.tick == 0 else 80)
		"store":
			return sim.map.zone_cells(WorldMap.Zone.STORE).size() < 9
		"berries":
			return sim.season() < TOO_LATE and sim.map.mark_cells(WorldMap.Mark.PICK).size() < mini(20, sim.map.feature.count(WorldMap.Feature.BUSH))
		"field":
			return sim.season() < TOO_LATE and sim.map.zone_cells(WorldMap.Zone.FIELD).size() < 10 * sim.living().size()
		"begin":
			return sim.tick == 0
		"gap":
			return rooms.is_empty() and has.call("door").any(func(b: Building) -> bool: return b.built) and has.call("wall").all(func(b: Building) -> bool: return b.built)
		"walls":
			return rooms.is_empty() and has.call("door").is_empty()
		"hearth":
			return not rooms.is_empty() and not sim.buildings.values().any(func(b: Building) -> bool: return Data.buildings[b.kind].has("fuel") and sim.map.room_of(WorldMap.index(b.cell)) >= 0)
		"beds":
			return not rooms.is_empty() and sim.buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed")).size() < sim.living().size()
		"ruins":
			return not rooms.is_empty() and has.call("stove").is_empty() and (sim.stock("stone") < 12 or sim.stock("scrap") < 4) and sim.map.mark_cells(WorldMap.Mark.MINE).is_empty() and sim.map.feature.count(WorldMap.Feature.RUIN) > 0
		"stove":
			return not rooms.is_empty() and has.call("stove").is_empty() and sim.stock("stone") >= 12 and sim.stock("scrap") >= 4
		"bench":
			return not rooms.is_empty() and has.call("workbench").is_empty()
		"keep":
			return has.call("workbench").any(func(b: Building) -> bool: return b.built) and ["bandage", "spear", "coat"].any(func(kind: String) -> bool: return Craft.keep(sim, kind) == 0)
		"squad":
			return Squads.members(sim, 1).is_empty() and sim.living().any(func(p: Person) -> bool: return p.gear.has("weapon") and p.age_years >= Squads.ADULT)
	return false


## The tile in `sim` nearest the egg that holds `what`: "egg", "tree", "bush", "soil", "ruin", "door" or "room". Vector3i.MAX if there is none.
static func place(sim: Sim, what: String) -> Vector3i:
	var map := sim.map # shorthand
	if what == "egg":
		return sim.egg.cell
	if what == "room":
		return map.nearest_where(sim.egg.cell, 40, func(c: Vector3i) -> bool: return map.room_of(WorldMap.index(c)) >= 0)
	if what == "door":
		for b in sim.buildings.values():
			if b.kind == "door":
				return b.cell
		return Vector3i.MAX
	if what == "soil":
		return map.nearest_where(sim.egg.cell, 40, func(c: Vector3i) -> bool: return map.terrain[WorldMap.index(c)] == WorldMap.Terrain.SOIL and map.feature[WorldMap.index(c)] == WorldMap.Feature.NONE and sim.can_zone(WorldMap.Zone.FIELD, c))
	var feature: int = {"tree": WorldMap.Feature.TREE, "bush": WorldMap.Feature.BUSH, "ruin": WorldMap.Feature.RUIN}[what] # what grows or stands there
	return map.nearest_where(sim.egg.cell, 40, func(c: Vector3i) -> bool: return map.feature[WorldMap.index(c)] == feature and map.mark[WorldMap.index(c)] == 0)
