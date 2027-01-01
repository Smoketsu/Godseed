class_name Settings
extends RefCounted
## The player's own choices, which hold for every game: the screen, the keys, when to pause, and what the game may contain.
## Kept in Sound.SETTINGS, where the sound levels have a section of their own. ui/windows.gd shows them.

## Start value of every choice, section -> key -> value:
##   screen  full (whole screen), size (width of the window), text (size of the text, as a multiplier), safe (colours that colour-blind players can tell apart),
##           calm (no flickering and trembling), blood (wounds show on people)
##   play    serious (what an attack or a death does to the game's speed: "pause", "slow" or "nothing"), guide (goals and pages appear step by step),
##           told (the note on what the game contains has been read), hard (difficulty of the next new game)
##   keys    action -> key code, see KEYS
##   tune    tuning variable -> value in each new game, for what may be left out, see ACTS
const START := {
	"screen": {"full": false, "size": 1280, "text": 1.0, "safe": false, "calm": false, "blood": true},
	"play": {"serious": "slow", "guide": true, "told": false, "hard": "designed"},
}
## Actions with a key, action -> [words, its first key].
const KEYS := {
	"pause": ["Pause", KEY_SPACE], "speed_1": ["Normal speed", KEY_1], "speed_3": ["Speed 3×", KEY_2], "speed_6": ["Speed 6×", KEY_3], "layer": ["Next layer", KEY_TAB],
	"up": ["Look up", KEY_W], "left": ["Look left", KEY_A], "down": ["Look down", KEY_S], "right": ["Look right", KEY_D],
	"build": ["Build", KEY_B], "zones": ["Zones", KEY_Z], "marks": ["Marks", KEY_M], "orders": ["Orders", KEY_O], "remove": ["Remove", KEY_X], "clear": ["Clear", KEY_C],
	"stroke": ["Stroke the god", KEY_E], "slap": ["Slap the god", KEY_Q], "feed": ["Feed the god", KEY_F], "hold": ["Hold the god", KEY_R], "point": ["Point", KEY_G], "throw": ["Throw a stick", KEY_T],
	"work": ["Work", KEY_P], "village": ["Village", KEY_V], "chronicle": ["Chronicle", KEY_H], "sound": ["Sound off and on", KEY_N], "tuning": ["Tuning", KEY_F1], "report": ["Report", KEY_F2],
}
## What can be left out of the game, tuning variable -> words. 1 keeps it and 0 leaves it out.
const ACTS := {
	"allow_sacrifice": "Killing someone for the god", "allow_feed": "Feeding someone to the god", "allow_harvest": "Cutting ichor out of people", "allow_blood": "Drawing the god's blood",
	"allow_tithe": "The blood tithe", "allow_eat": "Eating the dead", "allow_vats": "The flesh vats", "allow_revolts": "Revolts", "lasting_injuries": "Injuries that never heal",
}
## Widths of the window that can be chosen; the height follows. Unit: pixels.
const SIZES: Array[int] = [1280, 1600, 1920, 2560]
## Sizes of the text that can be chosen. Unit: multiplier.
const TEXTS := {"Normal": 1.0, "Large": 1.12}

## Choices that differ from START, section -> key -> value. Unit: see START. Range: read from the file when first asked for. Changed by: put(), load_all().
static var _now: Dictionary = {}
## Key -> action, for the keys now in use. Unit: key codes. Range: one for each of KEYS. Changed by: load_all(), bind().
static var _actions: Dictionary = {}


## Reads the file again.
static func load_all() -> void:
	_now = {"screen": {}, "play": {}, "keys": {}, "tune": {}}
	var file := ConfigFile.new() # the settings file
	file.load(Sound.SETTINGS) # missing at first, which leaves it empty
	for section in _now:
		for key in file.get_section_keys(section) if file.has_section(section) else PackedStringArray():
			_now[section][key] = file.get_value(section, key)
	_sort_keys()


## The value of `key` in `section`.
static func of(section: String, key: String) -> Variant:
	if _now.is_empty():
		load_all()
	return _now[section].get(key, START[section][key])


## Sets `key` in `section` to `value` and keeps it. Other sections of the file stay as they are.
static func put(section: String, key: String, value: Variant) -> void:
	if _now.is_empty():
		load_all()
	_now[section][key] = value
	var file := ConfigFile.new() # the settings file
	file.load(Sound.SETTINGS)
	file.set_value(section, key, value)
	file.save(Sound.SETTINGS)


## Value that tuning variable `key` has in a new game: what the player chose, or the game's own.
static func tune(key: String) -> float:
	if _now.is_empty():
		load_all()
	return float(_now.tune.get(key, Data.tuning[key].value))


## Gives new game `sim` what the player chose: what it may contain, and the difficulty.
static func begin(sim: Sim) -> void:
	for key in ACTS:
		sim.tune[key] = tune(key)
	var hard: Dictionary = Data.difficulties.get(of("play", "hard"), {}).get("tune", {}) # what the difficulty changes
	for key in hard:
		sim.tune[key] = clampf(sim.tune[key] * hard[key], Data.tuning[key].min, Data.tuning[key].max)


## Key code of `action`.
static func key(action: String) -> int:
	if _now.is_empty():
		load_all()
	return _now.keys.get(action, KEYS[action][1])


## The action that key `code` is for, or "".
static func action(code: int) -> String:
	if _now.is_empty():
		load_all()
	return _actions.get(code, "")


## Gives `action_name` the key `code`. Whatever had that key gets the old one, so that nothing is left without.
static func bind(action_name: String, code: int) -> void:
	var other := action(code) # what has it now
	if other:
		put("keys", other, key(action_name))
	put("keys", action_name, code)
	_sort_keys()


## Works out which action each key is for.
static func _sort_keys() -> void:
	_actions = {}
	for name in KEYS:
		_actions[key(name)] = name


## Name of the key of `action_name`, as it is written on the player's keyboard.
static func key_name(action_name: String) -> String:
	var code := key(action_name) # where it is on a standard keyboard
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code) if DisplayServer.get_name() not in ["headless", "web"] else code)


## `text` with the keys it names, such as "(E)" or "F1:", replaced by the ones the player chose.
static func words(text: String) -> String:
	if _now.is_empty():
		load_all()
	if _now.keys.is_empty():
		return text
	var out := text # the new words
	var names := {} # first key -> present one
	for name in _now.keys:
		if KEYS.has(name):
			names[OS.get_keycode_string(KEYS[name][1])] = key_name(name)
	var find := RegEx.create_from_string("\\((\\w+)\\)|^(\\w+)(?=: )|(?<=Press )(\\w+)") # where a key is named
	for found in find.search_all(text):
		var name := found.get_string(1) + found.get_string(2) + found.get_string(3) # the key
		if names.has(name):
			out = out.replace(found.get_string(), found.get_string().replace(name, names[name]))
	return out


## Puts the choices about the screen into force in window `window`.
static func apply(window: Window) -> void:
	Art.LEAF = Color("6fb4f0") if of("screen", "safe") else Color("8fae62")
	Art.EMBER = Color("f08a2c") if of("screen", "safe") else Color("e67a36")
	Look.text = of("screen", "text")
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return # a browser decides how large its page is
	window.mode = Window.MODE_FULLSCREEN if of("screen", "full") else Window.MODE_WINDOWED
	if not of("screen", "full"):
		var width: int = mini(of("screen", "size"), DisplayServer.screen_get_usable_rect().size.x) # what fits
		@warning_ignore("integer_division")
		window.size = Vector2i(width, width * 9 / 16)
		window.move_to_center()


## The speed the game should have once something serious has happened, if it is `now`. Unit: multiplier.
static func serious(now: int) -> int:
	match of("play", "serious"):
		"pause": return 0
		"slow": return mini(now, 1)
	return now
