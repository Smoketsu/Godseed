class_name Pace
extends RefCounted
## Measures how fast the game runs on this computer, for the report. It changes nothing in the game.

## How many of the latest frames are kept. Unit: frames.
const KEPT := 1800
## A frame that takes this long is counted as a freeze. Unit: milliseconds.
const FREEZE := 100.0

## How long each of the latest frames took, oldest first. Unit: milliseconds. Range: up to KEPT entries. Changed by: frame().
var frames: PackedFloat32Array = []
## Simulation ticks since the game was opened or cleared. Unit: ticks. Range: 0 upward. Changed by: tick(), clear().
var ticks: int = 0
## Time all those ticks took. Unit: milliseconds. Range: 0 upward. Changed by: tick(), clear().
var spent: float = 0.0
## The slowest of those ticks: how long it took, and its number in the game. Unit: milliseconds, ticks. Range: 0 upward. Changed by: tick(), clear().
var slowest: Array = [0.0, 0]
## How many frames took longer than FREEZE. Unit: frames. Range: 0 upward. Changed by: frame(), clear().
var freezes: int = 0

## When the last frame began, by the computer's clock, since the engine shortens the long ones it reports. Unit: microseconds. Range: 0 (none yet) upward. Changed by: frame(), clear().
var _before: int = 0


## Forgets everything measured, for when another game is opened.
func clear() -> void:
	frames.clear()
	ticks = 0
	spent = 0.0
	slowest = [0.0, 0]
	freezes = 0
	_before = 0


## Notes that a frame began at `now`, in microseconds.
func frame(now: int) -> void:
	var took := (now - _before) / 1000.0 # how long the one before it lasted, in milliseconds
	var first := _before == 0 # whether there was none
	_before = now
	if first:
		return
	if frames.size() >= KEPT * 2: # drop the old half at once, which is cheaper than one each frame
		frames = frames.slice(KEPT)
	frames.append(took)
	freezes += int(took > FREEZE)


## Notes that tick number `number` took `took` milliseconds.
func tick(took: float, number: int) -> void:
	ticks += 1
	spent += took
	if took > slowest[0]:
		slowest = [took, number]


## What was measured and on what computer, as lines for report.txt.
func text() -> String:
	var sorted := frames.slice(-KEPT) # the latest frames, quickest first
	sorted.sort()
	var count := sorted.size() # how many there are
	var total := 0.0 # milliseconds they took together
	for took in sorted:
		total += took
	var out := "  no frames measured\n" # the lines
	if count:
		@warning_ignore("integer_division")
		out = "  latest %d frames: %.1f a second, middle %.1f ms, slowest twentieth over %.1f ms, slowest %.1f ms\n" % [count, 1000.0 * count / maxf(total, 0.001), sorted[count / 2], sorted[int(count * 0.95)], sorted[-1]]
	out += "  frames over %d ms since opening: %d\n" % [int(FREEZE), freezes]
	out += "  rules: %d ticks, %.2f ms each, slowest %.1f ms at tick %d\n" % [ticks, spent / maxf(1, ticks), slowest[0], slowest[1]]
	out += "  drawing: %d draw calls\n" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	out += "  computer: %s %s, %s, %d processors, graphics %s, window %s, screen %s\n" % [OS.get_name(), OS.get_version(), OS.get_processor_name(), OS.get_processor_count(), RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size(), DisplayServer.screen_get_size()]
	return out
