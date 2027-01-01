class_name Portrait
extends Control
## A small picture of one person, or of the hatchling.

## Person shown. Unit: none. Range: anyone. Changed by: set once.
var person: Person
## How many times larger than in the world. Unit: multiplier. Range: 1 to 4. Changed by: set once.
var zoom: float = 1.5

## How the god looks, from Forms.look(). Unit: none. Range: empty for a person. Changed by: set once.
var look: Dictionary = {}


## Shows person `p` at `scale_by` times their size in the world. The god needs its `looks` too.
func _init(p: Person, scale_by: float = 1.5, looks: Dictionary = {}) -> void:
	person = p
	zoom = scale_by
	look = looks
	custom_minimum_size = (Art.GOD_SIZE * 0.8 if p is God else Vector2(16, 20)) * zoom
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Draws them facing the player.
func _draw() -> void:
	if person is God:
		Art.draw_god(self, Vector2(12, 18) * zoom, "calm", false, zoom * 0.8, look)
		return
	Art.draw_person(self, Vector2(8, 19) * zoom, person.look, 0, 0, zoom)
