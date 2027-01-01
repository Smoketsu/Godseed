class_name Overlay
extends Control
## Things drawn over the world at screen size: names, speech, the tool preview, snow and rain.

## Snowflakes or raindrops on screen in ordinary weather. Unit: drops.
const DROPS := 130

## World being labelled. Unit: none. Range: one. Changed by: set once by Main.
var world: WorldView
## True to show everyone's name. Unit: none. Range: true or false. Changed by: the Names key.
var show_names: bool = true
## Seconds of play shown, for falling snow. Unit: seconds. Range: 0 upward. Changed by: every frame.
var _clock: float = 0.0
## Speech on screen, person ID -> "text", "to" (who hears it, 0 for nobody in particular), "left" (seconds), "until" (the line's closing tick, to tell a new line from an old one) and "next" (a line that waits its turn, or empty). Unit: see each field. Range: the living. Changed by: listen().
var _speech: Dictionary = {}
## Game the speech belongs to. Unit: none. Range: one, or null. Changed by: listen().
var _heard: Sim
## Words to write this frame, each [font, left end, text, font size, colour]. They are written together, which is much quicker than one by one. Unit: see each field. Range: any number. Changed by: _text(), _write().
var _words: Array = []


## Lets clicks through to the world.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Draws again every frame. `delta` is seconds since the last one.
func _process(delta: float) -> void:
	_clock += delta * minf(2.0, world.speed)
	listen(delta)
	queue_redraw()


## Keeps each line of speech up for as long as it lasts at normal speed, however fast the game runs. `delta` is seconds since the last frame.
## A line said while another is up waits; if several are, only the newest is kept. Nothing runs out while paused.
func listen(delta: float) -> void:
	if world.sim != _heard:
		_heard = world.sim
		_speech = {}
	if _heard == null:
		return
	for p in _heard.living():
		var now: Dictionary = _speech.get(p.id, {"text": "", "to": 0, "left": 0.0, "until": 0, "next": []}) # their speech
		if world.speed > 0.0:
			now.left -= delta
		if p.say_until > _heard.tick and p.say_until != now.until:
			now.until = p.say_until
			now.next = [p.say, float(p.say_until - _heard.tick) / Sim.TICKS_PER_SECOND, p.say_to]
			if _heard.wake_song_at > _heard.tick and p.id == _heard.singers[0]:
				now.left = 0.0 # words at a wake don't wait, or the song would push them out
		if now.left <= 0.0:
			now.text = ""
			if not now.next.is_empty():
				now.text = now.next[0]
				now.left = now.next[1]
				now.to = now.next[2]
				now.next = []
		_speech[p.id] = now


## Words person `id` is saying on screen, or "".
func speech(id: int) -> String:
	return _speech.get(id, {}).get("text", "")


## Who has a speech bubble now, person ID -> true if they sing. When two people talk it goes back and forth between them. What they say is only in the Chronicle; Nate asked for that.
func bubbles() -> Dictionary:
	var out := {} # who has one
	for id in _speech:
		var now: Dictionary = _speech[id] # their speech
		if now.text.contains("♪"):
			out[id] = true
		elif now.text and now.to:
			out[id if int(now.left) % 2 == 0 or speech(now.to) or not world.shown.has(now.to) else now.to] = false
	return out


## Draws weather, the tool preview, names and speech.
func _draw() -> void:
	if world.sim == null:
		return
	if world.layer >= 0:
		_draw_weather()
	_draw_narrow()
	_draw_tool()
	var font := get_theme_default_font() # font for names
	if world.to_screen(Vector2.RIGHT).x - world.to_screen(Vector2.ZERO).x >= 2.0:
		_draw_counts(font)
	_draw_enemies(font)
	var seen := world.sim.beings().filter(func(p: Person) -> bool: return p.cell.z == world.layer and world.shown.has(p.id)) # who is on this layer
	for p in seen:
		var at := world.to_screen(world.shown[p.id] + Vector2(0, 9 + (Giant.half(world.sim) * 11 if p is God else 0))) # just under their feet
		var chosen: bool = p.id == world.selected # whether they are selected
		if chosen:
			draw_arc(world.to_screen(world.shown[p.id] + Vector2(0, 5)), 22 * (Growing.scale(world.sim) if p is God else 1.0), 0, TAU, 28, Art.GOLD, 2.0)
			_draw_path(p)
		if show_names or chosen:
			_text(font, at + Vector2(0, 12), p.name, 13, Art.GOLD if chosen or p is God else Art.BONE)
		if chosen and p is not God and not p.task.is_empty() and not _speech.get(p.id, {}).get("text", ""):
			_text(font, world.to_screen(world.shown[p.id] + Vector2(0, -15)), p.task.label, 12, Art.BONE)
	_write()
	var talking := bubbles() # who has a bubble
	for p in seen: # over the names
		if p is God:
			_draw_thought(font, world.to_screen(world.shown[p.id] + Vector2(0, -17 * Growing.scale(world.sim))), GodMind.thought(world.sim))
		elif talking.has(p.id):
			_bubble(font, world.to_screen(world.shown[p.id] + Vector2(0, -16)), talking[p.id])


## Writes the name of each enemy in view under it, in `font`.
func _draw_enemies(font: Font) -> void:
	for c in Squads.enemies(world.sim):
		if c.cell.z == world.layer and world.shown.has(c.id):
			_text(font, world.to_screen(world.shown[c.id] + Vector2(0, 9)) + Vector2(0, 12), c.name, 13, Art.EMBER)


## Writes how many pieces lie in each stack in view, in `font`.
func _draw_counts(font: Font) -> void:
	for item in world.sim.items.values():
		var at := world.to_screen(Vector2(item.cell.x * 16 + 13, item.cell.y * 16 + 15)) # lower right of its tile
		if item.cell.z == world.layer and item.count > 1 and Rect2(Vector2.ZERO, size).has_point(at):
			_text(font, at, str(item.count), 11, Art.BONE)


## Draws the way selected person `p` is walking.
func _draw_path(p: Person) -> void:
	var points := PackedVector2Array([world.to_screen(world.shown[p.id])]) # the line
	for c in p.path:
		if c.z != world.layer:
			break
		points.append(world.to_screen(WorldView.tile_middle(c)))
	if points.size() > 1:
		draw_polyline(points, Color(Art.GOLD, 0.35), 2.0)


## Has `text` written centred at `at` (screen pixels) in `font` at `points` in `colour`, with a dark edge so it reads over anything.
func _text(font: Font, at: Vector2, text: String, points: int, colour: Color) -> void:
	points = roundi(points * Look.text)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x # width on screen
	var start := (at - Vector2(width / 2.0, 0)).round() # left end of the line
	_words.append([font, start, text, points, colour])


## Writes the words collected so far: every dark edge first, then every word, size by size.
func _write() -> void:
	_words.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for w in _words:
		draw_string_outline(w[0], w[1], w[2], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], 5, Art.INK)
	for w in _words:
		draw_string(w[0], w[1], w[2], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], w[4])
	_words = []


## Draws a speech bubble without words, its tail at `at` (screen pixels): three dots, or a note in `font` if they are `singing`.
func _bubble(font: Font, at: Vector2, singing: bool) -> void:
	var box := Rect2((at - Vector2(17, 28)).round(), Vector2(34, 20)) # the bubble
	var cloud := Look.box(Art.BONE, Art.INK, 0) # its round outline
	cloud.set_corner_radius_all(8)
	draw_style_box(cloud, box)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -9), at + Vector2(5, -9), at]), Art.BONE)
	if singing:
		draw_string(font, box.position + Vector2(12, 15), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Art.INK)
		return
	for k in 3:
		draw_circle(box.get_center() + Vector2((k - 1) * 8, 0), 2.5, Art.INK)


## Draws a thought bubble holding `text` in `font`, its trail of dots at `at` (screen pixels). Nothing if there is no thought.
func _draw_thought(font: Font, at: Vector2, text: String) -> void:
	if text == "":
		return
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13) # size of the words
	var box := Rect2((at - Vector2(extent.x / 2.0 + 9, extent.y + 19)).round(), extent + Vector2(18, 8)) # the bubble
	draw_circle(at + Vector2(0, -1), 2.0, Art.GOLD)
	draw_circle(at + Vector2(2, -6), 3.0, Art.GOLD)
	var cloud := Look.box(Color(Art.NIGHT, 0.95), Art.GOLD, 0) # its round outline
	cloud.set_corner_radius_all(11)
	draw_style_box(cloud, box)
	draw_string(font, box.position + Vector2(9, 4 + font.get_ascent(13)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Art.GOLD)


## Tints red the ground in view that a big god doesn't fit on, while it is selected or something is being planned.
func _draw_narrow() -> void:
	var sim := world.sim # shorthand
	if sim.god == null or world.layer != 0 or not Giant.big(sim, sim.god) or not (world.selected == sim.god.id or world.tool.get("do", "") == "build"):
		return
	var covers := Giant.covers(sim) # where it does
	var side := world.to_screen(Vector2(16, 0)).x - world.to_screen(Vector2.ZERO).x # tile size on screen
	var first := (-world.to_screen(Vector2.ZERO) / side).floor().max(Vector2.ZERO) # first tile in view
	var last := ((size - world.to_screen(Vector2.ZERO)) / side).ceil().min(Vector2.ONE * WorldMap.SIZE) # past the last
	for y in range(int(first.y), int(last.y)):
		for x in range(int(first.x), int(last.x)):
			var i := WorldMap.index(Vector3i(x, y, 0)) # the tile
			if not covers.has(i) and sim.map.live.region[i] >= 0 and sim.map.room_of(i) < 0:
				draw_rect(Rect2(world.to_screen(Vector2(x, y) * 16), Vector2.ONE * side), Color(Art.EMBER, 0.22))


## Shows which tiles the tool would affect, and the size of a dragged area.
func _draw_tool() -> void:
	if world.tool.is_empty():
		return
	var side := world.to_screen(Vector2(16, 0)).x - world.to_screen(Vector2.ZERO).x # tile size on screen
	var cells := world.drag_cells() # tiles covered
	for c in cells:
		var good := world.why_not(c) == "" # whether the tool works there
		draw_rect(Rect2(world.to_screen(Vector2(c.x, c.y) * 16), Vector2.ONE * side), Color(Art.LEAF if good else Art.EMBER, 0.4))
	if world.drag_from != Vector3i.MAX and cells.size() > 1:
		var span: Vector3i = cells.back() - cells.front() # corner to corner
		_text(get_theme_default_font(), get_local_mouse_position() + Vector2(0, -14), "%d × %d" % [absi(span.x) + 1, absi(span.y) + 1], 14, Art.BONE)


## True while light rain falls in `sim`. It is only seen and heard, and changes nothing.
static func rains(sim: Sim) -> bool:
	return sin(sim.day * 5.1 + sim.day_time * 7.0) > 0.72 and sim.season() in [0, 2]


## Draws snow in winter and light rain on some spring and autumn hours. Storms drive snow sideways.
func _draw_weather() -> void:
	var sim := world.sim # shorthand
	var snow := sim.season() == 3 # snow or rain
	var wet := rains(sim) # whether it rains
	if not snow and not wet:
		return
	var wind := 620.0 if sim.storm else (30.0 if snow else -60.0) # sideways speed in pixels per second
	var fall := 240.0 if sim.storm else (45.0 if snow else 640.0) # downward speed in pixels per second
	var streaks: PackedVector2Array = [] # both ends of each raindrop
	for k in DROPS * (4 if sim.storm else 1):
		var spread := Vector2(absf(fmod(sin(k * 12.9898) * 43758.5, size.x + 40)), absf(fmod(sin(k * 78.233) * 43758.5, size.y + 40))) # where this one starts
		var pace := 0.7 + (k % 7) * 0.1 # some fall faster
		var at := Vector2(fposmod(spread.x + _clock * wind * pace, size.x + 40) - 20, fposmod(spread.y + _clock * fall * pace, size.y + 40) - 20) # where it is
		if snow:
			draw_rect(Rect2(at.round(), Vector2.ONE * (2 + k % 2)), Color(0.93, 0.95, 1.0, 0.65))
		else:
			streaks.append_array([at, at + Vector2(-2, 12)])
	if not streaks.is_empty():
		draw_multiline(streaks, Color(0.62, 0.74, 0.85, 0.35), 1.0)
