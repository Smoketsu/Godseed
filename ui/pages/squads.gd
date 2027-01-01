extends RefCounted
## The Squads page of the Village window: who fights in which squad, with what, and how well.

## Name on the page's button.
const TITLE := "Squads"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Beyond"
## What the page is for, in one line.
const ABOUT := "Who fights, with what and beside whom. Call a squad up under Orders."


## Whether the page is listed for a new player yet: once there is something to fight or to fight with. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON * 2 or sim.state.squads.howled or sim.living().any(func(p: Person) -> bool: return p.gear.has("weapon")) or not Squads.enemies(sim).is_empty()


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	if not Squads.enemies(sim).is_empty():
		return ["Enemies here", true]
	var up := sim.living().filter(func(p: Person) -> bool: return p.drafted).size() # how many are called up
	return ["%d called up" % up if up else "", false]


## Fills `box` with the page about `sim`. `send` gives an order.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	Look.label(box, "Put people in a squad, then send it under Orders (O): click a tile to go there, or an enemy to attack it. Space pauses the game. People nobody calls up fight back if they are armed, and get indoors if not.", Art.SLATE, 13, 620)
	var row := HFlowContainer.new() # calling whole squads
	row.custom_minimum_size.x = 640
	box.add_child(row)
	for k in range(1, Squads.COUNT + 1):
		var up := Squads.members(sim, k).any(func(p: Person) -> bool: return p.drafted) # whether it is called up
		var call_up := Look.button(row, "Stand down squad %d" % k if up else "Call up squad %d" % k, func() -> void: send.call({"do": "draft", "squad": k, "on": not up}), "People who are called up do no other work") # its button
		call_up.disabled = Squads.members(sim, k).is_empty()
		if Squads.members(sim, k).any(Squads.sent):
			Look.button(row, "Cancel squad %d's order" % k, func() -> void: send.call({"do": "cancel_order", "squad": k}), Squads.CANCEL)
	var grid := GridContainer.new() # one row for each person
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 18)
	box.add_child(grid)
	for title in ["Name", "Fighting", "Weapon", "Coat", "Health", "Squad"]:
		Look.label(grid, title, Art.GOLD, 13)
	for p in sim.living().filter(func(q: Person) -> bool: return q.age_years >= Squads.ADULT):
		Look.label(grid, p.name, Art.GOLD if p.drafted else Art.BONE, 14)
		Look.label(grid, str(int(Skills.level(p, "fighting"))), Art.BONE, 14)
		for slot in Data.more.craft.own.slots:
			Look.label(grid, Data.items[p.gear[slot].kind].one.capitalize() if p.gear.has(slot) else "None", Art.BONE if p.gear.has(slot) else Art.EMBER, 14)
		Look.bar(grid, p.condition, Look.health_colour(p.condition), 70)
		var choose := OptionButton.new() # which squad
		choose.add_item("None")
		for k in range(1, Squads.COUNT + 1):
			choose.add_item("Squad %d" % k)
		choose.selected = p.squad
		choose.item_selected.connect(func(k: int) -> void: send.call({"do": "squad", "person": p.id, "squad": k}))
		grid.add_child(choose)
