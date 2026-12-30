class_name Portrait
extends Control
## A small picture of one person.

## Person shown. Unit: none. Range: anyone. Changed by: set once.
var person: Person
## How many times larger than in the world. Unit: multiplier. Range: 1 to 4. Changed by: set once.
var zoom: float = 1.5


## Shows person `p` at `scale_by` times their size in the world.
func _init(p: Person, scale_by: float = 1.5) -> void:
	person = p
	zoom = scale_by
	custom_minimum_size = Vector2(16, 20) * zoom
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Draws them facing the player.
func _draw() -> void:
	Art.draw_person(self, Vector2(8, 19) * zoom, person.look, 0, 0, zoom)
