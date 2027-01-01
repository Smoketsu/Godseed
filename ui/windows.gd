class_name Windows
extends CanvasLayer
## The larger windows: work, Chronicle, tuning, report, menu and the end of the year. Only one is open at a time.

## The player gave a command to the simulation.
signal commanded(order: Dictionary)
## The player asked for something Main does: "new" or "new_hatched" (seed), "save" (name), "load" (name), "take_out" (name of a save to download), "bring_in" (a save file to add), "replay" (folder), "report" (note), "again" (a new game in the same country) or "quit".
signal asked(what: String, value: String)
## A window opened or closed.
signal toggled(open: bool)

## Groups of pages in the Village window, in order. Each page in ui/pages names its own.
const AREAS: Array[String] = ["People", "Village", "Beyond", "The god"]
## Entries of the Chronicle shown at first, and added by its button. Showing all of a long game at once stopped the picture. Unit: entries.
const PAGE := 120

## World in view. Unit: none. Range: one. Changed by: set once by Main.
var world: WorldView

## Name of the open window. Unit: none. Range: "" for none, "work", "village", "chronicle", "tuning", "report", "menu", "year" or "last". Changed by: open(), close().
var current: String = ""
## True while a report is being replayed. Unit: none. Range: true or false. Changed by: Main.
var replaying: bool = false
## Land for the next new game. Unit: none. Range: a key of data/biomes.json, or "" to leave it to the seed. Changed by: the menu.
var land: String = ""
## Form of the god in the next new game. Unit: none. Range: a key of "forms" in data/more/forms.json, or "" to leave it to the seed. Changed by: the menu.
var form: String = ""

## Full-screen parent of the window. Unit: none. Range: one. Changed by: never.
var _root := Control.new()
## Frame of the open window. Unit: none. Range: one, or null when closed. Changed by: open(), close().
var _frame: PanelContainer
## Draws the open page of the Village window again. Unit: none. Range: a function, or nothing before one was open. Changed by: _fill_village().
var _again := Callable()
## Page of the Village window that is open. Unit: none. Range: a system with a script in ui/pages. Changed by: choosing one.
var _page: String = "body"
## What the Chronicle shows: "events" and "talk". Unit: none. Range: true or false each. Changed by: the buttons at its top.
var _chronicle: Dictionary = {"events": true, "talk": true}
## Words typed in the report window, kept if it is closed by mistake. Unit: none. Range: any text. Changed by: typing, sending.
var _note: String = ""


## Prepares an empty layer above the rest of the interface.
func _ready() -> void:
	layer = 3
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Look.theme()
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)


## Opens window `name`, or closes it if it is already open.
func open(name: String) -> void:
	var same := current == name # whether to close instead
	close()
	if same:
		return
	current = name
	_frame = PanelContainer.new()
	_root.add_child(_frame)
	var inside := VBoxContainer.new() # the window's contents
	_frame.add_child(inside)
	var top := Look.row(inside) # title and close button
	var title := Look.label(top, {"work": "Work", "village": "The village", "chronicle": "The Chronicle", "tuning": "Tuning", "report": "Report this moment", "menu": "Godseed", "year": "A year at the crater", "last": "The last page"}[name], Art.GOLD, 20) # window title
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Look.button(top, "Close", close, "Esc")
	call("_fill_" + name, inside)
	var side := Control.PRESET_CENTER_RIGHT if name == "tuning" else Control.PRESET_CENTER # tuning stays aside so the game can be watched
	_frame.set_anchors_and_offsets_preset(side, Control.PRESET_MODE_MINSIZE, 8)
	_frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN if name == "tuning" else Control.GROW_DIRECTION_BOTH
	_frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	toggled.emit(true)


## Closes the open window, if any.
func close() -> void:
	if current == "":
		return
	current = ""
	_frame.queue_free()
	_frame = null
	toggled.emit(false)


## Closes the window on Esc. `event` is any key press that a text box didn't use.
func _input(event: InputEvent) -> void:
	if current != "" and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


## Adds a scrolling area to `parent`, `wide` by `high` pixels, and returns the column inside it.
func _scroll(parent: Node, wide: int, high: int) -> VBoxContainer:
	var area := ScrollContainer.new() # the scrolling area
	area.custom_minimum_size = Vector2(wide, high)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(area)
	var out := VBoxContainer.new() # what scrolls
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.add_child(out)
	return out


## Opens page `page` of the Village window, whatever is open now.
func open_page(page: String) -> void:
	_page = page
	close()
	open("village")


## Fills `inside` with the Village window: every page in a list on the left, by group, with how it stands; the open page on the right.
func _fill_village(inside: VBoxContainer) -> void:
	var sides := Look.row(inside) # list, then page
	sides.add_theme_constant_override("separation", 14)
	var high := clampi(int(_root.size.y) - 158, 420, 760) # height of both, in pixels: leaves the bar with the speeds in view
	var list := _scroll(sides, 236, high) # the pages
	list.add_theme_constant_override("separation", 1)
	var body := _scroll(sides, 660, high) # the open page
	var notes := {} # page -> label that says how it stands
	var show := func() -> void: # draws the open page again
		Look.clear(body)
		load("res://ui/pages/%s.gd" % _page).fill(body, world.sim, func(order: Dictionary) -> void:
			commanded.emit(order)
			_again.call_deferred()) # a choice shows at once, and not only when the mouse leaves the page
		_show_notes(notes)
	_again = func() -> void: # the same, if the window is still open
		if is_instance_valid(body):
			show.call()
	for area in AREAS:
		Look.label(list, area, Art.GOLD, 13)
		for name in Data.SYSTEMS:
			if ResourceLoader.exists("res://ui/pages/%s.gd" % name) and load("res://ui/pages/%s.gd" % name).AREA == area:
				notes[name] = _page_button(list, name, func() -> void:
					_page = name
					body.get_parent().scroll_vertical = 0
					show.call())
	show.call()
	var timer := Timer.new() # keeps it up to date, except while something on the page is in use
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var focus := get_viewport().gui_get_focus_owner() # what the player is using
		if not body.get_global_rect().has_point(get_viewport().get_mouse_position()) and (focus == null or not body.is_ancestor_of(focus)):
			show.call()
		else:
			_show_notes(notes))
	inside.add_child(timer)


## Adds the button of page `page` to `list`. It calls `action`. Returns the label at its right end, for how the page stands.
func _page_button(list: Node, page: String, action: Callable) -> Label:
	var button := Look.choice(list, load("res://ui/pages/%s.gd" % page).TITLE, page == _page, action) # the button
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 13)
	button.custom_minimum_size.y = 22
	for state in ["normal", "hover", "pressed", "hover_pressed"]: # lower than other buttons, so that every page fits a small screen
		var low: StyleBox = _root.theme.get_stylebox(state, "Button").duplicate() # the usual look with less space
		low.content_margin_top = 1
		low.content_margin_bottom = 1
		button.add_theme_stylebox_override(state, low)
	var note := Look.label(button, "", Art.SLATE, 12) # how it stands
	note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note.offset_right = -8
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return note


## Lights the open page's button and says beside each page how it stands. `notes` has the label of each page.
func _show_notes(notes: Dictionary) -> void:
	for page in notes:
		var status: Array = load("res://ui/pages/%s.gd" % page).status(world.sim) # words, and whether it needs the player
		var button: Button = notes[page].get_parent() # the page's button
		button.set_pressed_no_signal(page == _page)
		notes[page].text = ("! " if status[1] else "") + status[0]
		notes[page].add_theme_color_override("font_color", Color.WHITE if page == _page else (Art.EMBER if status[1] else Art.SLATE))


## Fills `inside` with the work grid: one row for each person, one column for each job.
func _fill_work(inside: VBoxContainer) -> void:
	Look.label(inside, "1 is done first and 4 last. Click to change, right-click to go back. A dash means never.", Art.SLATE, 13)
	var crews: Dictionary = world.sim.state.crews # how many should do each job
	if not crews.told:
		commanded.emit({"do": "crews", "on": crews.on})
	Look.choice(inside, "Crews", crews.on, func() -> void:
		commanded.emit({"do": "crews", "on": not crews.on})
		open("work"), "Say how many people do each job, and the village chooses who by skill, health and liking. What you set for one person still wins").size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var grid := GridContainer.new() # the table
	grid.columns = Data.jobs.size() + 1
	_scroll(inside, 660, 400).add_child(grid)
	Look.label(grid, "")
	for job in Data.jobs:
		var head := Look.label(grid, Data.jobs[job].name, Art.GOLD, 13) # column title
		head.tooltip_text = Data.jobs[job].desc
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if crews.on:
		Look.label(grid, "How many", Art.GOLD).tooltip_text = "Click for one more, right-click for one fewer. A dot means everyone shares the job as before"
		for job in Data.jobs:
			var cell := Button.new() # the size of one crew
			cell.custom_minimum_size = Vector2(60, 34)
			cell.text = str(crews.want[job]) if crews.want.has(job) else "·"
			cell.tooltip_text = "How many should do this: %s. Click for one more, right-click for one fewer. A dot means everyone shares the job as before" % Data.jobs[job].desc
			cell.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
			cell.gui_input.connect(func(event: InputEvent) -> void:
				var way := 0 # one more or one fewer
				if event is InputEventMouseButton and event.pressed:
					way = 1 if event.button_index == MOUSE_BUTTON_LEFT else (-1 if event.button_index == MOUSE_BUTTON_RIGHT else 0)
				elif event.is_action_pressed("ui_accept"):
					way = 1
				if way:
					commanded.emit({"do": "crew", "job": job, "count": crews.want.get(job, -1) + way})
					open("work"))
			grid.add_child(cell)
	for p in world.sim.living():
		Look.label(grid, p.name).custom_minimum_size.x = 100
		for job in Data.jobs:
			var cell := Button.new() # one priority
			cell.custom_minimum_size = Vector2(60, 34)
			cell.tooltip_text = "%s: %s" % [p.name, Data.jobs[job].desc] + (". Skill %d" % int(Skills.level(p, Data.more.skills.own.jobs[job])) if Data.more.skills.own.jobs.has(job) else "")
			cell.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
			_show_level(cell, p.priorities[job])
			cell.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
					_change_level(cell, p, job, 1 if event.button_index == MOUSE_BUTTON_LEFT else -1)
				elif event.is_action_pressed("ui_accept"):
					_change_level(cell, p, job, 1))
			grid.add_child(cell)
	var line := Look.row(inside) # meal target
	Look.label(line, "Keep this many meals in store:")
	var count := SpinBox.new() # the number
	count.max_value = 200
	count.step = 4
	count.value = world.sim.meal_target
	count.value_changed.connect(func(value: float) -> void: commanded.emit({"do": "meals", "count": int(value)}))
	line.add_child(count)


## Moves person `p`'s priority for `job` by `way` (1 or -1) and shows it on button `cell`.
func _change_level(cell: Button, p: Person, job: String, way: int) -> void:
	commanded.emit({"do": "priority", "person": p.id, "job": job, "level": posmod(p.priorities[job] + way, 5)})
	_show_level(cell, p.priorities[job])


## Shows priority `level` on button `cell`.
func _show_level(cell: Button, level: int) -> void:
	cell.text = "–" if level == 0 else str(level)
	cell.add_theme_color_override("font_color", [Art.SLATE, Art.LEAF, Art.GOLD, Art.BONE, Art.SLATE][level])


## Fills `inside` with everything notable that has happened and what people said, newest first. Buttons hide either.
func _fill_chronicle(inside: VBoxContainer) -> void:
	var top := Look.row(inside) # what to show
	var list := _scroll(inside, 600, 440) # the entries
	var show := func() -> void: # draws the entries again
		Look.clear(list)
		_list_chronicle(list)
	for key in _chronicle:
		Look.choice(top, {"events": "What happened", "talk": "What people said"}[key], _chronicle[key], func() -> void:
			_chronicle[key] = not _chronicle[key]
			show.call(), "Click to show or hide")
	show.call()


## Fills `list` with the newest entries of the Chronicle that are shown, at most `most` of them, and a button for more.
func _list_chronicle(list: VBoxContainer, most: int = PAGE) -> void:
	var sim := world.sim # shorthand
	var day := -1 # day of the entry above
	var k := sim.events.size() - 1 if _chronicle.events else -1 # next event, going back
	var t := sim.talk.size() - 1 if _chronicle.talk else -1 # next spoken line, going back
	var shown := 0 # entries so far
	while k >= 0 or t >= 0:
		if k >= 0 and not sim.events[k].notable:
			k -= 1
			continue
		if shown == most:
			Look.button(list, "Show older entries", func() -> void:
				Look.clear(list)
				_list_chronicle(list, most + PAGE))
			return
		shown += 1
		var spoken: bool = t >= 0 and (k < 0 or sim.talk[t].tick >= sim.events[k].tick) # whether the next entry is something said
		var entry: Dictionary = sim.talk[t] if spoken else sim.events[k] # the next entry
		if entry.day != day:
			day = entry.day
			Look.label(list, Sim.date(day), Art.GOLD, 13)
		if spoken:
			t -= 1
			Look.label(list, "%s%s: “%s”" % [sim.being(entry.who).name, " to %s" % sim.being(entry.to).name if sim.being(entry.to) else "", entry.text], Art.FROST, 13, 570)
			continue
		k -= 1
		var knows: Array = entry.heard.filter(func(id: int) -> bool: return sim.people.has(id)).map(func(id: int) -> String: return sim.people[id].name) # who heard of it later
		if not Cast.tells(sim, entry): # one line for those the game doesn't follow closely
			var line := Look.label(list, entry.text, Art.SLATE, 12) # it
			line.custom_minimum_size.x = 570
			line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			line.clip_text = true
			line.tooltip_text = entry.text
			line.mouse_filter = Control.MOUSE_FILTER_PASS
			continue
		Look.label(list, entry.text + ("" if knows.is_empty() else "  (%s heard about it later.)" % ", ".join(knows)), Art.BONE, 14, 570)


## Fills `inside` with a slider for every tuning variable.
func _fill_tuning(inside: VBoxContainer) -> void:
	Look.label(inside, "Changes work at once and are saved with the game. Rest the mouse on a name to see what it does.", Art.SLATE, 12, 400)
	var list := _scroll(inside, 420, 430) # the sliders
	var group := "" # group of the slider above
	for key in Data.tuning:
		var info: Dictionary = Data.tuning[key] # one tuning variable
		if info.group != group:
			group = info.group
			Look.label(list, group, Art.GOLD, 15)
		_tuning_row(list, key, info)
	var line := Look.row(inside) # buttons below
	Look.button(line, "Reset all", func() -> void:
		for key in Data.tuning:
			commanded.emit({"do": "tune", "name": key, "value": float(Data.tuning[key].value)})
		open("tuning")
		open("tuning"), "Go back to every start value")


## Adds a slider for tuning variable `key`, described by `info`, to `list`.
func _tuning_row(list: VBoxContainer, key: String, info: Dictionary) -> void:
	var line := Look.row(list) # name, slider and value
	var name_label := Look.label(line, key, Art.BONE, 13) # variable name
	name_label.custom_minimum_size.x = 130
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	name_label.tooltip_text = "%s\nUnit: %s. Range: %s to %s. Start: %s." % [info.meaning, info.unit, info.min, info.max, info.value]
	var slider := HSlider.new() # the slider
	slider.min_value = info.min
	slider.max_value = info.max
	slider.step = info.step
	slider.value = world.sim.tune[key]
	slider.custom_minimum_size.x = 190
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.tooltip_text = name_label.tooltip_text
	line.add_child(slider)
	var value_label := Look.label(line, "", Art.BONE, 13) # current value
	var show_value := func() -> void: # writes the value, gold when changed
		value_label.text = String.num(world.sim.tune[key], 2)
		value_label.add_theme_color_override("font_color", Art.BONE if is_equal_approx(world.sim.tune[key], info.value) else Art.GOLD)
	show_value.call()
	slider.value_changed.connect(func(value: float) -> void:
		commanded.emit({"do": "tune", "name": key, "value": value})
		show_value.call())


## Fills `inside` with a box for the report's note.
func _fill_report(inside: VBoxContainer) -> void:
	Look.label(inside, "Saves the game, the last day of events and commands, and a picture, so this moment can be played again exactly.", Art.SLATE, 13, 460)
	var box := TextEdit.new() # the note
	box.custom_minimum_size = Vector2(460, 130)
	box.placeholder_text = "What happened, and what did you expect or feel?"
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.text = _note
	box.text_changed.connect(func() -> void: _note = box.text)
	inside.add_child(box)
	var line := Look.row(inside) # buttons
	Look.button(line, "Save report", func() -> void:
		var note := _note # the words to save
		_note = ""
		close()
		asked.emit("report", note))
	if OS.has_feature("web"):
		Look.label(line, "It also downloads as a zip you can send.", Art.SLATE, 13)
	else:
		Look.button(line, "Open reports folder", func() -> void:
			DirAccess.make_dir_recursive_absolute(Reports.REPORTS)
			OS.shell_show_in_file_manager(ProjectSettings.globalize_path(Reports.REPORTS)))
	box.grab_focus.call_deferred()


## Fills `inside` with saving, loading, replays and new games.
func _fill_menu(inside: VBoxContainer) -> void:
	if world.sim.state.ruins.over:
		Look.button(inside, "The last page", open.bind("last"), "How it all went, and a new game in the same country")
	var line := Look.row(inside) # save
	var save_name := LineEdit.new() # name of the save
	save_name.custom_minimum_size.x = 250
	save_name.text = "Year %d day %d" % [floori(world.sim.day / float(Sim.DAYS_PER_YEAR)) + 1, world.sim.day % Sim.DAYS_PER_YEAR + 1]
	line.add_child(save_name)
	Look.button(line, "Save", func() -> void:
		asked.emit("save", save_name.text)
		close(), "A save with the same name is replaced").disabled = replaying
	line = Look.row(inside)
	var seed_box := LineEdit.new() # seed of the new world
	seed_box.custom_minimum_size.x = 250
	seed_box.placeholder_text = "Seed (leave empty for a random world)"
	line.add_child(seed_box)
	Look.button(line, "New game", func() -> void:
		close()
		asked.emit("new", seed_box.text), "The current game is kept as \"Previous game\"")
	Look.button(line, "New game, already hatched", func() -> void:
		close()
		asked.emit("new_hatched", seed_box.text), "Skips the egg. The hatchling is there from the first morning, but so is the first year's work: food, shelter and the winter are still ahead")
	line = Look.row(inside) # lands to choose from
	Look.label(line, "Land", Art.GOLD)
	var about := Look.label(inside, _about_land(), Art.BONE, 13, 440) # what the chosen one is like
	about.custom_minimum_size.y = 58 # room for the longest, so nothing moves when another is chosen
	var buttons := {} # land -> its button
	for key in [""] + Data.biomes.keys():
		buttons[key] = Look.choice(line, Data.biomes[key].name if key else "Any", key == land, func() -> void:
			land = key
			about.text = _about_land()
			for other in buttons:
				buttons[other].set_pressed_no_signal(other == land))
	if Forms.all().size() > 1:
		_choose_form(inside)
	var list := _scroll(inside, 440, 230) # saves and reports
	Look.label(list, "Load a game", Art.GOLD, 15)
	for save in Reports.save_names():
		line = Look.row(list) # one save
		var opens := Look.button(line, save, func() -> void: # the button that loads it
			close()
			asked.emit("load", save))
		opens.alignment = HORIZONTAL_ALIGNMENT_LEFT
		opens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if OS.has_feature("web"):
			Look.button(line, "Download", func() -> void: asked.emit("take_out", save), "Keeps a copy of this save as a file, which the Windows version can open too")
	if Reports.save_names().is_empty():
		Look.label(list, "No saved games yet.", Art.SLATE)
	if OS.has_feature("web"):
		Look.button(list, "Add a save file", func() -> void: asked.emit("bring_in", ""), "Adds a save from this computer, such as one from the Windows version")
	else:
		Look.button(list, "Open the saves folder", func() -> void:
			DirAccess.make_dir_recursive_absolute(Reports.SAVES)
			OS.shell_show_in_file_manager(ProjectSettings.globalize_path(Reports.SAVES)), "Put a save downloaded from the browser version here, and open this menu again")
	Look.label(list, "Replay a report", Art.GOLD, 15)
	for report in Reports.report_names():
		Look.button(list, report, func() -> void:
			close()
			asked.emit("replay", report), "Plays up to a day before the report, exactly as it went").alignment = HORIZONTAL_ALIGNMENT_LEFT
	if Reports.report_names().is_empty():
		Look.label(list, "No reports yet. Press F2 to make one.", Art.SLATE)
	if OS.has_feature("web"):
		Look.label(inside, "Saves stay in this browser. The game saves itself each morning, so save here before you close the tab.", Art.SLATE, 13, 440)
		return
	Look.button(inside, "Quit", func() -> void: asked.emit("quit", ""), "The game is autosaved first")


## What the land chosen for the next new game is like, in words.
func _about_land() -> String:
	if land == "":
		return "The seed decides. You are in world %d, %s." % [world.sim.world_seed, world.sim.map.land().name.to_lower()]
	var info: Dictionary = Data.biomes[land] # the land
	return "%s\nPlenty of %s.\nHard: %s." % [info.about, info.plenty, info.hard]



## Adds the forms the egg can have to `inside`, to choose from for the next new game.
func _choose_form(inside: VBoxContainer) -> void:
	var line := Look.row(inside) # the forms
	Look.label(line, "Egg", Art.GOLD)
	var about := Look.label(inside, _about_form(), Art.BONE, 13, 440) # what the chosen one is like
	about.custom_minimum_size.y = 58 # room for the longest, so nothing moves when another is chosen
	var buttons := {} # form -> its button
	for key in [""] + Forms.all().keys():
		buttons[key] = Look.choice(line, Forms.all()[key].name if key else "Any", key == form, func() -> void:
			form = key
			about.text = _about_form()
			for other in buttons:
				buttons[other].set_pressed_no_signal(other == form))


## What the form chosen for the next new game is like.
func _about_form() -> String:
	return Forms.all()[form].text if form else "The seed decides what hatches."


## Fills `inside` with how the first year went.
func _fill_year(inside: VBoxContainer) -> void:
	var sim := world.sim # shorthand
	var alive := sim.living().size() # how many lived
	Look.label(inside, "The snow is going. %d of %d people are here to see it." % [alive, sim.people.size()], Art.BONE, 15, 480)
	Look.label(inside, "%s has lived through a winter, and is bigger than it was." % sim.god.name if sim.god else ("A crack runs down the shell. Something is looking out. It won't wait past dawn." if sim.egg.lessons.has("winter") else "The egg has not stirred. It was too cold this winter, but it is still alive. Warm it, and it will hatch."), Art.GOLD, 15, 480)
	var faces := Look.row(inside) # everyone, living and dead
	for p in sim.people.values().slice(0, 10):
		var column := VBoxContainer.new() # one person
		faces.add_child(column)
		column.add_child(Portrait.new(p, 2.0))
		column.modulate = Color.WHITE if p.alive else Color(0.45, 0.45, 0.6)
		Look.label(column, p.name, Art.BONE, 12)
	Look.label(inside, "%d meals eaten, %d songs sung, %d ruins salvaged." % [sim.meals_eaten, sim.tally.get("song", 0), sim.tally.get("salvage", 0)], Art.SLATE, 13)
	Look.label(inside, "You can keep playing this settlement for as long as you like.", Art.SLATE, 13, 480)
	Look.button(inside, "Begin another year", close)


## Fills `inside` with the whole story of a game that is over, and ways to begin again.
func _fill_last(inside: VBoxContainer) -> void:
	Look.label(inside, "The god is dead, and nobody is left. This is what happened here.", Art.GOLD, 15, 560)
	var list := _scroll(inside, 580, 330) # the story
	for paragraph in world.sim.state.lineage.pages[-1][2]:
		Look.label(list, paragraph, Art.BONE, 14, 560)
	var line := Look.row(inside) # what now
	Look.button(line, "New game in the same country", func() -> void:
		close()
		asked.emit("again", ""), "New people and a new egg in another crater, among the same settlements. This village is a ruin that they can visit, with whatever heirlooms were left").disabled = replaying
	Look.button(line, "Other games", open.bind("menu"), "Start somewhere else, or load a save")
