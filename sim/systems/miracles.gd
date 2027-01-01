class_name Miracles
extends RefCounted
## What faith and ichor can do, who refuses, and the Mark it leaves. data/more/miracles.json holds the eight miracles and the four levels.
##
## sim.state.miracles holds
##   areas   places a miracle still works: kind ("rain" or "shield"), cell, reach in tiles and the tick it lasts until
##   bright  tiles ripened by Quicken and not yet picked, tile index -> true
##   meals   pieces of that food in the village's meals now
##   cast    how often each miracle was used, key -> times
## Person.more.miracles holds mark (0 to 99), lost (what the Mark took, in words) and fears (true once they fear the god).
## In every function here `sim` is the game, `p` is a person and `key` is a miracle.

## The most Mark anyone can have for now. Unit: Mark points.
const TOP := 99.0
## How far from the god or a shrine a miracle can work. Unit: tiles.
const REACH := 40.0
## The most that a lack of trust adds to a price. Unit: share.
const DISTRUST := 0.5
## Devotion below which someone awake refuses to be touched. Unit: share.
const WILLING := 0.35
## How much less devotion is enough for someone who is dying. Unit: share.
const DYING_WILLING := 0.2
## Health below which someone counts as dying. Unit: share.
const DYING := 0.35
## Health that Mend leaves someone with, at least. Unit: share.
const MENDED := 0.8
## Rule lost by forcing a miracle on someone. Unit: rule points.
const FORCED := -3.0
## Rule gained by saving someone who was dying and didn't refuse. Unit: rule points.
const SAVED := 2.0
## Chance that a dream is misread. Unit: share.
const MISREAD := 0.3
## Chance that someone who sees Fire fears the god from then on. Unit: share.
const FEAR := 0.2
## How large the burns from Fire are at most. Unit: share of a body part.
const BURN := 0.6
## How much faster plants grow in the god's rain. Unit: multiplier.
const RAIN_GROWS := 3.0
## Extra healing for each level of the Mark. Unit: share of normal healing.
const LEVEL_HEALS := 0.75
## How much of every opinion fades in a day for someone Changed. Bound people lose twice as much. Unit: share.
const BONDS_FADE := 0.04
## Mood below which someone Bound can't fall, so they never break down. Unit: mood points.
const BOUND_MOOD := 20.0
## Opinion above which a relationship can be taken by the Mark. Unit: opinion points.
const DEAR := 20
## How near the god someone who fears it is uneasy. Unit: tiles.
const FEAR_REACH := 7.0


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"areas": [], "bright": {}, "meals": 0, "cast": {}}


## What `p` has of the god: see the top of this file.
static func touched(p: Person) -> Dictionary:
	if not p.more.has("miracles"):
		p.more.miracles = {"mark": 0.0, "lost": [], "fears": false}
	return p.more.miracles


## How much of the god is in `p`, from 0 to 99.
static func mark(p: Person) -> float:
	return p.more.get("miracles", {}).get("mark", 0.0)


## The level of someone with `amount` of Mark: 0 for Free, 1 for Touched, 2 for Changed, 3 for Bound.
static func level_at(amount: float) -> int:
	return Data.more.miracles.own.levels.filter(func(one: Dictionary) -> bool: return amount >= one.from).size() - 1


## The level of `p`, as in level_at().
static func level(p: Person) -> int:
	return level_at(mark(p))


## How fast `p` learns for their Mark, as a multiplier.
static func learns(p: Person) -> float:
	return [1.0, 0.7, 0.6, 0.5][level(p)]


## True where blows and arrows are stopped by a shield, at tile `c`.
static func shielded(sim: Sim, c: Vector3i) -> bool:
	return under(sim, "shield", c)


## True if a lasting miracle of `kind` works at tile `c` now.
static func under(sim: Sim, kind: String, c: Vector3i) -> bool:
	return sim.state.get("miracles", {}).get("areas", []).any(func(area: Dictionary) -> bool: return area.kind == kind and sim.tick < area.until and WorldMap.distance(area.cell, c) <= area.reach)


## Faith and ichor that `key` costs now: more if the god doesn't trust the player, less if it has become what the miracle suits.
static func price(sim: Sim, key: String) -> Dictionary:
	var info: Dictionary = Data.more.miracles.own.miracles[key] # its normal price
	var trust: float = sim.god.trust if sim.god else 0.5 # an egg neither trusts nor distrusts
	var times: float = sim.tune.miracle_cost * (1.0 + clampf(0.5 - trust, 0.0, 0.5) / 0.5 * DISTRUST) # how much dearer it is
	if info.has("belief"):
		times *= 1.0 - Belief.POWER * Belief.power(sim, info.belief)
	return {"faith": ceilf(info.faith * times), "ichor": snappedf(info.ichor * times, 0.1)}


## The price of `key` in words, such as "30 faith and 5 ichor".
static func price_words(sim: Sim, key: String) -> String:
	var cost := price(sim, key) # what it costs
	return "%d faith" % cost.faith + (" and %s ichor" % String.num(cost.ichor, 1) if cost.ichor > 0.0 else "")


## Why `key` can't be done at tile `c` now, or "".
static func why(sim: Sim, key: String, c: Vector3i) -> String:
	if Mortal.gone(sim):
		return "The god is dead, and nobody answers"
	var shrines := Worship.shrines(sim) # where faith gathers
	if shrines.is_empty():
		return "Miracles need a shrine"
	var cost := price(sim, key) # what it costs
	if sim.state.worship.faith < cost.faith or sim.state.worship.ichor < cost.ichor:
		return "%s needs %s. There is %d faith and %.1f ichor" % [Data.more.miracles.own.miracles[key].name, price_words(sim, key), floori(sim.state.worship.faith), sim.state.worship.ichor]
	var from: Array = shrines.map(func(b: Building) -> Vector3i: return b.cell) + [sim.god.cell if sim.god else sim.egg.cell] # where its power starts
	if not from.any(func(at: Vector3i) -> bool: return WorldMap.distance(at, c) <= REACH):
		return "Too far from the god and its shrine"
	return ""


## True if `p` needs `key`, one of the miracles for one person.
static func needs(p: Person, key: String) -> bool:
	match key:
		"mend": return not p.wounds.is_empty() or p.condition < 0.6 or not Losses.of(p).is_empty()
		"cleanse": return not p.illness.is_empty()
		"calm": return p.mood < 35.0
	return true


## True if `p` won't let the god touch them. Nobody who has passed out or is asleep can refuse.
static func refuses(p: Person) -> bool:
	return p.awake() and Worship.devotion(p) < WILLING - (DYING_WILLING if p.condition < DYING else 0.0)


## What `p` could lose by crossing into the next level of the Mark, as {kind, key, text} dictionaries: a trait, a relationship or a memory.
static func at_risk(sim: Sim, p: Person) -> Array:
	var out: Array = [] # what could go
	for key in p.traits:
		out.append({"kind": "trait", "key": key, "text": "being a “%s”" % Data.traits[key].name.to_lower()})
	for id in p.opinion:
		if p.opinion[id] >= DEAR and sim.people.has(id) and sim.people[id].here():
			out.append({"kind": "tie", "key": id, "text": "what they feel for %s" % sim.people[id].name})
	for event in sim.events.filter(func(event: Dictionary) -> bool: return event.notable and event.kind != "mark_level" and p.id in [event.who, event.whom] and p.id in event.saw).slice(0, 2):
		out.append({"kind": "memory", "key": event.id, "text": "the memory of when %s" % (event.text.left(1).to_lower() + event.text.substr(1).trim_suffix(".") if not event.text.begins_with(p.name) else event.text.trim_suffix("."))})
	return out


## Puts `by` more of the god in `p`. Each level they cross takes one trait, relationship or memory. `by` never lowers the Mark.
static func gain(sim: Sim, p: Person, by: float) -> void:
	var before := level(p) # level until now
	touched(p).mark = minf(TOP, mark(p) + maxf(0.0, by) * sim.tune.miracle_mark)
	for _k in level(p) - before:
		_take(sim, p)


## Takes one thing from `p` for good.
static func _take(sim: Sim, p: Person) -> void:
	var name: String = Data.more.miracles.own.levels[level(p)].name # what they are now
	var could := at_risk(sim, p) # what may go
	if could.is_empty():
		sim.note("mark_level", p, null, "They are %s now, and had nothing left to lose." % name)
		return
	var lost: Dictionary = could[sim.rng("miracles").randi() % could.size()] # what goes
	match lost.kind:
		"trait":
			if lost.key == "hoarder":
				Traits.open_hoards(sim, p)
			p.traits.erase(lost.key)
		"tie":
			p.opinion[lost.key] = 0
			p.ties = p.ties.filter(func(tie: Dictionary) -> bool: return tie.who != lost.key)
		"memory":
			for event in sim.events:
				if event.id == lost.key:
					event.saw.erase(p.id)
	touched(p).lost.append(lost.text)
	sim.note("mark_level", p, null, "They are %s now, and lost %s." % [name, lost.text])


## A child of `mother` and `father` starts with a quarter of their average Mark. `p` is the child; either parent may be null.
static func inherit(p: Person, mother: Person, father: Person) -> void:
	touched(p).mark = ((mark(mother) if mother else 0.0) + (mark(father) if father else 0.0)) / 8.0


## Works a miracle on `p`. With `force` it is done even if they refuse. Returns true if it was done.
static func bless(sim: Sim, key: String, p: Person, force: bool) -> bool:
	if not p.here() or not needs(p, key) or why(sim, key, p.cell) != "":
		return false
	var own: Dictionary = Data.more.miracles.own # the words
	var stream := sim.rng("miracles") # random numbers for miracles
	var against := refuses(p) # whether they say no
	if against and not force:
		p.speak(own.refuse[stream.randi() % own.refuse.size()], sim.tick + 50)
		sim.note("refused", p)
		return false
	var dying := p.condition < DYING # whether it saves them
	_pay(sim, key)
	match key:
		"mend":
			p.wounds = []
			Losses.restore(sim, p)
			p.condition = maxf(p.condition, MENDED)
		"cleanse":
			p.illness = {}
			p.immune_until = sim.day + Sim.DAYS_PER_YEAR
		"calm":
			p.break_until = 0
			p.more.erase("strain")
			p.mood = maxf(p.mood, 50.0)
			p.remember("calm", "A calm that isn't mine", 15.0, sim.tick + sim.ticks(2.0))
		"dream":
			sim.note("miracle_dream", p, null, _dream(sim, p))
	if key != "dream":
		sim.note("miracle_" + key, p)
	Body.stand_or_fall(sim, p)
	if against:
		Deeds.add_rule(sim, FORCED, "%s was touched against their will" % p.name)
		p.remember("forced", "It was done to me anyway", -14.0, sim.tick + sim.ticks(Sim.DAYS_PER_YEAR))
		p.god_opinion = maxi(-100, p.god_opinion - 25)
		p.god_reason = "It was done to me anyway"
		Worship.move(p, -0.2)
		sim.note("forced", p)
	elif Worship.devotion(p) >= WILLING:
		p.god_opinion = mini(100, p.god_opinion + 10)
		Worship.move(p, 0.08)
		if key in ["mend", "cleanse"]:
			p.speak(own.thanks[stream.randi() % own.thanks.size()], sim.tick + 50)
	if dying and not against and key in ["mend", "cleanse"]:
		Deeds.add_rule(sim, SAVED, "%s was saved from death" % p.name)
		Trials.saved(sim, p)
	gain(sim, p, own.miracles[key].mark)
	return true


## Gives `p` an idea in a dream and says what it did. Other systems may give one with a function dream(sim, p) that returns words, or "" for none.
static func _dream(sim: Sim, p: Person) -> String:
	var stream := sim.rng("miracles") # random numbers for miracles
	if stream.randf() < MISREAD:
		var says: Array = Data.more.miracles.own.misread # what they make of it
		p.speak(says[stream.randi() % says.size()], sim.tick + 60)
		Belief.add(p, Data.more.belief.own.beliefs.keys()[stream.randi() % 4], 3.0)
		return "woke up sure of the wrong thing"
	for words in Systems.ask("dream", [sim, p]):
		if words:
			return words
	var fresh: Array = p.skills.keys().filter(func(skill: String) -> bool: return skill not in p.passions) # what they could come to love
	if fresh.is_empty():
		return "remembers none of it"
	var skill: String = fresh[stream.randi() % fresh.size()] # what they dreamed of
	p.passions.append(skill)
	return "woke up with a passion for %s" % Data.more.skills.own.skills[skill].name.to_lower()


## Works a miracle on the ground around tile `c`. Returns true if it was done.
static func strike(sim: Sim, key: String, c: Vector3i) -> bool:
	if why_not(sim, {"do": "miracle", "miracle": key}, c) != "":
		return false
	var info: Dictionary = Data.more.miracles.own.miracles[key] # how it works
	var state: Dictionary = sim.state.miracles # shorthand
	_pay(sim, key)
	match key:
		"rain", "shield":
			state.areas.append({"kind": key, "cell": c, "reach": float(info.reach), "until": sim.tick + sim.ticks(info.days)})
		"quicken":
			for i in _plants(sim, c, info.reach):
				sim.map.growth[i] = 1.0
				sim.map.live.redraw[i] = true
				state.bright[i] = true
		"fire":
			_burn(sim, c, info.reach)
	sim.note("miracle_" + key)
	if key == "fire":
		for p in sim.living():
			if p.awake() and p.cell.z == c.z and WorldMap.distance(p.cell, c) < 12.0 and not touched(p).fears and level(p) < 2 and sim.rng("miracles").randf() < FEAR:
				touched(p).fears = true
				Worship.move(p, -0.1)
				sim.note("god_fear", p)
	return true


## Tile indexes of plants within `reach` tiles of `c` that aren't ripe yet.
static func _plants(sim: Sim, c: Vector3i, reach: float) -> Array:
	return sim.map.live.plants.keys().filter(func(i: int) -> bool: return sim.map.growth[i] < 1.0 and WorldMap.distance(WorldMap.cell_of(i), c) <= reach)


## Burns everything alive within `reach` tiles of `c`, unless a shield covers it.
## shortcut: buildings and stacks of goods don't burn; add that when a system for spreading fire exists.
static func _burn(sim: Sim, c: Vector3i, reach: int) -> void:
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var at := c + Vector3i(x, y, 0) # a tile in the square around it
			if not WorldMap.inside(at) or WorldMap.distance(at, c) > reach or shielded(sim, at):
				continue
			var i := WorldMap.index(at) # the same tile
			if sim.map.feature[i] in [WorldMap.Feature.TREE, WorldMap.Feature.BUSH, WorldMap.Feature.CROP]:
				sim.map.set_feature(i, WorldMap.Feature.NONE)
				sim.map.set_mark(i, 0)
	for q in sim.living() + sim.creatures.values():
		if q.cell.z == c.z and WorldMap.distance(q.cell, c) <= reach:
			Squads.hit(sim, q, BURN * sim.rng("miracles").randf_range(0.5, 1.0), "burn", "fire from nowhere caught their {part}")


## Spends what `key` costs and counts it.
static func _pay(sim: Sim, key: String) -> void:
	var cost := price(sim, key) # what it costs
	Worship.add(sim, -cost.faith, -cost.ichor)
	sim.state.miracles.cast[key] = sim.state.miracles.cast.get(key, 0) + 1


## The player's orders: {"do": "miracle", "miracle": key} with "person" and "force", or with "cells". `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "miracle":
		return false
	if order.has("person"):
		bless(sim, order.miracle, sim.people[order.person], order.get("force", false))
	elif not order.cells.is_empty():
		strike(sim, order.miracle, order.cells[0])
	return true


## The miracles that are pointed at a place, for the Orders group of commands.
static func tools(sim: Sim) -> Array:
	if Worship.shrines(sim).is_empty():
		return []
	var out: Array = [] # the tools
	for key in Data.more.miracles.own.miracles:
		var info: Dictionary = Data.more.miracles.own.miracles[key] # how it works
		if info.at == "place":
			out.append([info.name, {"do": "miracle", "miracle": key, "drag": ""}, "Costs %s. %s" % [price_words(sim, key), info.does]])
	return out


## Why the miracle `tool` can't be used on tile `c`, or "".
static func why_not(sim: Sim, tool: Dictionary, c: Vector3i) -> String:
	if tool.do != "miracle":
		return ""
	if not WorldMap.inside(c):
		return "Outside the map"
	if tool.miracle == "quicken" and _plants(sim, c, Data.more.miracles.own.miracles.quicken.reach).is_empty():
		return "Nothing here is growing"
	return why(sim, tool.miracle, c)


## Drops miracles that have run out, finds bright plants that were picked, and lets the Mark work on bodies and minds.
static func update(sim: Sim) -> void:
	var state: Dictionary = sim.state.miracles # shorthand
	state.areas = state.areas.filter(func(area: Dictionary) -> bool: return sim.tick < area.until)
	for i in state.bright.keys():
		# shortcut: a plant killed by frost counts as picked; tell them apart if marks from food that never was come up.
		if sim.map.growth[i] < 1.0:
			state.bright.erase(i)
			state.meals += int(sim.tune.crop_yield)
	var days := Sim.SLOW / sim.day_ticks() # share of a day since the last update
	for p in sim.living():
		var now := level(p) # how far gone they are
		if now == 0:
			continue
		for w in p.wounds:
			if not w.bad:
				w.size -= sim.tune.heal_per_day * days * LEVEL_HEALS * now
		if not p.illness.is_empty():
			p.illness.fight += Data.more.body.own.illness[p.illness.kind].fights * days * LEVEL_HEALS * now
		if now == 3:
			p.mood = maxf(p.mood, BOUND_MOOD)


## Plants grow faster in the god's rain. `i` is the index of a tile.
static func grows(sim: Sim, i: int) -> float:
	return RAIN_GROWS if not sim.state.miracles.areas.is_empty() and under(sim, "rain", WorldMap.cell_of(i)) else 1.0


## Each morning everyone has eaten some of the bright food while it lasts, and the bonds of those far gone fade.
static func dawn(sim: Sim) -> void:
	for p in sim.living():
		if sim.state.miracles.meals > 0:
			sim.state.miracles.meals -= 1
			gain(sim, p, 1.0)
		if level(p) >= 2:
			for id in p.opinion:
				p.opinion[id] = int(p.opinion[id] * (1.0 - BONDS_FADE * (level(p) - 1)))


## People who fear the god are uneasy near it, and those far gone hardly feel pain.
static func mood(sim: Sim, p: Person) -> Array:
	var out: Array = [] # the reasons
	if sim.god and p.more.get("miracles", {}).get("fears", false) and sim.god.cell.z == p.cell.z and WorldMap.distance(sim.god.cell, p.cell) < FEAR_REACH:
		out.append(["Afraid of %s" % sim.god.name, -8.0])
	if level(p) >= 2 and not p.wounds.is_empty():
		out.append(["The pain seems far away", minf(25.0, Body.pain(p) * 30.0) * 0.8])
	return out


## The Mark of `p` and what it did, for the Health tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab == "health" and (mark(p) > 0.0 or not Worship.shrines(sim).is_empty()):
		var now: Dictionary = Data.more.miracles.own.levels[level(p)] # their level
		out.append(["Mark %d, %s: %s" % [int(mark(p)), now.name, now.note], "quiet" if level(p) == 0 else "bad"])
		for lost in touched(p).lost:
			out.append(["The Mark took %s" % lost, "bad"])
	if tab == "thoughts" and touched(p).fears:
		out.append(["Afraid of %s" % (sim.god.name if sim.god else "the egg"), "bad"])
	for key in _wanted(sim, p, tab):
		var no := why(sim, key, p.cell) # why it can't be done now
		if no:
			out.append([no, "quiet"])
	return out


## The miracles that could help `p` and belong to `tab` of their card. Dream is offered to anyone, so only once it can be paid for.
static func _wanted(sim: Sim, p: Person, tab: String) -> Array:
	if Worship.shrines(sim).is_empty():
		return []
	return Data.more.miracles.own.miracles.keys().filter(func(key: String) -> bool:
		var info: Dictionary = Data.more.miracles.own.miracles[key] # how it works
		return info.at == "person" and info.tab == tab and needs(p, key) and (key != "dream" or why(sim, key, p.cell) == ""))


## A button for each miracle that could help `p`, with its price and what it risks. `tab` is the open tab of their card.
static func person_buttons(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the buttons
	for key in _wanted(sim, p, tab):
		if why(sim, key, p.cell):
			continue
		var info: Dictionary = Data.more.miracles.own.miracles[key] # how it works
		var hint: String = "Costs %s and leaves %d Mark for good. %s" % [price_words(sim, key), roundi(info.mark * sim.tune.miracle_mark), info.does] # what it does and risks
		if level_at(minf(TOP, mark(p) + info.mark * sim.tune.miracle_mark)) > level(p):
			hint += "\nThis takes them to a new level of the Mark, and one of these from them: %s." % ", ".join(at_risk(sim, p).map(func(one: Dictionary) -> String: return one.text))
		if refuses(p):
			hint += "\n%s refuses. Doing it anyway is a wrong they will remember." % p.name
		out.append([info.name + (" anyway" if refuses(p) else ""), {"do": "miracle", "miracle": key, "person": p.id, "force": refuses(p)}, hint])
	return out
