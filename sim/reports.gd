class_name Reports
extends RefCounted
## Saves, and reports that can replay the moments before they were made. Everything goes in the user folder.

## Folder for saved games.
const SAVES := "user://saves"
## Folder for reports. Each report gets a folder of its own.
const REPORTS := "user://reports"
## Ending of save files.
const ENDING := ".godseed"

## Game state at the last checkpoint. The game makes one each morning, so a report can replay up to a day. Unit: none. Range: a snapshot, or empty. Changed by: checkpoint().
static var _start: Dictionary = {}


## Remembers `sim` as it is now and starts a new command list. Returns what it remembers, which must not be changed.
static func checkpoint(sim: Sim) -> Dictionary:
	sim.commands = []
	_start = sim.snapshot()
	return _start


## Writes `data` to `path`, compressed. Returns true if it worked.
static func store(path: String, data: Dictionary) -> bool:
	return put(path, var_to_bytes(data))


## Writes `bytes`, made by var_to_bytes() from a dictionary, to `path`, compressed. Goes through a temporary file, so a crash can't ruin an older save. Returns true if it worked.
static func put(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open_compressed(path + ".part", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD) # new file
	if file == null:
		return false
	file.store_32(bytes.size()) # as store_var() writes it, for fetch()
	file.store_buffer(bytes)
	var worked := file.get_error() == OK # false if the disk is full
	file.close()
	return worked and DirAccess.rename_absolute(path + ".part", path) == OK


## Reads a dictionary written by store() from `path`, or an empty one if it can't be read.
static func fetch(path: String) -> Dictionary:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) # the file
	if file == null:
		return {}
	var data: Variant = file.get_var() # its contents; objects are never decoded
	return data if data is Dictionary else {}


## Where the save called `name` is kept.
static func path_of(name: String) -> String:
	return SAVES.path_join(name.validate_filename() + ENDING)


## Saves `sim` under `name`. Returns true if it worked.
static func save_game(sim: Sim, name: String) -> bool:
	return store(path_of(name), sim.snapshot())


## Loads the save called `name`, or returns null if it is damaged or from a newer version.
static func load_game(name: String) -> Sim:
	var data := fetch(SAVES.path_join(name + ENDING)) # the save
	return null if data.is_empty() else Sim.restore(data)


## Names of all saves, newest first.
static func save_names() -> Array:
	var names: Array = [] # save names
	for file in DirAccess.get_files_at(SAVES) if DirAccess.dir_exists_absolute(SAVES) else PackedStringArray():
		if file.ends_with(ENDING):
			names.append(file.trim_suffix(ENDING))
	names.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(SAVES.path_join(a + ENDING)) > FileAccess.get_modified_time(SAVES.path_join(b + ENDING)))
	return names


## Names of all report folders, newest first.
static func report_names() -> Array:
	var names := Array(DirAccess.get_directories_at(REPORTS)) if DirAccess.dir_exists_absolute(REPORTS) else [] # folder names start with the date
	names.sort()
	names.reverse()
	return names


## Saves a report on `sim` with the player's `note`, a `picture` of the screen (or null) and `pace`, lines on how fast the game ran. Returns its folder, or "" if it failed.
## replay.godseed holds the checkpoint, every command since and the result; report.txt is for people to read.
static func write(sim: Sim, note: String, picture: Image, pace: String = "  not measured\n") -> String:
	var folder := REPORTS.path_join(Time.get_datetime_string_from_system().replace(":", "-") + "_day%d" % sim.day) # a folder of its own
	while DirAccess.dir_exists_absolute(folder):
		folder += "b"
	var start := _start if not _start.is_empty() and _start.world_seed == sim.world_seed and _start.tick <= sim.tick else sim.snapshot() # where the replay begins
	var data := {"note": note, "start": start, "commands": sim.commands.filter(func(c: Dictionary) -> bool: return c.tick >= start.tick), "end_tick": sim.tick, "end_print": sim.fingerprint(), "now": sim.snapshot()} # everything needed
	if not store(folder.path_join("replay" + ENDING), data):
		return ""
	var changed := "" # tuning values that differ from the start
	for key in Data.tuning:
		if not is_equal_approx(sim.tune[key], Data.tuning[key].value):
			changed += "  %s = %s (was %s)\n" % [key, sim.tune[key], Data.tuning[key].value]
	var text := "GODSEED REPORT\nVersion %s, seed %d, %s, tick %d, %s day %d, %02d:%02d\n\nNOTE\n%s\n\nSPEED\n%s\nTUNING CHANGES\n%s\nPEOPLE\n" % [ProjectSettings.get_setting("application/config/version"), sim.world_seed, sim.map.land().name.to_lower(), sim.tick, Sim.SEASONS[sim.season()], sim.day + 1, int(sim.day_time * 24), int(sim.day_time * 1440) % 60, note, pace, changed if changed else "  none\n"] # report.txt
	for p in sim.people.values():
		text += "  %s%s: mood %d, food %.2f, rest %.2f, warmth %.2f, company %.2f, %s\n" % [p.name, "" if p.alive else " (dead)", p.mood, p.hunger, p.rest, p.warmth, p.company, p.task.get("label", "idle")]
	text += "\nEGG\n  warmth %.2f, company %.2f, feeling %s, lessons %s\n\nCOMMANDS IN THE LAST DAY\n" % [sim.egg.warmth, sim.egg.attention, sim.egg.feeling, sim.egg.lessons.keys()]
	if sim.god:
		var g := sim.god # shorthand
		text = text.replace("\nCOMMANDS IN", "\nHATCHLING\n  %s: food %.2f, rest %.2f, warmth %.2f, company %.2f, play %.2f, safety %.2f, trust %.2f, temper %s, %s\n%s\nPLAYER COMMANDS SO FAR\n  %d to the hatchling, %d to the colony\n\nCOMMANDS IN" % [g.name, g.hunger, g.rest, g.warmth, g.company, g.play, g.safety, g.trust, g.temper, g.task.get("label", "idle"), "".join(GodMind.top_habits(g, 99).map(func(key: String) -> String: return "  %+.2f %s, from %s\n" % [g.habits[key].value, GodMind.habit_name(sim, key), g.habits[key].by])), sim.tally.get("played_god", 0), sim.tally.get("played_colony", 0)])
	for c in data.commands:
		text += "  tick %d: %s\n" % [c.tick, str(c.order).left(160)]
	text += "\nEVENTS, NEWEST FIRST\n"
	for k in range(sim.events.size() - 1, maxi(-1, sim.events.size() - 200), -1):
		text += "  day %d, tick %d: %s\n" % [sim.events[k].day + 1, sim.events[k].tick, sim.events[k].text]
	var file := FileAccess.open(folder.path_join("report.txt"), FileAccess.WRITE) # the readable part
	if file:
		file.store_string(text)
		file.close()
	if picture:
		picture.save_png(folder.path_join("screen.png"))
	return folder


## Packs the files of the report in `folder` into one zip and returns its bytes, or none if it failed.
static func pack(folder: String) -> PackedByteArray:
	var path := folder.path_join("report.zip") # temporary zip
	var files := DirAccess.get_files_at(folder) # what goes in it
	var zip := ZIPPacker.new() # writes the zip
	if zip.open(path) != OK:
		return PackedByteArray()
	for file in files:
		zip.start_file(file)
		zip.write_file(FileAccess.get_file_as_bytes(folder.path_join(file)))
		zip.close_file()
	zip.close()
	var bytes := FileAccess.get_file_as_bytes(path) # the finished zip
	DirAccess.remove_absolute(path)
	return bytes


## Reads the report in `folder`, or returns an empty dictionary if it can't be read.
static func open(folder: String) -> Dictionary:
	return fetch(folder.path_join("replay" + ENDING))


## Plays a report again from its checkpoint, giving each command at the tick it was first given.
class Replay:
	extends RefCounted
	## The game being replayed. Unit: none. Range: a game, or null if the report is from a newer version. Changed by: step().
	var sim: Sim
	## Commands still to give, oldest first. Unit: none. Range: any number. Changed by: step().
	var waiting: Array
	## Tick the report was made at. Unit: ticks. Range: 0 upward. Changed by: set once.
	var end_tick: int
	## Fingerprint of the game when the report was made. Unit: none. Range: any whole number. Changed by: set once.
	var end_print: int

	## Prepares to replay `report`, as returned by Reports.open().
	func _init(report: Dictionary) -> void:
		sim = Sim.restore(report.start)
		waiting = report.commands.duplicate()
		end_tick = report.end_tick
		end_print = report.end_print

	## Gives the commands due now, then moves on one tick unless the end is reached.
	func step() -> void:
		while not waiting.is_empty() and waiting[0].tick <= sim.tick:
			sim.command(waiting.pop_front().order)
		if sim.tick < end_tick:
			sim.step()

	## True once the replay has reached the moment of the report.
	func finished() -> bool:
		return sim.tick >= end_tick and waiting.is_empty()
