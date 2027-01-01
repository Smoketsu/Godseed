extends RefCounted
## The Crafting page of the Village window: standing orders, what each thing takes, and who has gear.

## Name on the page's button.
const TITLE := "Crafting"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "What people keep in store: say how many, and they make more when there are fewer."


## Whether the page is listed for a new player yet: once there is a workbench, or on the third day, so that it says one is missing. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "workbench") or Ruins.lived(sim) >= 2


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	if not has(sim, "workbench"):
		return ["No workbench", false]
	var short := Craft.makeable(sim).filter(func(kind: String) -> bool: return sim.stock(kind) < Craft.keep(sim, kind)).size() # kinds there are too few of
	return ["%d to make" % short if short else "", false]


## True if `sim` has a finished building of `kind`.
static func has(sim: Sim, kind: String) -> bool:
	return sim.buildings.values().any(func(b: Building) -> bool: return b.kind == kind and b.built)


## Where `kind` comes from, in words: its materials, the bench it needs and whether there is one in `sim`.
static func source(sim: Sim, kind: String) -> String:
	if kind == "hide":
		return "Hunting. Hunters need a spear"
	if Data.items[kind].has("wild"):
		return "Fetched when something needs it. " + ("Beside water" if kind == "clay" else "Wild, or from a herb field")
	var sets := [Data.items[kind].get("make", {}), Data.items[kind].get("or", {})].filter(func(set: Dictionary) -> bool: return not set.is_empty()) # sets of materials
	var words := " or ".join(sets.map(func(set: Dictionary) -> String: return " and ".join(set.keys().map(func(material: String) -> String: return "%d %s" % [set[material], Data.items[material].name])))) # in words
	var bench := Craft.place(kind) # where it is made
	return words + ("" if has(sim, bench) or bench == "workbench" else ". Needs a %s" % Data.buildings[bench].name.to_lower())


## Fills `box` with the page about `sim`. `send` gives an order.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	Look.label(box, "Say how many of each to keep in store. People with the Craft job make them at a workbench, kiln, forge or herb bench, and everyone picks up a weapon and a coat by themselves.", Art.SLATE, 13, 620)
	if not has(sim, "workbench"):
		Look.label(box, "There is no workbench yet. It is under Build.", Art.EMBER, 14)
	var grid := GridContainer.new() # one row for each kind
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for title in ["", "Item", "Keep", "In store", "Made from"]:
		Look.label(grid, title, Art.GOLD, 13)
	for kind in Craft.makeable(sim):
		var picture := TextureRect.new() # its picture
		picture.texture = Art.icon(Art.item_place(kind))
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		grid.add_child(picture)
		var name := Look.label(grid, Data.items[kind].name.capitalize(), Art.BONE, 14) # what it is
		name.tooltip_text = Data.items[kind].meaning
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		var count := SpinBox.new() # how many to keep
		count.max_value = 99
		count.value = Craft.keep(sim, kind)
		count.value_changed.connect(func(value: float) -> void: send.call({"do": "keep", "kind": kind, "count": int(value)}))
		grid.add_child(count)
		Look.label(grid, str(sim.stock(kind)), Art.LEAF if sim.stock(kind) >= Craft.keep(sim, kind) else Art.EMBER, 14)
		Look.label(grid, source(sim, kind), Art.SLATE, 13)
	if Research.knows(sim, "forging") and not Research.knows(sim, "smithing"):
		Look.label(box, "Forged spears need a forge now. Study smithing for one.", Art.SLATE, 13, 620)
	for slot in Data.more.craft.own.slots:
		var without := sim.living().filter(func(p: Person) -> bool: return not p.gear.has(slot)).map(func(p: Person) -> String: return p.name) # who has none
		Look.label(box, "Everyone has a %s." % slot if without.is_empty() else "Without a %s: %s" % [slot, ", ".join(without)], Art.LEAF if without.is_empty() else Art.BONE, 13, 620)
