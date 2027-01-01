class_name Heirlooms
extends RefCounted
## Weapons and coats with a name and a history. One comes from a masterwork, from the weapon that ended a raid, or from a coat worn through the first winter.
## Name and story are put together from what happened, with the parts in data/more/heirlooms.json. An heirloom never breaks: worn out, it hangs in the store
## until someone skilled mends it. After its owner's wake it passes to their partner, a child or their closest friend. Raiders may take it, and it can be
## bought back or fetched back.
##
## sim.state.heirlooms holds
##   next    ID the next one gets
##   list    ID -> what it is:
##             kind    the item         name   what people call it
##             maker   person ID, 0 if nobody knows
##             quality its grade, as in Quality
##             owner   person ID, 0 while it waits for a new one
##             owners  everyone who has owned it, person IDs in order
##             story   [day, words] for each thing that happened to it, oldest first
##             place   "" while it is in the village, else the faction that has it, "road" with a caravan, or "gone"
##             heir    who its old owner wants to have it, as a person ID; only once they have said so
##             kept    true while the player keeps it in the store
##   winter  person IDs of the founders who had a coat when the first winter began
## The thing itself carries its ID in its mark; see Quality.
## In every function here `sim` is the game, `p` is a person, `id` an heirloom and `one` its entry in the list.

## Skill in crafting needed to mend one. Unit: levels.
const MENDS := 9.0
## What carrying one does for a mood. Unit: mood points.
const PROUD := 4.0
## What selling one does to its owner's mood, and to those who are fond of them. Unit: mood points.
const SOLD := [-14.0, -5.0]
## How long that lasts. Unit: days.
const HURTS := 5.0
## Chance that two people with an equal claim fall out over it, if they aren't friends. Unit: share.
const QUARREL := 0.35
## Opinion from which people don't. Unit: opinion points.
const FRIENDS := 20
## Days after a death without a wake until it passes on anyway. Unit: days.
const WAITS := 3
## Most lines a story keeps, besides its first. Unit: lines.
const LINES := 9
## How much dearer an heirloom is than another thing as good. Unit: multiplier.
const DEAR := 2.5


## There are none yet.
static func start(_sim: Sim) -> Dictionary:
	return {"next": 1, "list": {}, "winter": []}


## Every heirloom, ID -> entry.
static func list(sim: Sim) -> Dictionary:
	return sim.state.heirlooms.list


## Names a thing of `kind` for the first time and returns its ID. `why` is a key of "names", `words` fill its name, `maker` and `owner` are person IDs and `told` begins its story.
static func name_it(sim: Sim, kind: String, why: String, words: Dictionary, maker: int, owner: int, told: String) -> int:
	var own: Dictionary = Data.more.heirlooms.own # the parts
	var state: Dictionary = sim.state.heirlooms # shorthand
	var stream := sim.rng("heirlooms") # random numbers for heirlooms
	var all: Dictionary = words.merged({"thing": own.things[kind], "season": Sim.SEASONS[sim.season()].capitalize()}) # everything a name may hold
	var used: Array = list(sim).values().map(func(one: Dictionary) -> String: return one.name) # names there are
	var name := "" # its name
	for attempt in 8:
		name = own.names[why][stream.randi() % own.names[why].size()].format(all)
		if name not in used:
			break
	var id: int = state.next # its ID
	state.next += 1
	state.list[id] = {"kind": kind, "name": name, "maker": maker, "owner": owner, "owners": [owner], "story": [[sim.day, told]], "place": "", "kept": false, "quality": 1}
	return id


## `p` has made a masterwork of `kind`: it gets a name from what was on their mind. Returns its ID.
static func crafted(sim: Sim, p: Person, kind: String) -> int:
	var mind := _mind(sim, p) # [name part, words]
	var heir := p if _free(sim, p, Data.items[kind].slot) else _heir(sim, p, Data.items[kind].slot, false) # who gets it: its maker, unless they have one
	var id := name_it(sim, kind, "mind", {"maker": p.name, "mind": mind[0]}, p.id, heir.id if heir else p.id, "%s made it, %s" % [p.name, mind[1]]) # the new one
	var one: Dictionary = list(sim)[id] # its entry
	one.quality = 4
	sim.note("heirloom", p, null, "%s made %s, %s." % [p.name, one.name, mind[1]])
	if heir and heir != p:
		tell(sim, id, "%s gave it to %s" % [p.name, heir.name])
	return id


## Adds an heirloom from an earlier game, `one`, to the list of this one, far from home and without an owner. Returns its ID.
static func adopt(sim: Sim, one: Dictionary) -> int:
	var id: int = sim.state.heirlooms.next # its ID
	sim.state.heirlooms.next += 1
	list(sim)[id] = {"kind": one.kind, "name": one.name, "maker": 0, "owner": 0, "owners": [], "story": one.story.duplicate(true), "place": "road", "kept": false, "quality": one.quality}
	return id


## What is on the mind of `p`, as [a word or two for a name, how to say it].
static func _mind(sim: Sim, p: Person) -> Array:
	var minds: Dictionary = Data.more.heirlooms.own.minds # the parts
	var out: Array = [] # what might be, most pressing first
	var memories := p.memories.duplicate() # theirs, strongest first
	memories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.value) > absf(b.value))
	for m in memories:
		if m.key.begins_with("grief") and sim.people.has(int(m.key.trim_prefix("grief"))):
			out.append([minds.grief[0], minds.grief[1].format({"lost": sim.people[int(m.key.trim_prefix("grief"))].name})])
		else:
			var key: String = {"song": "song", "tale": "tale", "freezing": "cold", "coldbed": "cold", "dark": "dark", "forced": "dark", "ate_dead": "dark"}.get(m.key, "") # the part that fits
			if key:
				out.append(minds[key])
	var love := Families.partner(sim, p) # who they are with
	if love and maxi(Families.mine(p).due, Families.mine(love).due) > 0:
		out.push_front(minds.child)
	for feud in sim.state.feuds.list:
		if p.id in feud.a or p.id in feud.b:
			out.append([minds.feud[0], minds.feud[1].format({"foe": sim.people[feud.b[0] if p.id in feud.a else feud.a[0]].name})])
	if love:
		out.append([minds.love[0], minds.love[1].format({"love": love.name})])
	if sim.god and p.god_opinion > 30:
		out.append([minds.god[0], minds.god[1].format({"god": sim.god.name})])
	if out.is_empty():
		return minds["happy" if p.mood > 75.0 else ("low" if p.mood < 35.0 else "calm")]
	return out[sim.rng("heirlooms").randi() % mini(3, out.size())]


## Adds `words` to the story of `id`. The first line always stays.
static func tell(sim: Sim, id: int, words: String) -> void:
	var one: Dictionary = list(sim)[id] # its entry
	one.story.append([sim.day, words])
	if one.story.size() > LINES + 1:
		one.story.remove_at(1)


## A raid by `group` was beaten. Whoever struck the last blow may have done it with something that deserves a name.
static func raid_beaten(sim: Sim, group: Dictionary) -> void:
	var p: Person = sim.people.get(group.get("by", 0)) # who struck it
	if p == null or not p.alive or not p.gear.has("weapon"):
		return
	var arm: Dictionary = p.gear.weapon # what with
	var words := "%s ended a raid of %d with it" % [p.name, group.size] # for its story
	if arm.has("heirloom"):
		tell(sim, arm.heirloom, words)
	elif _free(sim, p, "weapon") and sim.rng("heirlooms").randf() < sim.tune.deeds_named:
		arm.heirloom = name_it(sim, arm.kind, "raid", {"owner": p.name}, 0, p.id, words)
		list(sim)[arm.heirloom].quality = Quality.grade(arm)
		sim.note("heirloom", p, null, "%s ended the raid, and people call the %s %s now." % [p.name, Data.items[arm.kind].one, list(sim)[arm.heirloom].name])


## True if `p` owns no heirloom for `slot`.
static func _free(sim: Sim, p: Person, slot: String) -> bool:
	return not list(sim).values().any(func(one: Dictionary) -> bool: return one.owner == p.id and Data.items[one.kind].slot == slot and one.place == "")


## Who has a claim to what `p` owned, as [rank, person], best first: 0 their partner, 1 their children, eldest first, 2 whoever they liked best. Those with an heirloom for `slot` have enough.
static func _claims(sim: Sim, p: Person, slot: String) -> Array:
	var out: Array = [] # the claims
	var love := Families.partner(sim, p) # their partner
	if love:
		out.append([0, love])
	var near := sim.residents().filter(func(q: Person) -> bool: return q != p and q != love) # everyone else
	var children := near.filter(func(q: Person) -> bool: return p.kin.get(q.id, "") == "parent") # theirs
	children.sort_custom(func(a: Person, b: Person) -> bool: return a.age_years > b.age_years or (a.age_years == b.age_years and a.id < b.id))
	var friends := near.filter(func(q: Person) -> bool: return q not in children and q.age_years >= Squads.ADULT) # the rest who could
	friends.sort_custom(func(a: Person, b: Person) -> bool: return p.opinion.get(a.id, 0) > p.opinion.get(b.id, 0) or (p.opinion.get(a.id, 0) == p.opinion.get(b.id, 0) and a.id < b.id))
	out.append_array(children.map(func(q: Person) -> Array: return [1, q]))
	out.append_array(friends.map(func(q: Person) -> Array: return [2, q]))
	return out.filter(func(claim: Array) -> bool: return _free(sim, claim[1], slot))


## Who gets what `p` had for `slot`, or null if nobody can. With `quarrels`, someone with an equal claim may begin a feud over it.
static func _heir(sim: Sim, p: Person, slot: String, quarrels: bool) -> Person:
	var claims := _claims(sim, p, slot) # who might
	if claims.is_empty():
		return null
	var heir: Person = claims[0][1] # who does
	if quarrels and claims.size() > 1 and claims[0][0] == claims[1][0] and (claims[0][0] == 1 or p.opinion.get(heir.id, 0) == p.opinion.get(claims[1][1].id, 0)):
		var other: Person = claims[1][1] # who has as good a claim
		if other.age_years >= Squads.ADULT and other.opinion.get(heir.id, 0) < FRIENDS and sim.rng("heirlooms").randf() < QUARREL:
			Feuds.begin(sim, other, heir, "%s's things" % p.name, true)
	return heir


## Whom the owner of `one` wants to have it, or null if they haven't said, or that person can't have it any more.
static func named(sim: Sim, one: Dictionary) -> Person:
	var p: Person = sim.people.get(one.get("heir", 0)) # who was named
	return p if p and p.alive and not p.gone and _free(sim, p, Data.items[one.kind].slot) else null


## The heirloom `id` passes on from its last owner.
static func _pass(sim: Sim, id: int) -> void:
	var one: Dictionary = list(sim)[id] # its entry
	var last: Person = sim.people.get(one.owners[-1]) if not one.owners.is_empty() else null # who had it
	var heir := named(sim, one) # who gets it
	if heir == null and last:
		heir = _heir(sim, last, Data.items[one.kind].slot, true)
	elif heir == null:
		for p in Government.adults(sim): # it came from another village, so it is anyone's
			if heir == null and _free(sim, p, Data.items[one.kind].slot):
				heir = p
	one.erase("heir")
	one.owner = heir.id if heir else 0
	if heir:
		one.owners.append(heir.id)
		tell(sim, id, "It came to %s when %s %s" % [heir.name, last.name, "was gone" if last.alive else "died"] if last else "%s found it in the ruins" % heir.name)
		sim.note("heirloom_passed", heir, null, one.name)


## Where every heirloom in the village is, ID -> true.
static func _here(sim: Sim) -> Dictionary:
	var out := {} # those found
	for item in sim.items.values():
		if item.mark.has("heirloom"):
			out[item.mark.heirloom] = true
	for p in sim.residents():
		for slot in p.gear:
			if p.gear[slot].has("heirloom"):
				out[p.gear[slot].heirloom] = true
		if p.carry_count > 0 and p.carry_mark.has("heirloom"):
			out[p.carry_mark.heirloom] = true
	for c in sim.creatures.values():
		if c.more.has("loot") and c.more.loot.get("mark", {}).has("heirloom"):
			out[c.more.loot.mark.heirloom] = true
	return out


## What the dead owned waits for the wake, but not for ever; a coat from the first winter gets its name; and what can't be found any more is gone.
static func new_day(sim: Sim) -> void:
	var state: Dictionary = sim.state.heirlooms # shorthand
	if sim.day == Sim.DAYS_PER_SEASON * 3:
		state.winter = sim.living().filter(func(p: Person) -> bool: return p.gear.has("coat")).map(func(p: Person) -> int: return p.id)
	elif sim.day == Sim.DAYS_PER_YEAR:
		var wore: Array = state.winter.filter(func(id: int) -> bool: return sim.people[id].here() and sim.people[id].gear.has("coat") and not sim.people[id].gear.coat.has("heirloom")) # who still has theirs
		if not wore.is_empty():
			var p: Person = sim.people[wore[sim.rng("heirlooms").randi() % wore.size()]] # one of them
			var id := name_it(sim, p.gear.coat.kind, "winter", {"owner": p.name}, 0, p.id, "%s wore it through the first winter. %d people saw the spring" % [p.name, sim.living().size()]) # the coat
			p.gear.coat.heirloom = id
			list(sim)[id].quality = Quality.grade(p.gear.coat)
			sim.note("heirloom", p, null, "%s's coat made it through the first winter, and people call it %s now." % [p.name, list(sim)[id].name])
	if list(sim).is_empty():
		return
	var here := _here(sim) # those in the village
	for id in list(sim):
		var one: Dictionary = list(sim)[id] # one of them
		if one.place != "":
			continue
		var owner: Person = sim.people.get(one.owner) # whose it is
		if not here.has(id):
			one.place = "gone"
			tell(sim, id, "%s left, and took it along" % owner.name if owner and owner.gone else "Nobody knows where it went")
			sim.note("heirloom_lost", null, null, "%s is gone." % one.name)
		elif one.owner == 0 or (owner and not owner.alive and not sim.events.any(func(event: Dictionary) -> bool: return event.kind == "death" and event.who == owner.id and sim.day - event.day < WAITS)):
			_pass(sim, id)


## At a wake the things of the dead pass on, and who is struck down before an enemy lets go of theirs. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if not sim.state.has("heirlooms"):
		return
	if event.kind == "wake":
		for id in list(sim):
			if list(sim)[id].owner == event.whom and list(sim)[id].place == "":
				_pass(sim, id)
	elif event.kind == "fell" and sim.people.has(event.who) and Squads.threat(sim, event.cell, Squads.NOTICE):
		var p: Person = sim.people[event.who] # who fell
		for slot in p.gear.keys():
			if p.gear[slot].has("heirloom"):
				Craft.leave(sim, p, p.gear[slot])
				p.gear.erase(slot)


## Heirloom `id` was carried off by raiders of faction `from`, "" for people with nothing to lose, who sell it to someone.
static func taken(sim: Sim, id: int, from: String) -> void:
	var keys: Array = Trade.list().keys() # who may have it
	var holder: String = from if from else keys[sim.rng("heirlooms").randi() % keys.size()] # who does
	_leaves(sim, id, holder)
	tell(sim, id, "Raiders took it")
	sim.note("heirloom_lost", null, null, "The raiders took %s. It is with %s now." % [list(sim)[id].name, Factions.list()[holder].name])


## The village sold heirloom `id` to faction `to`. It hurts whoever it belonged to, and those who are fond of them.
static func sold(sim: Sim, id: int, to: String) -> void:
	var one: Dictionary = list(sim)[id] # its entry
	_leaves(sim, id, to)
	tell(sim, id, "It was sold to %s" % Factions.list()[to].name)
	sim.note("heirloom_lost", null, null, "%s was sold to %s." % [one.name, Factions.list()[to].name])
	for p in sim.residents():
		if p.id == one.owner or p.opinion.get(one.owner, 0) > FRIENDS:
			p.remember("sold", "They sold %s" % one.name, SOLD[0 if p.id == one.owner else 1], sim.tick + sim.ticks(HURTS))


## Heirloom `id` is with faction `holder` from now on: they sell it, and the village knows where it is kept.
static func _leaves(sim: Sim, id: int, holder: String) -> void:
	var one: Dictionary = list(sim)[id] # its entry
	var key := _key(one, id) # as goods
	one.place = holder
	one.kept = false
	sim.state.trade.stock[holder][key] = 1
	var place := "lost_%d" % id # as a place for a party
	var far: float = Trade.list()[holder].days # how far off they live
	sim.state.country.get_or_add("found", {})[place] = {"kind": "lost", "name": "the camp that kept %s" % one.name, "sign": "the camp that keeps %s" % one.name, "text": "Someone here has %s, and knows whose it was." % one.name, "days": far, "finds": {key: 1}, "study": 0, "recruit": 0.0, "meets": ["guarded"], "left": 99}
	sim.state.country.spots[place] = Country._spot(sim.rng("heirlooms"), sim.state.country, [], far)


## Entry `one` with `id` as goods. Its grade is part of its entry, as the thing itself may be far away.
static func _key(one: Dictionary, id: int) -> String:
	return Quality.key(one.kind, Quality.marked(one.quality).merged({"heirloom": id}))


## Heirloom `id` has left the settlement that had it, with someone from the village. Nobody else can sell or find it there now.
static func fetched(sim: Sim, id: int) -> void:
	var one: Dictionary = list(sim)[id] # its entry
	for key in sim.state.trade.stock:
		sim.state.trade.stock[key].erase(_key(one, id))
	var place := "lost_%d" % id # where a party could have looked for it
	if sim.state.expeditions.trip.get("place", "") == place and sim.state.country.found.has(place): # a party is there: they find the camp empty, and it is forgotten once they are home
		sim.state.country.found[place].merge({"finds": {}, "left": 1}, true)
	else:
		sim.state.country.found.erase(place)
		sim.state.country.spots.erase(place)
	one.place = "road"


## Heirloom `id` is back in the village. It belongs to whoever had it, or passes on if they have died.
static func home(sim: Sim, id: int) -> void:
	fetched(sim, id)
	var one: Dictionary = list(sim)[id] # its entry
	one.place = ""
	tell(sim, id, "It came home")
	sim.note("heirloom_back", null, null, one.name)


## Heirloom `id` was lost on the road, for good.
static func strayed(sim: Sim, id: int) -> void:
	list(sim)[id].place = "gone"
	tell(sim, id, "Robbers took it on the road home")
	sim.note("heirloom_lost", null, null, "Robbers took %s on the road. Nobody knows where it is." % list(sim)[id].name)


## What people call the thing with `mark`, or "" if it isn't an heirloom.
static func called(sim: Sim, mark: Dictionary) -> String:
	return list(sim)[mark.heirloom].name if mark.has("heirloom") else ""


## True if stack `item`, an heirloom, is there for `p` to put on: it is theirs, isn't worn out, and the player doesn't keep it in the store.
static func meant_for(sim: Sim, p: Person, item: Item) -> bool:
	var one: Dictionary = list(sim)[item.mark.heirloom] # its entry
	return one.owner == p.id and not one.kept and item.fresh > 0.0


## Task: mend a worn-out heirloom at its bench, for someone skilled enough. Empty if there is none. `brain` plans it.
static func mend(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	if Skills.level(p, "crafting") < MENDS or list(sim).is_empty():
		return {}
	for id in sim.state.quality.gear:
		var item: Item = sim.items.get(id) # one thing in store
		if item == null or not item.mark.has("heirloom") or item.fresh > 0.0 or item.count <= item.reserved or not sim.can_get(p, item.cell):
			continue
		var bench := brain._nearest_building(sim, p, func(b: Building) -> bool: return b.kind == Craft.place(item.kind) and not b.removing and not sim.held.has("b%d" % b.id)) # where to work
		if bench:
			return Brain.task("craft", "Mending " + called(sim, item.mark), [["go", item.cell], ["take", item.id, 1], ["near", bench.cell], ["mend", bench.id]], ["b%d" % bench.id], [[item.id, 1]])
	return {}


## Step ["mend", bench ID]: makes the heirloom they carry as good as new. `_step` is the step.
static func do_mend(sim: Sim, p: Person, _step: Array) -> int:
	if p.carry_count <= 0 or not p.carry_mark.has("heirloom"):
		return Doer.FAILED
	if not sim._doer._work(sim, p, Data.items[p.carry_kind].work):
		return Doer.RUNNING
	p.carry_count = 0
	sim.drop(p.carry_kind, 1, p.cell, 1.0, 0, p.carry_mark)
	tell(sim, p.carry_mark.heirloom, "%s mended it" % p.name)
	sim.note("heirloom_mended", p, null, called(sim, p.carry_mark))
	return Doer.DONE


## The player's order {"do": "heirloom", "id": ID, "kept": bool}: hang it in the store, or let its owner have it. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "heirloom":
		return false
	if not list(sim).has(order.id):
		return true
	list(sim)[order.id].kept = order.kept
	for p in sim.living():
		for slot in p.gear.keys():
			if order.kept and p.gear[slot].get("heirloom", 0) == order.id:
				Craft.leave(sim, p, p.gear[slot])
				p.gear.erase(slot)
	return true


## Carrying one makes `p` a little prouder.
static func mood(sim: Sim, p: Person) -> Array:
	for slot in p.gear:
		if p.gear[slot].has("heirloom"):
			return [["Carries " + called(sim, p.gear[slot]), PROUD]]
	return []


## The heirlooms `p` owns: their names, their stories, and where those are that they don't carry. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab != "gear":
		return out
	for id in list(sim):
		var one: Dictionary = list(sim)[id] # one of them
		if one.owner != p.id:
			continue
		out.append([one.name, "title"])
		if one.place != "":
			out.append([{"gone": "Nobody knows where it is", "road": "On the way home"}.get(one.place, "With %s. Buy it back, or send a party for it" % Factions.list().get(one.place, {"name": ""}).name), "bad"])
		elif not p.gear.values().any(func(has: Dictionary) -> bool: return has.get("heirloom", 0) == id):
			out.append(["In the store" if one.kept else "Not with them now. Worn out, it waits for someone with crafting %d" % MENDS if sim.items.values().any(func(item: Item) -> bool: return item.mark.get("heirloom", 0) == id and item.fresh <= 0.0) else "Not with them now", "quiet"])
		for line in one.story:
			out.append(["%s: %s" % [Sim.date(line[0]), line[1]], "quiet"])
	return out


## Buttons on the Gear tab of `p` for each heirloom they own that is in the village. `tab` is the open tab.
static func person_buttons(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the buttons
	if tab == "gear":
		for id in list(sim):
			var one: Dictionary = list(sim)[id] # one of them
			if one.owner == p.id and one.place == "":
				out.append(["Let them have %s" % one.name if one.kept else "Keep %s in the store" % one.name, {"do": "heirloom", "id": id, "kept": not one.kept}, "Out of harm's way, where it can also be sold. Selling it would hurt them." if not one.kept else "They will fetch it."])
	return out
