extends SceneTree
## Writes docs/VARIABLES.md. Run:  godot --headless --script tests/write_docs.gd


## Writes the page, then quits.
func _initialize() -> void:
	var file := FileAccess.open("res://docs/VARIABLES.md", FileAccess.WRITE) # the page
	file.store_string(DocCheck.variables_page())
	file.close()
	quit()
