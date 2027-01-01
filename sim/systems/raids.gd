class_name Raids
extends RefCounted
## Attacks by people: when they come, how strong they are, what they want, and what keeps them out.
## A group wants food, gear or the hatchling. It breaks what stands in its way, and leaves with what it came for or once a third of it is down.
## Sometimes one thief comes at night instead. Fighting itself is in Squads, which asks plan() here what each raider does next.
## In every function here `sim` is the game and `c` is a raider.

## How many people beyond the first eight bring one more raider. Unit: people.
const CROWD := 5.0
## Share of a group that has to fall before the rest give up. Unit: share.
const LOSSES := 0.33
## How long a group stays at most. Unit: days.
const STAY := 0.6
## How long before they arrive someone sees them coming, and with a watchtower. Unit: days.
const SEEN := 0.25
## See SEEN. Unit: days.
const SEEN_FAR := 1.0
## How near someone awake must be for a raider to turn on them. Unit: tiles.
const TURNS := 4.0
## Pieces one raider carries off. Unit: pieces.
const LOAD := 20
## Health at which the hatchling counts as beaten, and they leave with its blood. Unit: share.
const BLED := 0.25
## Outdoor temperature below which broken walls are mended at once. Unit: degrees C.
const MEND_BELOW := 8.0
## Share of attacks after the first that are one thief at night. Unit: share.
const THIEVES := 0.3


## What the game remembers about raids: when the next comes (-1 for none), who and what it is, whether it has been seen, the last group's number, and each group still here.
static func start(_sim: Sim) -> Dictionary:
	return {"next": -1.0, "from": "", "want": "", "seen": false, "party": 0, "groups": {}}


## From the second spring there is about one attack a season.
static func new_season(sim: Sim) -> void:
	var own: Dictionary = sim.state.raids # shorthand
	var stream := sim.rng("raids") # random numbers for raids
	if Ruins.lived(sim) < Sim.DAYS_PER_YEAR or own.next > 0.0 or stream.randf() > sim.tune.raids:
		return
	var wants: Array = ["food", "food", "gear"] + (["god"] if sim.god else []) # what they may be after
	own.want = wants[stream.randi() % wants.size()]
	if own.party > 0 and stream.randf() < THIEVES:
		own.want = "thief"
	own.from = Factions.raider(sim)
	own.next = sim.day + stream.randi_range(1, Sim.DAYS_PER_SEASON - 2) + (0.93 if own.want == "thief" else stream.randf_range(0.35, 0.6))
	own.seen = false


## Raiders are seen, arrive and leave.
static func update(sim: Sim) -> void:
	var own: Dictionary = sim.state.raids # shorthand
	var now := sim.day + sim.day_time # days since the start
	for party in own.groups.keys():
		if not sim.creatures.values().any(func(c: Creature) -> bool: return c.party == party):
			_over(sim, own.groups[party])
			own.groups.erase(party)
	if own.next < 0.0:
		return
	if own.next < float(sim.state.squads.mercy): # the last attack killed someone, so this one stays away
		own.next = -1.0
		return
	if not own.seen and own.want != "thief" and now >= own.next - (SEEN_FAR if tower(sim) else SEEN):
		own.seen = true
		sim.note("raid_seen", null, null, _who(own.from))
	if now >= own.next:
		own.next = -1.0
		arrive(sim, own.want, own.from)


## A group that wants `want` comes from faction `from` ("" for people with nothing to lose). Returns them.
static func arrive(sim: Sim, want: String, from: String) -> Array:
	var own: Dictionary = sim.state.raids # shorthand
	own.party += 1
	var thief := want == "thief" # whether it is only one
	var count := 1 if thief else strength(sim, from) # how many
	var group := Squads.pack(sim, "thief" if thief else "raider", count, own.party) # they are here
	if group.is_empty():
		return group
	var stream := sim.rng("raids") # random numbers for raids
	for k in group.size():
		var c: Creature = group[k] # one of them
		c.more.until = sim.day + sim.day_time + STAY
		c.more.look = {"cloth": Data.more.raids.own.cloths[stream.randi() % Data.more.raids.own.cloths.size()], "skin": Data.people.skins[stream.randi() % Data.people.skins.size()], "hair": Data.people.hairs[stream.randi() % Data.people.hairs.size()], "style": stream.randi_range(0, 3)}
		if not thief and Ruins.lived(sim) >= Sim.DAYS_PER_YEAR * 2 and k % 3 == 2:
			c.kind = "archer"
			c.name = Data.creatures.archer.name
	own.groups[own.party] = {"want": "food" if thief else want, "size": group.size(), "down": 0, "took": {}, "thief": thief, "from": from, "done": false, "kill": want == "god" and from == "oath" and stream.randf() < float(Data.more.mortal.own.kills)}
	if thief:
		sim.state.squads.alarm = -1 # nobody has noticed yet
	else:
		sim.note("raid", null, null, "%s came %s %s" % [_who(from), "to kill" if own.groups[own.party].kill else "for", {"food": "the food", "gear": "tools and coats", "god": sim.god.name if sim.god else "the egg"}[want]])
	return group


## How many come: three the first time, more for a larger, older and richer village and for an angry faction `from`.
static func strength(sim: Sim, from: String) -> int:
	var people := sim.living().size() # how many live here
	var wealth: float = Data.items.keys().reduce(func(sum: float, kind: String) -> float: return sum + (sim.stock(kind) if Data.items[kind].has("slot") or Data.items[kind].food > 0 else 0), 0.0) # what is worth taking, in pieces
	var count := 3.0 + maxf(0.0, floorf(float(Ruins.lived(sim)) / Sim.DAYS_PER_YEAR) - 1.0) + maxf(0.0, people - 8.0) / CROWD + minf(2.0, wealth / 800.0) * (1.0 if sim.state.raids.party > 1 else 0.0) # raiders
	return clampi(roundi(count * (1.25 if from else 1.0) * sim.tune.raid_strength * sim.map.land().raiders), 1, 16 + maxi(0, ceili((people - 40) / CROWD)))


## True if a finished watchtower stands.
static func tower(sim: Sim) -> bool:
	return sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "watchtower" and b.built)


## Who `from` is, in words.
static func _who(from: String) -> String:
	return Data.more.raids.own.names.get(from, "Hungry strangers")


## Says how the attack by `group` ended.
static func _over(sim: Sim, group: Dictionary) -> void:
	var loot := " and ".join(group.took.keys().map(func(kind: String) -> String: return "%d %s" % [group.took[kind], Data.items[kind].get("one", Data.items[kind].name) if group.took[kind] == 1 else Data.items[kind].name])) # what they carried off
	if group.thief:
		if loot:
			sim.note("stolen", null, null, loot)
	elif group.done and group.want == "god" and not group.get("kill", false):
		sim.note("raid_lost", null, null, "the god's blood")
	elif loot:
		sim.note("raid_lost", null, null, loot)
	else:
		sim.note("raid_won")
		Heirlooms.raid_beaten(sim, group)


## Task for raider `c`: leave when it is time, fight whoever is close, else go for what the group wants.
static func plan(sim: Sim, c: Creature) -> Dictionary:
	var group: Dictionary = sim.state.raids.groups.get(c.party, {}) # its group
	if group.is_empty() or group.done or c.more.has("full") or c.condition < Squads.BEATEN or sim.day + sim.day_time > c.more.until or group.down >= group.size * LOSSES:
		return Squads.leaving(sim, c)
	var near: Person = null # someone close enough to fight
	for p in sim.beings():
		if not p.fallen and p.awake() and (p is not God or ((group.want == "god" or Growing.size(sim) == 2 or Strength.lying(sim) or Serpent.coiled(sim)) and (p.condition > BLED or group.get("kill", false)))) and p.cell.z == c.cell.z and WorldMap.distance(p.cell, c.cell) < (maxf(TURNS, Squads.weapon(c).reach) + Giant.girth(sim, p, p) if near == null else WorldMap.distance(near.cell, c.cell)) and Squads.clear_line(sim, c.cell, p.cell):
			near = p
	if near and group.thief:
		return Squads.leaving(sim, c)
	if near:
		return Brain.task("fight", "Attacking " + near.name, [["fight", near.id]])
	var goal := Vector3i.MAX # tile it makes for
	if group.want == "god" and sim.god:
		if sim.god.condition <= BLED and not group.get("kill", false):
			group.done = true
			return Squads.leaving(sim, c)
		goal = sim.god.cell
	else:
		for wanted in ([group.want] if group.want == "food" else [group.want, "food"]):
			var best := -INF # how good the best stack is
			for item in sim.items.values():
				var right: bool = Data.items[item.kind].food > 0 if wanted == "food" else item.mark.has("heirloom") or Data.items[item.kind].has("slot") or item.kind in ["scrap", "bandage", "cloth"] # whether it is what they want
				if right and item.count > item.reserved and item.cell.z == 0:
					var worth := minf(item.count - item.reserved, LOAD) - WorldMap.distance(item.cell, c.cell) + (LOAD if item.mark.has("heirloom") else 0) # a full load close by is best
					if worth > best:
						best = worth
						goal = item.cell
			if goal != Vector3i.MAX:
				break
	if goal == Vector3i.MAX or goal.z != 0:
		return Squads.leaving(sim, c)
	var bar := _in_the_way(sim, c, goal) # what has to be broken first
	if bar:
		return Brain.task("break", "Breaking in", [["go", sim.map.spot_beside(c.cell, bar.cell)], ["break", bar.id]])
	if group.want == "god" and sim.god:
		return Brain.task("fight", "After " + sim.god.name, [["fight", sim.god.id]])
	return Brain.task("loot", "Looting", [["go", goal], ["loot", goal]])


## The first door on the way of `c` to tile `goal`, or the wall that is quickest to break when there is no way at all. Null if the way is open.
static func _in_the_way(sim: Sim, c: Creature, goal: Vector3i) -> Building:
	if sim.map.can_reach(c.cell, goal):
		for t in sim.map.find_path(c.cell, goal):
			if sim.map.sealed[WorldMap.index(t)]:
				return sim.buildings.get(sim.map.building_at[WorldMap.index(t)])
		return null
	var best: Building = null # best wall so far
	var cost := INF # how long it would take, in seconds of work and walking
	for b in sim.buildings.values():
		if b.built and b.cell.z == 0 and (Data.buildings[b.kind].has("seals") or b.kind == "fence"):
			var trouble := WorldMap.distance(b.cell, goal) * 2.0 + WorldMap.distance(b.cell, c.cell) + holds(b.kind) # walking, and breaking it
			if trouble < cost and sim.map.spot_beside(c.cell, b.cell) != Vector3i.MAX:
				best = b
				cost = trouble
	return best


## How long a raider needs to break a building of `kind`. Unit: seconds.
static func holds(kind: String) -> float:
	return Data.more.raids.own.holds.get(kind, 8.0)


## In the cold, `p` mends a wall or door that broke before anything else, planned with `brain`, or everyone would freeze beside the hole.
static func first(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if sim.outdoor > MEND_BELOW or p.fallen or p.drafted or p.age_years < Squads.ADULT or p.hunger < 0.15 or Body.needs_bed(p) or Squads.threat(sim, p.cell, INF):
		return {}
	if p.warmth < 0.25 and sim.map.room_temp.values().any(func(degrees: float) -> bool: return degrees > MEND_BELOW): # warm up first, unless no room is warm and waiting would not help
		return {}
	for b in sim.buildings.values():
		if b.built or not b.more.has("mend") or not Data.buildings[b.kind].has("seals") or not brain._tile_clear(sim, b) or sim.map.spot_beside(p.cell, b.cell, true) == Vector3i.MAX:
			continue
		var plan := brain._build_task(sim, b) if sim.missing(b).is_empty() and not sim.held.has("b%d" % b.id) else brain._supply(sim, p, "build", b) # put it up, or carry materials to it
		if not plan.is_empty():
			plan.job = "mend" # so that the cold doesn't call them away from it
			return plan
	return {}


## Step ["break", building ID]: hacks at it until it gives way. The damage stays, and people plan it again. `p` is the raider, `step` the step.
static func do_break(sim: Sim, p: Person, step: Array) -> int:
	var b: Building = sim.buildings.get(step[1]) # what is in the way
	if b == null or not b.built:
		return Doer.DONE
	b.more.raids = b.more.get("raids", 0.0) + Doer.TICK
	if b.more.raids < holds(b.kind):
		return Doer.RUNNING
	var kind := b.kind # what it was
	b.rebuild = true
	sim.remove_building(b)
	sim.map.refresh()
	sim.note("broken_in", null, null, Data.buildings[kind].name.to_lower())
	return Doer.DONE


## Step ["loot", tile]: takes what lies there. `p` is the raider, `step` the step.
static func do_loot(sim: Sim, p: Person, step: Array) -> int:
	var item: Item = sim.items.get(sim.map.item_at[WorldMap.index(step[1])]) # the stack
	p.task.work += Doer.TICK
	if item == null or item.count <= item.reserved:
		return Doer.DONE
	if p.task.work < 2.0:
		return Doer.RUNNING
	var some := mini(LOAD, item.count - item.reserved) # pieces taken
	p.more.loot = {"kind": item.kind, "count": some, "fresh": item.fresh, "mark": item.mark}
	p.more.full = true
	sim.remove_item(item, some)
	return Doer.DONE


## `c` leaves the map with what it took.
static func away(sim: Sim, c: Creature) -> void:
	var group: Dictionary = sim.state.raids.groups.get(c.party, {}) # its group
	if c.more.has("loot") and not group.is_empty():
		group.took[c.more.loot.kind] = group.took.get(c.more.loot.kind, 0) + c.more.loot.count
		if c.more.loot.get("mark", {}).has("heirloom"):
			Heirlooms.taken(sim, c.more.loot.mark.heirloom, group.from)


## `c` is beaten or killed: it lets go of its loot. `dead` counts against the group.
static func beaten(sim: Sim, c: Creature, dead: bool) -> void:
	if c.more.has("loot"):
		sim.drop(c.more.loot.kind, c.more.loot.count, c.cell, c.more.loot.fresh, 0, c.more.loot.get("mark", {}))
		c.more.erase("loot")
	var group: Dictionary = sim.state.raids.groups.get(c.party, {}) # its group
	if dead and not group.is_empty():
		group.down += 1
		if group.down >= group.size * LOSSES: # the rest have seen enough
			for other in sim.creatures.values():
				if other.party == c.party and not other.more.has("leaving"):
					sim._doer.stop(sim, other)


## Spikes hurt every enemy `c` that steps on them, and wear out.
static func trod(sim: Sim, c: Creature) -> void:
	var b: Building = sim.buildings.get(sim.map.building_at[WorldMap.index(c.cell)]) # what it stepped on
	if b == null or not b.built or b.kind != "spikes" or not Squads.hostile(c):
		return
	b.more.raids = b.more.get("raids", 0.0) + 1.0
	if b.more.raids >= holds("spikes"):
		sim.remove_building(b)
	Squads.hit(sim, c, Data.more.raids.own.spikes, "stab", "")


## Warns of raiders on the way.
static func alerts(sim: Sim) -> Array:
	return [["%s are coming. They will be here %s. Call up a squad under Orders" % [_who(sim.state.raids.from), "within a day" if tower(sim) else "very soon"], {"group": "Orders", "tool": "Call up squad 1"}]] if sim.state.raids.next > 0.0 and sim.state.raids.seen else []
