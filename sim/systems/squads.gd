class_name Squads
extends RefCounted
## Fighting: blows, wolves, who stands and who runs, and the three squads the player commands.
## People who are called up ("drafted") do nothing but what they are told: go to a tile, attack someone, or hold where they are and fight what comes near.
## Everyone else fights back if they are armed, and gets indoors if they aren't. The hatchling makes up its own mind: see GodMind._try_fight and the two after it.
## In every function here `sim` is the game and `p` is whoever acts.

## Squads there can be.
const COUNT := 3
## What the button that cancels an order says about itself.
const CANCEL := "They drop it at once. Whoever was working before goes back to work, and whoever you called up stays called up."
## Age from which people may fight. Unit: years.
const ADULT := 16
## How near an enemy must be before people act on it. Unit: tiles.
const NOTICE := 7.0
## How near it must be to wake sleepers. Unit: tiles.
const WAKES := 5.0
## Health below which people who weren't called up run instead of fighting. Unit: share.
const SHAKEN := 0.45
## Health below which a creature gives up and leaves. Unit: share.
const BEATEN := 0.4
## Longest that anyone chases one enemy before looking around again. Unit: seconds.
const CHASE := 40.0
## Food pieces a wolf eats before it has had enough. Unit: pieces.
const FULL := 12
## Pieces it eats at a time, and how long that takes. Unit: pieces, seconds.
const BITE := 3
## See BITE. Unit: seconds.
const BITE_TIME := 3.0
## How long wolves stay. Unit: days.
const PROWL := 0.35
## Time of day at which wolves come, and howl the evening before. Unit: share of the day.
const DUSK := 0.8
## Tasks that a new enemy doesn't interrupt.
const BUSY := ["fight", "flee", "drafted", "down"]
## What someone fights with when they have no weapon.
const FISTS := {"hit": 0.5, "harm": 0.08, "reach": 1.6, "pause": 1.4, "wound": "bruise"}
## What one blow teaches, as if it were this much work. Unit: seconds.
const PRACTICE := 6.0
## Health lost at once to a blow, beside what bleeding costs later. Unit: share of the wound's size.
const SHOCK := 0.35


## What `p` fights with: hit (chance), harm (size of the wound), reach (tiles), pause (seconds between blows) and wound (its kind).
static func weapon(p: Person) -> Dictionary:
	if p is Creature and Data.creatures[p.kind].has("weapon"):
		return Data.creatures[p.kind].weapon
	return Data.items[p.gear.weapon.kind] if p.gear.has("weapon") else FISTS


## `p` strikes at `q`. Returns true if that killed a creature. A coat softens the blow, and weapons wear.
static func strike(sim: Sim, p: Person, q: Person) -> bool:
	var stream := sim.rng("squads") # random numbers for fights
	var arm := weapon(p) # what they strike with
	var might: float = Strength.BITE[Growing.size(sim)] if p is God else 1.0 # a big god hits harder
	p.strike_at = sim.tick + int(arm.pause * Sim.TICKS_PER_SECOND / Body.work_pace(p))
	if p.gear.has("weapon"):
		Craft.wear(sim, p, "weapon", arm.get("wears", 0.0))
	Skills.practise(sim, p, "fighting", PRACTICE)
	if stream.randf() > arm.hit * (0.8 + Skills.level(p, "fighting") * 0.03) * Losses.left(p, "aim") * Nerve.aim(sim, p, q) * Rooms.hits(sim, p):
		return false
	var down := hit(sim, q, arm.harm * might * Quality.effect(p.gear.get("weapon", {})) * stream.randf_range(0.6, 1.4), arm.wound, "") # whether that killed a creature
	if p is Creature and not q is Creature and not q.wounds.is_empty():
		q.wounds[-1].by = Data.creatures[p.kind].kills # for the chronicle, should they die of it
	if down and not p is Creature and sim.state.raids.groups.has(q.party):
		sim.state.raids.groups[q.party].by = p.id # who struck the last blow
	return down


## Wounds `q` by `size` (a share, as Body.hurt) with a wound of kind `wound`, unless a miracle shields them; `cause` is what it says in the chronicle.
## Returns true if that killed a creature.
static func hit(sim: Sim, q: Person, size: float, wound: String, cause: String) -> bool:
	if Miracles.shielded(sim, q.cell):
		return false
	if q.gear.has("coat"):
		size *= 1.0 - Data.items[q.gear.coat.kind].get("soften", 0.0) * Quality.effect(q.gear.coat)
		Craft.wear(sim, q, "coat", 0.05)
	if q is Creature:
		q.condition -= size / Data.creatures[q.kind].get("tough", 1.0)
		if q.condition <= 0.0:
			fell(sim, q)
			return true
		return false
	if q is God:
		size /= 1.0 + Growing.size(sim) # the same blow is less to a bigger body
	var least := Mortal.floor_for(sim, q.foe, q.condition) if q is God else -INF # what this blow can't go below
	if q.condition <= least: # a god beaten down gets no more wounds from those who didn't come to kill it
		return false
	q.condition = maxf(least, q.condition - size * SHOCK)
	if q is God: # it is hurt and frightened
		if Mortal.kills(sim, q.foe) and sim.rng("mortal").randf() < Mortal.TORCHES:
			wound = "burn"
		(q as God).safety = maxf(0.0, (q as God).safety - 0.15)
	Body.hurt(sim, q, wound, Body.pick_part(sim, Data.more.body.own.parts.keys()), size, cause)
	return false


## Creature `c` dies and leaves what it had.
static func fell(sim: Sim, c: Creature) -> void:
	if c.more.has("prisoner"):
		Prisoners.die(sim, c, "their wounds")
		return
	Raids.beaten(sim, c, true)
	sim._doer.stop(sim, c)
	if Prisoners.down(sim, c):
		return
	sim.creatures.erase(c.id)
	var drops: Dictionary = Data.creatures[c.kind].get("drops", {}) # item kind -> pieces
	for kind in drops:
		sim.drop(kind, int(drops[kind]), c.cell)
	var leaves: Dictionary = Data.creatures[c.kind].get("leaves", {}) # gear it may leave, kind -> chance
	for kind in leaves:
		if sim.rng("squads").randf() < leaves[kind]:
			sim.drop(kind, 1, c.cell, 0.5)
	if Data.creatures[c.kind].has("hostile"):
		sim.note_first("killed", sim.being(c.foe), Data.creatures[c.kind].one)


## What the game remembers about fighting: tick of the last alarm, the day and time wolves come next (-1 for none), whether they have howled,
## and the day until which attacks hold off because the last one killed.
static func start(_sim: Sim) -> Dictionary:
	return {"alarm": -1, "wolves": -1.0, "howled": false, "mercy": 0.0}


## True if `c` is out to harm the village.
static func hostile(c: Creature) -> bool:
	return Data.creatures[c.kind].has("hostile")


## Every enemy on the map.
static func enemies(sim: Sim) -> Array:
	return sim.creatures.values().filter(hostile)


## The nearest enemy to tile `at` within `reach` tiles that can get there, or null. Wolves count only outdoors for those indoors.
static func threat(sim: Sim, at: Vector3i, reach: float) -> Creature:
	var best: Creature = null # nearest so far
	for c in sim.creatures.values():
		if hostile(c) and not c.more.has("leaving") and c.cell.z == at.z and WorldMap.distance(c.cell, at) < (reach if best == null else WorldMap.distance(best.cell, at)) and not (Data.creatures[c.kind].has("beast") and sim.map.room_of(WorldMap.index(at)) >= 0):
			best = c
	return best


## True if nothing solid stands between tiles `a` and `b` on one layer.
static func clear_line(sim: Sim, a: Vector3i, b: Vector3i) -> bool:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) # tiles between them
	for k in range(1, steps):
		if sim.map.is_solid(WorldMap.index(Vector3i(roundi(lerpf(a.x, b.x, k / float(steps))), roundi(lerpf(a.y, b.y, k / float(steps))), a.z))):
			return false
	return a.z == b.z


## `p` goes after `q` and strikes whenever they can. Returns DONE when that killed a creature, FAILED when there is no way there.
static func chase(sim: Sim, p: Person, q: Person) -> int:
	if WorldMap.distance(p.cell, q.cell) <= weapon(p).reach + Giant.girth(sim, p, q) and clear_line(sim, p.cell, q.cell):
		p.path = []
		p.move = 0.0
		p.foe = q.id
		q.foe = p.id
		return Doer.DONE if sim.tick >= p.strike_at and strike(sim, p, q) else Doer.RUNNING
	if not p.path.is_empty() and WorldMap.distance(p.path.back(), q.cell) > 1.6:
		p.path = [] # they have moved
	return Doer.FAILED if sim._doer._walk(sim, p, ["near", q.cell]) == Doer.FAILED else Doer.RUNNING


## Step ["fight", ID]: fights them until they are down, gone or out of reach. `step` is the step.
static func do_fight(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who
	p.task.work += Doer.TICK
	if q == null or not q.here() or q.fallen or p.task.work > CHASE or (q is Creature and (q.more.has("prisoner") or (q.more.has("leaving") and not p.drafted))):
		return Doer.DONE
	return chase(sim, p, q)


## Step ["guard", ID]: stays by someone and fights whatever comes near them, until all is quiet. `step` is the step.
static func do_guard(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who is guarded
	var c := threat(sim, q.cell, NOTICE * 1.5) if q and q.here() else null # what comes near them
	p.task.work += Doer.TICK
	if c == null or p.task.work > CHASE:
		return Doer.DONE
	if WorldMap.distance(c.cell, q.cell) < 4.0:
		return Doer.DONE if chase(sim, p, c) == Doer.FAILED else Doer.RUNNING
	sim._doer._walk(sim, p, ["near", q.cell])
	return Doer.RUNNING


## Step ["hold"]: stands guard for a moment.
static func do_hold(_sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	return Doer.DONE if p.task.work > 1.0 else Doer.RUNNING


## What `p` does before anything else: their orders when they are called up, or facing an enemy near them. Empty when neither matters. `_brain` is unused.
static func first(sim: Sim, p: Person, _brain: Brain) -> Dictionary:
	if p.fallen or (p.drafted and (p.hunger < 0.08 or p.warmth < 0.08)):
		return {}
	var c := threat(sim, p.cell, NOTICE) # who is near
	if not p.drafted:
		return {} if c == null else _react(sim, p, c)
	var foe := sim.being(p.foe) if p.post == Vector3i.MIN else null # who they were told to attack
	if foe is Creature:
		return Brain.task("fight", "Attacking " + foe.name.to_lower(), [["fight", foe.id]])
	if p.post == Vector3i.MIN:
		p.post = Vector3i.MAX
	if p.post != Vector3i.MAX and p.cell != p.post and sim.can_get(p, p.post):
		return Brain.task("drafted", "Taking position", [["go", p.post]])
	if c:
		return Brain.task("fight", "Fighting", [["fight", c.id]])
	return Brain.task("drafted", "Holding position", [["hold"]])


## What `p`, whom nobody called up, does about enemy `c`: fights if armed and well, cornered or standing in front of a hurt god they love, else gets away.
static func _react(sim: Sim, p: Person, c: Creature) -> Dictionary:
	var away := WorldMap.distance(p.cell, c.cell) # how far it is
	if away < 1.6 or ((p.gear.has("weapon") or Mortal.shields(sim, p)) and p.condition > SHAKEN and p.age_years >= ADULT):
		return Brain.task("fight", "Fighting", [["fight", c.id]])
	return Brain.task("flee", "Getting away", [["go", refuge(sim, p, c)], ["wait", 4]])


## Where `p` runs from enemy `c`: indoors if there is a room near, else directly away.
static func refuge(sim: Sim, p: Person, c: Creature) -> Vector3i:
	var inside := sim.map.nearest_where(p.cell, 18, func(t: Vector3i) -> bool: return sim.map.room_of(WorldMap.index(t)) >= 0 and sim.map.building_at[WorldMap.index(t)] == 0 and sim.can_get(p, t)) if sim.map.room_of(WorldMap.index(p.cell)) < 0 else Vector3i.MAX # a tile in a room
	if inside != Vector3i.MAX and WorldMap.distance(c.cell, inside) > WorldMap.distance(p.cell, inside) * 0.6:
		return inside
	var best := p.cell # farthest tile so far
	for k in 8:
		var t := p.cell + Vector3i((Vector2.from_angle(k * TAU / 8.0) * 9.0).round().x, (Vector2.from_angle(k * TAU / 8.0) * 9.0).round().y, 0) # a tile in one direction
		if sim.can_get(p, t) and WorldMap.distance(t, c.cell) > WorldMap.distance(best, c.cell):
			best = t
	return best


## Enemies choose and act, and people near them drop what they are doing.
static func tick(sim: Sim) -> void:
	var foes := enemies(sim) # all of them
	if foes.is_empty():
		return
	for c in foes:
		if not c.task.is_empty():
			sim._doer.run(sim, c)
		elif sim.tick >= c.think_at:
			c.think_at = sim.tick + 5
			var plan := _beast(sim, c) if Data.creatures[c.kind].has("beast") else Raids.plan(sim, c) # what it does next
			if not plan.is_empty():
				sim._brain.begin(sim, c, plan)
		if c.condition < BEATEN and not c.more.has("leaving"):
			Raids.beaten(sim, c, false)
			sim._doer.stop(sim, c)
	if sim.tick % 5:
		return
	var down := sim.living().filter(func(q: Person) -> bool: return q.fallen and not sim.held.has("t%d" % q.id) and Body.need(sim, q) in ["carry", "treat"]) # the fallen whom nobody is seeing to
	for p in sim.living():
		if down and p.drafted and not p.fallen and p.task.get("job", "") in ["fight", "drafted"] and threat(sim, p.cell, NOTICE) == null: # the closest with no enemy near sees to them, or the cold would take them while the fight goes on
			if Body.patient(sim, p) in down:
				var plan := Body._help(sim, p, sim._brain) # what they do for them
				sim._doer.stop(sim, p)
				sim._brain.begin(sim, p, plan)
				continue
		if p.fallen or p.task.get("job", "") in BUSY:
			if not (p.drafted and p.task.get("job", "") == "drafted" and p.task.steps[0][0] == "hold"):
				continue
		var c := threat(sim, p.cell, NOTICE if p.awake() else WAKES) # who is near
		if c and not (p.task.get("ordered", false) and WorldMap.distance(c.cell, p.cell) > 3.0):
			var plan := first(sim, p, sim._brain) # what they do about it
			if not plan.is_empty():
				sim._doer.stop(sim, p)
				sim._brain.begin(sim, p, plan)
	if sim.god and sim.god.doing.get("act", "") not in ["fight", "guard", "flee", "cower"] and threat(sim, sim.god.cell, NOTICE):
		sim._god_doer.stop(sim, sim.god)
		sim.god.think_at = sim.tick


## Task for wolf `c`: leave if it is hurt, full or has stayed long enough, else go for food left outdoors, the hatchling or anyone alone.
static func _beast(sim: Sim, c: Creature) -> Dictionary:
	if c.condition < BEATEN or c.more.get("ate", 0) >= FULL or sim.day + sim.day_time > c.more.until:
		return leaving(sim, c)
	var best := {} # best plan so far
	var cost := 45.0 # how far it would go for something
	for p in sim.beings():
		var away := WorldMap.distance(p.cell, c.cell) + 14.0 * sim.living().filter(func(q: Person) -> bool: return q != p and q.awake() and WorldMap.distance(q.cell, p.cell) < 6.0).size() # company keeps wolves off
		if c.foe == p.id:
			away *= 0.3 # it turns on whoever hurts it
		if away < cost and not p.fallen and _outside(sim, c, p.cell):
			best = Brain.task("fight", "Hunting " + p.name, [["fight", p.id]])
			cost = away
	for item in sim.items.values():
		if Data.items[item.kind].food > 0 and WorldMap.distance(item.cell, c.cell) < cost and _outside(sim, c, item.cell):
			best = Brain.task("eat", "After the food", [["go", item.cell], ["devour", item.cell]])
			cost = WorldMap.distance(item.cell, c.cell)
	if best.is_empty():
		var to := sim.doorstep() + Vector3i(sim.rng("squads").randi_range(-15, 15), sim.rng("squads").randi_range(-15, 15), 0) # where it looks next
		return Brain.task("idle", "Prowling", [["go", to]]) if _outside(sim, c, to) else {}
	return best


## True if wolf `c` could be at tile `at`: it doesn't open doors.
static func _outside(sim: Sim, c: Creature, at: Vector3i) -> bool:
	return at.z == 0 and WorldMap.inside(at) and sim.map.room_of(WorldMap.index(at)) < 0 and sim.map.can_reach(c.cell, at)


## Task: `c` walks off the nearest edge of the map.
static func leaving(sim: Sim, c: Creature) -> Dictionary:
	c.more.leaving = true
	var best := c.cell # where it goes off
	for t in [Vector3i(1, c.cell.y, 0), Vector3i(WorldMap.SIZE - 2, c.cell.y, 0), Vector3i(c.cell.x, 1, 0), Vector3i(c.cell.x, WorldMap.SIZE - 2, 0)]:
		if sim.map.can_reach(c.cell, t) and (best == c.cell or WorldMap.distance(c.cell, t) < WorldMap.distance(c.cell, best)):
			best = t
	return Brain.task("leave", "Leaving", [["go", best], ["vanish"]])


## Step ["vanish"]: `p` is gone from the map.
static func do_vanish(sim: Sim, p: Person, _step: Array) -> int:
	Raids.away(sim, p)
	sim._doer.stop(sim, p)
	sim.creatures.erase(p.id)
	return Doer.RUNNING


## Step ["devour", tile]: a wolf eats what lies there. `step` is the step.
static func do_devour(sim: Sim, p: Person, step: Array) -> int:
	var item: Item = sim.items.get(sim.map.item_at[WorldMap.index(step[1])]) # the food
	p.task.work += Doer.TICK
	if item == null or Data.items[item.kind].food <= 0:
		return Doer.DONE
	if p.task.work < BITE_TIME:
		return Doer.RUNNING
	var some := mini(BITE, item.count - item.reserved) # pieces eaten
	if some <= 0:
		return Doer.FAILED
	p.more.ate = p.more.get("ate", 0) + some
	if not sim.tally.has("raided_food_%d" % sim.day):
		sim.tally["raided_food_%d" % sim.day] = 1
		sim.note("wolves_ate", null, null, Data.items[item.kind].name)
	sim.remove_item(item, some)
	return Doer.DONE


## Sets when wolves come: every autumn and winter. After a pack that killed, the next one holds off.
static func new_season(sim: Sim) -> void:
	var own: Dictionary = sim.state.squads # shorthand
	if sim.season() < 2 or sim.tune.wolves <= 0.0:
		return
	own.wolves = sim.day + sim.rng("squads").randi_range(1, Sim.DAYS_PER_SEASON - 2) + DUSK
	own.howled = false
	if own.wolves < float(own.mercy):
		own.wolves = -1.0


## Wolves howl the evening before they come, and then they come.
static func update(sim: Sim) -> void:
	var own: Dictionary = sim.state.squads # shorthand
	var now := sim.day + sim.day_time # days since the start
	if own.wolves > 0.0 and not own.howled and now >= own.wolves - 1.0:
		own.howled = true
		sim.note("wolves_howl")
	if own.wolves > 0.0 and now >= own.wolves:
		own.wolves = -1.0
		pack(sim, "wolf", maxi(1, roundi((2 + floorf(float(Ruins.lived(sim)) / Sim.DAYS_PER_YEAR) + floorf(sim.living().size() / 12.0)) * sim.tune.wolves)))
		sim.note("wolves_come")


## Puts `count` creatures of `kind` together at the edge of the map as attack number `party` (0 for animals), to stay for a while, and raises the alarm. Returns them.
static func pack(sim: Sim, kind: String, count: int, party: int = 0) -> Array:
	var stream := sim.rng("squads") # random numbers for fights
	var out: Array = [] # the new creatures
	var from := Vector3i.MAX # where they come from
	for attempt in 60:
		var side := stream.randi_range(2, WorldMap.SIZE - 3) # place along the edge
		var c: Vector3i = [Vector3i(side, 2, 0), Vector3i(side, WorldMap.SIZE - 3, 0), Vector3i(2, side, 0), Vector3i(WorldMap.SIZE - 3, side, 0)][stream.randi() % 4] # a tile there
		if sim.map.can_reach(c, sim.doorstep()):
			from = c
			break
	if from == Vector3i.MAX:
		return out
	for k in count:
		var spot := sim.map.nearest_where(from, 6, func(t: Vector3i) -> bool: return sim.map.can_reach(t, from) and out.all(func(o: Creature) -> bool: return o.cell != t)) # a tile of its own
		var c := sim.add_creature(kind, from if spot == Vector3i.MAX else spot, party) # one of them; they share a tile where there is little room
		c.more.until = sim.day + sim.day_time + PROWL
		out.append(c)
	sim.state.squads.alarm = sim.tick
	return out


## Notes who died of a fight, so that the next attack holds off, and lets the dead stand down. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind != "death" or not sim.people.has(event.who):
		return
	sim.people[event.who].drafted = false
	if sim.people[event.who].wounds.any(func(w: Dictionary) -> bool: return w.has("by")):
		sim.state.squads.mercy = float(sim.day + Sim.DAYS_PER_SEASON)


## The people in squad `k`, from 1 to COUNT, who are here and able to fight.
static func members(sim: Sim, k: int) -> Array:
	return sim.living().filter(func(p: Person) -> bool: return p.squad == k and not p.fallen and p.age_years >= ADULT)


## True if `p` is on their way somewhere, holding a place or attacking someone, because the player said so.
static func sent(p: Person) -> bool:
	return p.drafted and p.post != Vector3i.MAX


## Drops the order each of `who` was given. Whoever was called up only by that order goes back to work; the rest stay called up where they are.
static func _cancel(sim: Sim, who: Array) -> void:
	for p in who:
		if not sent(p) and not p.task.get("ordered", false):
			continue
		sim._doer.stop(sim, p)
		p.think_at = sim.tick
		p.drafted = p.drafted and not p.sent
		p.post = Vector3i.MAX
		p.foe = 0
		p.sent = false


## The player's `order`: "squad" (person, squad), "draft" (squad or people, on), "cancel_order" (squad or people) and "march" (squad or people, cells: where to, or who to attack there).
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do == "squad":
		sim.people[order.person].squad = clampi(order.squad, 0, COUNT)
		return true
	if order.do not in ["draft", "march", "cancel_order"]:
		return false
	var who: Array = members(sim, order.squad) if order.has("squad") else order.people.map(func(id: int) -> Person: return sim.people[id]).filter(func(p: Person) -> bool: return p.here() and not p.fallen and p.age_years >= ADULT) # who is told
	if order.do == "cancel_order":
		_cancel(sim, who)
		return true
	var on: bool = order.get("on", true) # false to stand down
	var c: Vector3i = order.cells[0] if order.has("cells") else Vector3i.MAX # where to
	var foe: Creature = null # who to attack
	for one in sim.creatures.values():
		if c != Vector3i.MAX and one.cell.z == c.z and WorldMap.distance(one.cell, c) < (2.1 if foe == null else WorldMap.distance(foe.cell, c)):
			foe = one
	var taken: Array = [] # places given out
	for p in who:
		p.sent = c != Vector3i.MAX and (p.sent or not p.drafted)
		if p.drafted == on and c == Vector3i.MAX:
			continue
		if p.task.get("job", "") != "eat" or p.hunger > 0.15: # nobody starves for a new order
			sim._doer.stop(sim, p)
			p.think_at = sim.tick
		p.drafted = on
		p.foe = foe.id if foe else 0
		p.post = Vector3i.MIN if foe else Vector3i.MAX
		if c != Vector3i.MAX and foe == null:
			p.post = sim.map.nearest_where(c, 6, func(t: Vector3i) -> bool: return sim.can_get(p, t) and t not in taken)
			taken.append(p.post)
	return true


## Warns of wolves on the way or here, and of people left standing guard.
static func alerts(sim: Sim) -> Array:
	var out: Array = [] # the warnings
	var foes := enemies(sim) # who is here
	if not foes.is_empty():
		var kinds := {} # name -> how many
		for c in foes:
			kinds[Data.creatures[c.kind].many] = kinds.get(Data.creatures[c.kind].many, 0) + 1
		out.append(["%s here. Call up a squad under Orders" % " and ".join(kinds.keys().map(func(name: String) -> String: return "%d %s" % [kinds[name], name])), {"group": "Orders", "person": foes[0].id}])
	elif sim.state.squads.wolves > 0.0 and sim.state.squads.howled:
		out.append("Wolves are near. They will come by tomorrow night. Have a squad with spears ready")
	var up := sim.living().filter(func(p: Person) -> bool: return p.drafted) # who is called up
	if foes.is_empty() and not up.is_empty():
		out.append(["Called up, and doing no work: %s. Stand them down under Orders" % sim._names(up), {"group": "Orders"}])
	return out


## Orders for the squads in the Orders group: where to go, and calling up or standing down at once.
static func tools(sim: Sim) -> Array:
	var out: Array = [] # the buttons
	for k in range(1, COUNT + 1):
		var some := members(sim, k) # who is in it
		var names := "Squad %d is empty. Put people in it on the Squads page of the Village window (V)" % k if some.is_empty() else ", ".join(some.map(func(p: Person) -> String: return p.name)) # who that is
		var up := some.any(func(p: Person) -> bool: return p.drafted) # whether it is called up
		out.append(["Squad %d: go or attack" % k, {"do": "march", "squad": k, "drag": ""}, "%s. Click a tile to send them there, or an enemy to attack it." % names])
		out.append(["Stand down" if up else "Call up squad %d" % k, {"do": "draft", "squad": k, "on": not up, "now": true}, "%s. People who are called up do no other work." % names])
		if some.any(sent):
			out.append(["Cancel squad %d's order" % k, {"do": "cancel_order", "squad": k, "now": true}, CANCEL])
	return out


## Why squad `tool` can't be sent to tile `c`, or "".
static func why_not(sim: Sim, tool: Dictionary, c: Vector3i) -> String:
	if tool.do != "march":
		return ""
	if members(sim, tool.squad).is_empty():
		return "Nobody is in squad %d" % tool.squad
	return "" if WorldMap.inside(c) and sim.map.nearest_where(c, 3, func(t: Vector3i) -> bool: return sim.map.can_reach(sim.doorstep(), t)) != Vector3i.MAX else "They can't get there"


## Squad and call-up buttons for `p`, on the Work tab of their card. `tab` is the open tab.
static func person_buttons(_sim: Sim, p: Person, tab: String) -> Array:
	if tab != "work" or p.fallen or p.age_years < ADULT:
		return []
	return ([["Cancel order", {"do": "cancel_order", "people": [p.id]}, CANCEL]] if sent(p) or p.task.get("ordered", false) else []) + [["Stand down" if p.drafted else "Call up", {"do": "draft", "people": [p.id], "on": not p.drafted}, "While called up they do no work. Right-click a tile to send them there, or an enemy to attack it."],
		["Squad: %s" % (str(p.squad) if p.squad else "none"), {"do": "squad", "person": p.id, "squad": (p.squad + 1) % (COUNT + 1)}, "Click to change. Whole squads are commanded under Orders (O)."]]
