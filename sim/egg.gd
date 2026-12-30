class_name Egg
extends SimRecord
## The egg: what it feels, what it has learned, and what it does about it.

## Permanent ID. Unit: none. Range: 1 upward. Changed by: set once, never reused.
var id: int = 0
## Map it lies on. Unit: map ID. Range: 0, the only map so far. Changed by: nothing yet.
var map_id: int = 0
## Tile of its top-left corner; it covers 2 by 2 tiles. Unit: tiles. Range: inside the map. Changed by: set once.
var cell: Vector3i = MapMaker.EGG
## How warm it is. Unit: share. Range: 0 to 1. Changed by: air temperature beside it, tending.
var warmth: float = 0.6
## How much company it has had. Unit: share. Range: 0 to 1. Changed by: tending, singing nearby, time alone.
var attention: float = 0.5
## How far it has woken. Unit: share. Range: 0 to 1. Changed by: a quarter for each lesson.
var wake: float = 0.0
## What it shows just now. Unit: none. Range: "calm", "cold", "glow", "stir", "grief" or "afraid". Changed by: what happens around it.
var feeling: String = "calm"
## Tick at which the feeling passes. Unit: ticks. Range: 0 upward. Changed by: feel().
var feeling_until: int = 0
## Who has sat with it, person ID -> ticks. The hatchling follows whoever sat longest. Unit: ticks. Range: 0 upward. Changed by: tending.
var sitters: Dictionary = {}
## Lessons finished, lesson key -> tick. Unit: ticks. Range: keys of data/lessons.json. Changed by: finishing a lesson.
var lessons: Dictionary = {}
## True while it is too cold. Unit: none. Range: true or false. Changed by: warmth falling below 0.2 or rising past 0.5.
var cold: bool = false
## Warmth added up over the winter, to judge whether it stirs. Unit: share of a day. Range: 0 to 5. Changed by: winter days.
var winter_warmth: float = 0.0


## Shows `what` until tick `until`. Grief is not replaced by lesser feelings until it passes at `now`.
func feel(what: String, now: int, until: int) -> void:
	if feeling == "grief" and now < feeling_until and what != "grief":
		return
	feeling = what
	feeling_until = until
