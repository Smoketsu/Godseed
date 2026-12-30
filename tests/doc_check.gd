class_name DocCheck
extends RefCounted
## Checks that every variable is documented, and writes docs/VARIABLES.md from those comments and data/tuning.json.
## Write the file with:  godot --headless --script tests/write_docs.gd

## Folders whose scripts are checked.
const FOLDERS: Array[String] = ["sim", "sim/systems", "view", "ui", "ui/pages", "tests", "tests/systems"]


## Every script in FOLDERS.
static func scripts() -> Array[String]:
	var out: Array[String] = [] # script paths
	for folder in FOLDERS:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				out.append("res://%s/%s" % [folder, file])
	return out


## What is missing, one line each. Script variables need a "##" comment giving unit, range and what changes them;
## constants and signals need a "##" comment; local variables need a comment on their line; functions outside
## tests need a "##" comment. Each parameter is named in `backquotes` there or in the comment at the top of the script.
static func problems() -> Array[String]:
	var out: Array[String] = [] # what was found
	var declares := RegEx.create_from_string("^(\\t*)(?:static )?(var|const|signal|enum) (\\w+)") # a declaration
	var function := RegEx.create_from_string("^\\t?(?:static )?func (\\w+)\\((.*)\\) ->") # a function
	for path in scripts():
		var lines := FileAccess.get_file_as_string(path).split("\n") # the script
		var header := _header(lines) # explains names used all through the script
		for n in lines.size():
			var where := "%s:%d " % [path, n + 1] # shown with each problem
			var found := declares.search(lines[n]) # declaration on this line, if any
			var above := _comment_above(lines, n) # the "##" lines just before
			if found:
				var member := above != "" # script variables and constants carry their comment above
				if not member and " # " not in lines[n]:
					out.append(where + found.get_string(3) + " has no comment")
				if found.get_string(1) == "" and not member:
					out.append(where + found.get_string(3) + " needs a ## comment above it")
				if found.get_string(2) == "var" and member and not ("Unit:" in above and "Range:" in above and "Changed by:" in above):
					out.append(where + found.get_string(3) + " needs Unit, Range and Changed by")
			found = function.search(lines[n])
			if found and not found.get_string(1).begins_with("test_"):
				if above == "":
					out.append(where + found.get_string(1) + "() has no comment")
				for part in found.get_string(2).split(", ", false):
					var parameter := part.get_slice(":", 0).strip_edges() # its name
					if not parameter.begins_with("_") and ":" in part and "`%s`" % parameter not in above and "`%s`" % parameter not in header:
						out.append(where + "%s() doesn't explain `%s`" % [found.get_string(1), parameter])
	return out


## The "##" comment at the top of a script, given its `lines`.
static func _header(lines: PackedStringArray) -> String:
	var out := "" # the comment
	for line in lines:
		if line.begins_with("##"):
			out += line + " "
		elif out != "" or line.begins_with("var ") or line.begins_with("func "):
			break
	return out


## The "##" comment that ends just above line `n` of `lines`, as one string.
static func _comment_above(lines: PackedStringArray, n: int) -> String:
	var out := "" # the comment
	var at := n - 1 # line being read
	while at >= 0 and lines[at].strip_edges().begins_with("##"):
		out = lines[at].strip_edges().trim_prefix("##").strip_edges() + " " + out
		at -= 1
	return out.strip_edges()


## The text of docs/VARIABLES.md.
static func variables_page() -> String:
	var out := "# Variables\n\nEvery saved, tuned or shared variable in Godseed. This page is written from the comments in the code by `tests/write_docs.gd`, so change the comments, not this page. Variables inside functions are explained on their own line in the code.\n" # the page
	out += "\n## Tuning variables\n\nStart values live in `data/tuning.json`. The tuning panel (F1) changes them while the game runs.\n\n| Variable | Meaning | Unit | Range | Start |\n|---|---|---|---|---|\n"
	for key in Data.tuning:
		var t: Dictionary = Data.tuning[key] # one tuning variable
		out += "| `%s` | %s | %s | %s to %s | %s |\n" % [key, t.meaning, t.unit, t.min, t.max, t.value]
	var declares := RegEx.create_from_string("^\\t?(?:static )?(var|const|enum|signal) (\\w+)") # a script-level declaration
	for path in scripts():
		if path.begins_with("res://tests"):
			continue
		var rows := "" # table rows for this script
		var lines := FileAccess.get_file_as_string(path).split("\n") # the script
		for n in lines.size():
			var found := declares.search(lines[n]) # declaration on this line, if any
			var above := _comment_above(lines, n) # its comment
			if found and above != "":
				var parts := above.replace("|", "\\|").split(" Unit: ") # meaning, then the rest
				var rest := parts[1] if parts.size() > 1 else "" # unit, range and changed by
				rows += "| `%s` | %s | %s | %s | %s |\n" % [found.get_string(2), parts[0], rest.get_slice(" Range: ", 0).trim_suffix("."), rest.get_slice(" Range: ", 1).get_slice(" Changed by: ", 0).trim_suffix("."), rest.get_slice(" Changed by: ", 1) if found.get_string(1) == "var" else "Fixed"]
		if rows != "":
			out += "\n## %s\n\n| Name | Meaning | Unit | Range | Changed by |\n|---|---|---|---|---|\n%s" % [path.trim_prefix("res://"), rows]
	return out
