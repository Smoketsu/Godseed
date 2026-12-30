extends SceneTree
## Replays downloaded report zips and tells whether each ends exactly as it did where it was made.
## Use: godot --headless --script tests/replay_zip.gd -- FILE.zip ...


## Replays every zip named on the command line. Exits with the number that differed.
func _initialize() -> void:
	var wrong := 0 # reports that ended differently
	for path in OS.get_cmdline_user_args():
		var zip := ZIPReader.new() # opens the report
		var temp := OS.get_user_data_dir().path_join("replay_zip") # folder for the unpacked replay
		DirAccess.make_dir_recursive_absolute(temp)
		var same := false # whether it ended the same
		if zip.open(path) == OK:
			FileAccess.open(temp.path_join("replay.godseed"), FileAccess.WRITE).store_buffer(zip.read_file("replay.godseed"))
			var report := Reports.open(temp) # the report
			var replay := Reports.Replay.new(report) if not report.is_empty() else null # plays it again
			if replay and replay.sim:
				while not replay.finished():
					replay.step()
				same = replay.sim.fingerprint() == replay.end_print
		print("%s  %s" % ["same     " if same else "DIFFERENT", path])
		wrong += int(not same)
	quit(wrong)
