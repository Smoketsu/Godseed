class_name Art
extends RefCounted
## Where each picture sits in the sprite sheets, and how to draw it. tools/make_art.py draws the sheets.

## Pixels along one side of a tile. Unit: pixels.
const TILE := 16
## The drawn sheet of 16-pixel tiles, eight to a row.
const DRAWN: Texture2D = preload("res://art/atlas.png")
## Place of the first picture made from "pixels" in the data files, below everything in the drawn sheet.
const EXTRA := 80
## Place of a plain white tile in the last row, for Art.fill(). Unit: none. Range: EXTRA upward, or 0 without a screen. Changed by: loading, once.
static var blank: int = 0
## Letters for "pixels" in the data files, letter -> colour. Any other letter is clear. "pixels" is a list of text lines, one letter to a pixel;
## a picture smaller than 16 by 16 is drawn as large as fits, in the middle, at the foot of its tile.
const PAINT := {"k": Color("18161f"), "n": Color("2b2a3d"), "s": Color("7d8098"), "p": Color("a9acbb"), "b": Color("ded6c4"), "y": Color("f6c45e"), "e": Color("e67a36"), "r": Color("8e3b32"), "u": Color("a4593a"), "l": Color("8fae62"), "m": Color("4c6b46"), "w": Color("8a6242"), "d": Color("5b4033"), "f": Color("9fbcd8"), "t": Color("488a84"), "v": Color("7b5a86")}
## Place of each picture made from "pixels", item or building kind -> atlas place. Unit: none. Range: EXTRA upward. Changed by: loading, once.
static var painted: Dictionary = {}
## Sheet of 16-pixel tiles: the drawn ones, then those from the data files. Unit: none. Range: one. Changed by: loading, once.
static var ATLAS: Texture2D = _paint_atlas()
## Sheet of people: columns are front, back and side, three frames each; rows are skin, cloth and four hair shapes.
const PEOPLE: Texture2D = preload("res://art/people.png")
## Sheet of the egg at four stages of waking.
const EGG: Texture2D = preload("res://art/egg.png")
## Sheets of the god that have been loaded, form -> picture. Unit: none. Range: art/god_FORM.png for each form in Data.more.forms. Changed by: god_sheet().
static var _gods: Dictionary = {}
## What belief makes of it, in the order of the rows of its sheets.
const BELIEFS := ["", "guardian", "devourer", "healer", "judge"]
## Size of one picture of the hatchling. Unit: pixels.
const GOD_SIZE := Vector2(30, 24)
## The hatchling's pictures, in the order of its sheet. All but the walking ones are from GodMind.pose().
const POSES := ["calm", "walk_1", "walk_2", "wary", "hungry", "playful", "guilty", "afraid", "angry", "proud", "howl", "asleep"]
## Places in the atlas, counted along each row from the top left. Grass has two for each season.
enum { GRASS = 0, SOIL = 8, ROCK = 10, ROCK_DARK = 11, EARTH = 12, CAVE = 13, WATER = 14, ASH = 16, STONY = 18, BUSH = 19, BUSH_RIPE = 20, RUIN = 21, CROP = 24, ITEM = 28, WALL = 34, STONE_WALL = 36, DOOR = 38, FLOOR = 39, FIRE = 40, STOVE = 43, BED = 45, TABLE = 46, SHELF = 47, STAIRS_DOWN = 48, STAIRS_UP = 49, GRAVE = 50, ROOF = 51, DIRT = 52, TREE = 56 }
## Atlas place of each building kind in data/buildings.json.
const BUILDING := {"wall": WALL, "stone_wall": STONE_WALL, "door": DOOR, "floor": FLOOR, "campfire": FIRE, "stove": STOVE, "bed": BED, "table": TABLE, "shelf": SHELF, "stairs_down": STAIRS_DOWN, "stairs_up": STAIRS_UP, "grave": GRAVE}
## Interface colours, from the palette in tools/make_art.py.
const INK := Color("18161f")
## Panel background.
const NIGHT := Color("2b2a3d")
## Lines and quiet text.
const SLATE := Color("7d8098")
## Ordinary text.
const BONE := Color("ded6c4")
## Highlights.
const GOLD := Color("f6c45e")
## Warnings. Unit: colour. Range: one of two. Changed by: Settings.apply(), for colours that colour-blind players can tell apart.
static var EMBER := Color("e67a36")
## Good news. Unit: colour. Range: one of two. Changed by: Settings.apply().
static var LEAF := Color("8fae62")
## Cold and water.
const FROST := Color("9fbcd8")


## Part of the atlas holding picture `place`.
static func region(place: int) -> Rect2:
	@warning_ignore("integer_division")
	return Rect2(place % 8 * TILE, place / 8 * TILE, TILE, TILE)


## Draws atlas picture `place` on `canvas` with its top-left corner at `at` (pixels), tinted `tint`.
static func draw(canvas: CanvasItem, place: int, at: Vector2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(ATLAS, Rect2(at, Vector2(TILE, TILE)), region(place), tint)


## Atlas place of item `kind`.
static func item_place(kind: String) -> int:
	return painted[kind] if painted.has(kind) else ITEM + int(Data.items[kind].icon)


## Atlas place of building `kind`.
static func building_place(kind: String) -> int:
	return painted[kind] if painted.has(kind) else BUILDING[kind]


## Makes the whole sheet: the drawn tiles, with a tile below them for every item and building that has "pixels".
static func _paint_atlas() -> Texture2D:
	var kinds: Array = [] # those with pixels
	for group in [Data.items, Data.buildings, Data.creatures]:
		for kind in group:
			if group[kind].has("pixels"):
				painted[kind] = EXTRA + kinds.size()
				kinds.append(group[kind].pixels)
	var from := DRAWN.get_image() # the drawn part, or null without a screen
	if from == null:
		return DRAWN
	blank = EXTRA + kinds.size()
	from.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create_empty(8 * TILE, (ceili((kinds.size() + 1) / 8.0) + 10) * TILE, false, Image.FORMAT_RGBA8) # the new sheet
	sheet.blit_rect(from, Rect2i(Vector2i.ZERO, from.get_size()), Vector2i.ZERO)
	for k in kinds.size():
		var rows: Array = kinds[k] # one picture
		var scale := maxi(1, floori(16.0 / maxi(rows.size(), rows[0].length()))) # how large its pixels are
		var corner := Vector2i(region(EXTRA + k).position) + Vector2i(roundi((16 - rows[0].length() * scale) / 2.0), 16 - rows.size() * scale) # its top left
		for y in rows.size():
			for x in rows[y].length():
				if PAINT.has(rows[y][x]):
					sheet.fill_rect(Rect2i(corner + Vector2i(x, y) * scale, Vector2i.ONE * scale), PAINT[rows[y][x]])
	sheet.fill_rect(Rect2i(region(blank)), Color.WHITE)
	return ImageTexture.create_from_image(sheet)


## Fills `box` (pixels) with `colour` on `canvas`, using the atlas: pictures and plain shapes that take turns are then sent to the screen together, not one by one.
static func fill(canvas: CanvasItem, box: Rect2, colour: Color) -> void:
	canvas.draw_texture_rect_region(ATLAS, box, region(blank).grow(-4), colour)


## The pictures of the god's form `form`: its poses side by side, a row for each of BELIEFS, and its broken shell at the end of the first row.
static func god_sheet(form: String) -> Texture2D:
	if not _gods.has(form):
		_gods[form] = load("res://art/god_%s.png" % form)
	return _gods[form]


## Draws the hatchling on `canvas` in `pose`, feet at `at` (pixels), looking left if `left`. `size` is how many times larger to draw it, and `look` is from Forms.look().
static func draw_god(canvas: CanvasItem, at: Vector2, pose: String, left: bool, size: float, look: Dictionary) -> void:
	var box := Rect2(at - Vector2(15, 22) * size, GOD_SIZE * size) # where to draw
	if left:
		box.size.x = -box.size.x
	canvas.draw_texture_rect_region(god_sheet(look.form), box, Rect2(Vector2(POSES.find(pose), BELIEFS.find(look.belief)) * GOD_SIZE, GOD_SIZE), look.tint)


## Draws a creature of `kind` on `canvas`, feet at `at` (pixels), looking left if `left`, or lying on its side if `down`.
static func draw_creature(canvas: CanvasItem, at: Vector2, kind: String, left: bool, down: bool = false) -> void:
	var box := Rect2(Vector2(-8, -15), Vector2(16, 16)) # where to draw
	canvas.draw_set_transform(at, PI / 2 if down else 0.0, Vector2(1 if left else -1, 1))
	canvas.draw_texture_rect_region(ATLAS, box, region(painted[kind]))
	canvas.draw_set_transform(Vector2.ZERO)


## An icon of atlas picture `place`, for buttons.
static func icon(place: int) -> AtlasTexture:
	var out := AtlasTexture.new() # the icon
	out.atlas = ATLAS
	out.region = region(place)
	return out


## Draws a person on `canvas`, feet at `at` (pixels). `look` holds their colours and hair. `facing` is 0 front, 1 back, 2 right or 3 left;
## `frame` is 0 standing, 1 or 2 walking. `size` is how many times larger to draw them.
static func draw_person(canvas: CanvasItem, at: Vector2, look: Dictionary, facing: int, frame: int, size: float = 1.0) -> void:
	var column := mini(facing, 2) * 3 + frame # sheet column
	var box := Rect2(at - Vector2(8, 19) * size, Vector2(16, 20) * size) # where to draw
	if facing == 3:
		box.size.x = -box.size.x
	for part in [[0, look.skin], [1, look.cloth], [2 + int(look.style), look.hair]]:
		canvas.draw_texture_rect_region(PEOPLE, box, Rect2(column * 16, part[0] * 20, 16, 20), Color(part[1]))
