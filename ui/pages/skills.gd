extends RefCounted
## The Skills page of the Village window: everyone's level in each skill, with passions in green.

## Name on the page's button.
const TITLE := "Skills"
## Group it is listed in. One of Windows.AREAS.
const AREA := "People"
## What the page is for, in one line.
const ABOUT := "What everyone is good at. Work they love teaches them faster."


## Whether the page is listed for a new player yet: once the first days are over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= 3


## Nothing to say beside this page in the list.
static func status(_sim: Sim) -> Array:
	return ["", false]


## Fills `box` with the page about `sim`. Nothing here gives orders, so `_send` is unused.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	Look.label(box, "From 0 to 20. Skills rise with use and fade slowly without it. Green is a passion, learned twice as fast. Skilled people work faster; point at a heading for what else it does.", Art.SLATE, 13, 620)
	var skills: Dictionary = Data.more.skills.own.skills # the ten
	var grid := GridContainer.new() # one row for each person
	grid.columns = skills.size() + 1
	grid.add_theme_constant_override("h_separation", 12)
	box.add_child(grid)
	Look.label(grid, "")
	for key in skills:
		var head := Look.label(grid, skills[key].name, Art.GOLD, 11) # column title
		head.tooltip_text = skills[key].meaning
		head.mouse_filter = Control.MOUSE_FILTER_PASS
	for p in sim.living():
		Look.label(grid, p.name, Art.BONE, 13)
		for key in skills:
			Look.label(grid, str(int(Skills.level(p, key))), Art.LEAF if key in p.passions else Art.BONE if Skills.level(p, key) >= Skills.PLAIN else Art.SLATE, 13)
