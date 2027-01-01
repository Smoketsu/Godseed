class_name Title
extends CanvasLayer
## The screen before the game: continue, new game, load, settings and credits, drawn over the world of the newest save. The mouse, Tab and Enter all work.

## The player wants something: "continue", "new" (seed, already hatched or not), "window" (name of a window to open) or "quit".
signal asked(what: String, value: String)

## Covers the world and the clicks meant for it. Unit: none. Range: one. Changed by: never.
var _veil := ColorRect.new()
## What is on it now. Unit: none. Range: one. Changed by: show_start(), show_note(), show_new().
var _box := VBoxContainer.new()
## Seed typed for the new game. Unit: none. Range: any text, "" for a random one. Changed by: typing.
var _seed: String = ""


## Builds the empty screen.
func _ready() -> void:
	layer = 2
	_veil.color = Color(Art.INK, 0.8)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.theme = Look.theme()
	_veil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_veil)
	var middle := CenterContainer.new() # keeps the page in the middle
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.add_child(middle)
	middle.add_child(_box)
	_box.add_theme_constant_override("separation", 8)


## Empties the page and writes `title` at its top, `points` large.
func _begin(title: String, points: int) -> void:
	Look.clear(_box)
	_veil.theme = Look.theme() # the text may have another size now
	Look.label(_box, title, Art.GOLD, points).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Adds a large button reading `words` that calls `action`, and lights it for the Enter key if `first`. `hint` shows on hover.
func _button(words: String, action: Callable, first: bool = false, hint: String = "") -> void:
	var out := Look.button(_box, words, action, hint) # the button
	out.custom_minimum_size = Vector2(300, 38)
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if first:
		out.grab_focus.call_deferred()


## Shows the first page. `saved` says which game would go on, such as "Year 3, spring", or is "" if there is none.
func show_start(saved: String) -> void:
	visible = true
	_begin("Godseed", 54)
	Look.label(_box, "A fallen god's egg, eight people, and winter on its way.", Art.BONE, 15).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if saved:
		_button("Continue: " + saved, func() -> void: asked.emit("continue", ""), true)
	_button("New game", show_new if Settings.of("play", "told") else show_note, saved == "")
	if saved:
		_button("Load", func() -> void: asked.emit("window", "load"))
	else:
		_button("Load or add a save", func() -> void: asked.emit("window", "load"))
	_button("Settings", func() -> void: asked.emit("window", "settings"))
	_button("Credits", func() -> void: asked.emit("window", "credits"))
	if OS.has_feature("web"):
		_button("Download for Windows", func() -> void: OS.shell_open("https://smoketsu.github.io/Godseed/Godseed-Windows.zip"), false, "The same game as a program. Windows may warn about it, because it isn't signed: choose More info, then Run anyway")
	else:
		_button("Quit", func() -> void: asked.emit("quit", ""))


## Shows what the game contains, once, before the first game.
func show_note() -> void:
	_begin("Before you begin", 26)
	Look.label(_box, "Godseed is about a small village under hard winters, and about a god that learns from how it is treated. People fall ill, are wounded, grieve and die, children among them.", Art.BONE, 15, 560)
	Look.label(_box, "A desperate village may also do cruel things: kill people for the god, drink its blood, eat the dead, or take prisoners. The game never asks you to, and remembers it when you do. Nobody under 16 is ever chosen for such an act, and there is no sexual violence.", Art.BONE, 15, 560)
	Look.label(_box, "You can leave any of this out, now or later in the Settings.", Art.BONE, 15, 560)
	_button("Go on", func() -> void:
		Settings.put("play", "told", true)
		show_new(), true)
	_button("Choose what to leave out", func() -> void: asked.emit("window", "contains"))


## Shows the choices for a new game: the land, the egg, how hard it is, and a seed.
func show_new() -> void:
	visible = true
	_begin("New game", 26)
	_choices("Land", Data.biomes, "land", "The seed decides.")
	if Forms.all().size() > 1:
		_choices("Egg", Forms.all(), "form", "The seed decides what hatches.")
	_choices("Difficulty", Data.difficulties, "hard", "")
	var line := Look.row(_box) # the seed
	Look.label(line, "Seed", Art.GOLD, 15).custom_minimum_size.x = 90
	var typed := LineEdit.new() # where it is typed
	typed.custom_minimum_size.x = 330
	typed.placeholder_text = "Empty for a random world"
	typed.text = _seed
	typed.text_changed.connect(func(now: String) -> void: _seed = now)
	line.add_child(typed)
	_button("Begin", func() -> void: asked.emit("new", _seed), true, "The game you were playing is kept as \"Previous game\"")
	_button("Begin with the god already hatched", func() -> void: asked.emit("new_hatched", _seed), false, "Skips the egg. The god is there from the first morning, but so is the first year's work: food, shelter and the winter are still ahead")
	_button("Back", func() -> void: asked.emit("back", ""))


## Choices for the next new game: "land" and "form", keys of their data or "" to leave them to the seed. The difficulty is among the Settings. Unit: none. Range: see there. Changed by: the new-game page.
static var chosen: Dictionary = {"land": "", "form": ""}


## Adds a row called `title` with a button for each of `all`, key -> name and what it is like, and below it what the chosen one is like. `what` is "land", "form" or "hard".
## `any` tells what leaving it open means, or is "" if it can't be left open.
func _choices(title: String, all: Dictionary, what: String, any: String) -> void:
	var line := Look.row(_box) # the buttons
	Look.label(line, title, Art.GOLD, 15).custom_minimum_size.x = 90
	var about := Look.label(_box, "", Art.BONE, 13, 620) # what the chosen one is like
	about.custom_minimum_size.y = 58 if any else 24 # room for the longest, so nothing moves when another is chosen
	var now := func() -> String: return Settings.of("play", "hard") if what == "hard" else chosen[what] # the choice
	var tell := func() -> void: # writes what it is like
		var info: Dictionary = all.get(now.call(), {}) # its data
		about.text = any if info.is_empty() else ("%s\nPlenty of %s. Hard: %s." % [info.about, info.plenty, info.hard] if what == "land" else info.text)
	var buttons := {} # key -> its button
	for key in ([""] if any else []) + all.keys():
		buttons[key] = Look.choice(line, all[key].name if key else "Any", key == now.call(), func() -> void:
			if what == "hard":
				Settings.put("play", "hard", key)
			else:
				chosen[what] = key
			tell.call()
			for other in buttons:
				buttons[other].set_pressed_no_signal(other == key))
	tell.call()
