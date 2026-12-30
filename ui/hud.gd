class_name Hud
extends CanvasLayer
## The menus around the world: date and stores, people, tools, the inspector and the lessons.
## Bigger windows, such as tuning and reports, are in windows.gd.

## The player gave a command to the simulation.
signal commanded(order: Dictionary)
## The player chose a speed: 0 to pause, else 1, 3 or 6.
signal speed_chosen(value: int)
## The player opened window `name`.
signal window_asked(name: String)

## Seconds between refreshes of the numbers. Unit: seconds.
const REFRESH := 0.2
## Zone tools: name, zone number and explanation.
const ZONES := [["Storage", WorldMap.Zone.STORE, "Anything can be stored here."], ["Food store", WorldMap.Zone.LARDER, "Only food is stored here. Put it somewhere cold, such as a cellar."], ["Field", WorldMap.Zone.FIELD, "Turnips are sown here. Brown soil grows them fastest."], ["Keep clean", WorldMap.Zone.CLEAN, "Sweepers look after these tiles. With no such zone they sweep every room."]]
## Mark tools: name, mark number, explanation and atlas place.
const MARKS := [["Chop trees", WorldMap.Mark.CHOP, "Fell trees for wood.", Art.ITEM], ["Dig and salvage", WorldMap.Mark.MINE, "Dig rock and earth on any layer, and take ruins apart for stone and scrap.", Art.ITEM + 1], ["Pick berries", WorldMap.Mark.PICK, "Berries are picked whenever they ripen.", Art.ITEM + 4]]

## World in view. Unit: none. Range: one. Changed by: set once by Main.
var world: WorldView
## Everything in the interface sits in this. Unit: none. Range: one. Changed by: never.
var root := Control.new()
## What the inspector shows: "person", "tile" or "egg" with its value. Unit: none. Range: see WorldView.picked. Changed by: clicking.
var picked: Dictionary = {}

## Seconds until the next refresh. Unit: seconds. Range: 0 to REFRESH. Changed by: every frame.
var _wait: float = 0.0
## Date, time and temperature. Unit: none. Range: any text. Changed by: refresh().
var _date: Label
## Store counts, item kind -> label. Unit: pieces. Range: one for each kind. Changed by: refresh().
var _stores: Dictionary = {}
## Speed buttons, speed -> button. Unit: none. Range: 0, 1, 3 and 6. Changed by: show_speed().
var _speeds: Dictionary = {}
## Layer buttons, layer -> button. Unit: none. Range: -1 to 1. Changed by: _show_tool().
var _layers: Dictionary = {}
## Rows of the people list, person ID -> its "mood" bar and "doing" label. Unit: none. Range: the living. Changed by: show_people().
var _people: Dictionary = {}
## Holds the people list. Unit: none. Range: one. Changed by: show_people().
var _people_box := VBoxContainer.new()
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


## Builds the bar along the top: date, stores, layers, speeds and menu.
func _build_top() -> void:
	var bar := Look.row(_panel(Control.PRESET_TOP_WIDE, 0)) # the bar
	_date = Look.label(bar, "", Art.GOLD)
	_date.custom_minimum_size.x = 310
	for kind in Data.items:
		var picture := TextureRect.new() # the item's icon
		picture.texture = Art.icon(Art.item_place(kind))
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		picture.tooltip_text = "%s: %s" % [Data.items[kind].name.capitalize(), Data.items[kind].meaning]
		bar.add_child(picture)
		_stores[kind] = Look.label(bar, "0")
		_stores[kind].custom_minimum_size.x = 34
	var space := Control.new() # pushes the rest to the right
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(space)
	for z in [-1, 0, 1]:
		_layers[z] = Look.button(bar, ["Below", "Ground", "Above"][z + 1], func() -> void: world.set_layer(z), "Tab moves to the next layer")
		_layers[z].toggle_mode = true
	bar.add_child(VSeparator.new())
	for value in [0, 1, 3, 6]:
		_speeds[value] = Look.button(bar, "Pause" if value == 0 else "%d×" % value, func() -> void: speed_chosen.emit(value), {0: "Space", 1: "Key 1", 3: "Key 2", 6: "Key 3"}[value])
		_speeds[value].toggle_mode = true
	bar.add_child(VSeparator.new())
	Look.button(bar, "Menu", func() -> void: window_asked.emit("menu"), "Esc: save, load and new game")


## Builds the people list on the left, and lessons and the inspector on the right.
func _build_sides() -> void:
	var left := _panel(Control.PRESET_TOP_LEFT, 0) # people list
	left.offset_top = 52
	left.offset_left = 8
	left.add_child(_people_box)
	var right := VBoxContainer.new() # right-hand column
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	_place(right, Control.PRESET_TOP_RIGHT, 8)
	right.offset_top = 52
	_lessons_frame.add_child(_lessons)
	right.add_child(_lessons_frame)
	_inspector_frame.add_child(_inspector)
	_inspector_frame.visible = false
	right.add_child(_inspector_frame)


## Builds the tools along the bottom, with room for messages above them.
func _build_bottom() -> void:
	var column := VBoxContainer.new() # everything at the bottom
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	_place(column, Control.PRESET_CENTER_BOTTOM, 8)
	_message = Look.label(column, "", Art.GOLD, 16)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 6)
	_message.add_theme_color_override("font_outline_color", Art.INK)
	_tools_frame.visible = false
	_tools.custom_minimum_size.x = 700
	var inside := VBoxContainer.new() # tools, then their explanation
	inside.add_child(_tools)
	_hint = Look.label(inside, "", Art.SLATE, 13, 700)
	_tools_frame.add_child(inside)
	column.add_child(_tools_frame)
	var frame := PanelContainer.new() # frame of the main row
	column.add_child(frame)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bar := Look.row(frame) # the main row
	for group in ["Build", "Zones", "Marks"]:
		Look.button(bar, group, _open_tools.bind(group), {"Build": "B: walls, furniture and stairs", "Zones": "Z: storage, fields and cleaning", "Marks": "M: chop, dig and pick"}[group])
	Look.button(bar, "Remove", func() -> void: world.set_tool({"do": "remove", "drag": "fill"}), "X: cancel plans and take down buildings")
	Look.button(bar, "Clear", func() -> void: world.set_tool({"do": "cancel", "drag": "fill"}), "C: cancel plans, zones and marks, and leave buildings alone")
	bar.add_child(VSeparator.new())
	Look.button(bar, "Work", func() -> void: window_asked.emit("work"), "P: who does which job")
	Look.button(bar, "Chronicle", func() -> void: window_asked.emit("chronicle"), "H: what has happened here")
	Look.button(bar, "Tuning", func() -> void: window_asked.emit("tuning"), "F1: change the rules while you play")
	Look.button(bar, "Report", func() -> void: window_asked.emit("report"), "F2: save this moment with a note")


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
				_tool_button(info.name, {"do": "build", "kind": kind, "drag": info.get("drag", "")}, "%s. %s" % [_cost(kind), info.desc], Art.BUILDING[kind])
		"Zones":
			for zone in ZONES:
				_tool_button(zone[0], {"do": "zone", "zone": zone[1], "drag": "fill"}, "Drag over tiles. " + zone[2])
		"Marks":
			for mark in MARKS:
				_tool_button(mark[0], {"do": "mark", "mark": mark[1], "drag": "fill"}, "Drag over tiles. " + mark[2], mark[3])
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
		_stores[kind].text = str(sim.stock(kind))
	var living := sim.living() # everyone here
	if _list_key() != _people_key:
		show_people()
	for p in living:
		_people[p.id].mood.value = p.mood / 100.0
		_people[p.id].mood.get_theme_stylebox("fill").bg_color = Look.health_colour(p.mood / 100.0)
		_people[p.id].doing.text = p.task.get("label", "Thinking")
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
		elif [event.who, event.whom].any(func(id: int) -> bool: return id != 0 and sim.people[id].pinned):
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
	return str(_listed().map(func(p: Person) -> Array: return [p.id, p.pinned]))


## Builds the people list again, for a new game, a pin or a death. More than ten people show only the first ten.
func show_people() -> void:
	Look.clear(_people_box)
	_people = {}
	_people_key = _list_key()
	for p in _listed():
		var button := Button.new() # one person's row
		button.custom_minimum_size = Vector2(196, 38)
		button.tooltip_text = "%s, %d. %s\nClick to find them; right-click the ground to give an order." % [p.name, p.age_years, " and ".join(p.traits.map(func(key: String) -> String: return Data.traits[key].name)) if p.traits else p.bio]
		button.pressed.connect(func() -> void: world.look_at_person(p.id))
		_people_box.add_child(button)
		button.visible = _people.size() < 10
		var inside := Look.row(button) # its contents
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(Portrait.new(p))
		var words := VBoxContainer.new() # name over what they are doing
		words.add_theme_constant_override("separation", -3)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(words)
		Look.label(words, p.name, Art.GOLD if p.pinned else Art.BONE)
		var doing := Look.label(words, "", Art.SLATE, 11) # what they are doing
		doing.clip_text = true
		_people[p.id] = {"mood": Look.bar(inside, 0.5, Art.LEAF, 36), "doing": doing}


## Shows warnings, then the egg's lessons with the next one explained.
func _show_lessons() -> void:
	var sim := world.sim # shorthand
	var alerts := sim.alerts() # warnings now
	var brief := not picked.is_empty() # leave room for the inspector
	var key := str(alerts) + str(sim.egg.lessons.keys()) + str(brief) # what the panel depends on
	if key == _lessons_key:
		return
	_lessons_key = key
	Look.clear(_lessons)
	for line in alerts:
		Look.label(_lessons, line, Art.EMBER, 14, 250)
	if brief and sim.egg.lessons.size() == Data.lessons.size():
		_lessons_frame.visible = not alerts.is_empty()
		return
	_lessons_frame.visible = true
	Look.label(_lessons, "The egg's first year", Art.GOLD, 15)
	var next_shown := false # true once the next lesson is explained
	for lesson in Data.lessons:
		var done := sim.egg.lessons.has(lesson.id) # whether it is finished
		if brief:
			if not done:
				Look.label(_lessons, "%s: %s" % [lesson.title, lesson.goal.to_lower()], Art.BONE, 13, 250)
				return
		elif done:
			Look.label(_lessons, "✓ " + lesson.title, Art.LEAF)
		if done or brief:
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
	if picked.has("person"):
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
	for need in [["Mood", p.mood / 100.0], ["Food", p.hunger], ["Rest", p.rest], ["Warmth", p.warmth], ["Company", p.company], ["Health", p.condition]]:
		var line := Look.row(_inspector) # one need
		Look.label(line, need[0]).custom_minimum_size.x = 76
		Look.bar(line, need[1], Look.health_colour(need[1]), 170)
	var friend := 0 # ID of the person they like best
	for id in p.opinion:
		if world.sim.people[id].alive and p.opinion[id] > p.opinion.get(friend, Sim.FELLOW_OPINION):
			friend = id
	if friend:
		Look.label(_inspector, "Closest to %s" % world.sim.people[friend].name, Art.BONE, 13)
	var foe := p.opinion.keys().filter(func(id: int) -> bool: return p.opinion[id] <= -20 and world.sim.people[id].alive) # people they can't stand
	if not foe.is_empty():
		Look.label(_inspector, "Can't stand %s" % world.sim._names(foe.map(func(id: int) -> Person: return world.sim.people[id])), Art.EMBER, 13)
	Look.label(_inspector, "Why they feel this way", Art.GOLD, 13)
	var parts := world.sim.mood_parts(p) # reasons for their mood
	parts.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	for part in parts.slice(0, 5):
		if absf(part[1]) >= 1.0:
			Look.label(_inspector, "%+d  %s" % [roundi(part[1]), part[0]], Art.LEAF if part[1] > 0 else Art.EMBER, 13)
	Look.label(_inspector, "Right-click anything to order it done now.", Art.SLATE, 12, 250)


## Lists the last things that happened to person `p`, newest first.
func _show_story(p: Person) -> void:
	Look.label(_inspector, "Their story", Art.GOLD, 13)
	for event in world.sim.story(p):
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
	Look.label(_inspector, ["Grass", "Soil", "Rock", "Water", "Earth", "Dug ground", "Open air", "Crater ash", "Old stone"][map.terrain[i]] if map.floor_at[i] == 0 else "Wooden floor", Art.GOLD, 16)
	var b: Building = sim.buildings.get(map.building_at[i], sim.buildings.get(map.floor_plan_at[i])) # building or plan there
	if b and b.kind == "grave":
		Look.clear(_inspector)
		_inspect_person(sim.people[b.owner])
		return
	if b:
		_inspect_building(b)
	var item: Item = sim.items.get(map.item_at[i]) # stack there
	if item:
		Look.label(_inspector, "%d %s" % [item.count, Data.items[item.kind].name] + ("" if not Data.items[item.kind].has("spoils") else ", %d%% fresh" % roundi(item.fresh * 100)))
		if item.keeper:
			Look.label(_inspector, "Hidden by %s" % sim.people[item.keeper].name, Art.EMBER, 13)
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
		KEY_X: world.set_tool({"do": "remove", "drag": "fill"})
		KEY_C: world.set_tool({"do": "cancel", "drag": "fill"})
		KEY_P: window_asked.emit("work")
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
