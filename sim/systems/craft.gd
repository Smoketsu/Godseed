class_name Craft
extends RefCounted
## Making things at a workbench, kiln, forge or herb bench: standing orders, gear that people pick up by themselves and wear out, and hunting for hides.
## An item in the data files can be made if it has "make": the materials for one batch; "or" is another set of materials that will do,
## "makes" how many come of a batch, "at" the bench if it isn't a workbench and "idea" what the village must have studied first. "slot" makes it gear: a stack's `fresh` is then the life left. How well things are made is in Quality.
## One with "wild" is gathered by the same people, see Workplaces; "wild" is the idea that makes it useful.
## In every function here `sim` is the game, `p` is a person, `brain` plans tasks and `kind` is an item.

## How much of the cold a coat keeps out. Unit: share.
const COAT_KEEPS := 0.5
## Wear at which gear is swapped for new if there is any in store. Unit: share.
const SHABBY := 0.8
## How far hunters look for deer. Unit: tiles.
const HUNT_REACH := 60.0
## Distance at which deer notice someone and run. Unit: tiles.
const STARTLED := 4.0


## Standing orders start at nothing, so the player decides what is worth making.
static func start(_sim: Sim) -> Dictionary:
	return {"keep": {}}


## How many of `kind` the player asks to keep in store.
static func keep(sim: Sim, kind: String) -> int:
	return int(sim.state.craft.keep.get(kind, 0))


## Item kinds that can have a standing order in `sim`: everything the village knows how to make, and hides.
static func makeable(sim: Sim) -> Array:
	return Data.items.keys().filter(func(kind: String) -> bool: return kind == "hide" or ((Data.items[kind].has("make") or Data.items[kind].has("wild")) and Research.knows(sim, Data.items[kind].get("idea", Data.items[kind].get("wild", "")))))


## The kind of bench that `kind` is made at.
static func place(kind: String) -> String:
	return Data.items[kind].get("at", "workbench")


## What people should make or gather now: whatever there is less of than asked, shortest first, and then what those need and lack.
static func short(sim: Sim) -> Array:
	var can := makeable(sim).filter(func(kind: String) -> bool: return kind != "hide") # all they could
	var out := can.filter(func(kind: String) -> bool: return sim.stock(kind) < keep(sim, kind)) # what is short
	out.sort_custom(func(a: String, b: String) -> bool: return sim.stock(a) / float(keep(sim, a)) < sim.stock(b) / float(keep(sim, b)))
	var k := 0 # place in the list, which grows
	while k < out.size():
		for material in Data.items[out[k]].get("make", {}):
			if material in can and material not in out and sim.stock(material) < Data.items[out[k]].make[material]:
				out.append(material)
		k += 1
	return out


## Order "keep": `order` has kind and count.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "keep":
		return false
	sim.state.craft.keep[order.kind] = clampi(int(order.count), 0, 99)
	return true


## A set of materials for `kind` that is in store or already on `bench`, or empty.
static func recipe(sim: Sim, bench: Building, kind: String) -> Dictionary:
	for part in ["make", "or"]:
		var needs: Dictionary = Data.items[kind].get(part, {}) # one set of materials
		if not needs.is_empty() and needs.keys().all(func(material: String) -> bool: return _loaded(bench, material) + sim.stock(material) >= int(needs[material])):
			return needs
	return {}


## Pieces of `material` lying ready on `bench`.
static func _loaded(bench: Building, material: String) -> int:
	return int(bench.more.get("craft", {}).get(material, 0))


## Jobs "craft" and "hunt", given by `key`.
static func job(sim: Sim, p: Person, brain: Brain, key: String) -> Dictionary:
	if key == "hunt":
		return _hunt(sim, p)
	if key != "craft":
		return {}
	var old := Heirlooms.mend(sim, p, brain) # an heirloom to mend
	if not old.is_empty():
		return old
	var benches := {} # kind of bench -> the nearest that is free, or null
	for kind in short(sim):
		if Data.items[kind].has("wild"):
			var trip := Workplaces.forage(sim, p, brain, kind) # a way to gather it
			if not trip.is_empty():
				return trip
			continue
		if sim.held.has("make_" + kind):
			continue
		if not benches.has(place(kind)):
			benches[place(kind)] = brain._nearest_building(sim, p, func(b: Building) -> bool: return b.kind == place(kind) and not b.removing and not sim.held.has("b%d" % b.id)) # where to work
		var plan := _make(sim, p, brain, benches[place(kind)], kind) if benches[place(kind)] else {} # a way to make it
		if not plan.is_empty():
			return plan
	return {}


## Task: bring what is missing to `bench` and make one batch of `kind`. Empty if something can't be fetched.
static func _make(sim: Sim, p: Person, brain: Brain, bench: Building, kind: String) -> Dictionary:
	var needs := recipe(sim, bench, kind) # what it takes
	if needs.is_empty():
		return {}
	var steps: Array = [] # what to do
	var promised: Array = [] # pieces set aside
	for material in needs:
		var short := int(needs[material]) - _loaded(bench, material) # pieces to bring
		if short <= 0:
			continue
		var stack := brain._nearest_item(sim, p, func(k: String) -> bool: return k == material, short) # where from
		if stack == null:
			stack = brain._nearest_item(sim, p, func(k: String) -> bool: return k == material) # part of it now, the rest next time
			if stack == null:
				return {}
			var some := mini(short, stack.count - stack.reserved) # as much as there is
			return Brain.task("craft", "Bringing " + Data.items[material].name, [["go", stack.cell], ["take", stack.id, some], ["near", bench.cell], ["load", bench.id]], ["b%d" % bench.id], [[stack.id, some]])
		steps.append_array([["go", stack.cell], ["take", stack.id, short], ["near", bench.cell], ["load", bench.id]])
		promised.append([stack.id, short])
	steps.append_array([["near", bench.cell], ["make", bench.id, kind]])
	return Brain.task("craft", "Making " + Data.items[kind].name, steps, ["b%d" % bench.id, "make_" + kind], promised)


## Step ["load", bench ID]: puts materials down on the bench. `step` is the step.
static func do_load(sim: Sim, p: Person, step: Array) -> int:
	var bench: Building = sim.buildings.get(step[1]) # the bench
	if bench == null or p.carry_count <= 0:
		return Doer.FAILED
	if not bench.more.has("craft"):
		bench.more.craft = {}
	bench.more.craft[p.carry_kind] = _loaded(bench, p.carry_kind) + p.carry_count
	p.carry_kind = ""
	p.carry_count = 0
	return Doer.DONE


## Step ["make", bench ID, item kind]: turns what lies on the bench into a finished batch. `step` is the step.
static func do_make(sim: Sim, p: Person, step: Array) -> int:
	var bench: Building = sim.buildings.get(step[1]) # the bench
	var kind: String = step[2] # what is made
	if bench == null:
		return Doer.FAILED
	var needs := {} # the set of materials that is ready
	for part in ["make", "or"]:
		var one: Dictionary = Data.items[kind].get(part, {}) # one set
		if needs.is_empty() and not one.is_empty() and one.keys().all(func(material: String) -> bool: return _loaded(bench, material) >= int(one[material])):
			needs = one
	if needs.is_empty():
		return Doer.FAILED
	if not sim._doer._work(sim, p, Data.items[kind].work):
		return Doer.RUNNING
	for material in needs:
		bench.more.craft[material] = _loaded(bench, material) - int(needs[material])
	var made := int(Data.items[kind].get("makes", 1)) # pieces made
	var mark := {} if Data.items[kind].has("bulk") else Quality.judge(sim, p, "crafting", p.cell, Rooms.pace(sim, p) > 1.0, Data.items[kind].has("slot")) # how well it is made
	if Quality.grade(mark) == 4:
		sim.note("masterwork", p, null, "a " + Data.items[kind].one)
		mark.heirloom = Heirlooms.crafted(sim, p, kind)
	sim.drop(kind, made, p.cell, 1.0, 0, mark)
	sim.note_first("made", p, "a " + Data.items[kind].one if made == 1 else Data.items[kind].name)
	return Doer.DONE


## Task: pick up a weapon or coat from the store when `p` has none, or a worn one, or there is a better one. Empty if they are well equipped.
static func urgent(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	if p.fallen or p.age_years < Squads.ADULT or sim.tick % 3:
		return {}
	for slot in Data.more.craft.own.slots:
		var found := Quality.choose(sim, p, slot) # what they could have
		if found:
			return Brain.task("gear", "Fetching a " + Data.items[found.kind].one, [["go", found.cell], ["take", found.id, 1], ["wear", slot]], [], [[found.id, 1]])
	return {}


## Step ["wear", slot]: puts on or takes up what they carry, and leaves what they had if it is still good. `step` is the step.
static func do_wear(sim: Sim, p: Person, step: Array) -> int:
	if p.carry_count <= 0:
		return Doer.FAILED
	var old: Dictionary = p.gear.get(step[1], {}) # what they had
	p.gear[step[1]] = {"kind": p.carry_kind, "wear": 1.0 - p.carry_fresh}.merged(p.carry_mark)
	if not old.is_empty() and old.wear < SHABBY:
		leave(sim, p, old)
	p.carry_kind = ""
	p.carry_count = 0
	return Doer.DONE


## `p` puts down `one`, an entry of their gear that they no longer have.
static func leave(sim: Sim, p: Person, one: Dictionary) -> void:
	var mark := one.duplicate() # what sets it apart
	mark.erase("kind")
	mark.erase("wear")
	sim.drop(one.kind, 1, p.cell, 1.0 - one.wear, 0, mark)


## Wears `p`'s gear in `slot` by `by`, and throws it away once it is worn out.
static func wear(sim: Sim, p: Person, slot: String, by: float) -> void:
	if not p.gear.has(slot):
		return
	p.gear[slot].wear += by * sim.tune.wear_rate / Quality.life(p.gear[slot])
	if p.gear[slot].wear >= 1.0:
		if p.gear[slot].has("heirloom"):
			p.gear[slot].wear = 1.0
			leave(sim, p, p.gear[slot])
			sim.note("heirloom_worn", null, null, Heirlooms.called(sim, p.gear[slot]))
		elif not p is Creature:
			sim.note("worn_out", p, null, Data.items[p.gear[slot].kind].one)
		p.gear.erase(slot)


## How fast the cold gets to `p`, as a multiplier.
static func cold_share(p: Person) -> float:
	return 1.0 - COAT_KEEPS * Quality.effect(p.gear.coat) if p.gear.has("coat") else 1.0


## The dead leave their gear for others. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind != "death" or not sim.people.has(event.who):
		return
	var p: Person = sim.people[event.who] # who died
	for slot in p.gear:
		leave(sim, p, p.gear[slot])
	p.gear = {}


## Coats wear on days cold enough to need them.
static func new_day(sim: Sim) -> void:
	if sim.outdoor < sim.tune.comfort_temp:
		for p in sim.living():
			if p.gear.has("coat"):
				wear(sim, p, "coat", Data.items[p.gear.coat.kind].wears)


## A few deer come each season, up to what the woods hold.
static func new_season(sim: Sim) -> void:
	var stream := sim.rng("craft") # random numbers for animals
	var there := sim.creatures.values().filter(func(c: Creature) -> bool: return c.kind == "deer").size() # deer now
	for k in mini(3, int(sim.tune.deer) - there):
		add_deer(sim, stream)


## Puts one deer somewhere in the wild, chosen with `stream`.
static func add_deer(sim: Sim, stream: RandomNumberGenerator) -> void:
	for attempt in 30:
		var c := Vector3i(stream.randi_range(2, WorldMap.SIZE - 3), stream.randi_range(2, WorldMap.SIZE - 3), 0) # where it might be
		if WorldMap.distance(c, sim.egg.cell) > 20.0 and sim.map.can_reach(sim.doorstep(), c):
			sim.add_creature("deer", c)
			return


## Deer graze, and run from people who come close.
static func tick(sim: Sim) -> void:
	if sim.tick == 1: # the first deer are there from the beginning
		for k in int(sim.tune.deer):
			add_deer(sim, sim.rng("craft"))
	for c in sim.creatures.values():
		if c.kind != "deer":
			continue
		if not c.task.is_empty():
			sim._doer.run(sim, c)
		elif sim.tick >= c.think_at:
			var stream := sim.rng("craft") # random numbers for animals
			c.think_at = sim.tick + stream.randi_range(60, 200)
			var to: Vector3i = c.cell + Vector3i(stream.randi_range(-5, 5), stream.randi_range(-5, 5), 0) # where it grazes next
			if sim.map.can_reach(c.cell, to) and sim.map.room_of(WorldMap.index(to)) < 0:
				sim._brain.begin(sim, c, Brain.task("idle", "Grazing", [["go", to]]))


## Task: hunt the nearest deer, for someone with a weapon, by day, while hides are short and nobody else is hunting. Empty otherwise.
static func _hunt(sim: Sim, p: Person) -> Dictionary:
	if sim.stock("hide") >= keep(sim, "hide") or sim.held.has("hunting") or not p.gear.has("weapon") or sim.is_night() or sim.is_evening() or sim.storm or p.hunger < 0.35 or p.warmth < 0.5:
		return {}
	var best: Creature = null # nearest deer
	for c in sim.creatures.values():
		if c.kind == "deer" and WorldMap.distance(c.cell, p.cell) < (HUNT_REACH if best == null else WorldMap.distance(best.cell, p.cell)) and sim.map.can_reach(p.cell, c.cell):
			best = c
	return {} if best == null else Brain.task("hunt", "Hunting", [["hunt", best.id]], ["hunting"])


## Step ["hunt", deer ID]: follows a deer until it is down. It runs when it is startled, and tires. `step` is the step.
static func do_hunt(sim: Sim, p: Person, step: Array) -> int:
	var c: Creature = sim.creatures.get(step[1]) # the deer
	p.task.work += Doer.TICK
	if c == null:
		return Doer.DONE
	if p.task.work > 90.0 or not p.gear.has("weapon") or sim.is_night():
		return Doer.FAILED
	var away := WorldMap.distance(p.cell, c.cell) # how far it is
	match Squads.chase(sim, p, c):
		Doer.FAILED:
			return Doer.FAILED
		Doer.DONE:
			sim.note_first("hunted", p)
			return Doer.DONE
	if away < STARTLED and c.task.is_empty() and sim.rng("craft").randf() < 0.05:
		var flee := c.cell + (c.cell - p.cell) * 3 # directly away
		if sim.map.can_reach(c.cell, flee):
			sim._brain.begin(sim, c, Brain.task("flee", "Running", [["go", flee]]))
	return Doer.RUNNING
