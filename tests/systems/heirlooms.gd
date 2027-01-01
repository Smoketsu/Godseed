extends RefCounted
## Tests of heirlooms. `t` is the test runner.


## A village of `count` adults in which the first person owns a named spear. Returns [game, owner, ID of the spear].
func _village(t: SceneTree, count: int) -> Array:
	var sim: Sim = t.flat(count) # the game
	sim.creatures.clear()
	sim.tune.wolves = 0.0
	sim.tune.raids = 0.0
	sim.drop("meal", 60, t.at(3, 3))
	for p in sim.living():
		p.age_years = 30
		p.kin = {}
		p.opinion = {}
	var owner: Person = t.first(sim) # whose it is
	var id := Heirlooms.name_it(sim, "spear", "raid", {"owner": owner.name}, 0, owner.id, "For the test") # the spear
	owner.gear.weapon = {"kind": "spear", "wear": 0.0, "heirloom": id}
	return [sim, owner, id]


## A masterwork gets a name and a story from its maker, and its maker fetches it.
func test_a_masterwork_gets_a_name(t: SceneTree) -> void:
	var sim: Sim = t.flat(1) # one maker
	sim.creatures.clear()
	var p: Person = t.first(sim) # them
	p.age_years = 40
	p.skills.crafting.level = 20.0
	sim.tune.masterworks = 100.0
	for load in [["wood", 20], ["stone", 5], ["meal", 10]]:
		sim.drop(load[0], load[1], t.at(3, 3))
	sim.finish_building(sim._add_building("workbench", t.at(6, 3)), p)
	sim.command({"do": "keep", "kind": "spear", "count": 1})
	t.check(t.until(sim, 3000, func() -> bool: return p.gear.has("weapon") and p.gear.weapon.has("heirloom")), "no named spear in hand; list %s" % sim.state.heirlooms.list)
	var one: Dictionary = Heirlooms.list(sim).values()[0] # its entry
	t.check(one.maker == p.id and one.quality == 4 and "{" not in one.name + one.story[0][1] and p.name in one.story[0][1], "%s: %s" % [one.name, one.story])
	var lines := Heirlooms.person_lines(sim, p, "gear") # what the card says
	t.check(lines[0][0] == one.name and lines.size() >= 2, "the card says %s" % [lines])


## After its owner dies it goes to their partner, then to a child, and two children may fall out over it.
func test_it_passes_on(t: SceneTree) -> void:
	var made := _village(t, 4) # [game, owner, ID]
	var sim: Sim = made[0] # the game
	var owner: Person = made[1] # who has it first
	var others := sim.living().filter(func(p: Person) -> bool: return p != owner) # the rest
	Families.join(sim, owner, others[0])
	for child in [others[1], others[2]]:
		owner.kin[child.id] = "parent"
		others[0].kin[child.id] = "parent"
	others[1].kin[others[2].id] = "sibling"
	others[2].kin[others[1].id] = "sibling"
	others[1].age_years = 20
	others[2].age_years = 18
	others[2].opinion[others[1].id] = -30
	var one: Dictionary = Heirlooms.list(sim)[made[2]] # its entry
	sim._die(owner, "old age")
	sim.note("wake", others[0], owner)
	t.check(one.owner == others[0].id and one.owners.size() == 2, "it went to %d" % one.owner)
	t.check(t.until(sim, 1500, func() -> bool: return others[0].gear.get("weapon", {}).get("heirloom", 0) == made[2]), "the new owner never took it up")
	for k in 40: # until chance makes a feud of it
		one.owner = others[0].id
		one.owners = [owner.id, others[0].id]
		Heirlooms._pass(sim, made[2])
	t.check(one.owner == others[1].id, "it didn't go to the elder child")
	t.check(sim.state.feuds.list.size() == 1 and sim.state.feuds.list[0].a == [others[2].id], "feuds: %s" % [sim.state.feuds.list])


## Worn out, it doesn't break, nobody else takes it, and someone skilled mends it.
func test_it_is_mended(t: SceneTree) -> void:
	var made := _village(t, 2) # [game, owner, ID]
	var sim: Sim = made[0] # the game
	var smith: Person = sim.living()[1] # who mends it
	made[1].skills.crafting.level = 0.0
	smith.skills.crafting.level = 5.0
	Craft.wear(sim, made[1], "weapon", 5.0)
	t.check(not made[1].gear.has("weapon") and sim.stock("spear") == 1, "it broke")
	sim.finish_building(sim._add_building("workbench", t.at(6, 3)), smith)
	t.until(sim, 700, func() -> bool: return false)
	t.check(sim.stock("spear") == 1 and not smith.gear.has("weapon"), "someone took it, or a beginner mended it")
	smith.skills.crafting.level = 15.0
	t.check(t.until(sim, 3000, func() -> bool: return made[1].gear.get("weapon", {}).get("wear", 1.0) == 0.0), "it was never mended and given back")


## Raiders carry it off; the settlement that has it sells it, a party can go after it, and it comes home once.
func test_it_is_taken_and_comes_home(t: SceneTree) -> void:
	for way in ["buy", "party", "robbed"]:
		var made := _village(t, 5) # [game, owner, ID]
		var sim: Sim = made[0] # the game
		var one: Dictionary = Heirlooms.list(sim)[made[2]] # its entry
		var key := Heirlooms._key(one, made[2]) # as goods
		made[1].gear = {}
		Heirlooms.taken(sim, made[2], "husbandry")
		t.check(one.place == "husbandry" and Trade.goods(sim, "husbandry", false).get(key, 0) == 1 and Expeditions.places(sim).has("lost_%d" % made[2]), "nobody has it")
		Heirlooms.new_day(sim)
		if way == "party":
			sim.state.expeditions.trip = {"place": "lost_%d" % made[2], "people": [sim.living()[1].id, sim.living()[2].id], "back": sim.day, "asks": 0, "meet": "guarded", "chosen": 0, "items": {}, "study": 0.0, "hurt": [], "recruits": 0, "hungry": false, "said": "", "keeps": 1.0}
			Expeditions._return(sim)
		else:
			sim.state.trade.stock.husbandry[key] = 0
			Heirlooms.fetched(sim, made[2])
			sim.state.trade.caravan = {"to": "husbandry", "people": [sim.living()[1].id], "back": sim.day, "buy": {key: 1}, "risk": 1.0 if way == "robbed" else 0.0}
			Trade._return(sim)
		t.check(not Trade.goods(sim, "husbandry", false).has(key) and not Expeditions.places(sim).has("lost_%d" % made[2]), "%s: they still have it" % way)
		t.check(one.place == ("gone" if way == "robbed" else "") and sim.stock("spear") == (0 if way == "robbed" else 1), "%s: it is at '%s', %d in store" % [way, one.place, sim.stock("spear")])


## A party that went after it comes home, even if it was bought back while they were away.
func test_a_party_comes_home_without_it(t: SceneTree) -> void:
	var made := _village(t, 5) # [game, owner, ID]
	var sim: Sim = made[0] # the game
	var place := "lost_%d" % made[2] # where they look for it
	made[1].gear = {}
	Heirlooms.taken(sim, made[2], "husbandry")
	sim.state.expeditions.trip = {"place": place, "people": [sim.living()[1].id, sim.living()[2].id], "back": sim.day, "asks": 0, "meet": "guarded", "chosen": 0, "items": {}, "study": 0.0, "hurt": [], "recruits": 0, "hungry": false, "said": "", "keeps": 1.0}
	for id in sim.state.expeditions.trip.people:
		sim.go_away(sim.people[id])
	Factions.bring(sim, Heirlooms._key(Heirlooms.list(sim)[made[2]], made[2]), 1, sim.doorstep())
	Expeditions.new_day(sim)
	t.check(sim.living().size() == 5 and sim.state.expeditions.trip.is_empty(), "they never came home")
	t.check(sim.stock("spear") == 1 and not Expeditions.places(sim).has(place), "%d in store, and the camp is still there" % sim.stock("spear"))


## Kept in the store it can be sold for a good price, and that hurts its owner.
func test_selling_it_hurts(t: SceneTree) -> void:
	var made := _village(t, 2) # [game, owner, ID]
	var sim: Sim = made[0] # the game
	var owner: Person = made[1] # whose it is
	sim.command({"do": "heirloom", "id": made[2], "kept": true})
	t.until(sim, 600, func() -> bool: return false)
	t.check(not owner.gear.has("weapon") and sim.stock("spear") == 1, "it didn't stay in the store")
	var key := Quality.key("spear", {"heirloom": made[2]}) # as goods
	t.check(Factions.spare(sim, key) == 1 and Factions.worth(key) > 2.0 * Factions.worth("spear") and Trade.payment(sim, "oath", 500.0).get(key, 0) == 0, "it can't be sold, or is offered unasked")
	Factions.take(sim, key, 1)
	Heirlooms.sold(sim, made[2], "oath")
	t.check(owner.memories.any(func(m: Dictionary) -> bool: return m.key == "sold" and m.value < -10.0), "nobody minds")


## A coat worn through the first winter gets a name, and an older save opens without any.
func test_the_first_winter_names_a_coat(t: SceneTree) -> void:
	var sim: Sim = t.flat(2) # the game
	for p in sim.living():
		p.gear.coat = {"kind": "coat", "wear": 0.1}
	sim.day = 15
	Heirlooms.new_day(sim)
	sim.day = 20
	Heirlooms.new_day(sim)
	t.check(sim.living().filter(func(p: Person) -> bool: return p.gear.coat.has("heirloom")).size() == 1, "not one coat got a name")
	var data := sim.snapshot() # a save
	data.state.erase("heirlooms")
	data.state.erase("quality")
	t.check(Heirlooms.list(Sim.restore(data)).is_empty(), "an old save has heirlooms")
