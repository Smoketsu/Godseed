extends RefCounted
## The Idol page of the Village window: the shrine's carving, and what people say the god is.

## Name on the page's button.
const TITLE := "Idol"
## Group it is listed in. One of Windows.AREAS.
const AREA := "The god"
## What the page is for, in one line.
const ABOUT := "What people think the god is, which slowly changes how it looks."


## Whether the page is listed for a new player yet: once the egg has hatched. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return sim.god != null or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var lead: String = sim.state.belief.lead # what most believe
	return [Data.more.belief.own.beliefs[lead].name if lead and Missions.truth(sim) else "", false]


## Fills `box` with the page about `sim`. Orders would go through `_send`, but there are none here.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	var own: Dictionary = Data.more.belief.own # shorthand
	if Worship.shrines(sim).is_empty():
		Look.label(box, "With a shrine, people carve an idol for it: whatever they think the god is.", Art.SLATE, 14, 620)
	else:
		var picture := TextureRect.new() # the shrine as it looks now
		picture.texture = Art.icon(Art.building_place(Worship.shrines(sim)[0].kind))
		picture.custom_minimum_size = Vector2(80, 80)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(picture)
		Look.label(box, Belief.idol_line(sim), Art.BONE, 14, 620)
	Look.label(box, "What people say", Art.GOLD, 15)
	var name: String = sim.god.name if sim.god else "The egg" # what they call it
	for p in sim.living():
		Look.label(box, "%s: %s" % [p.name, "“%s”" % own.beliefs[Belief.held(p)].says.format({"god": name}) if Belief.held(p) else "hasn't made up their mind"], Art.BONE if Belief.held(p) else Art.SLATE, 13, 620)
	if not Missions.truth(sim):
		return
	var state: Dictionary = sim.state.belief # shorthand
	Look.label(box, "What they believe, it becomes", Art.GOLD, 15)
	Look.label(box, "Nothing leads. A belief leads once four in ten people hold it." if state.lead == "" else "%s leads, and has for %d days. After %d it starts to change the god." % [own.beliefs[state.lead].name, state.days, sim.tune.belief_days], Art.BONE, 13, 620)
	for key in own.beliefs:
		if Belief.power(sim, key) > 0.0:
			Look.label(box, "%s: %d%% of the way. %s" % [own.beliefs[key].name, roundi(Belief.power(sim, key) * 100), own.beliefs[key].power], Art.FROST, 13, 620)
	for moment in state.history:
		Look.label(box, "%s: %s" % [Sim.date(moment.day), moment.text], Art.SLATE, 12, 620)
