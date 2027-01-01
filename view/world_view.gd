class_name WorldView
extends Node2D
## Shows one game: tiles, people, the egg, light and weather. It only reads the simulation; the mouse sends commands.

## The player clicked a person, the hatchling, a building, a tile or the egg.
signal picked(what: Dictionary)
## The player used a tool, or gave an order to the selected person.
signal commanded(order: Dictionary)
## Something to tell the player, such as why a plan was refused.
signal told(text: String)
## The current layer or tool changed.
signal changed

## Allowed camera zooms.
const ZOOMS: Array[float] = [1.0, 1.5, 2.0, 3.0, 4.0]
## Camera speed at zoom 1. Unit: screen pixels per second.
const PAN := 700.0
## Half the width of a small serpent's body. Unit: pixels.
const THICK := 3.0
## The most a god that fits anywhere is drawn at indoors and below ground. Unit: multiplier.
const SQUEEZED := 1.3

## Game being shown. Unit: none. Range: one, or null before the first game. Changed by: show_game().
var sim: Sim
## Layer in view. Unit: layer. Range: -1 below, 0 ground, 1 above. Changed by: set_layer().
var layer: int = 0
## Tool in hand: the fields of the command it gives, plus "drag", "fill" or "outline". Empty to select. Unit: none. Range: see Sim.command. Changed by: set_tool().
var tool: Dictionary = {}
## Selected person's ID. Unit: person ID. Range: 0 for nobody, or an ID. Changed by: clicking.
var selected: int = 0
## True while the camera follows the selected person. Unit: none. Range: true or false. Changed by: the Follow button, moving the camera.
var following: bool = false
## Where each person is drawn, person ID -> position. It glides toward their real tile. Unit: pixels. Range: inside the map. Changed by: every frame.
var shown: Dictionary = {}
## Which way each person faces, person ID -> 0 front, 1 back, 2 right, 3 left. Unit: none. Range: 0 to 3. Changed by: walking.
var facing: Dictionary = {}
## Speed of the game, so people glide at the right pace. Unit: multiplier. Range: 0 to 6. Changed by: Main.
var speed: float = 1.0
## Tile where a drag began. Unit: tiles. Range: inside the map, or Vector3i.MAX when not dragging. Changed by: the mouse.
var drag_from: Vector3i = Vector3i.MAX

## Chunks, layer -> list of 36. Unit: none. Range: layers -1 to 1. Changed by: show_game().
var _chunks: Dictionary = {}
## Parent of each layer's chunks, layer -> node. Unit: none. Range: layers -1 to 1. Changed by: show_game().
var _layers: Dictionary = {}
## Draws people and the egg. Unit: none. Range: one. Changed by: never.
var _actors := Node2D.new()
## The camera. Unit: none. Range: one. Changed by: keys, mouse, following.
var _camera := Camera2D.new()
## Colours the whole world by hour and weather. Unit: none. Range: one. Changed by: _update_light().
var _dark := CanvasModulate.new()
## Lights in use, for fires and the egg. Unit: none. Range: up to 14. Changed by: _update_light().
var _lights: Array[PointLight2D] = []
## Season drawn last, to notice when the ground must change. Unit: season number. Range: -1 to 3. Changed by: _process().
var _season: int = -1
## The hand on screen: act ("stroke", "slap" ...), at (pixels) and left (seconds). Empty when idle. Unit: see each field. Range: one or none. Changed by: use_hand().
var _hand: Dictionary = {}
## Seconds of play shown, for animation. Unit: seconds. Range: 0 upward. Changed by: every frame.
var _clock: float = 0.0


## Builds the parts that every game shares.
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_dark)
	_actors.z_index = 5
	_actors.draw.connect(_draw_actors)
	add_child(_actors)
	_camera.zoom = Vector2.ONE * 3.0
	_camera.position_smoothing_enabled = false
	add_child(_camera)
	var glow := GradientTexture2D.new() # soft round light
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 192
	glow.height = 192
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color.BLACK)
	for k in 14:
		var light := PointLight2D.new() # one light
		light.texture = glow
		light.enabled = false
		light.range_z_max = 100
		_lights.append(light)
		add_child(light)


## Shows game `game` from the start, looking at the egg.
func show_game(game: Sim) -> void:
	sim = game
	shown = {}
	facing = {}
	_hand = {}
	selected = 0
	following = false
	_season = -1
	for z in _layers:
		_layers[z].queue_free()
	for z in [-1, 0, 1]:
		_layers[z] = Node2D.new()
		_chunks[z] = []
		add_child(_layers[z])
		@warning_ignore("integer_division")
		for k in WorldMap.AREA / Chunk.WIDTH / Chunk.WIDTH:
			var chunk := Chunk.new() # one block of tiles
			chunk.sim = sim
			@warning_ignore("integer_division")
			chunk.origin = Vector3i(k % 6 * Chunk.WIDTH, k / 6 * Chunk.WIDTH, z)
			chunk.position = Vector2(chunk.origin.x, chunk.origin.y) * Art.TILE
			_layers[z].add_child(chunk)
			_chunks[z].append(chunk)
	_camera.position = tile_middle(sim.egg.cell) + Vector2(8, 24)
	set_tool({})
	set_layer(0)


## Middle of tile `c` on the map picture. Unit: pixels.
static func tile_middle(c: Vector3i) -> Vector2:
	return Vector2(c.x * Art.TILE + 8, c.y * Art.TILE + 8)


## Switches the view to layer `z`, from -1 to 1.
func set_layer(z: int) -> void:
	layer = clampi(z, -1, 1)
	for k in _layers:
		_layers[k].visible = k == layer or (layer == 1 and k == 0)
		_layers[k].modulate = Color.WHITE if k == layer else Color(0.55, 0.58, 0.7)
	changed.emit()


## Puts `new_tool` in the player's hand; an empty dictionary selects instead.
func set_tool(new_tool: Dictionary) -> void:
	tool = new_tool
	drag_from = Vector3i.MAX
	changed.emit()


## Selects person `id`, moves the camera to them and switches to their layer. `follow` keeps the camera on them.
func look_at_person(id: int, follow: bool = false) -> void:
	var p := sim.being(id) # who to show
	selected = id
	following = follow
	_camera.position = shown.get(id, tile_middle(p.cell))
	if p.cell.z != layer:
		set_layer(p.cell.z)
	picked.emit({"person": id})


## Moves the camera to tile `c` and switches to its layer, unless it can be seen already.
func look_at_tile(c: Vector3i) -> void:
	if c.z != layer:
		set_layer(c.z)
	if not get_viewport_rect().grow(-120).has_point(to_screen(tile_middle(c))):
		following = false
		_camera.position = tile_middle(c)


## Tile under the mouse on the layer in view.
func mouse_tile() -> Vector3i:
	var at := get_global_mouse_position() / Art.TILE # position in tiles
	return Vector3i(floori(at.x), floori(at.y), layer)


## Turns map position `at` (pixels) into a position in the menus and overlay. The window's own stretch comes later, so it must not be included.
func to_screen(at: Vector2) -> Vector2:
	return get_canvas_transform() * at


## Moves the camera and people, redraws what changed. `delta` is seconds since the last frame.
func _process(delta: float) -> void:
	if sim == null:
		return
	_clock += delta
	_move_camera(delta)
	if sim.season() != _season:
		_season = sim.season()
		sim.map.take_redraw()
		for z in _chunks:
			for chunk in _chunks[z]:
				chunk.queue_redraw()
	for i in sim.map.take_redraw():
		var c := WorldMap.cell_of(i) # a tile that changed
		for near in [c, c + Vector3i(0, -1, 0), c + Vector3i(0, 1, 0), c + Vector3i(-1, 0, 0), c + Vector3i(1, 0, 0), c + Vector3i(0, 0, 1)]:
			if WorldMap.inside(near):
				@warning_ignore("integer_division")
				_chunks[near.z][near.y / Chunk.WIDTH * 6 + near.x / Chunk.WIDTH].queue_redraw()
	_glide_people(delta)
	_update_light()
	_actors.queue_redraw()


## Draws every chunk again, for when zones are shown or hidden.
func redraw_all() -> void:
	_season = -1


## Moves the camera by keyboard or to follow someone. `delta` is seconds since the last frame.
func _move_camera(delta: float) -> void:
	var push := Vector2.ZERO # direction asked for
	if get_viewport().gui_get_focus_owner() == null:
		var held := func(action: String, arrow: int) -> float: return float(Input.is_physical_key_pressed(Settings.key(action)) or Input.is_key_pressed(arrow)) # 1 while the key of an action, or its arrow, is held
		push = Vector2(held.call("right", KEY_RIGHT) - held.call("left", KEY_LEFT), held.call("down", KEY_DOWN) - held.call("up", KEY_UP))
	if push != Vector2.ZERO:
		following = false
		_camera.position += push.normalized() * PAN / _camera.zoom.x * delta
	elif following and shown.has(selected) and sim.being(selected):
		_camera.position = shown[selected]
		if sim.being(selected).cell.z != layer:
			set_layer(sim.being(selected).cell.z)
	_camera.position = _camera.position.clamp(Vector2.ZERO, Vector2.ONE * WorldMap.SIZE * Art.TILE)


## Moves each person's picture toward where they really are. `delta` is seconds since the last frame.
func _glide_people(delta: float) -> void:
	_hand.left = _hand.get("left", 0.0) - delta
	for p in sim.beings() + sim.creatures.values():
		var goal := tile_middle(p.cell) # where they are now
		if not p.path.is_empty() and p.path[0].z == p.cell.z:
			var step := tile_middle(p.path[0]) - goal # toward the next tile
			goal += step * clampf(p.move / maxf(1.0, step.length() / Art.TILE), 0.0, 1.0)
		var from: Vector2 = shown.get(p.id, goal) # where they were drawn
		if from.distance_to(goal) > Art.TILE * 4:
			from = goal
		var now := from.lerp(goal, 1.0 - exp(-delta * 14.0 * maxf(1.0, speed))) # where to draw them
		var moved := now - from # movement this frame
		if moved.length() > 0.12:
			facing[p.id] = (2 if moved.x > 0 else 3) if absf(moved.x) > absf(moved.y) or p is God or p is Creature else (0 if moved.y > 0 else 1)
		elif p.path.is_empty() and p is not God and p is not Creature:
			facing[p.id] = 0
		shown[p.id] = now


## Sets the world's colour and places the lights.
func _update_light() -> void:
	var sun := clampf(sin((sim.day_time - 0.25) * PI / 0.6) * 2.2, 0.0, 1.0) if sim.day_time > 0.25 and sim.day_time < 0.85 else 0.0 # 0 at night, 1 by day
	var colour := Color("4a5380").lerp(Color("fff6e4"), sun) # colour of the air
	if sun > 0.0 and sun < 1.0:
		colour = colour.lerp(Color("e8a070"), 0.35 * sin(sun * PI))
	if sim.season() == 3:
		colour = colour.lerp(Color("a9bbdc") * colour, 0.6)
	if sim.storm:
		colour = colour.lerp(Color("5b6788"), 0.5)
	if layer == -1:
		colour = Color("9a94b4")
	_dark.color = colour
	var night := 1.0 - colour.get_luminance() # how much lamps show
	var used := 0 # lights placed
	for b in sim.fires():
		if b.cell.z == layer and used < _lights.size() - 1:
			_place_light(_lights[used], tile_middle(b.cell), Color("ff9d4a"), (0.12 + night * 1.15) * (1.0 + _sway(0.06, 9.0, b.id)), 1.0)
			used += 1
	if sim.god and sim.god.cell.z == layer and shown.has(sim.god.id):
		_place_light(_lights[used], shown[sim.god.id], Art.GOLD, 0.05 + night * 0.35, 0.7)
		used += 1
	elif layer == 0 and sim.god == null:
		var pulse := pow(maxf(0.0, _sway(1.0, 1.5 + sim.egg.warmth)), 6.0) # one slow heartbeat
		var look: Array = {"calm": [Color("f6c45e"), 0.35], "cold": [Color("6d8fc0"), 0.12], "glow": [Color("ffe6a0"), 1.5], "stir": [Color("ffd070"), 1.2], "grief": [Color("404a80"), 0.05], "afraid": [Color("b48cff"), 0.7]}[sim.egg.feeling] # light colour and strength
		_place_light(_lights[used], tile_middle(sim.egg.cell) + Vector2(8, 0), look[0], look[1] * (0.1 + night * 0.7) * (0.3 + sim.egg.wake) * (0.5 + pulse * sim.egg.warmth), 0.9 + sim.egg.wake * 0.5)
		used += 1
	for k in range(used, _lights.size()):
		_lights[k].enabled = false


## A quick to and fro of `size` either way, `pace` radians a second, `shift` radians along; nothing for players who chose no flickering.
func _sway(size: float, pace: float, shift: float = 0.0) -> float:
	return 0.0 if Settings.of("screen", "calm") else size * sin(_clock * pace + shift)


## Puts `light` at `at` (pixels) with `colour`, `strength` and `size`, a multiple of its normal reach.
func _place_light(light: PointLight2D, at: Vector2, colour: Color, strength: float, size: float) -> void:
	light.enabled = true
	light.position = at
	light.color = colour
	light.energy = strength
	light.texture_scale = size


## Draws the egg and people, farthest first.
func _draw_actors() -> void:
	if sim == null:
		return
	var order: Array = [] # [row, what] pairs to draw
	for p in sim.beings() + sim.creatures.values():
		if p.cell.z == layer and shown.has(p.id):
			order.append([shown[p.id].y, p])
	if layer == 0:
		order.append([tile_middle(sim.egg.cell).y + 12.0, sim.egg])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for pair in order:
		if pair[1] is God:
			_draw_god()
		elif pair[1] is Creature:
			_draw_creature(pair[1])
		elif pair[1] is Person:
			_draw_person(pair[1])
		elif pair[1] is Egg:
			_draw_egg()
	_draw_play()
	for p in sim.beings() + sim.creatures.values(): # arrows in the air
		if p.strike_at > sim.tick + 12 and Squads.weapon(p).reach > 4.0 and shown.has(p.id) and shown.has(p.foe) and p.cell.z == layer:
			var from: Vector2 = shown[p.id] # who shot
			var flown := clampf(1.0 - (p.strike_at - sim.tick - 12) / 12.0, 0.0, 1.0) # share of the way there
			var tip: Vector2 = from.lerp(shown[p.foe], flown) # where the arrow is
			_actors.draw_line(tip - from.direction_to(shown[p.foe]) * 6.0, tip, Art.BONE, 1.0)


## Draws creature `c` with its wounds showing as a bar while it is hurt.
func _draw_creature(c: Creature) -> void:
	var at: Vector2 = shown[c.id] + Vector2(0, 7) # where its feet are
	_actors.draw_circle(at, 4.5, Color(0.08, 0.07, 0.11, 0.35))
	if c.more.has("look"):
		Art.draw_person(_actors, at, c.more.look, facing.get(c.id, 0), 1 + int(_clock * 7.0 + c.id) % 2 if not c.path.is_empty() else 0)
	else:
		Art.draw_creature(_actors, at, c.kind, facing.get(c.id, 2) == 3)
	if c.condition < 1.0:
		_actors.draw_rect(Rect2(at + Vector2(-6, -19), Vector2(12, 2)), Art.INK)
		_actors.draw_rect(Rect2(at + Vector2(-6, -19), Vector2(12 * c.condition, 2)), Art.EMBER)


## Draws the hatchling, its pose showing how it feels, with whatever it carries.
func _draw_god() -> void:
	var g := sim.god # shorthand
	var at: Vector2 = shown[g.id] + Vector2(0, 7 + Giant.half(sim) * Art.TILE * 0.7) # where its feet are, at the near side of its body
	var pose := GodMind.pose(sim) # how it feels
	var left: bool = facing.get(g.id, 2) == 3 # which way it looks
	var size := Growing.scale(sim) # how large it is drawn
	if Giant.road(sim) == 1 and (g.cell.z != 0 or sim.map.room_of(WorldMap.index(g.cell)) >= 0): # one that fits anywhere draws itself in, indoors and below ground
		size = minf(size, SQUEEZED)
	_actors.draw_circle(at + Vector2(0, -1), 7.0 * size, Color(0.08, 0.07, 0.11, 0.35))
	if not g.path.is_empty() and sim.tick >= g.held_until and pose in ["calm", "hungry", "playful", "proud"]:
		pose = "walk_%d" % (1 + int(_clock * 7.0 * maxf(1.0, sqrt(speed))) % 2)
	elif pose in ["playful", "howl"]:
		at.y -= absf(sin(_clock * 6.0)) * 1.5
	elif pose == "afraid":
		at.x += roundf(_sway(1.0, 24.0)) * 0.6
	if sim.god_form == "serpent":
		_draw_body(at, size)
	Art.draw_god(_actors, at, pose, left, size, Forms.look(sim))
	if g.carry_count > 0:
		_actors.draw_texture_rect_region(Art.ATLAS, Rect2(at + Vector2(-13 if left else 3, -13), Vector2(10, 10)), Art.region(Art.item_place(g.carry_kind)))


## Draws the serpent's body behind its head, which is at `at` (pixels), `size` times as thick as a small one's.
func _draw_body(at: Vector2, size: float) -> void:
	var points: Array = [] # the middle of it, from its head back
	if not Serpent.coiled(sim):
		points.append(at + Vector2(0, -3))
	for c in Serpent.body(sim).slice(0 if Serpent.coiled(sim) else 1):
		if c.z == layer:
			points.append(tile_middle(c) + Vector2(0, 4))
	if Serpent.coiled(sim) and points.size() > 1:
		points.append(points[0])
	for pass_by in [[1.5, Art.INK], [0.0, Color("c4a06c")]]: # its edge, then its skin
		for k in points.size() - 1:
			for part in 4: # circles between two tiles
				var thick := THICK * size * (1.0 if Serpent.coiled(sim) else lerpf(1.0, 0.35, (k + part / 4.0) / points.size())) # thinner toward its tail
				_actors.draw_circle(points[k].lerp(points[k + 1], part / 4.0), thick + pass_by[0], Color("a05236") if pass_by[0] == 0.0 and part == 0 else pass_by[1])


## Shows the player's hand doing `act` to the hatchling, for a moment.
func use_hand(act: String) -> void:
	_hand = {"act": act, "at": shown.get(sim.god.id, Vector2.ZERO), "left": 0.9}


## Draws the hand and the thrown stick, over everything else.
func _draw_play() -> void:
	if sim.god and sim.god.stick.z == layer and sim.god.stick != Vector3i.MAX:
		var middle := tile_middle(sim.god.stick) # where the stick lies
		_actors.draw_line(middle + Vector2(-6, 3), middle + Vector2(6, -2), Art.INK, 4.0)
		_actors.draw_line(middle + Vector2(-5, 3), middle + Vector2(5, -2), Color("b2865a"), 2.0)
	if _hand.get("left", 0.0) <= 0.0:
		return
	var time: float = 1.0 - _hand.left / 0.9 # how far through the gesture, 0 to 1
	var shift: Vector2 = {"stroke": Vector2(sin(time * 12.0) * 8.0, -16), "slap": Vector2(-14.0 + minf(1.0, time * 4.0) * 14.0, -14), "feed": Vector2(12, -4), "hold": Vector2(0, -10)}.get(_hand.act, Vector2.ZERO) # where the hand is
	var at: Vector2 = _hand.at + shift # its palm
	var glow := Color("ffe9b8", 0.85 * minf(1.0, _hand.left * 3.0)) # the hand is made of light
	_actors.draw_circle(at, 5.0, glow)
	for k in 4: # fingers
		_actors.draw_line(at + Vector2(-4 + k * 2.6, -2), at + Vector2(-5 + k * 3.2, -10 + absf(k - 1.5)), glow, 2.0)
	_actors.draw_line(at + Vector2(-4, 1), at + Vector2(-9, -2), glow, 2.0) # thumb


## Draws the egg, or its broken shell. It trembles when it stirs or is afraid.
func _draw_egg() -> void:
	var at := Vector2(sim.egg.cell.x, sim.egg.cell.y) * Art.TILE + Vector2(0, -8) # top-left corner
	if sim.god:
		_actors.draw_texture_rect_region(Art.god_sheet(sim.god_form), Rect2(at + Vector2(0, 16), Vector2(32, 24)), Rect2(Art.POSES.size() * Art.GOD_SIZE.x, 0, 32, 24))
		return
	if Mortal.gone(sim) and sim.state.mortal.phase == "body": # where the egg was, and will be
		Art.draw_god(_actors, at + Vector2(16, 30), "asleep", false, Growing.SCALES[sim.state.mortal.size], Forms.look(sim))
		return
	if sim.egg.feeling in ["stir", "afraid"]:
		at.x += roundf(_sway(1.0, 24.0)) * 0.7
	var stage := clampi(int(sim.egg.wake * 4.0), 0, 3) # which picture
	_actors.draw_texture_rect_region(Art.EGG, Rect2(at, Vector2(32, 40)), Rect2(stage * 32, 0, 32, 40), Color(0.7, 0.75, 0.95) if sim.egg.cold else Color.WHITE)
	if sim.egg.lessons.has("winter"):
		var points := PackedVector2Array([Vector2(20, 5), Vector2(17, 11), Vector2(21, 15), Vector2(15, 21), Vector2(18, 26)]) # the crack
		for k in points.size():
			points[k] += at
		_actors.draw_polyline(points, Color("fff3c4"), 1.5)


## Draws person `p` with what they carry, or lying down asleep.
func _draw_person(p: Person) -> void:
	var at: Vector2 = shown[p.id] + Vector2(0, 7) # where their feet are
	var job: String = p.task.get("job", "") # what they are doing
	var size: float = p.more.get("families", {}).get("size", 1.0) # children are smaller
	if (job == "sleep" and p.path.is_empty() and p.task.at > 0) or p.fallen or (job == "rest" and p.path.is_empty() and p.task.steps[p.task.at][0] == "lie"):
		_actors.draw_set_transform(at + Vector2(0, 4), 0.0, Vector2.ONE)
		Art.draw_person(_actors, Vector2.ZERO, p.look, 0, 0, size)
		_actors.draw_rect(Rect2(-5, -10, 10, 12), Color("488a84") if p.task.steps[-1][-1] else Color("56603f"))
		_draw_wounds(p, Vector2(0, -8))
		_actors.draw_set_transform(Vector2.ZERO)
		return
	var walking := not p.path.is_empty() # whether to move their legs
	var frame := 1 + int(_clock * 7.0 * maxf(1.0, sqrt(speed)) + p.id) % 2 if walking else 0 # leg position
	if not walking and job in ["chop", "mine", "build", "farm", "clean", "cook"]:
		at.y -= absf(sin(_clock * 8.0 + p.id)) * 1.5
	_actors.draw_circle(at, 4.5, Color(0.08, 0.07, 0.11, 0.35))
	Art.draw_person(_actors, at, p.look, facing.get(p.id, 0), frame, size)
	_draw_wounds(p, at)
	if p.gear.has("weapon") and (p.drafted or job in ["fight", "hunt"]):
		_actors.draw_texture_rect_region(Art.ATLAS, Rect2(at + Vector2(2, -16 + (3.0 * sin(_clock * 9.0) if job != "drafted" and not walking else 0.0)), Vector2(12, 12)), Art.region(Art.item_place(p.gear.weapon.kind)))
	if p.carry_count > 0:
		_actors.draw_texture_rect_region(Art.ATLAS, Rect2(at + Vector2(-5, -11), Vector2(10, 10)), Art.region(Art.item_place(p.carry_kind)))


## Marks the wounds of person `p`, whose feet are at `at`: red while untreated, white once bound.
func _draw_wounds(p: Person, at: Vector2) -> void:
	if not Settings.of("screen", "blood"):
		return
	for w in p.wounds:
		var spot: Vector2 = {"head": Vector2(-2, -16), "torso": Vector2(-2, -8), "arms": Vector2(-5, -8), "hands": Vector2(3, -6), "legs": Vector2(-3, -3), "feet": Vector2(1, -2)}[w.part] # where it shows
		_actors.draw_rect(Rect2(at + spot, Vector2(4, 2)), Color("a8322d") if w.care == 0.0 else Art.BONE)


## Handles clicks, drags and zoom from `event` that no menu took.
func _unhandled_input(event: InputEvent) -> void:
	if sim == null:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		following = false
		_camera.position -= event.relative / _camera.zoom.x
	if event is not InputEventMouseButton:
		return
	if event.pressed:
		get_viewport().gui_release_focus()
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_by(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if not tool.is_empty():
			set_tool({})
		elif sim.god and selected == sim.god.id:
			commanded.emit({"do": "hand", "act": "point", "cell": mouse_tile()})
		elif selected in sim.people and sim.people[selected].here() and Growing.no_orders(sim):
			told.emit(Growing.no_orders(sim))
		elif selected in sim.people and sim.people[selected].here():
			commanded.emit({"do": "order", "person": selected, "cell": mouse_tile()})
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if tool.is_empty():
				_pick()
			else:
				drag_from = mouse_tile()
		elif drag_from != Vector3i.MAX:
			_use_tool()


## Zooms `steps` levels in (above 0) or out (below 0), keeping the tile under the mouse in place.
func zoom_by(steps: int) -> void:
	var before := get_global_mouse_position() # map position under the mouse
	var level := clampi(ZOOMS.find(_camera.zoom.x) + steps, 0, ZOOMS.size() - 1) # new zoom level
	_camera.zoom = Vector2.ONE * ZOOMS[level]
	_camera.force_update_scroll()
	_camera.position += before - get_global_mouse_position()


## Selects whatever is under the mouse: a person first, then the egg, then the tile.
func _pick() -> void:
	var mouse := get_global_mouse_position() # where the player clicked
	var best := 0 # nearest person's ID
	var best_distance := 12.0 # pixels away
	for p in sim.beings() + sim.creatures.values():
		var away: float = shown[p.id].distance_to(mouse) / (Growing.scale(sim) if p is God else 1.0) if shown.has(p.id) else INF # how far, for how large it is drawn
		if p.cell.z == layer and away < best_distance:
			best = p.id
			best_distance = away
	selected = best
	following = false
	var c := mouse_tile() # tile clicked
	if best:
		picked.emit({"person": best})
	elif layer == 0 and sim.god == null and c.x - sim.egg.cell.x in [0, 1] and c.y - sim.egg.cell.y in [-1, 0, 1]:
		picked.emit({"egg": true})
	elif WorldMap.inside(c):
		picked.emit({"tile": c})


## Tiles the current drag covers, from where it began to the mouse.
func drag_cells() -> Array:
	var c := mouse_tile() # tile under the mouse
	var from := c if drag_from == Vector3i.MAX else drag_from # where the drag began
	var style: String = tool.get("drag", "") # how it spreads
	if style == "":
		return [c]
	var low := Vector2i(mini(from.x, c.x), mini(from.y, c.y)) # top-left corner
	var high := Vector2i(mini(maxi(from.x, c.x), low.x + 47), mini(maxi(from.y, c.y), low.y + 47)) # bottom-right corner
	var out: Array = [] # tiles covered
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			if style == "fill" or x in [low.x, high.x] or y in [low.y, high.y]:
				out.append(Vector3i(x, y, layer))
	return out


## Why the tool can't be used on tile `c`, or "" if it can.
func why_not(c: Vector3i) -> String:
	match tool.do:
		"build": return sim.why_not_build(tool.kind, c)
		"zone": return "" if sim.can_zone(tool.zone, c) else "That zone can't go here"
		"mark": return "" if sim.can_mark(tool.mark, c) else "Nothing here to mark"
		"hand": return "" if sim.god and WorldMap.inside(c) and (GodMind.can_go(sim, c) if tool.act == "point" else sim.map.can_reach(sim.god.cell, c)) else "It can't get there"
	for pair in Systems.having("why_not"): # tools from the systems
		var why: String = pair[1].why_not(sim, tool, c) # its answer
		if why:
			return why
	return "" if WorldMap.inside(c) else "Outside the map"


## Gives the tool's command for the tiles dragged over, or says why it can't.
func _use_tool() -> void:
	var cells := drag_cells() # tiles covered
	drag_from = Vector3i.MAX
	var good := cells.filter(func(c: Vector3i) -> bool: return why_not(c) == "") # tiles where it works
	if good.is_empty():
		told.emit(why_not(cells[0]))
		return
	var order := tool.duplicate() # the command
	order.erase("drag")
	if tool.do == "hand": # one tile, and the hand is empty again
		order.cell = good[0]
		set_tool({})
	else:
		order.cells = good
	commanded.emit(order)
