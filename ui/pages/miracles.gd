extends RefCounted
## The Miracles page of the Village window: what each costs and does, and how much of the god is in each person.

## Name on the page's button.
const TITLE := "Miracles"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "What the god can do for a price, and how much of it is in each person."


## Whether the page is listed for a new player yet: once the egg has hatched, or there is a shrine. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.god != null or sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "shrine") or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## Nothing to say beside this page in the list.
static func status(_sim: Sim) -> Array:
	return ["", false]


## Fills `box` with the page about `sim`. Orders would go through `_send`, but miracles are given on a person's card and in the Orders menu.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	var own: Dictionary = Data.more.miracles.own # shorthand
	if Worship.shrines(sim).is_empty():
		Look.label(box, "Miracles need a shrine, and the faith people make there.", Art.SLATE, 14, 620)
	else:
		Look.label(box, "You have %d faith and %.1f ichor. Miracles for one person are on their card, under Health and Thoughts. The others are in the Orders menu (O)." % [floori(sim.state.worship.faith), sim.state.worship.ichor], Art.BONE, 14, 620)
	for key in own.miracles:
		var info: Dictionary = own.miracles[key] # how it works
		var row := HBoxContainer.new() # its line
		box.add_child(row)
		Look.label(row, info.name, Art.GOLD, 13).custom_minimum_size.x = 70
		Look.label(row, Miracles.price_words(sim, key), Art.BONE, 13).custom_minimum_size.x = 150
		Look.label(row, info.does + (" Leaves %d Mark." % info.mark if info.has("mark") else ""), Art.SLATE, 13, 390)
	Look.label(box, "The Mark", Art.GOLD, 15)
	Look.label(box, "How much of the god is in someone. It never falls, and each new level takes something from them.", Art.SLATE, 13, 620)
	for p in sim.living():
		var level: Dictionary = own.levels[Miracles.level(p)] # their level
		Look.label(box, "%s: %d, %s%s" % [p.name, int(Miracles.mark(p)), level.name, ". Lost " + ", ".join(Miracles.touched(p).lost) if Miracles.touched(p).lost else ""], Art.BONE if Miracles.level(p) == 0 else Art.EMBER, 13, 620)
