extends RefCounted
## The World map page of the Village window: the country, the settlements and the places to send a party, who is on the road, and what can be done about each place.

## Name on the page's button.
const TITLE := "World map"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Beyond"
## What the page is for, in one line.
const ABOUT := "The land around: who lives there, where a party could go and who is on the road."
## Side of one cell. Unit: pixels.
const CELL := 25
## Colour of water, as in the drawn atlas.
const WATER := Color("385c74")

## Place the player is looking at. Unit: none. Range: a place in Country, or "" for the village. Changed by: the player.
static var _at: String = ""


## Whether the page is listed for a new player yet: once the first season is over, or a trader came. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON or sim.state.trade.trader != ""


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var out := Country.travellers(sim).size() # groups on the road
	var rumours := Expeditions.places(sim).keys().filter(func(key: String) -> bool: return Expeditions.rumour(sim, key)).size() # places nobody has seen
	return ["%d on the road" % out if out else (("1 rumour" if rumours == 1 else "%d rumours" % rumours) if rumours else ""), false]


## Fills `box` with the page about `sim`. Orders go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	if _at and not sim.state.country.spots.has(_at): # searched to the end, or from another game
		_at = ""
	var map := Control.new() # the drawn country
	map.custom_minimum_size = Vector2(Country.SIZE * CELL)
	map.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map.clip_contents = true
	map.draw.connect(func() -> void: _draw(map, sim))
	box.add_child(map)
	var pick := func(key: String) -> void: # looks at another place
		_at = key
		Look.clear(box)
		fill(box, sim, send)
	_pin(map, "Our village", Country.HOME, "", Art.BONE, pick)
	for key in sim.state.country.spots:
		var foe: bool = Trade.list().has(key) and Factions.relation(sim, key) < Factions.HOSTILE # whether they raid
		_pin(map, title(sim, key), sim.state.country.spots[key], key, Art.EMBER if foe else (Art.GOLD if Trade.list().has(key) else (Art.SLATE.lightened(0.3) if Expeditions.rumour(sim, key) else Art.FROST)), pick)
	Look.label(box, "Gold: settlements. Blue: places to send a party. Grey: rumours. Orange: enemies who raid.", Art.SLATE, 13)
	if _at == "":
		Look.label(box, "Our village stands in the %s. %s" % [land_name(sim.map.biome), Data.biomes[sim.map.biome].about], Art.BONE, 14, 620)
	else:
		_about(box, sim, send)
	for one in Country.travellers(sim):
		Look.label(box, {"party": "A party is on the way to %s and back, home on " + Sim.date(sim.state.expeditions.trip.get("back", 0)).to_lower() + ".", "caravan": "The caravan is on the way to %s and back, home on " + Sim.date(sim.state.trade.caravan.get("back", 0)).to_lower() + ".", "raiders": "Raiders are coming from %s."}[one[2]] % title(sim, one[0], false), Art.EMBER if one[2] == "raiders" else Art.FROST, 13, 620)


## Name of place `key` in `sim`, with a capital first letter if `big`.
static func title(sim: Sim, key: String, big: bool = true) -> String:
	var name: String = Trade.list()[key].name if Trade.list().has(key) else Expeditions.title(sim, key) # in the middle of a sentence
	return name.left(1).to_upper() + name.substr(1) if big else name


## Name of land `key` in the middle of a sentence; "" is water.
static func land_name(key: String) -> String:
	return Data.biomes[key].name.to_lower() if key else "water"


## Adds to `box` what is known about the chosen place in `sim`, and what can be done there. A gift goes through `send`.
static func _about(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var settled := Trade.list().has(_at) # whether people live there
	var lands: Array = [] # lands on the way, each once
	for key in Country.way(sim, _at):
		if key not in lands:
			lands.append(key)
	var line := Look.row(box) # words beside the button
	Look.label(line, "%s, %d days there and back" % [title(sim, _at), Country.days(sim, _at)], Art.GOLD, 15)
	Look.button(line, "Trade with them" if settled else "Send a party", func() -> void:
		var page: String = "trade" if settled else "expeditions" # where it is arranged
		load("res://ui/pages/%s.gd" % page).choose(_at)
		var above: Node = box # looks for the window
		while not above is Windows:
			above = above.get_parent()
		above.open_page(page), "Opens the page where it is arranged")
	Look.label(box, "The way leads through %s." % ", ".join(lands.map(land_name)), Art.SLATE, 13, 620)
	if settled:
		Look.label(box, Factions.list()[_at].text, Art.BONE, 14, 620)
		for one in Heirlooms.list(sim).values():
			if one.place == _at:
				Look.label(box, "They have %s. They would sell it, and a party could go after it." % one.name, Art.EMBER, 14, 620)
		load("res://ui/pages/trade.gd")._who(box, sim, send, _at)
		return
	var place: Dictionary = Expeditions.places(sim)[_at] # what is there
	if Expeditions.rumour(sim, _at):
		Look.label(box, "Only a rumour. Nobody here knows what it is until a party has been.", Art.BONE, 14, 620)
		return
	Look.label(box, place.text, Art.BONE, 14, 620)
	var been: int = sim.state.expeditions.visited.get(_at, 0) # times someone came back
	Look.label(box, "Two people usually bring back %s%s%s. %s" % [Trade.words(place.finds), ", and writings to study" if place.study else "", ". Someone may come home with them" if place.get("recruit", 0.0) > 0.0 else "", "Nobody has been there yet." if been == 0 else "Been there %s." % ("once" if been == 1 else "%d times" % been)] + (" There is enough left for %s." % ("one more visit" if place.left == 1 else "%d more visits" % place.left) if place.has("left") else ""), Art.SLATE, 13, 620)


## Adds a button named `text` to `map` just under cell `c`, in `colour`. It calls `pick` with `key`.
static func _pin(map: Control, text: String, c: Vector2i, key: String, colour: Color, pick: Callable) -> void:
	var button := Look.choice(map, text, _at == key, pick.bind(key)) # the name
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", colour)
	for state in ["normal", "hover", "pressed", "hover_pressed"]: # smaller than other buttons, to hide less of the country
		var low: StyleBox = button.get_theme_stylebox(state).duplicate() # the usual look with less space
		low.set_content_margin_all(2)
		button.add_theme_stylebox_override(state, low)
	button.reset_size()
	button.position = Vector2(c.x * CELL + CELL / 2.0 - button.size.x / 2.0, (c.y + 1) * CELL).clamp(Vector2.ZERO, map.custom_minimum_size - button.size)


## Draws the country of `sim` on `map`: lands, roads, places and whoever is on the road.
static func _draw(map: Control, sim: Sim) -> void:
	for y in Country.SIZE.y:
		for x in Country.SIZE.x:
			var land := Country.land(sim, Vector2i(x, y)) # what is here
			var chance := float(hash([sim.world_seed, x, y]) % 1000) / 1000.0 # differs from cell to cell, and never changes
			var at := Vector2(x, y) * CELL # its corner
			map.draw_rect(Rect2(at, Vector2(CELL, CELL)), (WATER if land == "" else Color(Data.biomes[land].color)).darkened(chance * 0.08))
			var look: Dictionary = Data.more.country.own.lands.get(land, {}) # how the land is drawn
			if chance >= look.get("share", 0.0) or Vector2i(x, y) == Country.HOME or Vector2i(x, y) in sim.state.country.spots.values():
				continue
			if look.has("picture"):
				Art.draw(map, int(look.picture), at + Vector2(4, 4))
			else:
				var foot := at + Vector2(CELL / 2.0, 20) # middle of the mountain's foot
				map.draw_colored_polygon(PackedVector2Array([foot + Vector2(-10, 0), foot - Vector2(0, look.peak), foot + Vector2(10, 0)]), Color(Art.INK, 0.4))
	var middle := func(c: Vector2i) -> Vector2: return (Vector2(c) + Vector2(0.5, 0.5)) * CELL # middle of cell `c`, in pixels
	var home: Vector2 = middle.call(Country.HOME) # the village
	if _at:
		map.draw_dashed_line(home, middle.call(sim.state.country.spots[_at]), Art.BONE, 2.0, 5.0)
	for key in sim.state.country.spots:
		var at: Vector2 = middle.call(sim.state.country.spots[key]) # middle of the place
		var town := Trade.list().has(key) # whether people live there
		var rumour := not town and Expeditions.rumour(sim, key) # whether nobody has seen it
		map.draw_circle(at, 11.0, Art.GOLD if town else (Art.SLATE if rumour else Art.FROST)) # sets it apart from ruins that are only scenery
		map.draw_circle(at, 9.5, Art.INK)
		if rumour:
			map.draw_string(ThemeDB.fallback_font, at + Vector2(-8, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Art.BONE)
		else:
			Art.draw(map, Art.DOOR if town else Art.RUIN, at - Vector2(8, 8))
	Art.draw(map, Art.FIRE + 1, home - Vector2(8, 8))
	for one in Country.travellers(sim):
		var there: Vector2 = middle.call(sim.state.country.spots[one[0]]) # where they went, or come from
		map.draw_dashed_line(home, there, Art.EMBER if one[2] == "raiders" else Art.FROST, 2.0, 5.0)
		map.draw_circle(home.lerp(there, one[1]), 5.0, Art.INK)
		map.draw_circle(home.lerp(there, one[1]), 4.0, Art.EMBER if one[2] == "raiders" else Color.WHITE)
