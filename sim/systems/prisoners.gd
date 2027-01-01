class_name Prisoners
extends RefCounted
## Prisoners. A raider who goes down may live, if a room marked as a prison has a bed free. Someone bandages them and locks them in.
## They need food and care. The player has them ransomed, won over, let go or put to work, and their people and the village judge that.
##
## A prisoner is a Creature of kind "prisoner", so nothing that counts the village counts them. Raiders are all grown: nobody under ADULT is ever held.
## more.prisoner holds
##   from    faction they came with, or "" for people with nothing to lose
##   age     their age. Unit: years, 18 or more
##   state   "down" until someone has bound their wounds, "bound" until they are led to a bed, "held" from then on
##   until   days since the start at which they bleed to death if nobody comes, or walk off if there is no cell
##   way     what is to become of them: "hold", "ransom", "win" or "work"
##   due     day on which their people answer about the ransom, or -1
##   will    how far they are won over, 0 to 1
##   care    how well they have been looked after, 0 to 1
##   told    day on which someone last talked to them
##   bed     building ID of their bed, or 0
## sim.state.prisoners.rooms lists a tile in each room marked as a prison, as map indices.
## In every function here `sim` is the game, `c` is a prisoner, `p` is a villager, `own` is c.more.prisoner and `brain` plans tasks.

## Age from which someone can be held, or guard them. Unit: years. Never lower it.
const ADULT := 16
## Chance that a raider who goes down lives long enough to be found. Unit: share.
const LIVES := 0.6
## How long they last on the ground. Unit: days.
const BLEEDS := 0.4
## How long someone without a cell waits before they walk off. Unit: days.
const LOOSE := 0.15
## How long binding their wounds takes. Unit: seconds.
const BIND := 6.0
## Hunger in a day. Unit: share of a full belly.
const HUNGER := 0.7
## Hunger below which someone brings food. Unit: share.
const HUNGRY := 0.45
## Health lost in a day without food, and won back in a day with it. Unit: share.
const STARVES := 0.5
## See STARVES. Unit: share.
const MENDS := 0.25
## What a day of being fed adds to care, and a day without takes off. Unit: share.
const CARED := 0.15
## See CARED. Unit: share.
const NEGLECT := 0.6
## How far one talk wins them over, and what each level of speech adds. Unit: share.
const TALK := 0.12
## See TALK. Unit: share.
const SPEECH := 0.015
## Chance in a day that someone badly treated, or put to work, gets away. Unit: share.
const ESCAPES := 0.08
## Days until their people answer. Unit: days.
const ANSWER := 2
## What a ransom is worth. Unit: value points; one piece of wood is worth 1.
const RANSOM := 50.0
## Relation below which their people pay nothing. Unit: relation points.
const HATES := -85.0
## What each choice does to how their people see the village. Unit: relation points.
const THEIRS := {"ransom": 4.0, "win": -5.0, "free": 12.0, "work": -8.0, "died": -10.0, "dark": -25.0}
## What a day of work does to it. Unit: relation points.
const TOIL := -1.0
## What each choice does to the village's rule. Unit: rule points.
const RULE := {"ransom": 0.0, "win": 4.0, "free": 3.0, "work": -5.0, "died": -5.0}
## Traits of those who mind seeing someone made to work, or go hungry.
const KIND := ["generous", "warm_hearted", "worrier"]
## Work they can be put to.
const JOBS := ["mine", "chop", "haul"]


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"rooms": []}


## Everyone held here or lying where they fell.
static func all(sim: Sim) -> Array:
	return sim.creatures.values().filter(func(c: Creature) -> bool: return c.kind == "prisoner")


## True if `p`, who may be null, is a prisoner in a bed.
static func held(p: Person) -> bool:
	return p is Creature and p.more.has("prisoner") and p.more.prisoner.state == "held"


## True if `room`, a room of the map, is marked as a prison.
static func prison(sim: Sim, room: int) -> bool:
	return room >= 0 and sim.state.prisoners.rooms.any(func(i: int) -> bool: return sim.map.room_of(i) == room)


## Finished beds in `room` of the map.
static func _beds(sim: Sim, room: int) -> Array:
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed") and b.built and not b.removing and sim.map.room_of(WorldMap.index(b.cell)) == room)


## A prison bed that nobody has, or null.
static func _free(sim: Sim) -> Building:
	for i in sim.state.prisoners.rooms:
		if sim.map.room_of(i) >= 0:
			for b in _beds(sim, sim.map.room_of(i)):
				if not all(sim).any(func(c: Creature) -> bool: return c.more.prisoner.bed == b.id):
					return b
	return null


## Raider `c` has gone down. Returns true if they live and there is a bed for them, and turns them into a prisoner.
static func down(sim: Sim, c: Creature) -> bool:
	if c.kind not in ["raider", "archer", "thief"] or _free(sim) == null or sim.rng("prisoners").randf() >= LIVES:
		return false
	var stream := sim.rng("prisoners") # random numbers for prisoners
	var used := (sim.people.values() + sim.creatures.values()).map(func(q: Person) -> String: return q.name) # names already used
	var names: Array = (Data.people.names + Data.people.more_names).filter(func(name: String) -> bool: return name not in used) # names left
	c.more = {"look": c.more.get("look", {"cloth": "4a3a3a", "skin": Data.people.skins[0], "hair": Data.people.hairs[0], "style": 0}), "prisoner": {
		"from": sim.state.raids.groups.get(c.party, {}).get("from", ""), "age": stream.randi_range(18, 50), "state": "down", "until": sim.day + sim.day_time + BLEEDS,
		"way": "hold", "due": -1, "will": 0.0, "care": 0.5, "told": -1, "bed": _free(sim).id}}
	c.kind = "prisoner"
	c.party = 0
	c.name = names[stream.randi() % names.size()] if not names.is_empty() else Founding.namesake(sim, stream, used)
	c.condition = 0.15
	c.hunger = 0.6
	sim.note("prisoner_down", c)
	return true


## `c` is gone from the map, whatever became of them.
static func _gone(sim: Sim, c: Creature) -> void:
	sim._doer.stop(sim, c)
	sim.creatures.erase(c.id)


## `c` dies of `cause`, which their people hear of. `key` is a key of THEIRS.
static func die(sim: Sim, c: Creature, cause: String, key: String = "died") -> void:
	if key == "died":
		sim.note("prisoner_died", c, null, cause)
	_judge(sim, c, key)
	_gone(sim, c)


## The village and the people of `c` judge what was done, `key` of THEIRS and RULE.
static func _judge(sim: Sim, c: Creature, key: String) -> void:
	if c.more.prisoner.from:
		Factions.please(sim, c.more.prisoner.from, THEIRS[key])
	if RULE.get(key, 0.0):
		Deeds.add_rule(sim, RULE[key], Data.more.prisoners.own.rule[key].format({"who": c.name}))


## `c` walks off the map.
static func _walk_off(sim: Sim, c: Creature) -> void:
	sim._doer.stop(sim, c)
	c.more.prisoner.state = "leaving"
	sim._brain.begin(sim, c, Squads.leaving(sim, c))


## Prisoners do what they are doing. It costs nothing while there are none.
static func tick(sim: Sim) -> void:
	for c in all(sim):
		var own: Dictionary = c.more.prisoner # shorthand
		if own.state in ["down", "bound"]:
			continue
		if not c.task.is_empty():
			sim._doer.run(sim, c)
		elif sim.tick >= c.think_at:
			c.think_at = sim.tick + 10
			var plan := Squads.leaving(sim, c) if own.state == "leaving" else _plan(sim, c) # what they do next
			if not plan.is_empty():
				sim._brain.begin(sim, c, plan)


## Task for `c`: work by day if they are made to, and otherwise their bed.
static func _plan(sim: Sim, c: Creature) -> Dictionary:
	var own: Dictionary = c.more.prisoner # shorthand
	var bed: Building = sim.buildings.get(own.bed) # where they sleep
	if own.way == "work" and not sim.is_night() and not sim.storm and c.condition > 0.5 and c.hunger > 0.2 and Squads.enemies(sim).is_empty():
		c.more.leaving = true # doors are opened for them
		for job in JOBS:
			var plan: Dictionary = sim._brain.call("_job_" + job, sim, c) # what there is to do
			if not plan.is_empty():
				return plan
	if bed == null or c.cell == bed.cell:
		c.more.erase("leaving")
		return {}
	c.more.leaving = true
	return Brain.task("idle", "Going back to the cell", [["go", bed.cell]])


## Rooms, beds, hunger and health.
static func update(sim: Sim) -> void:
	var state: Dictionary = sim.state.prisoners # shorthand
	if state.rooms.is_empty() and all(sim).is_empty():
		return
	var mine := [] # beds that belong to prisoners
	for i in state.rooms.duplicate():
		if sim.map.room_of(i) >= 0:
			mine.append_array(_beds(sim, sim.map.room_of(i)))
	for b in sim.buildings.values():
		if b.is_a("bed") and b in mine:
			b.owner = -1
		elif b.owner == -1:
			b.owner = 0
	var days := Sim.SLOW / sim.day_ticks() # time since the last update
	for c in all(sim):
		var own: Dictionary = c.more.prisoner # shorthand
		if own.state == "leaving":
			continue
		if own.state == "down" and sim.day + sim.day_time > own.until:
			die(sim, c, "their wounds")
			continue
		if not mine.any(func(b: Building) -> bool: return b.id == own.bed):
			var other := _free(sim) # another bed
			own.bed = other.id if other else 0
			if other == null and sim.day + sim.day_time > own.until: # walls broken in the fight may be mended by then
				if own.state == "held":
					sim.note("prisoner_fled", c, null, "there was nowhere left to hold them")
				_walk_off(sim, c)
				continue
		if own.state != "held":
			continue
		c.hunger = maxf(0.0, c.hunger - HUNGER * days)
		if own.bed:
			own.until = sim.day + sim.day_time + LOOSE
		own.care = clampf(own.care + (CARED if c.hunger > 0.0 else -NEGLECT) * days, 0.0, 1.0)
		c.condition = minf(1.0, c.condition + (MENDS if c.hunger > 0.0 else -STARVES) * days)
		if c.condition <= 0.0:
			die(sim, c, "hunger")


## Answers about ransoms, talks that have worked, and escapes.
static func new_day(sim: Sim) -> void:
	var stream := sim.rng("prisoners") # random numbers for prisoners
	for c in all(sim):
		var own: Dictionary = c.more.prisoner # shorthand
		if own.state != "held":
			continue
		if own.way == "ransom" and sim.day >= own.due:
			_answer(sim, c)
		elif own.way == "win" and own.will >= 1.0:
			_join(sim, c)
		elif (own.way == "work" or own.care < 0.3) and c.condition > 0.5 and stream.randf() < ESCAPES * (2.0 if own.care < 0.3 else 1.0):
			sim.note("prisoner_fled", c, null, "nobody was looking")
			_walk_off(sim, c)
		elif own.way == "work" and own.from:
			Factions.please(sim, own.from, TOIL)


## The people of `c` answer: they pay, unless they hate the village too much.
static func _answer(sim: Sim, c: Creature) -> void:
	var own: Dictionary = c.more.prisoner # shorthand
	if Factions.relation(sim, own.from) < HATES:
		own.way = "hold"
		sim.note("ransom_refused", c, null, Factions.list()[own.from].name)
		return
	var paid: Array = [] # what they send, as [item, pieces]
	var left := RANSOM # worth still to come
	var stock := Trade.goods(sim, own.from, false) # what they have to pay with
	for kind in stock:
		var some := mini(int(stock[kind]), ceili(left / Factions.worth(kind))) # pieces of it
		if some > 0:
			stock[kind] -= some
			paid.append([kind, some])
			sim.drop(kind, some, sim.doorstep())
			left -= some * Factions.worth(kind)
	if paid.is_empty():
		own.due = sim.day + ANSWER # they are scraping it together
		return
	sim.note("ransomed", c, null, "%s with %s" % [Factions.list()[own.from].name, " and ".join(paid.map(Factions.goods))])
	_judge(sim, c, "ransom")
	_walk_off(sim, c)


## `c` has been won over and lives here from now on, with their own name and face.
static func _join(sim: Sim, c: Creature) -> void:
	var own: Dictionary = c.more.prisoner # shorthand
	var p := Founding.newcomer(sim) # who they are when nobody is watching
	p.name = c.name
	p.age_years = own.age
	p.look = c.more.look
	p.bio = Data.more.prisoners.own.bio
	_judge(sim, c, "win")
	_gone(sim, c)
	sim.add_person(p, sim.doorstep())
	p.condition = c.condition
	p.hunger = c.hunger
	sim.note("won_over", p)


## Task: `p` binds a prisoner's wounds, leads them to a bed, brings them food or talks to them.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var some := all(sim) # who may need something
	if some.is_empty() or p.age_years < ADULT or p.fallen or p.drafted or p.hunger < 0.2 or p.warmth < 0.3 or Body.needs_bed(p) or not Squads.enemies(sim).is_empty():
		return {}
	for c in some:
		var own: Dictionary = c.more.prisoner # shorthand
		if sim.held.has("t%d" % c.id) or own.state == "leaving" or not sim.map.can_reach(p.cell, c.cell):
			continue
		var hold := ["t%d" % c.id] # so nobody else sets out too
		if own.state == "down":
			var cloth := brain._nearest_item(sim, p, func(kind: String) -> bool: return kind == "bandage") # a bandage to bring
			var steps := [["near", c.cell], ["bind", c.id]] # what to do
			return Brain.task("heal", "Bandaging %s" % c.name, [["go", cloth.cell], ["take", cloth.id, 1]] + steps, hold, [[cloth.id, 1]]) if cloth else Brain.task("heal", "Binding %s's wounds" % c.name, steps, hold)
		if own.state == "bound":
			if own.bed == 0:
				continue
			return Brain.task("heal", "Locking %s up" % c.name, [["near", c.cell], ["lead", c.id]], hold)
		if c.hunger < HUNGRY:
			var food := brain.food_for(sim, p) # what to bring
			if food:
				var each: float = Data.items[food.kind].food # hunger restored by one piece
				var amount := mini(clampi(roundi((1.0 - c.hunger) / each), 1, 4), food.count - food.reserved) # pieces to bring
				return Brain.task("heal", "Bringing %s food" % c.name, [["go", food.cell], ["take", food.id, amount], ["near", c.cell], ["serve", c.id, amount * each]], hold, [[food.id, amount]])
		elif own.way == "win" and own.told != sim.day and own.will < 1.0 and not sim.is_night() and p == _talker(sim):
			return Brain.task("help", "Talking to %s" % c.name, [["near", c.cell], ["persuade", c.id]], hold)
	return {}


## The best talker who is up and about, or null.
static func _talker(sim: Sim) -> Person:
	var best: Person = null # the best so far
	for p in Government.adults(sim):
		if p.awake() and not p.drafted and (best == null or Skills.level(p, "speech") > Skills.level(best, "speech")):
			best = p
	return best


## The prisoner of a step, if they are near enough to `p`, or null. `step` is the step.
static func _near(sim: Sim, p: Person, step: Array) -> Creature:
	var c: Creature = sim.creatures.get(step[1]) # who it is about
	return c if c and c.more.has("prisoner") and c.cell.z == p.cell.z and WorldMap.distance(p.cell, c.cell) < 2.5 else null


## Step ["bind", prisoner ID]: stops the bleeding, better with a bandage. `step` is the step.
static func do_bind(sim: Sim, p: Person, step: Array) -> int:
	var c := _near(sim, p, step) # who is hurt
	if c == null or c.more.prisoner.state != "down":
		return Doer.FAILED
	if not sim._doer._work(sim, p, BIND):
		return Doer.RUNNING
	c.condition = 0.45 if p.carry_kind == "bandage" else 0.3
	if p.carry_kind == "bandage":
		p.carry_count = 0
		p.carry_kind = ""
	Skills.practise(sim, p, "medicine", BIND * 3.0)
	c.more.prisoner.state = "bound"
	c.more.prisoner.until = sim.day + sim.day_time + BLEEDS * 2.0
	return Doer.DONE


## Step ["lead", prisoner ID]: brings them to their bed and locks the door. `step` is the step.
static func do_lead(sim: Sim, p: Person, step: Array) -> int:
	var c := _near(sim, p, step) # who is led
	var bed: Building = sim.buildings.get(c.more.prisoner.bed) if c else null # where to
	if bed == null:
		return Doer.FAILED
	var result := sim._doer._walk(sim, p, ["go", bed.cell, "loaded"]) # the way there
	c.cell = p.cell
	if result == Doer.DONE:
		c.more.prisoner.state = "held"
		sim.note("prisoner_held", c, p)
	return result


## Step ["serve", prisoner ID, hunger restored]: hands over food. `step` is the step.
static func do_serve(sim: Sim, p: Person, step: Array) -> int:
	var c := _near(sim, p, step) # who eats
	if c == null:
		return Doer.FAILED
	p.carry_count = 0
	p.carry_kind = ""
	c.hunger = minf(1.0, c.hunger + step[2])
	return Doer.DONE


## Step ["persuade", prisoner ID]: talks to someone who may come to like it here, sooner if they are looked after. `step` is the step.
static func do_persuade(sim: Sim, p: Person, step: Array) -> int:
	var c := _near(sim, p, step) # who listens
	if c == null:
		return Doer.FAILED
	p.task.work += Doer.TICK
	if p.task.work < 8.0:
		return Doer.RUNNING
	var own: Dictionary = c.more.prisoner # shorthand
	own.told = sim.day
	own.will = minf(1.0, own.will + (TALK + Skills.level(p, "speech") * SPEECH) * (0.5 + own.care))
	Skills.practise(sim, p, "speech", 30.0)
	var words: Array = Data.more.prisoners.own.say # what is said
	p.speak(words[sim.rng("prisoners").randi() % words.size()], sim.tick + 45, c.id)
	return Doer.DONE


## The player's orders: {"do": "prison", "cells"} marks a room or takes the mark away, and {"do": "prisoner", "id", "way"} says what becomes of someone,
## "free" being the last way. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do == "prison":
		for cell in order.cells:
			var i := WorldMap.index(cell) # tile clicked
			if why_not(sim, order, cell) == "":
				var room := sim.map.room_of(i) # its room
				var rooms: Array = sim.state.prisoners.rooms # shorthand
				if prison(sim, room):
					sim.state.prisoners.rooms = rooms.filter(func(j: int) -> bool: return sim.map.room_of(j) != room)
				else:
					rooms.append(i)
		update(sim)
		return true
	if order.do != "prisoner":
		return false
	var c: Creature = sim.creatures.get(order.id) # who it is about
	if not held(c) or why_way(sim, c, order.way) != "":
		return true
	var own: Dictionary = c.more.prisoner # shorthand
	if order.way == "free":
		sim.note("freed", c)
		_judge(sim, c, "free")
		for p in sim.living():
			if Traits.has(p, "hot_tempered") or Traits.has(p, "generous") or Traits.has(p, "warm_hearted"):
				p.remember("freed", "We let %s go" % c.name, -4.0 if Traits.has(p, "hot_tempered") else 4.0, sim.tick + sim.ticks(3.0))
		_walk_off(sim, c)
		return true
	if order.way == "work" and own.way != "work":
		_judge(sim, c, "work")
		sim.note("made_to_work", c)
	own.way = order.way
	own.due = sim.day + ANSWER if order.way == "ransom" else -1
	sim._doer.stop(sim, c)
	return true


## Why `way` can't be chosen for `c`, or "".
static func why_way(sim: Sim, c: Creature, way: String) -> String:
	if way == "ransom" and c.more.prisoner.from == "":
		return "They belong to nobody who would pay"
	if way == "ransom" and Factions.relation(sim, c.more.prisoner.from) < HATES:
		return "Their people hate us too much to pay"
	return ""


## The tool that marks a prison, in the Orders group.
static func tools(_sim: Sim) -> Array:
	return [["Prison", {"do": "prison", "drag": ""}, "Click a room with a door and a bed. Raiders who go down are then bandaged and locked in there. Click it again to take the mark away."]]


## Why `tool` can't be used on tile `cell`, or "".
static func why_not(sim: Sim, tool: Dictionary, cell: Vector3i) -> String:
	if tool.do != "prison":
		return ""
	var room := sim.map.room_of(WorldMap.index(cell)) if WorldMap.inside(cell) else -1 # the room there
	return "That isn't a closed room" if room < 0 else ("" if prison(sim, room) or not _beds(sim, room).is_empty() else "A prison needs a bed")


## What the card of creature `c` says: [text, tone] pairs.
static func creature_lines(sim: Sim, c: Creature) -> Array:
	if c.kind != "prisoner":
		return []
	var own: Dictionary = c.more.prisoner # shorthand
	var out := [["%d years old, from %s" % [own.age, Factions.list()[own.from].name if own.from else "nowhere in particular"], "plain"]] # the lines
	if own.state != "held":
		return out + [[{"down": "Bleeding. They die within hours unless someone binds their wounds", "bound": "Bandaged, waiting to be locked up", "leaving": "Leaving"}[own.state], "bad" if own.state == "down" else "plain"]]
	out.append(["Starving" if c.hunger <= 0.0 else "Hungry" if c.hunger < HUNGRY else "Fed", "bad" if c.hunger < 0.2 else "good"])
	out.append([Data.more.prisoners.own.ways[own.way].now, "plain"])
	if own.way == "win":
		out.append(["%d%% won over. Food and a good talker speed it up" % roundi(own.will * 100), "good"])
	return out


## What the player can do with creature `c`: [text, order, hint] lists. Dark acts show once the player asked to see them.
static func creature_buttons(sim: Sim, c: Creature) -> Array:
	if not held(c):
		return []
	var out: Array = [] # the buttons
	var ways: Dictionary = Data.more.prisoners.own.ways # shorthand
	for way in ways:
		if way != c.more.prisoner.way and why_way(sim, c, way) == "":
			out.append([ways[way].name, {"do": "prisoner", "id": c.id, "way": way}, ways[way].does])
	return out + Deeds.act_buttons(sim, c)


## Someone hungry or made to work here weighs on kind people.
static func mood(sim: Sim, p: Person) -> Array:
	if sim.creatures.is_empty() or not KIND.any(func(key: String) -> bool: return Traits.has(p, key)):
		return []
	for c in all(sim):
		if held(c) and (c.more.prisoner.way == "work" or c.hunger <= 0.0):
			return [["%s is %s" % [c.name, "starving in the cell" if c.hunger <= 0.0 else "made to work here"], -5.0]]
	return []


## Tells the player who lies bleeding, and who waits for an answer.
static func alerts(sim: Sim) -> Array:
	var out: Array = [] # the warnings
	for c in all(sim):
		if c.more.prisoner.state == "down":
			out.append(["%s, a raider, is bleeding and could be taken prisoner. Mark a closed room with a bed as a prison" % c.name, {"group": "Orders", "tool": "Prison"}])
		elif held(c) and c.hunger <= 0.0:
			out.append(["%s is starving in the cell. Have food in store, and someone free to bring it" % c.name, {"person": c.id}])
		elif held(c) and c.more.prisoner.way == "hold":
			out.append(["%s is locked up. Say what becomes of them" % c.name, {"person": c.id}])
	return out
