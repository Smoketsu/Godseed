extends RefCounted
## The Customs page of the Village window: what the village has done for years, what is on its way to that, and the old acts people still remember.

## Name on the page's button.
const TITLE := "Customs"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Village"
## What the page is for, in one line.
const ABOUT := "What the village does every year, and the old acts that it hasn't forgotten."


## Whether the page is listed for a new player yet: once the first year is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	if not sim.state.reckonings.revolt.is_empty():
		return ["Revolt", true]
	var open: int = sim.state.reckonings.wrongs.filter(func(wrong: Dictionary) -> bool: return wrong.settled == "" and Reckonings.heirs(sim, wrong).any(func(heir: Dictionary) -> bool: return heir.step > 0)).size() # old acts someone has spoken of
	return ["%d to answer" % open if open else "", open > 0]


## Fills `box` with the page about `sim`. Changes go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	for line in Reckonings.warnings(sim):
		Look.label(box, line + ".", Art.EMBER, 14, 620)
	var wrongs: Array = sim.state.reckonings.wrongs.filter(func(wrong: Dictionary) -> bool: return wrong.settled == "" and not Reckonings.heirs(sim, wrong).is_empty()) # what isn't over
	if not wrongs.is_empty():
		Look.label(box, "What people remember", Art.GOLD, 15)
	for wrong in wrongs:
		_wrong(box, sim, send, wrong)
	Look.label(box, "Customs", Art.GOLD, 15)
	Look.label(box, "What the village does for %d years becomes a custom. Children who grow up with it mind it less and are upset when it is broken. People who come later question it." % int(sim.tune.custom_years), Art.SLATE, 13, 620)
	var list: Dictionary = sim.state.customs.list # shorthand
	var named := list.keys().filter(func(key: String) -> bool: return Customs.is_custom(sim, key)) # the customs
	for key in named:
		_custom(box, sim, send, key)
	if named.is_empty():
		Look.label(box, "None yet.", Art.SLATE, 13)
	for one in sim.state.customs.split:
		Look.label(box, "%s is over, and people quarrel about it until %s." % [one.name, Sim.date(one.until).to_lower()], Art.FROST, 13, 620)
	Look.label(box, "What you can begin", Art.GOLD, 15)
	for key in Customs.practices():
		var info: Dictionary = Customs.practices()[key] # one thing that could be done
		if info.has("does") and not Customs.is_custom(sim, key):
			var on: bool = sim.state.customs.on.has(key) # whether it is done
			Look.choice(box, info.name, on, func() -> void: send.call({"do": "custom", "key": key, "on": not on}), "Click to stop" if on else "Click to begin").size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			Look.label(box, info.does + ".", Art.SLATE, 13, 620)
	var coming := list.keys().filter(func(key: String) -> bool: return key not in named) # what may become one
	if not coming.is_empty():
		Look.label(box, "On the way", Art.GOLD, 15)
		Look.label(box, ", ".join(coming.map(func(key: String) -> String: return "%s (%d of %d years)" % [Customs.practices()[key].name, list[key].years, int(sim.tune.custom_years)])) + ".", Art.BONE, 13, 620)


## Adds custom `key` of `sim` to `box`: how strong it is, where it came from, who stands where, and a button to end it through `send`.
static func _custom(box: VBoxContainer, sim: Sim, send: Callable, key: String) -> void:
	var info: Dictionary = Customs.practices()[key] # what it is
	var line := Look.row(box) # name, strength and button
	Look.label(line, info.name).custom_minimum_size.x = 250
	Look.bar(line, Customs.strength(sim, key), Art.LEAF, 120)
	if not info.has("law"):
		Look.button(line, "End it", func() -> void: send.call({"do": "custom", "key": key, "on": false}), "Those who grew up with it will be upset, and people quarrel about it for a year.")
	var sides := [0, 0] # how many grew up with it, and question it
	for p in sim.living():
		var side := Customs.stand(sim, p, key) # how they stand to it
		if side:
			sides[0 if side > 0 else 1] += 1
	Look.label(box, "%s %s. Grew up with it: %d. Find it strange: %d.%s" % [info.text, Customs.entry(sim, key).why, sides[0], sides[1], " It ends if you change the law." if info.has("law") else ""], Art.SLATE, 13, 620)


## Adds `wrong` to `box`, an old act in `sim` that isn't over: who remembers it, and the ways to answer it through `send`.
static func _wrong(box: VBoxContainer, sim: Sim, send: Callable, wrong: Dictionary) -> void:
	var names := Reckonings.heirs(sim, wrong).map(func(heir: Dictionary) -> String: return sim.people[heir.who].name) # who remembers
	Look.label(box, "%s %s in year %d. %s remember%s it." % [wrong.name, Data.more.reckonings.own.kinds[wrong.kind], Reckonings.year(wrong), " and ".join(names), "s" if names.size() == 1 else ""], Art.BONE, 14, 620)
	var line := Look.row(box) # the ways
	var ways: Dictionary = Data.more.reckonings.own.ways # shorthand
	for way in ways:
		var refusal := Reckonings.why_not(sim, wrong, way) # why it can't be done
		Look.button(line, ways[way].name, func() -> void: send.call({"do": "atone", "wrong": wrong.id, "way": way}), ways[way].does + "." if refusal == "" else refusal + ".").disabled = refusal != ""
