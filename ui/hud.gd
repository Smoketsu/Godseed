class_name Hud
extends CanvasLayer
## The menus around the world: time and stores along the top, commands at the bottom left, colonists at the bottom right with a pop-out about whoever is clicked, and the lessons on the left.
## Bigger windows, such as tuning and reports, are in windows.gd.

## The player gave a command to the simulation.
signal commanded(order: Dictionary)
## The player chose a speed: 0 to pause, else 1, 3 or 6.
signal speed_chosen(value: int)
## The player opened window `name`.
signal window_asked(name: String)

## Seconds between refreshes of the numbers. Unit: seconds.
const REFRESH := 0.2
## Height of the row of colonists. Unit: pixels.
const STRIP := 78
## Width of one colonist in that row. Unit: pixels.
const CARD := 58
## Width of the open group of tools. Unit: pixels.
const TOOLS_WIDTH := 440
## Zone tools: name, zone number and explanation.
const ZONES := [["Storage", WorldMap.Zone.STORE, "Anything can be stored here."], ["Food store", WorldMap.Zone.LARDER, "Only food is stored here. Put it somewhere cold, such as a cellar."], ["Field", WorldMap.Zone.FIELD, "Turnips are sown here. Brown soil grows them fastest."], ["Keep clean", WorldMap.Zone.CLEAN, "Sweepers look after these tiles. With no such zone they sweep every room."]]
## Mark tools: name, mark number, explanation and atlas place.
const MARKS := [["Chop trees", WorldMap.Mark.CHOP, "Fell trees for wood.", Art.ITEM], ["Dig and salvage", WorldMap.Mark.MINE, "Dig rock and earth on any layer, and take ruins apart for stone and scrap.", Art.ITEM + 1], ["Pick berries", WorldMap.Mark.PICK, "Berries are picked whenever they ripen.", Art.ITEM + 4]]

## What the hand does: name in GodMind.hand(), button, key and explanation.
const HAND := [["stroke", "Stroke", "E", "Praise what it just did, or what it is about to do"], ["slap", "Slap", "Q", "Scold what it just did, or stop what it is about to do. With nothing to scold, it only learns to fear you"], ["feed", "Feed", "F", "Give it something from the stores"], ["hold", "Hold", "R", "Hold it still for five seconds"], ["point", "Point", "G", "Send it to a place, or to do something with what is there"], ["throw", "Throw", "T", "Throw a stick for it"]]

## World in view. Unit: none. Range: one. Changed by: set once by Main.
var world: WorldView
## Everything in the interface sits in this. Unit: none. Range: one. Changed by: never.
var root := Control.new()
## What the inspector shows: "person" (the hatchling counts as one), "tile" or "egg" with its value. Unit: none. Range: see WorldView.picked. Changed by: clicking.
var picked: Dictionary = {}

## Seconds until the next refresh. Unit: seconds. Range: 0 to REFRESH. Changed by: every frame.
var _wait: float = 0.0
## Date, time and temperature. Unit: none. Range: any text. Changed by: refresh().
var _date: Label
## Store counts, item kind or "food" -> label. Unit: pieces. Range: one for each kind, and all food together. Changed by: refresh().
var _stores: Dictionary = {}
## Panel listing the stores that the bar leaves out. Unit: none. Range: one, hidden until asked for. Changed by: the More button.
var _more := PanelContainer.new()
## Speed buttons, speed -> button. Unit: none. Range: 0, 1, 3 and 6. Changed by: show_speed().
var _speeds: Dictionary = {}
## Layer buttons, layer -> button. Unit: none. Range: -1 to 1. Changed by: _show_tool().
var _layers: Dictionary = {}
## Cards in the row of colonists, person ID -> its "button", "state" label and coloured "light". Unit: none. Range: the living. Changed by: show_people().
var _people: Dictionary = {}
## Holds the row of colonists. Unit: none. Range: one. Changed by: show_people().
var _people_box := HBoxContainer.new()
## Lets the row of colonists scroll sideways when more live here than fit. Unit: none. Range: one. Changed by: never.
var _people_scroll := ScrollContainer.new()
## Holds the inspector's contents. Unit: none. Range: one. Changed by: _inspect().
var _inspector := VBoxContainer.new()
## Frame of the inspector, hidden when nothing is picked. Unit: none. Range: one. Changed by: _inspect().
var _inspector_frame := PanelContainer.new()
## Lessons and warnings. Unit: none. Range: one. Changed by: _show_lessons().
var _lessons := VBoxContainer.new()
## Frame of the lessons and warnings. Unit: none. Range: one. Changed by: _show_lessons().
var _lessons_frame := PanelContainer.new()
## Second row of tools. Unit: none. Range: one. Changed by: _open_tools().
var _tools := HFlowContainer.new()
## Frame of the second row of tools. Unit: none. Range: one. Changed by: _open_tools().
var _tools_frame := PanelContainer.new()
## Which group of tools is open. Unit: none. Range: "", "Build", "Zones" or "Marks". Changed by: _open_tools().
var _tools_open: String = ""
## Explains the tool in hand. Unit: none. Range: any text. Changed by: _show_tool().
var _hint: Label
## Short message to the player. Unit: none. Range: any text. Changed by: tell().
var _message: Label
## Time left for the message. Unit: seconds. Range: 0 to 4. Changed by: tell(), every frame.
var _message_left: float = 0.0
## Newest event already announced. Unit: event ID. Range: 0 upward. Changed by: _announce().
var _announced: int = 0
## Panel for deaths and for news of pinned people. Unit: none. Range: one, hidden when there is nothing to read. Changed by: _show_news().
var _news := PanelContainer.new()
## Dead people whose obituary is still to be dismissed, oldest first. Unit: person ID. Range: any number. Changed by: _announce(), dismissing.
var _obituaries: Array = []
## News of pinned people still to be dismissed, oldest first. Unit: none. Range: any lines. Changed by: _announce(), dismissing.
var _pinned_news: Array = []
## True while the person panel shows "Their story" instead of their needs. Unit: none. Range: true or false. Changed by: its button.
var _story_open: bool = false
## IDs the people list was last built from, in order, with pins. Unit: none. Range: any text. Changed by: show_people().
var _people_key: String = ""
## Text the lessons panel was last built from, so it is rebuilt only on change. Unit: none. Range: any text. Changed by: _show_lessons().
var _lessons_key: String = ""


## Builds every fixed panel.
func _ready() -> void:
	layer = 2
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Look.theme()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	_build_top()
	_build_sides()
	_build_bottom()
	root.add_child(_news)
	_place(_news, Control.PRESET_CENTER_TOP, 8)
	_news.offset_top = 60
	_news.visible = false
	world.picked.connect(func(what: Dictionary) -> void:
		picked = what
		_inspect())
	world.changed.connect(_show_tool)
	world.told.connect(tell)


## Adds a panel at `preset` (a Control layout preset) and returns it. `gap` is its distance from the screen edge in pixels.
func _panel(preset: int, gap: int = 8) -> PanelContainer:
	var out := PanelContainer.new() # the panel
	root.add_child(out)
	_place(out, preset, gap)
	return out


## Fixes `panel` to the screen at `preset`, `gap` pixels from the edge, growing away from it.
func _place(panel: Control, preset: int, gap: int) -> void:
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, gap)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if panel.anchor_left == 1.0 else (Control.GROW_DIRECTION_BOTH if panel.anchor_left == 0.5 else Control.GROW_DIRECTION_END)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if panel.anchor_top == 1.0 else Control.GROW_DIRECTION_END


## Builds the bar along the top: date, speeds and layers on the left, windows and stores on the right.
func _build_top() -> void:
	var bar := Look.row(_panel(Control.PRESET_TOP_WIDE, 0)) # the bar
	_date = Look.label(bar, "", Art.GOLD)
	_date.custom_minimum_size.x = 300
	for value in [0, 1, 3, 6]:
		_speeds[value] = Look.button(bar, "Pause" if value == 0 else "%d×" % value, func() -> void: speed_chosen.emit(value), {0: "Space", 1: "Key 1", 3: "Key 2", 6: "Key 3"}[value])
		_speeds[value].toggle_mode = true
	bar.add_child(VSeparator.new())
	for z in [-1, 0, 1]:
		_layers[z] = Look.button(bar, ["Below", "Ground", "Above"][z + 1], func() -> void: world.set_layer(z), "Tab moves to the next layer")
		_layers[z].toggle_mode = true
	var space := Control.new() # pushes the rest to the right
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(space)
	Look.button(bar, "Village", func() -> void: window_asked.emit("village"), "V: pages about health, work and everything the village runs")
	Look.button(bar, "Chronicle", func() -> void: window_asked.emit("chronicle"), "H: what has happened here")
	Look.button(bar, "Tuning", func() -> void: window_asked.emit("tuning"), "F1: change the rules while you play")
	Look.button(bar, "Report", func() -> void: window_asked.emit("report"), "F2: save this moment with a note")
	Look.button(bar, "Menu", func() -> void: window_asked.emit("menu"), "Esc: save, load and new game")
	bar.add_child(VSeparator.new())
	_stores.food = _store_count(bar, "Food", "meal")
	for kind in ["wood", "stone"]:
		_stores[kind] = _store_count(bar, Data.items[kind].name.capitalize(), kind)
	var more := Look.button(bar, "More", func() -> void: _more.visible = not _more.visible, "Everything else in store") # opens the rest
	more.toggle_mode = true


## Adds the picture of item `kind` and its count to `parent`, called `text`. Returns the count's label.
func _store_count(parent: Node, text: String, kind: String) -> Label:
	var picture := TextureRect.new() # the item's icon
	picture.texture = Art.icon(Art.item_place(kind))
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.tooltip_text = "Everything people can eat: meals, turnips and berries" if text == "Food" else "%s: %s" % [text, Data.items[kind].meaning]
	parent.add_child(picture)
	var out := Look.label(parent, "0") # the count
	out.custom_minimum_size.x = 30
	return out


## Builds the lessons on the left, the pop-out about whoever was clicked on the right, and the list of other stores under the bar.
func _build_sides() -> void:
	root.add_child(_lessons_frame)
	_place(_lessons_frame, Control.PRESET_TOP_LEFT, 8)
	_lessons_frame.offset_top = 52
	_lessons_frame.add_child(_lessons)
	root.add_child(_inspector_frame)
	_place(_inspector_frame, Control.PRESET_BOTTOM_RIGHT, 8)
	_inspector_frame.offset_bottom = -STRIP - 14
	_inspector_frame.offset_top = _inspector_frame.offset_bottom
	_inspector_frame.add_child(_inspector)
	var close := Look.button(_inspector_frame, "×", _close_inspector, "Close") # sits over the top right corner
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_inspector_frame.visible = false
	root.add_child(_more)
	_place(_more, Control.PRESET_TOP_RIGHT, 8)
	_more.offset_top = 52
	_more.visible = false
	var rows := VBoxContainer.new() # one row for each other kind
	_more.add_child(rows)
	for kind in Data.items:
		if kind in ["wood", "stone"]:
			continue
		var line := Look.row(rows) # one kind
		_stores[kind] = _store_count(line, Data.items[kind].name.capitalize(), kind)
		Look.label(line, Data.items[kind].name.capitalize(), Art.SLATE, 13)


## Builds the commands at the bottom left, the colonists at the bottom right, and messages above them in the middle.
func _build_bottom() -> void:
	var column := VBoxContainer.new() # commands, with the open group of tools above them
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	_place(column, Control.PRESET_BOTTOM_LEFT, 8)
	_tools_frame.visible = false
	_tools.custom_minimum_size.x = TOOLS_WIDTH
	var inside := VBoxContainer.new() # tools, then their explanation
	inside.add_child(_tools)
	_hint = Look.label(inside, "", Art.SLATE, 13, TOOLS_WIDTH)
	_tools_frame.add_child(inside)
	column.add_child(_tools_frame)
	var frame := PanelContainer.new() # frame of the commands
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(frame)
	var grid := GridContainer.new() # the commands, two to a row
	grid.columns = 2
	frame.add_child(grid)
	for group in ["Build", "Zones", "Marks", "Orders"]:
		Look.button(grid, group, _open_tools.bind(group), {"Build": "B: walls, furniture and stairs", "Zones": "Z: storage, fields and cleaning", "Marks": "M: chop, dig and pick", "Orders": "O: everything else that is pointed at a place"}[group])
	Look.button(grid, "Remove", func() -> void: world.set_tool({"do": "remove", "drag": "fill"}), "X: cancel plans and take down buildings")
	Look.button(grid, "Clear", func() -> void: world.set_tool({"do": "cancel", "drag": "fill"}), "C: cancel plans, zones and marks, and leave buildings alone")
	Look.button(grid, "Work", func() -> void: window_asked.emit("work"), "P: who does which job")
	for button in grid.get_children():
		button.custom_minimum_size = Vector2(84, 40)
	var strip := _panel(Control.PRESET_BOTTOM_RIGHT) # the colonists
	strip.custom_minimum_size.y = STRIP
	strip.add_theme_stylebox_override("panel", Look.box(Color(Art.NIGHT, 0.94), Art.INK, 5))
	_people_box.add_theme_constant_override("separation", 3)
	_people_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_people_scroll.add_child(_people_box)
	strip.add_child(_people_scroll)
	_message = Look.label(root, "", Art.GOLD, 16)
	_place(_message, Control.PRESET_CENTER_BOTTOM, STRIP + 14)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 6)
	_message.add_theme_color_override("font_outline_color", Art.INK)


## Opens tool group `group`, or closes it if it is open.
func _open_tools(group: String) -> void:
	world.set_tool({})
	_tools_open = "" if _tools_open == group else group
	_tools_frame.visible = _tools_open != ""
	Look.clear(_tools)
	match _tools_open:
		"Build":
			for kind in Data.buildings:
				var info: Dictionary = Data.buildings[kind] # what it is
				if info.has("hidden"):
					continue
				_tool_button(info.name, {"do": "build", "kind": kind, "drag": info.get("drag", "")}, "%s. %s" % [_cost(kind), info.desc], Art.building_place(kind))
		"Zones":
			for zone in ZONES:
				_tool_button(zone[0], {"do": "zone", "zone": zone[1], "drag": "fill"}, "Drag over tiles. " + zone[2])
		"Marks":
			for mark in MARKS:
				_tool_button(mark[0], {"do": "mark", "mark": mark[1], "drag": "fill"}, "Drag over tiles. " + mark[2], mark[3])
		"Orders":
			for tool in Systems.lines("tools", [world.sim]):
				_tool_button(tool[0], tool[1], tool[2])
	_show_tool()


## Adds a button called `text` that puts `tool` in the player's hand. `hint` explains it and `icon` is an atlas place.
func _tool_button(text: String, tool: Dictionary, hint: String, icon: int = -1) -> void:
	var out := Look.button(_tools, text, func() -> void: world.set_tool(tool), hint, icon) # the button
	out.toggle_mode = true
	out.set_meta("tool", tool)
	out.set_meta("hint", hint)


## The cost of building `kind`, in words.
func _cost(kind: String) -> String:
	var parts: Array[String] = [] # one part for each material
	for material in Data.buildings[kind].cost:
		parts.append("%d %s" % [Data.buildings[kind].cost[material], Data.items[material].name])
	return "Costs " + " and ".join(parts)


## Shows which tool and layer are in use.
func _show_tool() -> void:
	_hint.text = "Choose a tool. Right-click puts it away."
	for child in _tools.get_children():
		var chosen: bool = child.get_meta("tool") == world.tool # whether this one is in hand
		child.set_pressed_no_signal(chosen)
		if chosen:
			_hint.text = child.get_meta("hint")
	for z in _layers:
		_layers[z].set_pressed_no_signal(z == world.layer)
	if world.tool.get("do", "") == "remove":
		tell("Drag over buildings to take them down")
	elif world.tool.get("do", "") == "cancel":
		tell("Drag to clear plans, zones and marks")


## Shows `value` as the current speed.
func show_speed(value: int) -> void:
	for key in _speeds:
		_speeds[key].set_pressed_no_signal(key == value)


## Shows `text` above the tools for four seconds.
func tell(text: String) -> void:
	_message.text = text
	_message_left = 4.0


## Refreshes numbers a few times a second. `delta` is seconds since the last frame.
func _process(delta: float) -> void:
	_message_left -= delta
	if _message_left <= 0.0:
		_message.text = ""
	_wait -= delta
	if _wait <= 0.0 and world.sim:
		_wait = REFRESH
		refresh()


## Brings every number and bar up to date.
func refresh() -> void:
	var sim := world.sim # shorthand
	_date.text = "%s   %02d:%02d   %d°C%s" % [Sim.date(sim.day), int(sim.day_time * 24), int(sim.day_time * 1440) % 60, roundi(sim.outdoor), "  Storm" if sim.storm else ""]
	for kind in _stores:
		_stores[kind].text = str(sim.stock("meal") + sim.stock("turnip") + sim.stock("berries") if kind == "food" else sim.stock(kind))
	if _list_key() != _people_key:
		show_people()
	for p in sim.beings():
		var state := _state(p) # how they are, as word and colour
		_people[p.id].state.text = state[0]
		_people[p.id].state.add_theme_color_override("font_color", state[1])
		_people[p.id].light.color = state[1]
		_people[p.id].button.button_pressed = picked.get("person", 0) == p.id
		if p is God:
			_people[p.id].button.tooltip_text = "%s, the hatchling\n%s" % [p.name, GodMind.thought(sim)]
			continue
		_people[p.id].button.tooltip_text = "%s, %d. %s\n%s" % [p.name, p.age_years, " and ".join(p.traits.map(func(key: String) -> String: return Data.traits[key].name)) if p.traits else p.bio, p.task.get("label", "Thinking")]
	_announce()
	_show_lessons()
	_inspect()


## Shows the newest Chronicle event as a message, once. Deaths and news of pinned people also stay up until dismissed.
## The first death on screen slows the game to normal speed, once.
func _announce() -> void:
	var sim := world.sim # shorthand
	var fresh: Array = [] # Chronicle events since the last look, newest first
	for k in range(sim.events.size() - 1, -1, -1):
		if sim.events[k].id <= _announced:
			break
		if sim.events[k].notable:
			fresh.append(sim.events[k])
	_announced = sim.events[-1].id if not sim.events.is_empty() else 0
	if fresh.is_empty():
		return
	tell(fresh[0].text)
	var quiet := _obituaries.is_empty() # whether no death was on screen
	var before := _obituaries.size() + _pinned_news.size() # news waiting until now
	fresh.reverse()
	for event in fresh:
		if event.kind == "death":
			_obituaries.append(event.who)
		elif event.kind == "hatch":
			_pinned_news.append(event.text + " It learns from your hand, and from whoever it follows. Click it, or its picture below, to see what it is thinking.")
			speed_chosen.emit(1)
			world.look_at_person(event.who)
		elif [event.who, event.whom].any(func(id: int) -> bool: return sim.people.has(id) and sim.people[id].pinned):
			_pinned_news.append(event.text)
	if quiet and not _obituaries.is_empty() and world.speed > 1.0:
		speed_chosen.emit(1)
	if _obituaries.size() + _pinned_news.size() != before:
		_show_news()


## Shows the oldest obituary still unread, else the last five lines of news about pinned people, else nothing.
func _show_news() -> void:
	Look.clear(_news)
	_news.visible = not (_obituaries.is_empty() and _pinned_news.is_empty())
	if not _news.visible:
		return
	var inside := VBoxContainer.new() # the words and the button
	_news.add_child(inside)
	if not _obituaries.is_empty():
		var p: Person = world.sim.people[_obituaries[0]] # who died
		_name_card(inside, p)
		Look.label(inside, world.sim.obituary(p), Art.EMBER, 14, 340)
		Look.button(inside, "Close" if _obituaries.size() == 1 else "Next", func() -> void:
			_obituaries.pop_front()
			_show_news())
	else:
		for line in _pinned_news.slice(-5):
			Look.label(inside, line, Art.BONE, 14, 340)
		Look.button(inside, "Close", func() -> void:
			_pinned_news = []
			_show_news())
	_news.reset_size()


## Adds person `p`'s picture, name, age, family and past to `parent`.
func _name_card(parent: Node, p: Person) -> void:
	var top := Look.row(parent) # picture beside name
	top.add_child(Portrait.new(p, 2.5))
	var words := VBoxContainer.new() # name and past
	top.add_child(words)
	Look.label(words, "%s, %d" % [p.name, p.age_years], Art.GOLD, 17)
	if not p.kin.is_empty():
		Look.label(words, world.sim.kin_line(p), Art.BONE, 13)
	Look.label(words, p.bio, Art.SLATE, 12, 200)
	for key in p.traits:
		Look.label(parent, "%s: %s" % [Data.traits[key].name, Data.traits[key].does.to_lower()], Art.FROST, 12, 270)


## Treats everything so far as already announced, for a game just opened.
func skip_news() -> void:
	_obituaries = []
	_pinned_news = []
	_show_news()
	_announced = world.sim.events[-1].id if not world.sim.events.is_empty() else 0


## The living in the order the list shows them: pinned people first.
func _listed() -> Array:
	return world.sim.pinned() + world.sim.living().filter(func(p: Person) -> bool: return not p.pinned)


## What the people list depends on, as text.
func _list_key() -> String:
	return str(world.sim.god != null) + str(_listed().map(func(p: Person) -> Array: return [p.id, p.pinned]))


## Builds the row again, for a new game, a pin, a death or the hatching: the hatchling, then the colonists. More people than fit scroll sideways.
func show_people() -> void:
	Look.clear(_people_box)
	_people = {}
	_people_key = _list_key()
	for p in ([world.sim.god] if world.sim.god else []) + _listed():
		var button := Button.new() # one colonist
		button.custom_minimum_size = Vector2(CARD, STRIP - 10)
		button.focus_mode = Control.FOCUS_NONE # Space pauses the game, not the last button
		button.toggle_mode = true
		button.pressed.connect(func() -> void: _open_person(p.id))
		_people_box.add_child(button)
		var inside := VBoxContainer.new() # picture, name and state
		inside.add_theme_constant_override("separation", 0)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		button.add_child(inside)
		var picture := Portrait.new(p, 1.5) # their face
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inside.add_child(picture)
		var name := Look.label(inside, p.name, Art.GOLD if p.pinned or p is God else Art.BONE, 12) # who it is
		var state := Look.label(inside, "", Art.LEAF, 11) # how they are, in a word
		for line in [name, state]:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			line.clip_text = true
		var light := ColorRect.new() # the same in colour
		light.custom_minimum_size.y = 4
		light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(light)
		_people[p.id] = {"button": button, "state": state, "light": light}
	_people_scroll.custom_minimum_size.x = mini(_people.size(), 11) * (CARD + 3) - 3


## Opens the pop-out about person `id` and finds them on the map, or closes it if it already shows them.
func _open_person(id: int) -> void:
	if picked.get("person", 0) == id:
		_close_inspector()
	else:
		world.look_at_person(id)


## Closes the pop-out.
func _close_inspector() -> void:
	world.selected = 0
	world.following = false
	world.picked.emit({})


## How person `p` is, as [one word, colour]: red for danger, yellow for trouble, green for well. The worst trouble comes first. The hatchling shows its pose.
func _state(p: Person) -> Array:
	if p is God:
		var pose := GodMind.pose(world.sim) # how it feels
		return [pose.capitalize(), Art.EMBER if pose in ["afraid", "angry", "howl"] else (Art.GOLD if pose in ["hungry", "guilty", "wary"] else Art.LEAF)]
	for trouble in [[p.hunger < 0.05, "Starving", Art.EMBER], [p.warmth < 0.1, "Freezing", Art.EMBER], [p.fallen, "Collapsed", Art.EMBER], [Body.untreated(p) and not p.wounds.is_empty(), "Bleeding", Art.EMBER], [not p.illness.is_empty(), "Ill", Art.EMBER], [Body.needs_bed(p), "Hurt", Art.EMBER], [p.condition < 0.6, "Weak", Art.EMBER], [world.sim.tick < p.break_until, "Upset", Art.EMBER], [p.hunger < 0.2, "Hungry", Art.GOLD], [p.warmth < 0.3, "Cold", Art.GOLD], [p.mood < 35.0, "Unhappy", Art.GOLD], [p.task.get("job", "") == "sleep", "Asleep", Art.LEAF], [p.rest < 0.15, "Tired", Art.GOLD]]:
		if trouble[0]:
			return [trouble[1], trouble[2]]
	return ["Well", Art.LEAF]


## Shows warnings, then the egg's lessons with the next one explained. After it hatches, the first steps of raising it take their place.
func _show_lessons() -> void:
	var sim := world.sim # shorthand
	var alerts := sim.alerts() # warnings now
	var steps: Array = Data.god.care if sim.god else Data.lessons # what to learn
	var finished := steps.filter(func(step: Dictionary) -> bool: return sim.tally.has("copied" if step.id == "copied" else "hand_" + step.id) if sim.god else sim.egg.lessons.has(step.id)) # what is done
	var key := str(alerts) + str(finished.size()) + str(sim.god != null) # what the panel depends on
	if key == _lessons_key:
		return
	_lessons_key = key
	Look.clear(_lessons)
	for line in alerts:
		Look.label(_lessons, line, Art.EMBER, 14, 250)
	var over := sim.god != null and finished.size() == steps.size() # nothing left to explain
	_lessons_frame.visible = not (over and alerts.is_empty())
	if over:
		return
	Look.label(_lessons, "Raising %s" % sim.god.name if sim.god else "The egg's first year", Art.GOLD, 15)
	var next_shown := false # true once the next lesson is explained
	for lesson in steps:
		var done: bool = lesson in finished # whether it is finished
		if done:
			Look.label(_lessons, "✓ " + lesson.title, Art.LEAF)
		if done:
			continue
		Look.label(_lessons, lesson.title, Art.SLATE if next_shown else Art.BONE)
		if not next_shown:
			next_shown = true
			Look.label(_lessons, lesson.goal, Art.BONE, 13, 250)
			Look.label(_lessons, lesson.help, Art.SLATE, 12, 250)


## Shows the picked person, tile or egg.
func _inspect() -> void:
	_inspector_frame.visible = not picked.is_empty()
	if picked.is_empty():
		return
	var focus := get_viewport().gui_get_hovered_control() # control under the mouse
	if focus is Button and _inspector.is_ancestor_of(focus) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return # rebuilding now would swallow the click
	Look.clear(_inspector)
	if picked.has("person") and world.sim.being(picked.person) is God:
		_inspect_god(world.sim.god)
	elif picked.has("person"):
		_inspect_person(world.sim.people[picked.person])
	elif picked.has("egg"):
		_inspect_egg()
	else:
		_inspect_tile(picked.tile)


## Shows person `p`: what they are doing, needs, what moves their mood, and recent memories.
func _inspect_person(p: Person) -> void:
	_name_card(_inspector, p)
	if not p.alive:
		Look.label(_inspector, world.sim.obituary(p), Art.EMBER, 13, 270)
		if p.eulogy:
			Look.label(_inspector, p.eulogy, Art.BONE, 13, 270)
		_show_story(p)
		return
	var buttons := Look.row(_inspector) # what the player can do
	Look.button(buttons, "Stop following" if world.following else "Follow", func() -> void: world.look_at_person(p.id, not world.following), "Keep the camera on them")
	if p.pinned or world.sim.pinned().size() < Sim.MAX_PINS:
		Look.button(buttons, "Unpin" if p.pinned else "Pin", func() -> void: commanded.emit({"do": "pin", "person": p.id, "on": not p.pinned}), "Pinned people come first in the list, and their news stays up until you close it. Three at most")
	Look.button(buttons, "How they are" if _story_open else "Their story", func() -> void: _story_open = not _story_open)
	if _story_open:
		_show_story(p)
		return
	Look.label(_inspector, p.task.get("label", "Thinking") + (" (your order)" if p.task.get("ordered", false) else ""))
	var needs := GridContainer.new() # two needs to a line, so the pop-out fits above the colonists
	needs.columns = 4
	_inspector.add_child(needs)
	for need in [["Mood", p.mood / 100.0], ["Food", p.hunger], ["Rest", p.rest], ["Warmth", p.warmth], ["Company", p.company], ["Health", p.condition]]:
		Look.label(needs, need[0], Art.BONE, 13).custom_minimum_size.x = 62
		Look.bar(needs, need[1], Look.health_colour(need[1]), 66)
	var special := Systems.lines("person_lines", [world.sim, p]).slice(0, 3) # what the systems say about them
	for line in special:
		Look.label(_inspector, line[0], {"good": Art.LEAF, "bad": Art.EMBER, "plain": Art.BONE}[line[1]], 13, 270)
	for line in Ties.strongest(world.sim, p, maxi(0, (2 if world.sim.god else 3) - special.size())):
		Look.label(_inspector, "%s %+d: %s" % [line[0].name, line[1], line[2].left(1).to_lower() + line[2].substr(1)], Art.LEAF if line[1] > 0 else Art.EMBER, 13, 270)
	var god := world.sim.god # shorthand
	if god and god.caretaker == p.id:
		Look.label(_inspector, "%s follows them" % god.name, Art.GOLD, 13)
	elif god:
		Look.button(_inspector, "Have %s follow them" % god.name, func() -> void: commanded.emit({"do": "caretaker", "person": p.id}), "It stays close to its caretaker, copies them most, and slowly takes after them")
	if god and p.god_reason:
		Look.label(_inspector, "%s %+d: %s" % [god.name, p.god_opinion, p.god_reason], Art.LEAF if p.god_opinion >= 0 else Art.EMBER, 13, 270)
	var prayer: Dictionary = world.sim.small_prayer # the open prayer
	var asking: bool = prayer.get("who", 0) == p.id # whether it is theirs
	if asking:
		Look.label(_inspector, "They asked %s %s." % [god.name, prayer.want], Art.FROST, 13, 270)
	var asks := Systems.lines("person_buttons", [world.sim, p]) # what the systems let the player do with them
	if not asks.is_empty():
		var line := HFlowContainer.new() # their buttons
		line.custom_minimum_size.x = 270
		_inspector.add_child(line)
		for ask in asks:
			Look.button(line, ask[0], func() -> void: commanded.emit(ask[1]), ask[2])
	Look.label(_inspector, "Why they feel this way", Art.GOLD, 13)
	var parts := world.sim.mood_parts(p) # reasons for their mood
	parts.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	for part in parts.slice(0, 2 if asking else (3 if world.sim.god else 4)):
		if absf(part[1]) >= 1.0:
			Look.label(_inspector, "%+d  %s" % [roundi(part[1]), part[0]], Art.LEAF if part[1] > 0 else Art.EMBER, 13)
	Look.label(_inspector, "Right-click anything to order it done now.", Art.SLATE, 12, 250)


## Shows the hatchling `g`: what it is thinking, what the hand can do and would teach now, its needs, and what it has learned.
func _inspect_god(g: God) -> void:
	var sim := world.sim # shorthand
	var top := Look.row(_inspector) # picture beside name
	top.add_child(Portrait.new(g, 2.5))
	var words := VBoxContainer.new() # name and nature
	top.add_child(words)
	var keeper := sim.being(g.caretaker) # who looks after it
	Look.label(words, "%s, %d days old" % [g.name, int((sim.tick - g.born) / sim.day_ticks())], Art.GOLD, 17)
	Look.label(words, "Follows %s" % keeper.name if keeper else "Follows nobody", Art.BONE, 13)
	Look.label(words, GodMind.nature(g), Art.FROST, 12, 190)
	var buttons := Look.row(_inspector) # looking
	Look.button(buttons, "Stop following" if world.following else "Follow", func() -> void: world.look_at_person(g.id, not world.following), "Keep the camera on it")
	Look.button(buttons, "The hand" if _story_open else "What it has learned", func() -> void: _story_open = not _story_open)
	if _story_open:
		_show_learned(g)
		return
	var thought := GodMind.thought(sim) # its reason
	Look.label(_inspector, g.task.get("label", "Looking around") + (": \"%s\"" % thought if thought else ""), Art.BONE, 14, 270)
	var deed := GodMind.lesson_now(sim, g) # what the hand would judge
	Look.label(_inspector, "Your hand would judge:", Art.GOLD, 13)
	Look.label(_inspector, "Nothing just now. A stroke is only kind, and a slap only frightens it." if deed.is_empty() else ("What it is doing: %s" if deed.has("plan") else "It %s") % deed.text, Art.BONE, 13, 270)
	var hand := GridContainer.new() # what the hand can do
	hand.columns = 3
	_inspector.add_child(hand)
	for act in HAND:
		Look.button(hand, "%s (%s)" % [act[1], act[2]], use_hand.bind(act[0]), act[3]).custom_minimum_size.x = 86
	var needs := GridContainer.new() # two needs to a line
	needs.columns = 4
	_inspector.add_child(needs)
	for need in [["Trust", g.trust], ["Food", g.hunger], ["Rest", g.rest], ["Warmth", g.warmth], ["Company", g.company], ["Play", g.play], ["Safety", g.safety]]:
		Look.label(needs, need[0], Art.GOLD if need[0] == "Trust" else Art.BONE, 13).custom_minimum_size.x = 62
		Look.bar(needs, need[1], Look.health_colour(need[1]), 66)
	Look.label(_inspector, "Right-click a tile, a log, food or a person to point at it.", Art.SLATE, 12, 270)


## Lists the strongest habits of the hatchling `g`, with who taught them, and who it likes and doesn't.
func _show_learned(g: God) -> void:
	var sim := world.sim # shorthand
	var best := GodMind.top_habits(g, 7) # its strongest habits
	Look.label(_inspector, "What it has learned", Art.GOLD, 13)
	if best.is_empty():
		Look.label(_inspector, "Nothing yet. It is watching.", Art.SLATE, 13)
	for key in best:
		var habit: Dictionary = g.habits[key] # one habit
		Look.label(_inspector, "%+d  %s%s" % [roundi(habit.value * 100), GodMind.habit_name(sim, key), "" if habit.by == "" else ", from " + habit.by], Art.LEAF if habit.value > 0 else Art.EMBER, 12, 270)
	var known := sim.living() # everyone, most liked first
	known.sort_custom(func(a: Person, b: Person) -> bool: return g.opinion.get(a.id, 0) > g.opinion.get(b.id, 0))
	Look.label(_inspector, "Who it likes most: %s" % ", ".join(known.slice(0, 3).map(func(p: Person) -> String: return p.name)), Art.BONE, 13, 270)
	Look.label(_inspector, "Green habits it does more, red ones less. Your hand counts for more than anyone else's word.", Art.SLATE, 12, 270)


## The hand does `act`. Pointing and throwing need a tile, so they go in the player's hand as a tool first.
func use_hand(act: String) -> void:
	var g := world.sim.god # shorthand
	if g == null:
		tell("The egg has not hatched yet")
		return
	if act in ["point", "throw"]:
		world.set_tool({"do": "hand", "act": act})
		tell("Click where it should go" if act == "point" else "Click where the stick should land")
		return
	var deed := GodMind.lesson_now(world.sim, g) # what is being judged
	match act:
		"stroke": tell("%s will do more of that: %s" % [g.name, deed.text] if not deed.is_empty() else "%s leans into your hand" % g.name)
		"slap": tell("%s will do less of that: %s" % [g.name, deed.text] if not deed.is_empty() else "%s doesn't know what that was for" % g.name)
		"feed": tell("%s isn't hungry" % g.name if g.hunger > 0.9 else ("%s eats from your hand" % g.name if world.sim._brain.food_for(world.sim, g) else "There is no food to give it"))
		"hold": tell("%s stops, and waits for you to let go" % g.name)
	if g.cell.z != world.layer or not get_viewport().get_visible_rect().has_point(world.to_screen(world.shown.get(g.id, Vector2.ZERO))):
		world.look_at_person(g.id) # the player should see what they did
	world.use_hand(act)
	commanded.emit({"do": "hand", "act": act})


## Lists the last things that happened to person `p`, newest first.
func _show_story(p: Person) -> void:
	Look.label(_inspector, "Their story", Art.GOLD, 13)
	for event in world.sim.story(p, 5 if p.alive else 4): # as many as fit above the colonists
		Look.label(_inspector, "%s: %s" % [Sim.date(event.day), event.text], Art.BONE, 12, 270)


## Shows how the egg is.
func _inspect_egg() -> void:
	var egg := world.sim.egg # shorthand
	Look.label(_inspector, "The egg", Art.GOLD, 17)
	Look.label(_inspector, {"calm": "It rests. You can feel a slow heartbeat.", "cold": "It is cold to the touch, and very quiet.", "glow": "Light moves under the shell, in time with the song.", "stir": "Something inside is moving.", "grief": "Its light has gone out. It knows.", "afraid": "It trembles when the wind rises."}[egg.feeling], Art.BONE, 13, 250)
	for need in [["Warmth", egg.warmth], ["Company", egg.attention], ["Waking", egg.wake]]:
		var line := Look.row(_inspector) # one value
		Look.label(line, need[0]).custom_minimum_size.x = 76
		Look.bar(line, need[1], Look.health_colour(need[1]) if need[0] != "Waking" else Art.GOLD, 170)
	Look.label(_inspector, "A fire within four tiles warms it. So does anyone with the Egg job.", Art.SLATE, 12, 250)


## Shows what is on tile `c`.
func _inspect_tile(c: Vector3i) -> void:
	var sim := world.sim # shorthand
	var map := sim.map # shorthand
	var i := WorldMap.index(c) # the tile
	var b: Building = sim.buildings.get(map.building_at[i], sim.buildings.get(map.floor_plan_at[i])) # building or plan there
	if b and b.kind == "grave":
		_inspect_person(sim.people[b.owner])
		return
	Look.label(_inspector, ["Grass", "Soil", "Rock", "Water", "Earth", "Dug ground", "Open air", "Crater ash", "Old stone"][map.terrain[i]] if map.floor_at[i] == 0 else "Wooden floor", Art.GOLD, 16)
	if b:
		_inspect_building(b)
	var item: Item = sim.items.get(map.item_at[i]) # stack there
	if item:
		Look.label(_inspector, "%d %s" % [item.count, Data.items[item.kind].name] + ("" if not Data.items[item.kind].has("spoils") else ", %d%% fresh" % roundi(item.fresh * 100)))
		if item.keeper:
			Look.label(_inspector, "Hidden by %s" % sim.being(item.keeper).name, Art.EMBER, 13)
	match map.feature[i]:
		WorldMap.Feature.TREE: Look.label(_inspector, "A fir tree, worth %d wood" % Doer.TREE_WOOD)
		WorldMap.Feature.BUSH: Look.label(_inspector, "Berry bush, %d%% ripe" % roundi(map.growth[i] * 100))
		WorldMap.Feature.RUIN: Look.label(_inspector, "A ruin, worth 2 stone and 3 scrap")
		WorldMap.Feature.CROP: Look.label(_inspector, "Turnips, %d%% ripe" % roundi(map.growth[i] * 100))
	if map.is_solid(i) and map.building_at[i] == 0:
		return
	var room := map.room_of(i) # room there, -1 outdoors
	Look.label(_inspector, ("Room of %d tiles, " % map.all_rooms()[room].size() if room >= 0 else "Outdoors, ") + "%d°C" % roundi(sim.temp_at(c)), Art.FROST, 13)


## Shows building or plan `b`.
func _inspect_building(b: Building) -> void:
	var info: Dictionary = Data.buildings[b.kind] # what it is
	Look.label(_inspector, info.name + ("" if b.built else " (planned)"))
	if not b.built:
		var left := world.sim.missing(b) # materials still to bring
		for kind in left:
			Look.label(_inspector, "Needs %d more %s" % [left[kind], Data.items[kind].name], Art.EMBER, 13)
		return
	if info.has("fuel"):
		Look.label(_inspector, ("Burning" if b.lit else "Not burning") + ", %d of %d wood" % [roundi(b.fuel), info.fuel], Art.BONE, 13)
	if b.owner:
		Look.label(_inspector, "%s's bed" % world.sim.people[b.owner].name, Art.BONE, 13)
	Look.button(_inspector, "Keep it" if b.removing else "Take it down", func() -> void: commanded.emit({"do": "cancel" if b.removing else "remove", "cells": [b.cell]}), "Half the materials come back")


## Key shortcuts for tools and windows. `event` is a key press no window used.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_B: _open_tools("Build")
		KEY_Z: _open_tools("Zones")
		KEY_M: _open_tools("Marks")
		KEY_O: _open_tools("Orders")
		KEY_X: world.set_tool({"do": "remove", "drag": "fill"})
		KEY_C: world.set_tool({"do": "cancel", "drag": "fill"})
		KEY_E: use_hand("stroke")
		KEY_Q: use_hand("slap")
		KEY_F: use_hand("feed")
		KEY_R: use_hand("hold")
		KEY_G: use_hand("point")
		KEY_T: use_hand("throw")
		KEY_P: window_asked.emit("work")
		KEY_V: window_asked.emit("village")
		KEY_H: window_asked.emit("chronicle")
		KEY_F1: window_asked.emit("tuning")
		KEY_F2: window_asked.emit("report")
		KEY_TAB: world.set_layer(world.layer + 1 if world.layer < 1 else -1)
		KEY_SPACE: speed_chosen.emit(-1)
		KEY_1: speed_chosen.emit(1)
		KEY_2: speed_chosen.emit(3)
		KEY_3: speed_chosen.emit(6)
		KEY_ESCAPE:
			if not world.tool.is_empty():
				world.set_tool({})
			elif _tools_open != "":
				_open_tools(_tools_open)
			else:
				window_asked.emit("menu")
		_: return
	get_viewport().set_input_as_handled()
