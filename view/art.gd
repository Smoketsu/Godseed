class_name Art
extends RefCounted
## Where each picture sits in the sprite sheets, and how to draw it. tools/make_art.py draws the sheets.

## Pixels along one side of a tile. Unit: pixels.
const TILE := 16
## Sheet of 16-pixel tiles, eight to a row.
const ATLAS: Texture2D = preload("res://art/atlas.png")
## Sheet of people: columns are front, back and side, three frames each; rows are skin, cloth and four hair shapes.
const PEOPLE: Texture2D = preload("res://art/people.png")
## Sheet of the egg at four stages of waking.
const EGG: Texture2D = preload("res://art/egg.png")
## Sheet of the hatchling: one picture for each of POSES, then its broken shell.
const GOD: Texture2D = preload("res://art/god.png")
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
## Warnings.
const EMBER := Color("e67a36")
## Good news.
const LEAF := Color("8fae62")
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
	return ITEM + int(Data.items[kind].icon)


## Draws the hatchling on `canvas` in `pose`, feet at `at` (pixels), looking left if `left`. `size` is how many times larger to draw it.
static func draw_god(canvas: CanvasItem, at: Vector2, pose: String, left: bool, size: float = 1.0) -> void:
	var box := Rect2(at - Vector2(15, 22) * size, GOD_SIZE * size) # where to draw
	if left:
		box.size.x = -box.size.x
	canvas.draw_texture_rect_region(GOD, box, Rect2(Vector2(POSES.find(pose) * GOD_SIZE.x, 0), GOD_SIZE))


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
