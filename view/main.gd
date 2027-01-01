class_name Main
extends Node
## Runs the game: turns real time into equal simulation ticks, passes commands on, and handles saves, reports and replays.

## Most time spent on simulation in one frame, so the picture keeps moving on a slow computer. Unit: microseconds.
const BUDGET := 14000
## Name of the save made each morning and on quitting.
const AUTOSAVE := "Autosave"
## Name of the save that keeps a game you left for another one.
const PREVIOUS := "Previous game"

## The game being played. Unit: none. Range: one. Changed by: play().
var sim: Sim
## The world on screen. Unit: none. Range: one. Changed by: never.
var world := WorldView.new()
## The menus around it. Unit: none. Range: one. Changed by: never.
var hud := Hud.new()
## The larger windows. Unit: none. Range: one. Changed by: never.
var windows := Windows.new()
## How fast the game runs here, for the report. Unit: none. Range: one. Changed by: _process(), _tick(), play().
var pace := Pace.new()
## Everything heard. Unit: none. Range: one. Changed by: never.
var sound := Sound.new()
## Ticks owed to the simulation. Unit: ticks. Range: 0 upward. Changed by: real time and speed.
var owed: float = 0.0
## Speed now. Unit: multiplier. Range: 0 (paused), 1, 3 or 6. Changed by: set_speed().
var speed: int = 0
## Speed to go back to after a pause. Unit: multiplier. Range: 1, 3 or 6. Changed by: set_speed().
var last_speed: int = 1
## Report being replayed. Unit: none. Range: one, or null in ordinary play. Changed by: _replay().
var replay: Reports.Replay
## Day of the last checkpoint. Unit: days. Range: 0 upward. Changed by: _morning().
var checked_day: int = -1
## True once the last page of a game that is over has been shown. Unit: none. Range: true or false. Changed by: play(), _tick().
var ended: bool = false
## Called by the browser with the save file the player chose, kept so that it isn't freed. Unit: none. Range: one, or null. Changed by: _bring_in().
var _chosen: JavaScriptObject


## Builds the screen, then continues the newest autosave or starts a new game.
func _ready() -> void:
	get_tree().auto_accept_quit = false
	sound.world = world
	add_child(sound) # first, so that it hears every button added after it
	add_child(world)
	var labels := CanvasLayer.new() # names and weather sit between world and menus
	labels.layer = 1
	add_child(labels)
	var overlay := Overlay.new() # draws them
	overlay.world = world
	overlay.theme = Look.theme()
	labels.add_child(overlay)
	hud.world = world
	windows.world = world
	add_child(hud)
	add_child(windows)
	world.commanded.connect(give)
	hud.commanded.connect(give)
	windows.commanded.connect(give)
	hud.speed_chosen.connect(set_speed)
	hud.window_asked.connect(windows.open)
	hud.page_asked.connect(windows.open_page)
	windows.asked.connect(_do)
	windows.toggled.connect(func(_open: bool) -> void: hud.show_window(windows.current))
	var saved := Reports.load_game(AUTOSAVE) # game to continue
	play(saved if saved else _new(randi() % 1000000))
	hud.tell("Welcome back. The game is paused." if saved else "Eight people, one egg. %s Press Space to begin." % sim.map.land().about)
	if "measure" in OS.get_cmdline_user_args():
		_measure()


## Shows and runs game `game`, paused.
func play(game: Sim) -> void:
	sim = game
	replay = null
	windows.replaying = false
	owed = 0.0
	checked_day = sim.day
	ended = false
	pace.clear()
	Reports.checkpoint(sim)
	world.show_game(sim)
	hud.picked = {}
	hud.show_people()
	hud.skip_news()
	set_speed(0)


## Sets the speed to `value`; -1 switches between paused and the last speed.
func set_speed(value: int) -> void:
	speed = value if value >= 0 else (last_speed if speed == 0 else 0)
	if speed > 0:
		last_speed = speed
	world.speed = float(speed)
	hud.show_speed(speed)


## Passes the player's command `order` to the simulation. Replays take no commands.
func give(order: Dictionary) -> void:
	if replay:
		hud.tell("This is a replay. It becomes yours when it ends.")
		return
	sim.command(order)
	if order.do == "order" and sim.people[order.person].say_new:
		hud.tell("%s: %s" % [sim.people[order.person].name, sim.people[order.person].say]) # why they won't


## Runs as many ticks as `delta` seconds call for at the current speed.
func _process(delta: float) -> void:
	pace.frame(Time.get_ticks_usec())
	if sim.day != checked_day and replay == null:
		_morning()
		return # saving takes long enough for one frame
	owed += delta * speed * Sim.TICKS_PER_SECOND
	var began := Time.get_ticks_usec() # when this frame's work began
	while owed >= 1.0:
		owed -= 1.0
		_tick()
		if sim.day != checked_day and replay == null:
			break # the morning waits for the next frame
		if Time.get_ticks_usec() - began > BUDGET:
			owed = minf(owed, 1.0) # too slow to keep up: run slower instead of falling behind
			break


## Runs one tick of the game or replay, and notices mornings and the end of the first year.
func _tick() -> void:
	if replay:
		replay.step()
		if replay.finished():
			var same := replay.sim.fingerprint() == replay.end_print # whether it ended as it did before
			play(replay.sim)
			hud.tell("The replay matches the report exactly. You can play on from here." if same else "The replay ended differently. The game's rules have probably changed since the report.")
		return
	var began := Time.get_ticks_usec() # when this tick began
	sim.step()
	pace.tick((Time.get_ticks_usec() - began) / 1000.0, sim.tick)
	if sim.state.squads.alarm == sim.tick and speed > 1: # an attack begins
		set_speed(1)
	if sim.state.ruins.over and not ended:
		ended = true
		set_speed(0)
		windows.close()
		windows.open("last")


## Autosaves and starts a new stretch for reports. Shows the summary after the first winter.
func _morning() -> void:
	checked_day = sim.day
	_autosave(Reports.checkpoint(sim))
	if sim.day == Sim.DAYS_PER_YEAR and not sim.living().is_empty():
		set_speed(0)
		if windows.current != "year":
			windows.open("year")


## Writes the game `data`, a snapshot, as the autosave, a step in each frame so that the picture doesn't stop.
func _autosave(data: Dictionary) -> void:
	await get_tree().process_frame
	var bytes := var_to_bytes(data) # the save, not yet compressed
	await get_tree().process_frame
	if not Reports.put(Reports.path_of(AUTOSAVE), bytes):
		hud.tell("The autosave failed. Is the disk full?")


## A new game from `seed_value`, in the land and with the egg chosen in the menu, or else those that go with the seed.
func _new(seed_value: int) -> Sim:
	return Sim.start(seed_value, 8, windows.land if windows.land else WorldMap.chance_land(seed_value), _form(seed_value))


## The form chosen in the menu for the next god, or else the one that goes with `seed_value`.
func _form(seed_value: int) -> String:
	return windows.form if windows.form else Forms.chance(seed_value)


## Does what a window asked for: `what` is the request and `value` its name, seed, folder or note.
func _do(what: String, value: String) -> void:
	match what:
		"new":
			_keep(PREVIOUS)
			play(_new(int(value) if value.is_valid_int() else (hash(value) if value else randi() % 1000000)))
			hud.tell("World %d, %s. Press Space to begin." % [sim.world_seed, sim.map.land().name.to_lower()])
		"new_hatched":
			_do("new", value)
			give({"do": "hatch"})
		"again":
			var old := Ruins.legacy(sim) # what is left of this village
			var next := randi() % 1000000 # seed of the new game
			play(Sim.start(next, 8, old.biome, _form(next)))
			Ruins.remember(sim, old)
			Reports.checkpoint(sim)
			hud.tell("The same country, years later. The old village is on the World map. Press Space to begin.")
		"save":
			hud.tell("Saved as %s" % value if Reports.save_game(sim, value) else "The save failed. Is the disk full?")
		"load":
			var loaded := Reports.load_game(value) # the saved game
			if loaded:
				_keep(PREVIOUS)
				play(loaded)
				hud.tell("Loaded %s. Press Space to go on." % value)
			else:
				hud.tell("That save is damaged or from a newer version.")
		"take_out":
			JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(Reports.path_of(value)), value.validate_filename() + Reports.ENDING)
		"bring_in":
			_bring_in()
		"replay":
			_keep(PREVIOUS)
			_replay(value)
		"report":
			_report(value)
		"quit":
			_quit()


## Saves the game being played as `name`, unless it is a replay or is over.
func _keep(name: String) -> void:
	if replay == null and not sim.state.ruins.over:
		Reports.save_game(sim, name)


## Plays the report in folder `name` from its checkpoint.
func _replay(name: String) -> void:
	var report := Reports.open(Reports.REPORTS.path_join(name)) # the report
	var again := Reports.Replay.new(report) if not report.is_empty() else null # its replay
	if again == null or again.sim == null:
		hud.tell("That report is damaged or from a newer version.")
		return
	play(again.sim)
	replay = again
	windows.replaying = true
	set_speed(1)
	hud.tell("Replaying: " + report.note.left(80))


## Saves a report with `note` and a picture taken without the report window in it.
func _report(note: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := Reports.write(sim, note, get_viewport().get_texture().get_image(), pace.text()) # where it went
	if folder and OS.has_feature("web"):
		JavaScriptBridge.download_buffer(Reports.pack(folder), "godseed_%s.zip" % folder.get_file(), "application/zip")
		hud.tell("Report saved, and downloaded as a zip.")
		return
	hud.tell("Report saved in " + ProjectSettings.globalize_path(folder) if folder else "The report could not be saved. Is the disk full?")


## Has the browser ask for a save file, and keeps it among the saves.
func _bring_in() -> void:
	_chosen = JavaScriptBridge.create_callback(func(args: Array) -> void: _brought_in(args[0], Marshalls.base64_to_raw(args[1])))
	JavaScriptBridge.get_interface("window").godseedChosen = _chosen
	JavaScriptBridge.eval("""(() => { const ask = document.createElement('input'); ask.type = 'file'; ask.accept = '.godseed';
		ask.onchange = async () => { const bytes = new Uint8Array(await ask.files[0].arrayBuffer()); let text = '';
			for (let k = 0; k < bytes.length; k += 32768) text += String.fromCharCode(...bytes.subarray(k, k + 32768));
			window.godseedChosen(ask.files[0].name, btoa(text)); };
		ask.click(); })()""", true)


## Keeps `bytes`, the save file called `file`, under that name if it is a save of this game. Another save of that name is not replaced.
func _brought_in(file: String, bytes: PackedByteArray) -> void:
	var name := file.trim_suffix(Reports.ENDING).validate_filename() # what it will be called
	while FileAccess.file_exists(Reports.path_of(name)):
		name += " copy"
	DirAccess.make_dir_recursive_absolute(Reports.SAVES)
	var out := FileAccess.open(Reports.path_of(name), FileAccess.WRITE) # its new place
	if out:
		out.store_buffer(bytes)
		out.close()
	if out == null or Reports.load_game(name) == null:
		DirAccess.remove_absolute(Reports.path_of(name))
		hud.tell("That file is not a save, or is from a newer version.")
		return
	hud.tell("Added the save \"%s\"." % name)
	windows.close() # opening an open window closes it
	windows.open("menu") # with the new save in its list


## Plays the newest autosave at full speed for half a minute, saves a report and quits. Started with  Godseed.exe -- measure  to test a build.
func _measure() -> void:
	await get_tree().create_timer(3.0).timeout # past the slow first frames
	pace.clear()
	set_speed(6)
	await get_tree().create_timer(30.0).timeout
	set_speed(0)
	await _report("measured")
	get_tree().quit()


## Saves before the window closes. `what` is any engine notice.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


## Autosaves and leaves.
func _quit() -> void:
	_keep(AUTOSAVE)
	get_tree().quit()
