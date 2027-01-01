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
## The player clicked a warning. `page` is the page of the Village window about it.
signal page_asked(page: String)

## Seconds between refreshes of the numbers. Unit: seconds.
const REFRESH := 0.2
## Height of the row of colonists. Unit: pixels.
const STRIP := 78
## Space between the row of colonists and what is written about the ground. Unit: pixels.
const GROUND_GAP := 24
## Tabs of a colonist's card, key -> name on the button. Systems add lines to them by key.
const TABS := {"work": "Work", "gear": "Gear", "thoughts": "Thoughts", "ties": "Relationships", "history": "History", "health": "Health"}
## Width and height of the open tab. Unit: pixels.
const CARD_BODY := Vector2i(388, 270)
## Pages of the hatchling's panel, key -> [button, hint].
const GOD_PAGES := {"hand": ["Hand", "Praise it, scold it, feed it, and see what it needs"], "body": ["Body", "How old and how big it is, and what that means"], "learned": ["Learned", "Its habits, and who it likes"]}
## Width of the warnings and the goal on the left. Unit: pixels.
const LESSONS_WIDTH := 250
## Width of one colonist in that row. Unit: pixels.
const CARD := 58
## Width of the open group of tools. Unit: pixels.
const TOOLS_WIDTH := 740
## Zone tools: name, zone number and explanation.
const ZONES := [["Storage", WorldMap.Zone.STORE, "Anything can be stored here."], ["Food store", WorldMap.Zone.LARDER, "Only food is stored here. Put it somewhere cold, such as a cellar."], ["Field", WorldMap.Zone.FIELD, "Turnips are sown here. Brown soil grows them fastest."], ["Herb field", WorldMap.Zone.HERBS, "Herbs are sown here, for the herb bench. They ripen as turnips do."], ["Keep clean", WorldMap.Zone.CLEAN, "Sweepers look after these tiles. With no such zone they sweep every room."], ["Den", WorldMap.Zone.DEN, "The god sleeps here, warm and calm. 4 tiles for one the size of a dog, 16 for a horse and 36 for a house. A big god can't come indoors."], ["Feeding ground", WorldMap.Zone.FEEDING, "People keep a day of the god's food here, and leave it alone. 2, 6 or 12 tiles."], ["Play space", WorldMap.Zone.PLAY, "The god plays here by itself when it is bored. 9, 25 or 49 tiles."]]
## Mark tools: name, mark number, explanation and atlas place.
const MARKS := [["Chop trees", WorldMap.Mark.CHOP, "Fell trees for wood.", Art.ITEM], ["Dig and salvage", WorldMap.Mark.MINE, "Dig rock and earth on any layer, and take ruins apart for stone and scrap.", Art.ITEM + 1], ["Pick berries", WorldMap.Mark.PICK, "Berries are picked whenever they ripen.", Art.ITEM + 4]]

## What the hand does: name in GodMind.hand(), button, key and explanation.
const HAND := [["stroke", "Stroke", "E", "Praise what it just did, or what it is about to do"], ["slap", "Slap", "Q", "Scold what it just did, or stop what it is about to do. With nothing to scold, it only learns to fear you"], ["feed", "Feed", "F", "Give it something from the stores"], ["hold", "Hold", "R", "Hold it still for five seconds"], ["point", "Point", "G", "Send it to a place, or to do something with what is there. A right-click does the same"], ["throw", "Throw", "T", "Throw a stick for it"]]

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
## The last button in the bar, which opens _more. Unit: none. Range: one. Changed by: set once by _build_top().
var _more_button: Button
## Counts that the systems add above the stores under More, such as faith. Unit: none. Range: one row, often empty. Changed by: refresh().
var _counts: HBoxContainer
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
## Buttons of the tool groups, by name, and of Remove and Clear, by the order they give. Unit: none. Range: six. Changed by: _build_bottom().
var _commands: Dictionary = {}
## Buttons that open a window, by its name. Unit: none. Range: six. Changed by: _build_top(), _build_bottom().
var _opens: Dictionary = {}
## What the Orders group offers now. Unit: none. Range: as Systems tools(). Changed by: _fill_tools().
var _orders: Array = []
## Holds the inspector's contents. Unit: none. Range: one. Changed by: _inspect().
var _inspector := VBoxContainer.new()
## Frame of the inspector, hidden when nothing is picked. Unit: none. Range: one. Changed by: _inspect().
var _inspector_frame := PanelContainer.new()
## Its close button. Unit: none. Range: one. Changed by: _build_sides().
var _close: Button
## What is on the tile under the mouse, as see-through text with no panel, which clicks go through. Nate asked for it so. Unit: none. Range: one, hidden while the pop-out is open. Changed by: _show_ground().
var _ground := VBoxContainer.new()
## The tile it tells about. Unit: tiles. Range: any tile, or Vector3i.MAX for none. Changed by: _process().
var _ground_tile := Vector3i.MAX
## Lessons and warnings. Unit: none. Range: one. Changed by: _show_lessons().
var _lessons := VBoxContainer.new()
## Frame of the lessons and warnings. Unit: none. Range: one. Changed by: _show_lessons().
var _lessons_frame := PanelContainer.new()
## Lets them scroll when there are more than fit above the commands. Unit: none. Range: one. Changed by: never.
var _lessons_area := ScrollContainer.new()
## The goal on screen; see _next_goal(). Unit: none. Range: an entry of data/guide.json, data/lessons.json or the care steps, or empty. Changed by: _show_lessons().
var _goal: Dictionary = {}
## The place on the map that the goal means. Unit: tiles. Range: any tile, or Vector3i.MAX for none. Changed by: _show_lessons().
var _near := Vector3i.MAX
## Draws the ring around the place the goal means, under every panel. Unit: none. Range: one. Changed by: never.
var _ring := Control.new()
## Draws the frame around the button the goal points at. Unit: none. Range: one. Changed by: never.
var _pointer := Control.new()
## Frame of the commands at the bottom left. Unit: none. Range: one. Changed by: set once by _build_bottom().
var _commands_box: PanelContainer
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
## Page of the hatchling's panel that is open. Unit: none. Range: a key of GOD_PAGES. Changed by: clicking its buttons.
var _god_page: String = "hand"
## Tab open on a colonist's card. Unit: none. Range: a key of TABS. Changed by: clicking a tab.
var _tab: String = "thoughts"
## What the frame of the card now shown was built for; see _frame_key(). Unit: none. Range: "" when no card is up. Changed by: _inspect().
var _card_key: String = ""
## The dead person's card whose History tab was last opened by itself. Unit: none. Range: a value of picked. Changed by: _inspect().
var _dead_shown: Dictionary = {}
## Row holding the health summary of the card. Unit: none. Range: one, or null. Changed by: _inspect_person().
var _card_strip: HBoxContainer
## Column holding the open tab of the card. Unit: none. Range: one, or null. Changed by: _inspect_person().
var _card_body: VBoxContainer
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
	root.add_child(_ring)
	_build_top()
	_build_sides()
	_build_bottom()
	root.add_child(_pointer)
	for over in [_ring, _pointer]:
		over.set_anchors_preset(Control.PRESET_FULL_RECT)
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_ring.draw.connect(_draw_ring)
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
	_date.custom_minimum_size.x = 250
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
	_opens.village = Look.choice(bar, "Village", false, func() -> void: window_asked.emit("village"), "V: pages about health, work and everything the village runs")
	_opens.chronicle = Look.choice(bar, "Chronicle", false, func() -> void: window_asked.emit("chronicle"), "H: what has happened here")
	_opens.tuning = Look.choice(bar, "Tuning", false, func() -> void: window_asked.emit("tuning"), "F1: change the rules while you play")
	_opens.report = Look.choice(bar, "Report", false, func() -> void: window_asked.emit("report"), "F2: save this moment with a note")
	_opens.menu = Look.choice(bar, "Menu", false, func() -> void: window_asked.emit("menu"), "Esc: save, load and new game")
	bar.add_child(VSeparator.new())
	_stores.food = _store_count(bar, "Food", "meal")
	for kind in ["wood", "stone"]:
		_stores[kind] = _store_count(bar, Data.items[kind].name.capitalize(), kind)
	_more_button = Look.button(bar, "More", func() -> void: _more.visible = not _more.visible, "Everything else in store, with faith and ichor") # opens the rest
	_more_button.toggle_mode = true


## Adds the picture of item `kind` and its count to `parent`, called `text`. Returns the count's label.
func _store_count(parent: Node, text: String, kind: String) -> Label:
	var picture := TextureRect.new() # the item's icon
	picture.texture = Art.icon(Art.item_place(kind))
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.tooltip_text = "Everything people can eat, cooked or raw" if text == "Food" else "%s: %s" % [text, Data.items[kind].meaning]
	parent.add_child(picture)
	var out := Look.label(parent, "0") # the count
	out.custom_minimum_size.x = 30
	return out


## Builds the lessons on the left, the pop-out about whoever was clicked on the right, and the list of other stores under the bar.
func _build_sides() -> void:
	root.add_child(_lessons_frame)
	_place(_lessons_frame, Control.PRESET_TOP_LEFT, 8)
	_lessons_frame.offset_top = 52
	_lessons_area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lessons_area.add_child(_lessons)
	_lessons_frame.add_child(_lessons_area)
	_lessons.minimum_size_changed.connect(_fit_lessons)
	root.add_child(_inspector_frame)
	_place(_inspector_frame, Control.PRESET_BOTTOM_RIGHT, 8)
	root.add_child(_ground)
	_place(_ground, Control.PRESET_BOTTOM_RIGHT, 16)
	_ground.modulate.a = 0.65
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_frame.add_child(_inspector)
	_close = Look.button(_inspector_frame, "×", _close_inspector, "Close") # sits over the top right corner
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_inspector_frame.visible = false
	root.add_child(_more)
	_place(_more, Control.PRESET_TOP_RIGHT, 8)
	_more.offset_top = 52
	_more.visible = false
	var rows := VBoxContainer.new() # one row for each other kind
	_more.add_child(rows)
	_counts = Look.row(rows)
	var grid := GridContainer.new() # the kinds, two to a line so that they fit a small screen
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	rows.add_child(grid)
	for kind in Data.items:
		if kind in ["wood", "stone"]:
			continue
		var line := Look.row(grid) # one kind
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
	_commands_box = frame
	var grid := GridContainer.new() # the commands, two to a row
	grid.columns = 2
	frame.add_child(grid)
	for group in ["Build", "Zones", "Marks", "Orders"]:
		_commands[group] = Look.choice(grid, group, false, _open_tools.bind(group), {"Build": "B: walls, furniture and stairs", "Zones": "Z: storage, fields, cleaning and grounds for the god", "Marks": "M: chop, dig and pick", "Orders": "O: everything else that is pointed at a place"}[group])
	_commands.remove = Look.choice(grid, "Remove", false, func() -> void: world.set_tool({"do": "remove", "drag": "fill"} if world.tool.get("do", "") != "remove" else {}), "X: cancel plans and take down buildings")
	_commands.cancel = Look.choice(grid, "Clear", false, func() -> void: world.set_tool({"do": "cancel", "drag": "fill"} if world.tool.get("do", "") != "cancel" else {}), "C: cancel plans, zones and marks, and leave buildings alone")
	_opens.work = Look.choice(grid, "Work", false, func() -> void: window_asked.emit("work"), "P: who does which job")
	for button in grid.get_children():
		button.custom_minimum_size = Vector2(84, 40)
	var strip := _panel(Control.PRESET_BOTTOM_RIGHT) # the colonists
	strip.custom_minimum_size.y = STRIP
	strip.add_theme_stylebox_override("panel", Look.box(Color(Art.NIGHT, 0.94), Art.INK, 5))
	_people_box.add_theme_constant_override("separation", 3)
	_people_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_people_scroll.add_child(_people_box)
	strip.add_child(_people_scroll)
	var raise := func() -> void: # keeps what is above the row clear of it, as it grows with its scroll bar
		for above in [[_inspector_frame, 14], [_ground, GROUND_GAP + 8]]:
			above[0].offset_bottom = -strip.size.y - above[1]
			above[0].offset_top = above[0].offset_bottom
	strip.resized.connect(raise)
	raise.call()
	_message = Look.label(root, "", Art.GOLD, 16)
	_place(_message, Control.PRESET_CENTER_BOTTOM, STRIP + 14)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 6)
	_message.add_theme_color_override("font_outline_color", Art.INK)


## Opens tool group `group`, or closes it if it is open.
func _open_tools(group: String) -> void:
	world.set_tool({})
	_tools_open = "" if _tools_open == group else group
	_fill_tools()


## Shows the buttons of the open tool group.
func _fill_tools() -> void:
	_tools_frame.visible = _tools_open != ""
	Look.clear(_tools)
	match _tools_open:
		"Build":
			for kind in Data.buildings:
				var info: Dictionary = Data.buildings[kind] # what it is
				if info.has("hidden") or not Research.knows(world.sim, info.get("idea", "")):
					continue
				_tool_button(info.name, {"do": "build", "kind": kind, "drag": info.get("drag", "")}, "%s. %s" % [_cost(kind), info.desc], Art.building_place(kind))
		"Zones":
			for zone in ZONES:
				if zone[1] == WorldMap.Zone.HERBS and not Research.knows(world.sim, "remedies"):
					continue
				_tool_button(zone[0], {"do": "zone", "zone": zone[1], "drag": "fill"}, "Drag over tiles. " + zone[2])
		"Marks":
			for mark in MARKS:
				_tool_button(mark[0], {"do": "mark", "mark": mark[1], "drag": "fill"}, "Drag over tiles. " + mark[2], mark[3])
		"Orders":
			_orders = Systems.lines("tools", [world.sim])
			for tool in _orders:
				_tool_button(tool[0], tool[1], tool[2])
	_show_tool()


## Adds a button called `text` that puts `tool` in the player's hand. `hint` explains it and `icon` is an atlas place.
func _tool_button(text: String, tool: Dictionary, hint: String, icon: int = -1) -> void:
	var press := func() -> void: # what pressing it does: some orders need no tile
		if tool.has("now"):
			commanded.emit(tool)
			_fill_tools()
		else:
			world.set_tool(tool)
	var out := Look.button(_tools, text, press, hint, icon) # the button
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
	for key in _commands:
		_commands[key].set_pressed_no_signal(key == world.tool.get("do", "") or (key == _tools_open and world.tool.get("do", "") not in ["remove", "cancel"]))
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


## Lights up the button of the open window `name`, or none if it is "".
func show_window(name: String) -> void:
	for key in _opens:
		_opens[key].set_pressed_no_signal(key == name)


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
	_pointer.queue_redraw()
	_ring.queue_redraw()
	_message_left -= delta
	if _message_left <= 0.0:
		_message.text = ""
	_wait -= delta
	if _wait <= 0.0 and world.sim:
		_wait = REFRESH
		refresh()
		_ground_tile = Vector3i.MAX # tell it again, as it may have changed
	if world.sim:
		var c := world.mouse_tile() # tile under the mouse
		if get_viewport().gui_get_hovered_control() or _inspector_frame.visible or not WorldMap.inside(c):
			_ground.visible = false
			_ground_tile = Vector3i.MAX
		elif c != _ground_tile:
			_ground_tile = c
			_show_ground(c)


## Brings every number and bar up to date.
func refresh() -> void:
	if _tools_open == "Orders" and _orders != Systems.lines("tools", [world.sim]) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): # someone was called up or sent off
		_fill_tools()
	var sim := world.sim # shorthand
	_date.text = "%s   %02d:%02d   %d°C%s" % [Sim.date(sim.day), int(sim.day_time * 24), int(sim.day_time * 1440) % 60, roundi(sim.outdoor), "  Storm" if sim.storm else ""]
	for kind in _stores:
		_stores[kind].text = str(sim.food_stock() if kind == "food" else sim.stock(kind))
	Look.clear(_counts)
	for count in Systems.lines("counts", [sim]):
		var label := Look.label(_counts, "%s %s" % [count[0], count[1]], Art.BONE, 14) # one count
		label.tooltip_text = count[2]
		label.mouse_filter = Control.MOUSE_FILTER_PASS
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
	for event in fresh:
		if Cast.tells(sim, event):
			tell(event.text)
			break
	var quiet := _obituaries.is_empty() # whether no death was on screen
	var before := _obituaries.size() + _pinned_news.size() # news waiting until now
	fresh.reverse()
	for event in fresh:
		if event.kind == "death":
			_obituaries.append(event.who)
		elif event.kind == "hatch":
			_pinned_news.append(event.text + " It learns from your hand, and from whoever it follows. Click it, or its picture below, to see what it is thinking.")
			_slow()
			world.look_at_person(event.who)
		elif [event.who, event.whom].any(func(id: int) -> bool: return sim.people.has(id) and sim.people[id].pinned):
			_pinned_news.append(event.text)
	if quiet and not _obituaries.is_empty():
		_slow()
	if _obituaries.size() + _pinned_news.size() != before:
		_show_news()


## Something serious happened: slows or stops the game, as the player chose.
func _slow() -> void:
	var now := Settings.serious(int(world.speed)) # the speed it should have
	if now != int(world.speed):
		speed_chosen.emit(now)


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


## The living in the order the list shows them: pinned people first, then those the game follows closely.
func _listed() -> Array:
	var cast: Dictionary = world.sim.state.cast["in"] # those it follows
	var rest := world.sim.living().filter(func(p: Person) -> bool: return not p.pinned) # everyone who isn't pinned
	return world.sim.pinned() + rest.filter(func(p: Person) -> bool: return cast.has(p.id)) + rest.filter(func(p: Person) -> bool: return not cast.has(p.id))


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
		var picture := Portrait.new(p, 1.5 if Look.text == 1.0 else 1.2, Forms.look(world.sim) if p is God else {}) # their face, smaller beside large text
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
		if Forms.hidden(world.sim):
			return ["Unclear", Art.SLATE]
		var pose := GodMind.pose(world.sim) # how it feels
		return [pose.capitalize(), Art.EMBER if pose in ["afraid", "angry", "howl"] else (Art.GOLD if pose in ["hungry", "guilty", "wary"] else Art.LEAF)]
	for trouble in [[p.hunger < 0.05, "Starving", Art.EMBER], [p.warmth < 0.1, "Freezing", Art.EMBER], [p.fallen, "Collapsed", Art.EMBER], [Body.untreated(p) and not p.wounds.is_empty(), "Bleeding", Art.EMBER], [not p.illness.is_empty(), "Ill", Art.EMBER], [Body.needs_bed(p), "Hurt", Art.EMBER], [p.condition < 0.6, "Weak", Art.EMBER], [p.drafted, "Called up", Art.GOLD], [world.sim.tick < p.break_until, "Upset", Art.EMBER], [p.hunger < 0.2, "Hungry", Art.GOLD], [p.warmth < 0.3, "Cold", Art.GOLD], [p.mood < 35.0, "Unhappy", Art.GOLD], [p.task.get("job", "") == "sleep", "Asleep", Art.LEAF], [p.rest < 0.15, "Tired", Art.GOLD]]:
		if trouble[0]:
			return [trouble[1], trouble[2]]
	return ["Well", Art.LEAF]


## The goal to show now, as an entry with words and a "way", or an empty dictionary: the first year's, then the first steps of raising the hatchling.
func _next_goal() -> Dictionary:
	var sim := world.sim # shorthand
	if not Settings.of("play", "guide") or Mortal.gone(sim) or sim.living().is_empty():
		return {}
	if sim.god == null:
		return Guide.now(sim)
	for step in Data.god.care:
		if not sim.tally.has("copied" if step.id == "copied" else "hand_" + step.id):
			var out: Dictionary = step.duplicate() # the step, pointing at the god
			out.way = {"person": sim.god.id}
			return out
	return {}


## Shows warnings, then the one goal to reach now. Clicking either leads to where something can be done about it.
func _show_lessons() -> void:
	var sim := world.sim # shorthand
	var warnings := sim.warnings() # what is wrong now, each with a way
	_goal = _next_goal()
	_near = Guide.place(sim, _goal.way.near) if _goal.get("way", {}).has("near") else Vector3i.MAX
	var key := str(warnings) + str(_goal) # what the panel depends on
	if key == _lessons_key:
		return
	_lessons_key = key
	Look.clear(_lessons)
	for one in warnings:
		_link(one[0], one[1], Art.EMBER, 14)
	_lessons_frame.visible = not (warnings.is_empty() and _goal.is_empty())
	if not _goal.is_empty():
		Look.label(_lessons, _goal.title, Art.GOLD, 15)
		if _goal.has("way"):
			_link(_goal.goal, _goal.way, Art.BONE, 14)
		else:
			Look.label(_lessons, _goal.goal, Art.BONE, 14, LESSONS_WIDTH)
		Look.label(_lessons, _goal.help, Art.SLATE, 12, LESSONS_WIDTH)
	_fit_lessons()


## Makes the panel of warnings as high as they are, but no higher than the room above the commands.
func _fit_lessons() -> void:
	var room := root.size.y - _lessons_frame.offset_top - _commands_box.size.y - 40 # pixels between its top and the commands, less the edges
	_lessons_area.custom_minimum_size.y = minf(_lessons.get_combined_minimum_size().y, room)
	_lessons_frame.reset_size()


## Adds a button reading `words` in `colour` at `points` size to the lessons. It leads along `way`.
func _link(words: String, way: Dictionary, colour: Color, points: int) -> void:
	var link := Look.button(_lessons, words, go.bind(way), "Click to go there") # the button
	link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link.custom_minimum_size.x = LESSONS_WIDTH
	link.add_theme_font_size_override("font_size", roundi(points * Look.text))
	link.add_theme_color_override("font_color", colour)


## Takes the player along `way`, to where something can be done; see ui/guide.gd for what a way holds.
func go(way: Dictionary) -> void:
	if way.has("person") and world.sim.being(way.person):
		world.look_at_person(way.person)
	if way.has("near") or way.has("cell"):
		var c: Vector3i = way.cell if way.has("cell") else Guide.place(world.sim, way.near) # the tile it is about
		if c != Vector3i.MAX:
			world.look_at_tile(c)
	if way.has("group"):
		if _tools_open != way.group:
			_open_tools(way.group)
		var button := _tool_named(way.get("tool", "")) # the tool it is about
		if button and not button.get_meta("tool").has("now"): # an order that acts at once is left to the player
			world.set_tool(button.get_meta("tool"))
	if way.has("page"):
		page_asked.emit(way.page)
	if way.has("window"):
		window_asked.emit(way.window)
	if way.has("speed"):
		speed_chosen.emit(way.speed)


## The button of tool `name` in the open group, or null.
func _tool_named(name: String) -> Button:
	for child in _tools.get_children():
		if child.text.to_lower() == name.to_lower():
			return child
	return null


## The button that the goal on screen points at, or null if it points at none or the player has just used it.
func _pointed() -> Control:
	var way: Dictionary = _goal.get("way", {}) # where it leads
	if way.has("group"):
		if _tools_open != way.group:
			return _commands[way.group]
		var button := _tool_named(way.tool) # the tool to take
		return null if button == null or button.button_pressed else button
	if way.has("page"):
		return _opens.village
	if way.has("speed"):
		return _speeds[int(way.speed)]
	if way.has("person") and picked.get("person", 0) != way.person and _people.has(way.person):
		return _people[way.person].button
	return null


## The colour of what points: gold that comes and goes, or stays when the player chose no flickering.
func _beat() -> Color:
	return Color(Art.GOLD, 1.0 if Settings.of("screen", "calm") else 0.75 + 0.25 * sin(Time.get_ticks_msec() / 250.0))


## Draws a gold frame around the button the goal points at.
func _draw_pointer() -> void:
	var button := _pointed() # what to press
	if button and button.is_visible_in_tree():
		_pointer.draw_rect(button.get_global_rect().grow(4), _beat(), false, 3.0)


## Draws a ring on the map around the place the goal means.
func _draw_ring() -> void:
	if not _goal.is_empty() and _near != Vector3i.MAX and _near.z == world.layer:
		var at := world.to_screen(WorldView.tile_middle(_near)) # middle of the ring
		var wide := 4.5 if _goal.way.near == "egg" else 1.0 # its radius in tiles
		_ring.draw_arc(at, world.to_screen(WorldView.tile_middle(_near) + Vector2(wide * Art.TILE, 0)).x - at.x, 0.0, TAU, 48, _beat(), 2.0)


## Shows the picked person, tile or egg.
func _inspect() -> void:
	if picked.has("tile"): # only what is built has anything to press; the mouse tells the rest
		var there: Building = world.sim.buildings.get(world.sim.map.building_at[WorldMap.index(picked.tile)]) # what stands there
		if there == null or not there.built:
			picked = {}
	_inspector_frame.visible = not picked.is_empty()
	if picked.is_empty():
		return
	var focus := get_viewport().gui_get_hovered_control() # control under the mouse
	if focus is Button and _inspector.is_ancestor_of(focus) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return # rebuilding now would swallow the click
	var p: Person = null if not picked.has("person") else world.sim.being(picked.person) # who is shown, if anyone
	if p == null and picked.has("tile"): # a grave shows who lies in it
		var grave: Building = world.sim.buildings.get(world.sim.map.building_at[WorldMap.index(picked.tile)]) # what stands there
		if grave and grave.kind == "grave":
			p = world.sim.people[grave.owner]
	if p and p.id in world.sim.people and not p.alive and picked != _dead_shown: # their story comes first
		_dead_shown = picked
		_tab = "history"
	var key := _frame_key(p) if p and not p is God and not p is Creature else "" # what the card depends on
	if key and key == _card_key:
		_fill_card(p)
		return
	_card_key = key
	Look.clear(_inspector)
	if p is God:
		_inspect_god(world.sim.god)
	elif p is Creature:
		Look.label(_inspector, p.name, Art.GOLD, 17)
		Look.label(_inspector, p.task.get("label", "Watching"), Art.BONE, 13, 250)
		Look.bar(_inspector, p.condition, Look.health_colour(p.condition), 170)
		for line in Systems.lines("creature_lines", [world.sim, p]):
			Look.label(_inspector, line[0], Look.tone(line[1]), 13, 250)
		_show_asks(_inspector, Systems.lines("creature_buttons", [world.sim, p]))
	elif p:
		_inspect_person(p)
	elif picked.has("egg"):
		_inspect_egg()
	else:
		_tell_tile(_inspector, picked.tile)
		var b: Building = world.sim.buildings[world.sim.map.building_at[WorldMap.index(picked.tile)]] # what stands there
		Look.button(_inspector, "Keep it" if b.removing else "Take it down", func() -> void: commanded.emit({"do": "cancel" if b.removing else "remove", "cells": [b.cell]}), "Half the materials come back")


## Writes what is on tile `c` above the row of colonists.
func _show_ground(c: Vector3i) -> void:
	_ground.visible = true
	Look.clear(_ground)
	_tell_tile(_ground, c)
	for line in _ground.get_children():
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if line is Label: # a dark edge, so it reads over anything
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			line.add_theme_constant_override("outline_size", 5)
			line.add_theme_color_override("font_outline_color", Art.INK)


## Shows the card of person `p`: their picture, six tabs, a strip that always shows their health, and the open tab below. Nate drew this layout.
func _inspect_person(p: Person) -> void:
	var top := Look.row(_inspector) # picture beside the tabs
	var frame := PanelContainer.new() # frame of the picture
	frame.add_theme_stylebox_override("panel", Look.box(Art.INK, Color("55546e"), 6))
	frame.add_child(Portrait.new(p, 4.0))
	top.add_child(frame)
	var side := VBoxContainer.new() # name, tabs and health strip
	top.add_child(side)
	var title := Look.row(side) # name and what the player can do with the card
	Look.label(title, "%s, %d" % [p.name, p.age_years], Art.GOLD, 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if p.here():
		Look.choice(title, "Follow", world.following, func() -> void: world.look_at_person(p.id, not world.following), "Keep the camera on them")
		if p.pinned or world.sim.pinned().size() < Sim.MAX_PINS:
			Look.choice(title, "Pin", p.pinned, func() -> void: commanded.emit({"do": "pin", "person": p.id, "on": not p.pinned}), "Pinned people come first in the list, and their news stays up until you close it. Three at most")
	var gap := Control.new() # room for the close button
	gap.custom_minimum_size.x = 26
	title.add_child(gap)
	var tabs := Look.row(side) # the six tabs
	tabs.add_theme_constant_override("separation", 2)
	for name in TABS:
		var tab := Look.choice(tabs, TABS[name], name == _tab, func() -> void: # its button
			_tab = name
			refresh())
		tab.add_theme_font_size_override("font_size", roundi(12 * Look.text))
	var strip := PanelContainer.new() # the health summary
	strip.add_theme_stylebox_override("panel", Look.box(Art.INK, Color("55546e"), 5))
	side.add_child(strip)
	_card_strip = Look.row(strip)
	var body := PanelContainer.new() # frame of the open tab
	body.add_theme_stylebox_override("panel", Look.box(Color(Art.INK, 0.6), Color("55546e"), 8))
	_inspector.add_child(body)
	var area := ScrollContainer.new() # long tabs scroll
	area.custom_minimum_size = Vector2(CARD_BODY.x + 14, CARD_BODY.y)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(area)
	_card_body = VBoxContainer.new()
	_card_body.custom_minimum_size.x = CARD_BODY.x
	area.add_child(_card_body)
	_fill_card(p)


## What the frame of `p`'s card depends on, as text. While it stays the same only the words inside change, so a scrolled tab stays where it is.
func _frame_key(p: Person) -> String:
	return str([p.id, p.here(), p.pinned, world.following, _tab, p.age_years, world.sim.pinned().size() < Sim.MAX_PINS])


## Fills the health strip and the open tab of `p`'s card.
func _fill_card(p: Person) -> void:
	Look.clear(_card_strip)
	Look.clear(_card_body)
	if p.alive:
		Look.label(_card_strip, "Health", Art.BONE, 13)
		Look.bar(_card_strip, p.condition, Look.health_colour(p.condition), 70)
		var worst := Body.person_lines(world.sim, p, "health").slice(0, 1) # what is wrong with them, if anything
		var state := Look.label(_card_strip, worst[0][0] if not worst.is_empty() and worst[0][1] != "plain" else _state(p)[0], _state(p)[1], 13) # in words
		state.clip_text = true
		state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		Look.label(_card_strip, "Dead", Art.EMBER, 13)
	call("_tab_" + _tab, p)
	for line in Systems.lines("person_lines", [world.sim, p, _tab]):
		Look.label(_card_body, line[0], Look.tone(line[1]), 13, CARD_BODY.x)
	if p.here():
		_show_asks(_card_body, Systems.lines("person_buttons", [world.sim, p, _tab]))


## Adds a button to `parent` for each of `asks`: its text, the order it gives and a hint.
func _show_asks(parent: Node, asks: Array) -> void:
	if asks.is_empty():
		return
	var row := HFlowContainer.new() # the buttons
	parent.add_child(row)
	for ask in asks:
		Look.button(row, ask[0], func() -> void: commanded.emit(ask[1]), ask[2])


## The Work tab of `p`: what they are doing, and which jobs come first.
func _tab_work(p: Person) -> void:
	Look.label(_card_body, ("Away from the village" if p.away else p.task.get("label", "Thinking")) + (" (your order)" if p.task.get("ordered", false) else ""), Art.BONE, 14, CARD_BODY.x)
	Look.label(_card_body, "Jobs", Art.GOLD, 13)
	for level in Brain.LEVELS:
		var jobs := Data.jobs.keys().filter(func(job: String) -> bool: return p.priorities.get(job, 0) == level).map(func(job: String) -> String: return Data.jobs[job].name) # jobs at this level
		if not jobs.is_empty():
			Look.label(_card_body, "%d  %s" % [level, ", ".join(jobs)], Art.BONE, 13, CARD_BODY.x)
	Look.button(_card_body, "Change jobs", func() -> void: window_asked.emit("work"), "P: who does which job")
	if p.here():
		Look.label(_card_body, "Right-click anything to order it done now.", Art.SLATE, 12, CARD_BODY.x)


## The Gear tab of `p`: what they wear and fight with, how much of its life is left, and what is in their hands.
func _tab_gear(p: Person) -> void:
	for slot in Data.more.craft.own.slots:
		var has: Dictionary = p.gear.get(slot, {}) # what they have there: kind and wear
		Look.label(_card_body, slot.capitalize(), Art.GOLD, 13)
		if has.is_empty():
			var spare := Data.items.keys().any(func(kind: String) -> bool: return Data.items[kind].get("slot", "") == slot and world.sim.stock(kind) > 0) # whether the store has one
			var why := "" # why they have none, for someone who is here
			if p.here():
				why = ". They are too young for one" if p.age_years < Squads.ADULT else ". They will fetch one from the store" if spare else ". There is none in store. Make some at a workbench"
			Look.label(_card_body, "None" + why, Art.SLATE, 13, CARD_BODY.x)
			continue
		var left: float = 1.0 - has.wear # share of its life left
		var line := _item_line(has.kind, Heirlooms.called(world.sim, has) if has.has("heirloom") else Quality.title(has.kind, has).capitalize()) # its picture, name and life left
		Look.bar(line, left, Look.health_colour(left), 90)
		Look.label(line, "%d%% left" % roundi(left * 100), Look.health_colour(left), 13)
		Look.label(_card_body, Data.items[has.kind].meaning + ".", Art.SLATE, 12, CARD_BODY.x)
	Look.label(_card_body, "In their hands", Art.GOLD, 13)
	if p.carry_count > 0:
		_item_line(p.carry_kind, Factions.goods([Quality.key(p.carry_kind, p.carry_mark), p.carry_count]))
	else:
		Look.label(_card_body, "Nothing", Art.SLATE, 13)


## Adds a row to the open tab with the picture of item `kind` and `text` beside it. Returns the row.
func _item_line(kind: String, text: String) -> HBoxContainer:
	var line := Look.row(_card_body) # the row
	var picture := TextureRect.new() # its picture
	picture.texture = Art.icon(Art.item_place(kind))
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	line.add_child(picture)
	Look.label(line, text, Art.BONE, 13)
	return line


## The Thoughts tab of `p`: needs, what moves their mood, what they asked for and what they are like.
func _tab_thoughts(p: Person) -> void:
	var needs := GridContainer.new() # two needs to a line
	needs.columns = 4
	_card_body.add_child(needs)
	for need in [["Mood", p.mood / 100.0], ["Food", p.hunger], ["Rest", p.rest], ["Warmth", p.warmth], ["Company", p.company]]:
		Look.label(needs, need[0], Art.BONE, 13).custom_minimum_size.x = 66
		Look.bar(needs, need[1], Look.health_colour(need[1]), 90)
	var prayer: Dictionary = world.sim.small_prayer # the open prayer
	if prayer.get("who", 0) == p.id:
		Look.label(_card_body, "They asked %s %s." % [world.sim.god.name, prayer.want], Art.FROST, 13, CARD_BODY.x)
	Look.label(_card_body, "Why they feel this way", Art.GOLD, 13)
	var parts := world.sim.mood_parts(p) # reasons for their mood
	parts.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	for part in parts:
		if absf(part[1]) >= 1.0:
			Look.label(_card_body, "%+d  %s" % [roundi(part[1]), part[0]], Art.LEAF if part[1] > 0 else Art.EMBER, 13, CARD_BODY.x)
	if not p.traits.is_empty():
		Look.label(_card_body, "What they are like", Art.GOLD, 13)
	for key in p.traits:
		Look.label(_card_body, "%s: %s" % [Data.traits[key].name, Data.traits[key].does.to_lower()], Art.FROST, 13, CARD_BODY.x)


## The Relationships tab of `p`: family, what they think of others and why, and the hatchling.
func _tab_ties(p: Person) -> void:
	if not p.kin.is_empty():
		Look.label(_card_body, world.sim.kin_line(p), Art.GOLD, 13, CARD_BODY.x)
	var strong := Ties.strongest(world.sim, p, 99) # everyone they feel something about
	for line in strong:
		Look.label(_card_body, "%s %+d: %s" % [line[0].name, line[1], line[2].left(1).to_lower() + line[2].substr(1)], Art.LEAF if line[1] > 0 else Art.EMBER, 13, CARD_BODY.x)
	if strong.is_empty():
		Look.label(_card_body, "No strong feelings about anyone yet.", Art.SLATE, 13)
	var god := world.sim.god # shorthand
	if god == null:
		return
	if p.god_reason:
		Look.label(_card_body, "%s %+d: %s" % [god.name, p.god_opinion, p.god_reason], Art.LEAF if p.god_opinion >= 0 else Art.EMBER, 13, CARD_BODY.x)
	if god.caretaker == p.id:
		Look.label(_card_body, "%s follows them" % god.name, Art.GOLD, 13)
	elif p.here():
		Look.button(_card_body, "Have %s follow them" % god.name, func() -> void: commanded.emit({"do": "caretaker", "person": p.id}), "It stays close to its caretaker, copies them most, and slowly takes after them")


## The History tab of `p`: their past, what has happened to them here, and how they died.
func _tab_history(p: Person) -> void:
	if not p.alive:
		Look.label(_card_body, world.sim.obituary(p), Art.EMBER, 13, CARD_BODY.x)
		if p.eulogy:
			Look.label(_card_body, p.eulogy, Art.BONE, 13, CARD_BODY.x)
	Look.label(_card_body, p.bio, Art.SLATE, 13, CARD_BODY.x)
	for event in world.sim.story(p, 30):
		Look.label(_card_body, "%s: %s" % [Sim.date(event.day), event.text], Art.BONE, 12, CARD_BODY.x)


## The Health tab of `p`: how they are, before Body adds their wounds, illness and scars.
func _tab_health(p: Person) -> void:
	Look.label(_card_body, "Overall health %d%%" % roundi(p.condition * 100), Look.health_colour(p.condition), 14)
	Look.label(_card_body, "Walks at %d%% and works at %d%% of their best." % [roundi(Body.walk_pace(p) * 100), roundi(Body.work_pace(p) * 100)], Art.BONE, 13, CARD_BODY.x)


## Shows the hatchling `g`: what it is thinking, what the hand can do and would teach now, its needs, and what it has learned.
func _inspect_god(g: God) -> void:
	var sim := world.sim # shorthand
	var top := Look.row(_inspector) # picture beside name
	top.add_child(Portrait.new(g, 2.5, Forms.look(sim)))
	var words := VBoxContainer.new() # name and nature
	top.add_child(words)
	var keeper := sim.being(g.caretaker) # who looks after it
	Look.label(words, "%s, %d days old" % [g.name, int((sim.tick - g.born) / sim.day_ticks())], Art.GOLD, 17)
	Look.label(words, "Follows %s" % keeper.name if keeper else "Follows nobody", Art.BONE, 13)
	Look.label(words, GodMind.nature(g), Art.FROST, 12, 190)
	var buttons := Look.row(_inspector) # looking
	Look.choice(buttons, "Follow", world.following, func() -> void: world.look_at_person(g.id, not world.following), "Keep the camera on it")
	for page in GOD_PAGES:
		Look.choice(buttons, GOD_PAGES[page][0], _god_page == page, func() -> void: _god_page = page, GOD_PAGES[page][1])
	if _god_page == "learned":
		_show_learned(g)
		return
	if _god_page == "body":
		for line in Systems.lines("god_lines", [sim, g]):
			Look.label(_inspector, line[0], Look.tone(line[1]), 13, 270)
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
	var shown := [["Trust", g.trust], ["Food", g.hunger], ["Rest", g.rest], ["Warmth", g.warmth], ["Company", g.company], ["Play", g.play], ["Safety", g.safety]] # needs the player may know
	if Forms.hidden(sim):
		shown = shown.slice(0, 2)
		Look.label(_inspector, "What it feels is hard to read. Its shape is all you have to go by, until it trusts you (%d)." % roundi(GodMind.HIGH * 100), Art.FROST, 13, 270)
	for need in shown:
		Look.label(needs, need[0], Art.GOLD if need[0] == "Trust" else Art.BONE, 13).custom_minimum_size.x = 62
		Look.bar(needs, need[1], Look.health_colour(need[1]), 66)
	for line in Deeds.trust_lines(sim, g):
		Look.label(_inspector, line[0], Look.tone(line[1]), 13, 270)
	_show_asks(_inspector, Systems.lines("god_buttons", [sim, g]))


## Lists the strongest habits of the hatchling `g`, with who taught them, and who it likes and doesn't.
func _show_learned(g: God) -> void:
	var sim := world.sim # shorthand
	for line in Vows.lines(sim):
		Look.label(_inspector, line[0], Look.tone(line[1]), 13, 270)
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
		tell("There is no god here now" if Mortal.gone(world.sim) else "The egg has not hatched yet")
		return
	if act in ["point", "throw"]:
		world.set_tool({"do": "hand", "act": act})
		tell("Click where it should go" if act == "point" else "Click where the stick should land")
		return
	var deed := GodMind.lesson_now(world.sim, g) # what is being judged
	match act:
		"stroke": tell("%s will do more of that: %s" % [g.name, deed.text] if not deed.is_empty() else Forms.say(world.sim, "%s leans into your hand") % g.name)
		"slap": tell("%s will do less of that: %s" % [g.name, deed.text] if not deed.is_empty() else "%s doesn't know what that was for" % g.name)
		"feed": tell("%s isn't hungry" % g.name if g.hunger > 0.9 else ("%s eats from your hand" % g.name if GodMind.hand_food(world.sim, g) else "There is no food to give it"))
		"hold": tell("%s stops, and waits for you to let go" % g.name)
	if g.cell.z != world.layer or not get_viewport().get_visible_rect().has_point(world.to_screen(world.shown.get(g.id, Vector2.ZERO))):
		world.look_at_person(g.id) # the player should see what they did
	world.use_hand(act)
	commanded.emit({"do": "hand", "act": act})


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


## Writes what is on tile `c` into `inside`.
func _tell_tile(inside: Control, c: Vector3i) -> void:
	var sim := world.sim # shorthand
	var map := sim.map # shorthand
	var i := WorldMap.index(c) # the tile
	var b: Building = sim.buildings.get(map.building_at[i], sim.buildings.get(map.floor_plan_at[i])) # building or plan there
	Look.label(inside, ["Grass", "Soil", "Rock", "Water", "Earth", "Dug ground", "Open air", "Crater ash", "Old stone"][map.terrain[i]] if map.floor_at[i] == 0 else "Wooden floor", Art.GOLD, 16)
	if b:
		_tell_building(inside, b)
	var item: Item = sim.items.get(map.item_at[i]) # stack there
	if item:
		Look.label(inside, Factions.goods([Quality.key(item.kind, item.mark), item.count]) + ("" if not Data.items[item.kind].has("spoils") else ", %d%% fresh" % roundi(item.fresh * 100)))
		if item.mark.has("heirloom"):
			Look.label(inside, Heirlooms.called(sim, item.mark) + (". Worn out" if item.fresh <= 0.0 else ""), Art.GOLD, 13)
		if item.keeper:
			Look.label(inside, "Hidden by %s" % sim.being(item.keeper).name, Art.EMBER, 13)
	match map.feature[i]:
		WorldMap.Feature.TREE: Look.label(inside, "A fir tree, worth %d wood" % Doer.TREE_WOOD)
		WorldMap.Feature.BUSH: Look.label(inside, "Berry bush, %d%% ripe" % roundi(map.growth[i] * 100))
		WorldMap.Feature.RUIN: Look.label(inside, "A ruin, worth 2 stone, 3 scrap and 1 cloth")
		WorldMap.Feature.CROP: Look.label(inside, "%s, %d%% ripe" % ["Herbs" if map.zone[i] == WorldMap.Zone.HERBS else "Turnips", roundi(map.growth[i] * 100)])
	var wild := Workplaces.ready(sim, i) if c.z == 0 else "" # clay or herbs to gather here
	if wild:
		Look.label(inside, "Clay to dig" if wild == "clay" else "Herbs growing wild", Art.LEAF, 13)
	if map.tired.get(i, 0.0) > 0.05:
		Look.label(inside, "Tired soil: crops grow %d%% slower until it rests" % roundi(map.tired[i] * 100), Art.EMBER, 13)
	if c.z == 0 and map.terrain[i] in [WorldMap.Terrain.GRASS, WorldMap.Terrain.SOIL] and Happenings.parched(sim, i):
		Look.label(inside, "Far from water: crops grow %d%% slower here" % roundi((1.0 - Happenings.DRY) * 100), Art.EMBER, 13)
	if map.is_solid(i) and map.building_at[i] == 0:
		return
	var room := map.room_of(i) # room there, -1 outdoors
	Look.label(inside, ("%s of %d tiles, " % [Rooms.title(sim, room), map.all_rooms()[room].size()] if room >= 0 else "Outdoors, ") + "%d°C" % roundi(sim.temp_at(c)), Art.FROST, 13)
	if room >= 0:
		Look.label(inside, Rooms.about(sim, room), Art.BONE, 13, 270)


## Writes about building or plan `b` into `inside`.
func _tell_building(inside: Control, b: Building) -> void:
	var info: Dictionary = Data.buildings[b.kind] # what it is
	Look.label(inside, info.name + ("" if b.built else " (planned)"))
	if not b.built:
		var left := world.sim.missing(b) # materials still to bring
		for kind in left:
			Look.label(inside, "Needs %d more %s" % [left[kind], Data.items[kind].name], Art.EMBER, 13)
		return
	if info.has("fuel"):
		Look.label(inside, ("Burning" if b.lit else "Not burning") + ", %d of %d wood" % [roundi(b.fuel), info.fuel], Art.BONE, 13)
	if b.owner > 0:
		Look.label(inside, "%s's bed" % world.sim.people[b.owner].name, Art.BONE, 13)
	for line in Systems.lines("building_lines", [world.sim, b]):
		Look.label(inside, line[0], Look.tone(line[1]), 13, 270)


## Key shortcuts for tools and windows. `event` is a key press no window used.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		if not world.tool.is_empty():
			world.set_tool({})
		elif _tools_open != "":
			_open_tools(_tools_open)
		else:
			window_asked.emit("menu")
		get_viewport().set_input_as_handled()
		return
	match Settings.action(event.physical_keycode):
		"build": _open_tools("Build")
		"zones": _open_tools("Zones")
		"marks": _open_tools("Marks")
		"orders": _open_tools("Orders")
		"remove": world.set_tool({"do": "remove", "drag": "fill"})
		"clear": world.set_tool({"do": "cancel", "drag": "fill"})
		"stroke": use_hand("stroke")
		"slap": use_hand("slap")
		"feed": use_hand("feed")
		"hold": use_hand("hold")
		"point": use_hand("point")
		"throw": use_hand("throw")
		"work": window_asked.emit("work")
		"village": window_asked.emit("village")
		"chronicle": window_asked.emit("chronicle")
		"tuning": window_asked.emit("tuning")
		"report": window_asked.emit("report")
		"layer": world.set_layer(world.layer + 1 if world.layer < 1 else -1)
		"pause": speed_chosen.emit(-1)
		"speed_1": speed_chosen.emit(1)
		"speed_3": speed_chosen.emit(3)
		"speed_6": speed_chosen.emit(6)
		_: return
	get_viewport().set_input_as_handled()
