class_name Sound
extends Node
## Everything heard: work, fights, weather, the god's voice, clicks and music. It only looks at the game, never changes it, and uses no random numbers of
## the simulation, so a replay is the same with or without it. data/sounds.json says what is heard when:
##   sounds  each sound in sound/NAME.ogg: volume (0 to 1) and gap (seconds before the same one is heard again)
##   loops   those that go on and on, and their volume: wind, storm, rain, fire and crickets
##   music   the pieces. Each has a full version, sound/music_NAME.ogg, and sound/music_NAME_thin.ogg for winter and after a death
##   work    step of a task -> sound and every (seconds between two)
##   events  kind of event -> sound
##   voices  form of the god -> what GodMind.pose() says, or "howl" -> sound. A form that isn't listed has the canine's
## tools/make_sound.py makes the files. In every function here `name` is a sound and `kind` one of KINDS.

## Kinds of sound with a level of their own.
const KINDS: Array[String] = ["Music", "Sounds", "Weather"]
## Where the levels are kept, in the section "sound". Other sections belong to others.
const SETTINGS := "user://settings.cfg"
## Sounds heard at once, not counting loops and music. Unit: sounds.
const AT_ONCE := 14
## Loudness of music at full level. Unit: share.
const MUSIC := 0.4
## Seconds of silence between two pieces, shortest and longest, and how much longer it is when music is thin. Unit: seconds.
const SILENCE := [30.0, 80.0]
## See SILENCE. Unit: multiplier.
const SPARSE := 1.6
## Days after a death in which music is thin. Unit: days.
const MOURNING := 2
## How fast a loop or piece fades. Unit: share of full loudness per second.
const FADE := 0.25
## Distance from the middle of the screen at which a sound begins to fade and is gone. Unit: half the screen's width.
const NEAR := 0.5
## See NEAR. Unit: half the screen's width.
const FAR := 1.5
## Seconds between two calls of the god while it feels the same, when calm and when not. Unit: seconds.
const CALLS := {"calm": 45.0, "else": 14.0}

## What is heard when; see the top. Unit: none. Range: data/sounds.json. Changed by: editing that file.
static var book: Dictionary = Data.read("sounds")
## Level of each of KINDS. Unit: share. Range: 0 to 1. Changed by: set_level(), or read from SETTINGS when first asked for.
static var _levels: Dictionary = {}

## The world it listens to. Unit: none. Range: one. Changed by: whoever makes this, once.
var world: WorldView
## Times each sound was played, for tests. Unit: times. Range: 1 upward. Changed by: play().
var played: Dictionary = {}
## Real time since it began. Unit: seconds. Range: 0 upward. Changed by: each frame.
var _clock: float = 0.0
## The game it knows. Unit: none. Range: one or null. Changed by: _process() when another game is shown.
var _sim: Sim
## The last event it knows. Unit: event ID. Range: 0 upward. Changed by: _hear_events().
var _heard: int = 0
## Day of the last death. Unit: days. Range: -99 for none, 0 upward. Changed by: _hear_events().
var _death: int = -99
## When each sound may be heard again. Unit: seconds of _clock. Range: 0 upward. Changed by: play().
var _free_at: Dictionary = {}
## When each person's work is heard next, ID -> time. Unit: seconds of _clock. Range: 0 upward. Changed by: _hear_people().
var _work_at: Dictionary = {}
## The last blow and the last song heard of each, ID -> [tick of the next blow, tick until which they sing]. Unit: ticks. Range: 0 upward. Changed by: _hear_people().
var _known: Dictionary = {}
## How the god felt when last heard, and when it is heard next. Unit: none and seconds of _clock. Range: a pose or "". Changed by: _hear_god().
var _pose: String = ""
## See _pose. Unit: seconds of _clock. Range: 0 upward. Changed by: _hear_god().
var _call_at: float = 0.0
## When a bird or an owl is heard next. Unit: seconds of _clock. Range: 0 upward. Changed by: _hear_weather().
var _bird_at: float = 5.0
## Files, name -> stream. Unit: none. Range: every file named in the book. Changed by: _ready().
var _files: Dictionary = {}
## Players of single sounds, taken in turn. Unit: none. Range: AT_ONCE. Changed by: _ready().
var _players: Array[AudioStreamPlayer] = []
## Players of loops, name -> player. Unit: none. Range: one for each loop. Changed by: _ready().
var _loops: Dictionary = {}
## The player of music. Unit: none. Range: one. Changed by: never.
var _music := AudioStreamPlayer.new()
## The piece played last. Unit: none. Range: one of the book's music, or "". Changed by: _play_music().
var _piece: String = ""
## Whether that is the thin version. Unit: none. Range: true or false. Changed by: _play_music().
var _thin: bool = false
## Seconds until that piece ends and, below 0, the silence after it has passed. Unit: seconds. Range: any. Changed by: _play_music().
var _left: float = 0.0
## Seconds of silence before the next piece. Unit: seconds. Range: 0 upward. Changed by: _play_music().
var _wait: float = 4.0


## The level of `kind`, from 0 to 1.
static func level(kind: String) -> float:
	if _levels.is_empty():
		var file := ConfigFile.new() # the settings, or empty
		file.load(SETTINGS)
		for each in KINDS:
			_levels[each] = clampf(float(file.get_value("sound", each.to_lower(), 0.8)), 0.0, 1.0)
		_levels.off = bool(file.get_value("sound", "off", false))
	return _levels[kind]


## Sets the level of `kind` to `value`, from 0 to 1, at once and for the next time.
static func set_level(kind: String, value: float) -> void:
	level(kind)
	_levels[kind] = clampf(value, 0.0, 1.0)
	_apply()
	_keep(kind.to_lower(), _levels[kind])


## True if all sound is turned off.
static func is_off() -> bool:
	level(KINDS[0])
	return _levels.off


## Turns all sound off if `off`, and on again if not.
static func turn_off(off: bool) -> void:
	level(KINDS[0])
	_levels.off = off
	_apply()
	_keep("off", off)


## Writes `value` under `key` in the settings, leaving what others keep there.
static func _keep(key: String, value: Variant) -> void:
	var file := ConfigFile.new() # the settings
	file.load(SETTINGS)
	file.set_value("sound", key, value)
	file.save(SETTINGS)


## Gives every kind its level.
static func _apply() -> void:
	AudioServer.set_bus_mute(0, is_off())
	for kind in KINDS:
		var bus := AudioServer.get_bus_index(kind) # its channel
		if bus >= 0:
			AudioServer.set_bus_volume_linear(bus, level(kind))


## Makes the channels and players, and listens for buttons, which are heard wherever they are added.
func _ready() -> void:
	for kind in KINDS:
		if AudioServer.get_bus_index(kind) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, kind)
	_apply()
	for name in book.sounds.keys() + book.loops.keys():
		_files[name] = load("res://sound/%s.ogg" % name)
	for k in AT_ONCE:
		_players.append(_add(AudioStreamPlayer.new(), "Sounds"))
	for name in book.loops:
		_files[name].loop = true
		_loops[name] = _add(AudioStreamPlayer.new(), "Weather")
		_loops[name].stream = _files[name]
		_loops[name].volume_linear = 0.0
	_add(_music, "Music")
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is BaseButton and not node.pressed.is_connected(_click):
			node.pressed.connect(_click))


## Adds `player` to the channel of `kind` and returns it.
func _add(player: AudioStreamPlayer, kind: String) -> AudioStreamPlayer:
	player.bus = kind
	add_child(player)
	return player


## A button was pressed.
func _click() -> void:
	play("click")


## N turns all sound off and on. `event` is the key.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and Settings.action(event.physical_keycode) == "sound" and not event.is_command_or_control_pressed():
		turn_off(not is_off())
		world.told.emit("Sound is off. Press N to turn it on." if is_off() else "Sound is on.")


## Plays the sound `name` at `strength`, a share of its usual volume, and `pitch`, a multiplier, unless it was heard a moment ago or nobody would hear it.
func play(name: String, strength: float = 1.0, pitch: float = 1.0) -> void:
	if strength < 0.03 or _clock < _free_at.get(name, 0.0):
		return
	var about: Dictionary = book.sounds[name] # its volume and gap
	_free_at[name] = _clock + about.gap
	played[name] = played.get(name, 0) + 1
	for k in AT_ONCE:
		if not _players[k].playing:
			_players[k].stream = _files[name]
			_players[k].volume_linear = about.volume * strength
			_players[k].pitch_scale = pitch * randf_range(0.94, 1.06)
			_players[k].play()
			_players.append(_players.pop_at(k))
			return


## How well something at tile `c` is heard: 1 in the middle of the screen, 0 far outside it, and less on another layer or from high above.
func near(c: Vector3i) -> float:
	var half := world.get_viewport().get_visible_rect().size / 2.0 # middle of the screen, in pixels
	var at := world.to_screen(WorldView.tile_middle(c)) # where it is
	var size := world.to_screen(Vector2.RIGHT).distance_to(world.to_screen(Vector2.ZERO)) # how large things are drawn
	return clampf((FAR - at.distance_to(half) / half.x) / (FAR - NEAR), 0.0, 1.0) * clampf(size / 2.0, 0.3, 1.0) * (1.0 if c.z == world.layer else 0.35)


## Listens to the game once a frame. `delta` is seconds since the last one.
func _process(delta: float) -> void:
	_clock += delta
	if world == null or world.sim == null:
		return
	if world.sim != _sim:
		_meet(world.sim)
	_hear_events()
	if world.speed > 0.0:
		_hear_people()
		_hear_god()
	_hear_weather(delta)
	_play_music(delta)


## Starts listening to game `sim`. What happened in it before isn't heard.
func _meet(sim: Sim) -> void:
	_sim = sim
	_heard = sim.events.back().id if not sim.events.is_empty() else 0
	_death = -99
	for event in sim.events:
		if event.kind == "death":
			_death = event.day
	_known = {}
	_work_at = {}
	_pose = ""


## Plays what has been recorded since the last frame.
func _hear_events() -> void:
	var k := _sim.events.size() - 1 # the one looked at, newest first
	while k >= 0 and _sim.events[k].id > _heard:
		var event: Dictionary = _sim.events[k] # what happened
		if event.kind == "death":
			_death = event.day
		if book.events.has(event.kind):
			play(book.events[event.kind])
		k -= 1
	if not _sim.events.is_empty():
		_heard = _sim.events.back().id


## Plays people's and creatures' work, blows and songs.
func _hear_people() -> void:
	for p in _sim.beings() + _sim.creatures.values():
		var song: int = p.say_until if p.say.contains("♪") and _sim.tick < p.say_until else 0 # until when they sing
		var old: Array = _known.get(p.id, [p.strike_at, song]) # what was known of them
		_known[p.id] = [p.strike_at, song]
		if p.strike_at > old[0]:
			var bow: bool = Squads.weapon(p).reach > 4.0 # whether they shoot
			play("arrow" if bow else "swing", near(p.cell))
			if p.foe and not bow:
				play("hit", near(p.cell))
		if song > old[1]:
			play("hum", near(p.cell), 1.0 if p.id % 2 else 1.3)
		if p.task.is_empty() or _clock < _work_at.get(p.id, 0.0):
			continue
		var work: Dictionary = book.work.get(p.task.steps[p.task.at][0], {}) # how what they do sounds
		if not work.is_empty():
			_work_at[p.id] = _clock + work.every * randf_range(0.85, 1.15)
			play(work.sound, near(p.cell))


## Plays the god's voice when its feeling changes, and now and then. It is deeper the larger the god is.
func _hear_god() -> void:
	var g := _sim.god # shorthand
	if g == null or not g.here():
		return
	var pose := GodMind.pose(_sim) # how it feels
	if not g.task.is_empty() and g.task.steps[g.task.at][0] == "howl":
		pose = "howl"
	if pose == _pose and _clock < _call_at:
		return
	var calls: Dictionary = book.voices.get(_sim.god_form, book.voices.canine) # its sounds
	_pose = pose
	_call_at = _clock + CALLS.get(pose, CALLS["else"]) * randf_range(0.7, 1.3)
	if calls.has(pose):
		play(calls[pose], maxf(0.3, near(g.cell)), pow(Growing.scale(_sim), -0.6))


## Turns the weather, fires and night up and down over `delta` seconds, and lets a bird be heard now and then.
func _hear_weather(delta: float) -> void:
	var out := 0.25 if world.layer < 0 else 1.0 # how much of the outdoors is heard
	var winter := _sim.season() == 3 # whether birds and crickets are gone
	var hearth := 0.0 # the best heard fire
	for b in _sim.fires():
		hearth = maxf(hearth, near(b.cell))
	var goals := {"wind": out * (0.0 if _sim.storm else (0.8 if winter else 0.3)), "storm": out * float(_sim.storm), "fire": hearth} # how loud each loop should be
	goals.crickets = out * float(_sim.is_night() and not winter and not _sim.storm)
	goals.rain = out * (0.5 if Overlay.rains(_sim) else 0.0) + out * float(_sim.state.miracles.areas.any(func(area: Dictionary) -> bool: return area.kind == "rain" and near(area.cell) > 0.0))
	for name in _loops:
		_turn(_loops[name], goals[name] * book.loops[name], delta)
	if _clock >= _bird_at:
		_bird_at = _clock + randf_range(4.0, 16.0)
		if not winter and not _sim.storm:
			play("owl" if _sim.is_night() else ("bird_a" if randf() < 0.5 else "bird_b"), out * (0.5 if _sim.is_night() else 1.0), randf_range(0.85, 1.2))


## Moves `player` toward loudness `goal` over `delta` seconds, and stops it while it can't be heard.
func _turn(player: AudioStreamPlayer, goal: float, delta: float) -> void:
	if absf(player.volume_linear - goal) > 0.001:
		player.volume_linear = move_toward(player.volume_linear, goal, FADE * delta)
	if player.volume_linear > 0.002 and not player.playing:
		player.play()
	elif player.volume_linear <= 0.002 and goal == 0.0 and player.playing:
		player.stop()


## Plays one piece after another with silence between. In winter and after a death they are thin, and a full one that is playing fades away. `delta` is seconds since the last frame.
func _play_music(delta: float) -> void:
	var thin := _sim.season() == 3 or _sim.day - _death <= MOURNING # whether music is thin now
	_left -= delta
	if _left > 0.0:
		if thin and not _thin:
			_turn(_music, 0.0, delta)
			if not _music.playing:
				_left = 0.0
				_wait = 6.0
		return
	if _left > -_wait:
		return
	var others: Array = book.music.filter(func(piece: String) -> bool: return piece != _piece) # any but the last
	_piece = others.pick_random()
	_thin = thin
	_music.stream = load("res://sound/music_%s%s.ogg" % [_piece, "_thin" if thin else ""])
	_music.volume_linear = MUSIC
	_music.play()
	_left = _music.stream.get_length()
	_wait = randf_range(SILENCE[0], SILENCE[1]) * (SPARSE if thin else 1.0)
