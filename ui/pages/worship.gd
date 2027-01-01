extends RefCounted
## The Shrine page of the Village window: faith, ichor and who makes them.

## Name on the page's button.
const TITLE := "Shrine"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "Who makes faith and ichor, the two things miracles cost."


## Whether the page is listed for a new player yet: once the egg has hatched, or there is a shrine. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.god != null or sim.buildings.values().any(func(b: Building) -> bool: return b.kind == "shrine") or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	return ["Faith %d" % floori(sim.state.worship.faith) if sim.state.worship.opened else "No shrine", false]


## Fills `box` with the page about `sim`. Orders would go through `_send`, but there are none here.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	var state: Dictionary = sim.state.worship # shorthand
	if not state.opened:
		Look.label(box, "There is no shrine yet. Build one from the Build menu: people worship there once a day, and miracles spend the faith they make.", Art.SLATE, 14, 620)
		return
	Look.label(box, "Faith %d of %d" % [floori(state.faith), sim.tune.faith_cap], Art.GOLD, 16)
	Look.label(box, "%.1f made today, %.1f yesterday. Everyone with the Worship job visits the shrine once a day." % [state.today, state.yesterday], Art.BONE, 13, 620)
	Look.label(box, "Ichor %.1f of %d" % [state.ichor, sim.tune.ichor_cap], Art.GOLD, 16)
	var a_day := Worship.ichor_a_day(sim) # what the god makes now
	Look.label(box, "The egg makes none." if sim.god == null else ("%s makes %.1f a day while it is well fed." % [sim.god.name, a_day] if a_day > 0.0 else "%s is hungry, or has no shrine, and makes none." % sim.god.name), Art.BONE if a_day > 0.0 else Art.EMBER, 13, 620)
	Look.label(box, "Only people who are still their own make faith, and each one who isn't lowers what the others make: %d%% of the full amount now." % roundi(Worship.free_share(sim) * 100), Art.SLATE, 13, 620)
	var grid := GridContainer.new() # one line for each person
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for p in sim.living():
		Look.label(grid, p.name, Art.BONE, 13).custom_minimum_size.x = 120
		Look.bar(grid, Worship.devotion(p), Look.health_colour(Worship.devotion(p)), 120)
		Look.label(grid, "%.2f faith a visit" % Worship.worth(sim, p), Art.BONE, 13).custom_minimum_size.x = 130
		Look.label(grid, "never worships" if p.priorities.get("worship", 0) == 0 else ("has been today" if Worship.soul(p).day == sim.day else ""), Art.SLATE, 13)
