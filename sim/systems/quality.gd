class_name Quality
extends RefCounted
## How well things are made: five grades for whatever comes from a bench, and for furniture.
## A grade changes how much a thing does, how long it lasts and what it is worth. Raw materials ("bulk" in the data) have none.
##
## What sets one thing apart from others of its kind is its "mark", a dictionary that travels with it: on a stack (Item.mark), in someone's hands
## (Person.carry_mark), in their gear and on a building (more.mark). It holds
##   quality  0 (rough) to 4 (masterwork); left out for plain, so everything from an older save is plain
##   heirloom ID of the heirloom it is; left out for everything else
## Only things with the same mark share a stack. In lists of goods, such as a bargain, a kind and its mark are written as one text, its "key":
## "coat" for a plain one, "coat:3" for a fine one and "coat:4:7" for heirloom 7.
##
## sim.state.quality holds
##   gear   IDs of the stacks in store that people could wear or fight with
## In every function here `sim` is the game, `p` is a person, `kind` an item, `mark` a mark and `key` a kind with its mark.

## Names of the grades. "" is plain, which goes without saying.
const NAMES := ["rough", "", "good", "fine", "masterwork"]
## How much each grade does, beside plain. Unit: multiplier.
const EFFECT := [0.8, 1.0, 1.1, 1.25, 1.5]
## How long each lasts and what it is worth, beside plain. Unit: multiplier.
const LIFE := [0.6, 1.0, 1.4, 2.0, 4.0]
## Points from which work is plain, good and fine. A point is a level of the maker's skill, or as much help as one. Unit: points.
const STEPS := [3.5, 9.0, 14.0]
## How far luck moves a piece of work up or down, as a standard deviation. Unit: points.
const LUCK := 2.0
## What the right room for the work gives. Unit: points.
const ROOM := 1.5
## What working in the dark, with no fire near, takes. Unit: points.
const DARK := 2.0
## What the best or worst mood gives or takes. Unit: points.
const MOOD := 1.5
## Skill from which someone may make a masterwork. Unit: levels.
const MASTER := 12
## Chance of one for each level from there on. Unit: share.
const CHANCE := 0.02
## How much better something must be before people swap what they have for it. Unit: multiplier.
const SWAP := 1.15


## Nothing is counted yet.
static func start(_sim: Sim) -> Dictionary:
	return {"gear": []}


## Counts now and then what there is to wear and fight with, so that nobody has to look through every stack for it.
static func update(sim: Sim) -> void:
	sim.state.quality.gear = sim.items.keys().filter(func(id: int) -> bool: return Data.items[sim.items[id].kind].has("slot"))


## Grade of something with `mark`, 0 to 4.
static func grade(mark: Dictionary) -> int:
	return int(mark.get("quality", 1))


## How much something with `mark` does, beside a plain one.
static func effect(mark: Dictionary) -> float:
	return EFFECT[grade(mark)]


## How long something with `mark` lasts, beside a plain one.
static func life(mark: Dictionary) -> float:
	return LIFE[grade(mark)]


## The mark of a new thing of grade `number`.
static func marked(number: int) -> Dictionary:
	return {} if number == 1 else {"quality": number}


## True if a building of `kind` is furniture, and so has a grade: anything that gives a room its type or makes it cosy.
static func furniture(kind: String) -> bool:
	return Data.buildings[kind].has("cosy") or Data.more.rooms.own.types.values().any(func(type: Dictionary) -> bool: return kind in type.furniture)


## The mark for what `p` has just made with `skill` at tile `at`. `helped` is whether the room suits the work, and `best` whether it could be a masterwork.
static func judge(sim: Sim, p: Person, skill: String, at: Vector3i, helped: bool, best: bool) -> Dictionary:
	var stream := sim.rng("quality") # random numbers for quality
	var level := Skills.level(p, skill) # how good they are
	if best and level >= MASTER and stream.randf() < CHANCE * (level - MASTER + 1.0) * sim.tune.masterworks:
		return marked(4)
	var points := level + (ROOM if helped else 0.0) + clampf((p.mood - 50.0) / 40.0, -1.0, 1.0) * MOOD - (DARK if Nerve.dark(sim, at) else 0.0) + stream.randfn(0.0, LUCK) # how well it went
	return marked(STEPS.filter(func(step: float) -> bool: return points >= step).size())


## `kind` with `mark` as one text.
static func key(kind: String, mark: Dictionary) -> String:
	return kind + ("" if mark.is_empty() else ":%d" % grade(mark)) + (":%d" % mark.heirloom if mark.has("heirloom") else "")


## The kind of item in `key`.
static func kind(key: String) -> String:
	return key.get_slice(":", 0)


## The mark in `key`.
static func mark(key: String) -> Dictionary:
	var parts := key.split(":") # kind, grade and heirloom
	var out := {} if parts.size() < 2 else marked(int(parts[1])) # what they say
	if parts.size() > 2:
		out.heirloom = int(parts[2])
	return out


## What to call `count` of `kind` with `mark`, such as "fine coat" or "rough bandages".
static func title(kind: String, mark: Dictionary, count: int = 1) -> String:
	return (NAMES[grade(mark)] + " " + (Data.items[kind].get("one", Data.items[kind].name) if count == 1 else Data.items[kind].name)).strip_edges()


## How many plain ones the pieces of `kind` in store are as good as.
static func count(sim: Sim, kind: String) -> float:
	var out := 0.0 # the sum
	for item in sim.items.values():
		if item.kind == kind and item.keeper == 0:
			out += item.count * effect(item.mark)
	return out


## How good a weapon or coat of `kind` with `mark` is, to choose between them. Unit: value points.
static func merit(kind: String, mark: Dictionary) -> float:
	return Factions.worth(kind) * effect(mark)


## The best weapon or coat for `slot` in store that `p` would fetch now, or null. An heirloom of their own comes before anything else. Fighters choose first: while one of them could do with it, others take the least.
static func choose(sim: Sim, p: Person, slot: String) -> Item:
	var has: Dictionary = p.gear.get(slot, {}) # what they have
	if has.has("heirloom"):
		return null
	var needs: bool = has.is_empty() or has.wear >= Craft.SHABBY # whether anything is better
	var least := 0.0 if needs else merit(has.kind, has) * SWAP # what it must be better than
	var found: Array = [] # [merit, distance, stack] of each
	for id in sim.state.quality.gear:
		var item: Item = sim.items.get(id) # one stack
		if item == null or Data.items[item.kind].slot != slot or item.keeper or item.count <= item.reserved:
			continue
		if item.mark.has("heirloom"):
			if Heirlooms.meant_for(sim, p, item) and sim.can_get(p, item.cell):
				return item
			continue
		var good := merit(item.kind, item.mark) # how good it is
		var far := WorldMap.distance(p.cell, item.cell) # how far
		if good > least and not (sim.is_night() and far > 15.0) and sim.can_get(p, item.cell):
			found.append([good, far, item])
	if found.is_empty():
		return null
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else (a[1] < b[1] if a[1] != b[1] else a[2].id < b[2].id))
	if p.squad == 0 and sim.living().any(func(q: Person) -> bool: return q.squad > 0 and q.age_years >= Squads.ADULT and (not q.gear.has(slot) or merit(q.gear[slot].kind, q.gear[slot]) * SWAP < found[0][0])):
		return found[-1][2] if needs else null
	return found[0][2]


## Says how well furniture `b` is made.
static func building_lines(_sim: Sim, b: Building) -> Array:
	var number := grade(b.more.get("mark", {})) # its grade
	return [] if number == 1 or not furniture(b.kind) else [["%s work" % NAMES[number].capitalize() if number < 4 else "A masterwork", "bad" if number == 0 else "good"]]
