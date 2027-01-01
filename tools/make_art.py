"""Draws Godseed's pixel art into art/atlas.png, art/people.png, art/egg.png, art/god_FORM.png for each form of the god, art/icon.png and docs/art_reference.png.

Run it from the project folder:  python3 tools/make_art.py   (needs the Pillow package)
Everything uses the one palette below at one scale: 16 pixels to a tile.
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw

# Project folder.
ROOT = Path(__file__).resolve().parent.parent
# Pixels along one side of a tile.
T = 16
# The palette. Every colour in the game's art comes from here: name -> (red, green, blue).
PAL = {
    "ink": (24, 22, 33), "night": (43, 42, 61), "slate": (74, 78, 96), "stone": (112, 115, 128), "pale": (158, 160, 168), "bone": (222, 214, 196),
    "moss": (62, 78, 58), "leaf": (88, 108, 66), "grass": (112, 128, 76), "straw": (168, 154, 92), "dry": (134, 114, 74), "snow": (206, 214, 224), "frost": (170, 184, 204),
    "earth": (70, 54, 50), "soil": (98, 73, 58), "clay": (134, 98, 70), "bark": (84, 60, 48), "plank": (150, 108, 70), "wood": (178, 134, 86), "sand": (196, 160, 108),
    "deep": (38, 62, 88), "water": (56, 92, 118), "foam": (110, 154, 170), "rust": (160, 82, 54), "ember": (230, 122, 54), "gold": (246, 196, 94), "glow": (255, 236, 176),
    "berry": (168, 52, 74), "blood": (120, 38, 48), "teal": (72, 138, 132), "white": (255, 255, 255),
}
# Fixed random numbers, so the art is the same every time.
RNG = random.Random(7)


def tile(w=T, h=T, fill=None):
    """Returns an empty image of `w` by `h` pixels, filled with palette colour `fill` if given."""
    return Image.new("RGBA", (w, h), PAL[fill] + (255,) if fill else (0, 0, 0, 0))


def speck(im, colours, count, box=(0, 0, 16, 16)):
    """Scatters `count` single pixels of the palette `colours` inside `box` on image `im`."""
    for _ in range(count):
        im.putpixel((RNG.randrange(box[0], box[2]), RNG.randrange(box[1], box[3])), PAL[RNG.choice(colours)] + (255,))


def rect(im, x0, y0, x1, y1, colour):
    """Fills the pixels from (x0, y0) to (x1, y1) on `im` with palette `colour`."""
    ImageDraw.Draw(im).rectangle((x0, y0, x1, y1), fill=PAL[colour] + (255,))


def rows(im, art, key, x=0, y=0):
    """Draws text art on `im` at (x, y): each character of `art` is a pixel, looked up in `key`; spaces are clear."""
    for dy, line in enumerate(art):
        for dx, char in enumerate(line):
            if char in key:
                im.putpixel((x + dx, y + dy), PAL[key[char]] + (255,))


def ground(base, dark, light, tufts=9):
    """Returns a ground tile in palette colour `base`, broken up with `dark` and `light`; `tufts` sets how busy it is."""
    im = tile(fill=base)
    for _ in range(tufts):
        x, y = RNG.randrange(1, 14), RNG.randrange(1, 15)  # where one mark goes
        shade = RNG.choice([dark, light, dark])  # its colour
        rect(im, x, y, x + RNG.randrange(0, 2), y, shade)
    return im


def tree(kind):
    """Returns a 16 by 24 tree for season `kind`, 0 spring to 3 winter."""
    im = tile(16, 24)
    draw = ImageDraw.Draw(im)
    draw.ellipse((3, 19, 13, 23), fill=(20, 18, 28, 90))
    rect(im, 7, 15, 8, 21, "bark")
    rect(im, 9, 16, 9, 21, "earth")
    dark, mid, light = [("moss", "leaf", "grass"), ("moss", "moss", "leaf"), ("rust", "clay", "sand"), ("slate", "frost", "snow")][kind]  # crown colours
    for y0, y1, half in [(11, 17, 6), (6, 12, 5), (1, 7, 3)]:  # three tiers of a fir, from the bottom up
        for y in range(y0, y1 + 1):
            reach = round(half * (y - y0 + 1.5) / (y1 - y0 + 1.5))  # half width on this row
            for x in range(8 - reach, 8 + reach):
                shade = dark if y >= y1 - 1 or x > 8 + reach // 3 else (light if x < 7 - reach // 3 and (x + y) % 2 else mid)
                im.putpixel((x, y), PAL[shade] + (255,))
    return im


def bush(ripe):
    """Returns a berry bush; `ripe` adds the berries."""
    im = tile()
    draw = ImageDraw.Draw(im)
    draw.ellipse((2, 10, 14, 15), fill=(20, 18, 28, 80))
    draw.ellipse((2, 4, 13, 13), fill=PAL["moss"])
    draw.ellipse((3, 4, 10, 10), fill=PAL["leaf"])
    speck(im, ["grass", "moss"], 9, (4, 5, 12, 12))
    if ripe:
        for x, y in [(4, 7), (7, 5), (10, 8), (6, 10), (9, 11), (12, 9)]:
            rect(im, x, y, x, y, "berry")
    return im


def ruin(k):
    """Returns broken old-world wall number `k`, 0 or 1."""
    im = tile()
    ImageDraw.Draw(im).ellipse((1, 11, 15, 15), fill=(20, 18, 28, 90))
    heights = [[6, 5, 4, 4, 3, 5, 7, 8, 8, 6, 9, 10], [9, 8, 8, 5, 4, 3, 3, 4, 6, 6, 5, 8]][k]  # top of each column
    for x, top in enumerate(heights):
        rect(im, x + 2, top, x + 2, 13, "stone")
        rect(im, x + 2, top, x + 2, top + 1, "pale")
        if x % 4 == 1:
            rect(im, x + 2, top + 3, x + 2, 13, "slate")
    rect(im, 5, 9, 11, 9, "slate")
    rect(im, 4 + k * 6, 3, 4 + k * 6, 8, "rust")
    return im


def crop(stage):
    """Returns a turnip plant at growth `stage`, 0 to 3."""
    im = tile()
    for x in (3, 8, 13):
        for y in (6, 13):
            rect(im, x - 1, y + 1, x + 1, y + 1, "earth")
            rect(im, x, y - stage, x, y, "leaf")
            if stage > 0:
                rect(im, x - 1, y - stage, x - 1, y - stage, "grass")
                rect(im, x + 1, y - stage, x + 1, y - stage, "grass")
            if stage == 3:
                rect(im, x - 1, y, x + 1, y + 1, "bone")
                rect(im, x - 1, y, x + 1, y, "berry")
    return im


def wall(stone, front):
    """Returns a wall tile seen from above. `stone` picks the material; `front` shows its face toward the player."""
    top, edge, face, line = ("stone", "pale", "slate", "night") if stone else ("plank", "wood", "bark", "earth")
    im = tile(fill=top)
    rect(im, 0, 0, 15, 0, edge)
    if not front:
        if stone:
            speck(im, [edge, face], 12)
        else:
            for y in (5, 10, 15):
                rect(im, 0, y, 15, y, face)
        return im
    rect(im, 0, 6, 15, 15, face)
    rect(im, 0, 6, 15, 6, line)
    if stone:
        for y in (9, 12, 15):
            rect(im, 0, y, 15, y, line)
            for x in range(y % 2 * 3, 16, 6):
                rect(im, x, y - 2, x, y, line)
    else:
        for x in (0, 4, 8, 12):
            rect(im, x, 7, x, 15, line)
            rect(im, x + 1, 7, x + 1, 13, "plank")
    return im


def door():
    """Returns a wooden door."""
    im = wall(False, True)
    rect(im, 3, 3, 12, 15, "earth")
    rect(im, 4, 4, 11, 15, "wood")
    rect(im, 7, 4, 7, 15, "plank")
    rect(im, 10, 10, 10, 11, "gold")
    return im


def floor_tile():
    """Returns a plank floor."""
    im = tile(fill="clay")
    for y in (3, 7, 11, 15):
        rect(im, 0, y, 15, y, "soil")
    for x, y in [(4, 0), (11, 4), (6, 8), (13, 12)]:
        rect(im, x, y, x, y + 2, "soil")
    speck(im, ["plank"], 8)
    return im


def fire(lit):
    """Returns a campfire; `lit` is 0 for ash, or 1 and 2 for two frames of flame."""
    im = tile()
    for x, y in [(3, 9), (5, 12), (9, 13), (12, 11), (12, 8), (9, 6), (5, 6)]:
        rect(im, x, y, x + 1, y + 1, "stone")
        rect(im, x, y, x, y, "pale")
    rect(im, 5, 9, 11, 11, "ink")
    rect(im, 5, 10, 11, 10, "bark")
    if lit:
        lean = lit - 1  # how far the flame leans
        rect(im, 6, 7, 10, 11, "ember")
        rect(im, 7 + lean, 4, 8 + lean, 10, "ember")
        rect(im, 7, 7, 9, 11, "gold")
        rect(im, 8, 9 - lean, 8, 11, "glow")
    return im


def stove(lit):
    """Returns a stone stove, glowing when `lit`."""
    im = tile()
    ImageDraw.Draw(im).rounded_rectangle((1, 1, 14, 15), 2, fill=PAL["stone"])
    rect(im, 2, 1, 13, 5, "pale")
    rect(im, 4, 2, 6, 4, "night")
    rect(im, 9, 2, 11, 4, "night")
    rect(im, 1, 6, 14, 6, "slate")
    rect(im, 4, 8, 11, 13, "ink")
    if lit:
        rect(im, 5, 10, 10, 13, "ember")
        rect(im, 6, 11, 9, 13, "gold")
        rect(im, 4, 2, 6, 4, "rust")
    return im


def furniture():
    """Returns the bed, table, shelf, stairs down, stairs up and grave tiles in that order."""
    bed = tile()
    rect(bed, 2, 0, 13, 15, "bark")
    rect(bed, 3, 1, 12, 14, "bone")
    rect(bed, 3, 6, 12, 14, "teal")
    rect(bed, 3, 6, 12, 7, "foam")
    rect(bed, 4, 2, 11, 4, "white")
    table = tile()
    ImageDraw.Draw(table).rectangle((1, 13, 14, 15), fill=(20, 18, 28, 90))
    rect(table, 1, 3, 14, 11, "wood")
    rect(table, 1, 3, 14, 3, "sand")
    rect(table, 1, 7, 14, 7, "plank")
    rect(table, 2, 12, 3, 14, "bark")
    rect(table, 12, 12, 13, 14, "bark")
    rect(table, 5, 5, 7, 6, "bone")
    shelf = tile()
    rect(shelf, 0, 0, 15, 15, "bark")
    rect(shelf, 1, 1, 14, 14, "earth")
    for x, y in [(0, 5), (0, 10)]:
        rect(shelf, x, y, 15, y, "plank")
    rect(shelf, 0, 0, 15, 0, "wood")
    down = tile(fill="ink")
    for k in range(5):
        rect(down, 2, 1 + k * 3, 13, 2 + k * 3, ["sand", "wood", "plank", "bark", "earth"][k])
    rect(down, 0, 0, 1, 15, "stone")
    rect(down, 14, 0, 15, 15, "stone")
    up = tile(fill="bark")
    for k in range(5):
        rect(up, 2, 1 + k * 3, 13, 2 + k * 3, ["earth", "bark", "plank", "wood", "sand"][k])
    rect(up, 0, 0, 1, 15, "wood")
    rect(up, 14, 0, 15, 15, "wood")
    grave = tile()
    ImageDraw.Draw(grave).ellipse((1, 9, 14, 15), fill=PAL["soil"])
    rect(grave, 5, 2, 10, 11, "stone")
    rect(grave, 6, 1, 9, 1, "pale")
    rect(grave, 5, 2, 5, 11, "pale")
    rect(grave, 7, 4, 7, 8, "slate")
    rect(grave, 6, 5, 8, 5, "slate")
    return [bed, table, shelf, down, up, grave]


def goods():
    """Returns the six item pictures in the order of data/items.json."""
    out = []
    wood = tile()
    for y, x in [(10, 2), (7, 3), (4, 4)]:
        rect(wood, x, y, x + 9, y + 2, "plank")
        rect(wood, x, y, x + 9, y, "wood")
        rect(wood, x + 9, y, x + 10, y + 2, "sand")
    out.append(wood)
    stone = tile()
    for x, y in [(2, 8), (8, 9), (5, 4)]:
        rect(stone, x, y, x + 5, y + 4, "stone")
        rect(stone, x, y, x + 4, y + 1, "pale")
        rect(stone, x + 5, y + 2, x + 5, y + 4, "slate")
    out.append(stone)
    scrap = tile()
    rect(scrap, 3, 9, 12, 11, "rust")
    rect(scrap, 5, 5, 6, 12, "slate")
    rect(scrap, 8, 4, 12, 7, "pale")
    rect(scrap, 9, 5, 11, 6, "slate")
    out.append(scrap)
    turnip = tile()
    for x, y in [(3, 7), (9, 8), (6, 4)]:
        rect(turnip, x, y, x + 4, y + 3, "bone")
        rect(turnip, x, y, x + 4, y + 1, "berry")
        rect(turnip, x + 2, y - 2, x + 2, y - 1, "grass")
    out.append(turnip)
    berries = tile()
    rect(berries, 3, 8, 12, 12, "bark")
    for x, y in [(4, 7), (7, 6), (10, 7), (5, 5), (8, 4)]:
        rect(berries, x, y, x + 1, y + 1, "berry")
    out.append(berries)
    meal = tile()
    ImageDraw.Draw(meal).ellipse((2, 6, 13, 13), fill=PAL["bark"])
    ImageDraw.Draw(meal).ellipse((3, 5, 12, 10), fill=PAL["ember"])
    rect(meal, 5, 6, 7, 7, "gold")
    rect(meal, 9, 7, 10, 7, "grass")
    out.append(meal)
    return out


def person(facing, frame, layer, style):
    """Returns one 16 by 20 layer of a person.

    facing: 0 front, 1 back, 2 side.  frame: 0 standing, 1 and 2 walking.
    layer: "skin", "cloth" or "hair", drawn in greys that the game tints.  style: hair shape, 0 to 3.
    """
    im = tile(16, 20)
    light, mid, dark = (255, 255, 255, 255), (214, 210, 218, 255), (168, 160, 178, 255)  # greys to tint
    draw = ImageDraw.Draw(im)
    if layer == "skin":
        draw.rectangle((5, 3, 10, 9), fill=light)
        draw.rectangle((5, 9, 10, 9), fill=mid)
        if facing == 0:
            for x in (6, 9):
                im.putpixel((x, 6), PAL["ink"] + (255,))
        elif facing == 2:
            im.putpixel((9, 6), PAL["ink"] + (255,))
        for x in ((4, 11) if facing != 2 else (7,)):
            im.putpixel((x, 14), light)
    elif layer == "cloth":
        draw.rectangle((4, 10, 11, 15), fill=light)
        draw.rectangle((4, 10, 4, 13), fill=mid)
        draw.rectangle((11, 10, 11, 13), fill=dark)
        draw.rectangle((5, 15, 10, 15), fill=dark)
        if facing == 2:
            draw.rectangle((4, 10, 4, 15), fill=(0, 0, 0, 0))
            draw.rectangle((11, 10, 11, 15), fill=(0, 0, 0, 0))
            draw.rectangle((7, 11, 8, 13), fill=mid)
        left, right = [(18, 18), (17, 18), (18, 17)][frame]  # lowest pixel of each leg
        boots = PAL["earth"] + (255,)  # boot colour
        draw.rectangle((5, 16, 6, left), fill=boots)
        draw.rectangle((9, 16, 10, right), fill=boots)
    else:
        draw.rectangle((5, 1, 10, 3), fill=light)
        draw.rectangle((4, 2, 4, 5), fill=mid)
        draw.rectangle((11, 2, 11, 5), fill=dark)
        if facing == 1:
            draw.rectangle((5, 1, 10, 7), fill=light)
        if facing == 2:
            draw.rectangle((4, 2, 6, 7), fill=mid)
        if style == 0:  # long
            draw.rectangle((4, 2, 4, 10), fill=mid)
            draw.rectangle((11, 2, 11, 10 if facing != 2 else 4), fill=dark)
            if facing == 1:
                draw.rectangle((5, 1, 10, 11), fill=mid)
        elif style == 1:  # tousled
            for x in (5, 8, 10):
                im.putpixel((x, 0), light)
        elif style == 2:  # tied up
            draw.rectangle((6, -1, 9, 1), fill=mid)
        elif style == 3 and facing != 1:  # beard
            draw.rectangle((5, 8, 10, 10), fill=mid)
            draw.rectangle((7, 8, 8, 8), fill=dark)
    return im


def egg_sheet():
    """Returns the egg, 32 by 40 pixels, at four stages of waking from left to right."""
    sheet = Image.new("RGBA", (32 * 4, 40), (0, 0, 0, 0))
    for stage in range(4):
        im = tile(32, 40)
        ImageDraw.Draw(im).ellipse((3, 30, 29, 39), fill=(20, 18, 28, 110))
        for y in range(3, 37):
            half = 12.5 * (1 - ((y - 22) / (19.5 if y < 22 else 15.5)) ** 2) ** 0.5 if abs(y - 22) < 19 else 0  # half width on this row
            for x in range(int(16 - half), int(16 + half)):
                shade = (x - 16) / 13 + (y - 20) / 30  # dark toward the lower right
                name = "bone" if shade < -0.45 else "pale" if shade < 0.15 else "stone" if shade < 0.65 else "slate"
                if (x * 7 + y * 13) % 29 == 0:
                    name = "slate" if name != "slate" else "night"
                im.putpixel((x, y), PAL[name] + (255,))
        veins = [(16, 34), (15, 31), (17, 28), (16, 25), (13, 23), (19, 22), (11, 20), (21, 19), (12, 16), (20, 15), (16, 12), (15, 9), (17, 7)]  # golden lines, from the bottom up
        for x, y in veins[: 3 + stage * 4]:
            rect(im, x, y, x + 1, y + 1, "gold")
            rect(im, x, y, x, y, "glow")
        sheet.paste(im, (stage * 32, 0))
    return sheet


# The hatchling's sheet, left to right. view/art.gd names the same order. Each pose gives, in pixels of a 30 by 24 picture:
# body (rump x, rump y, chest x, chest y: centres of its two halves), head (centre), ears ("up", "back" or "down"),
# tail (points from the rump), legs (each a pair of points, back legs first), face ("open", "shut", "teeth", "lick" or "aside").
GOD = {
    "calm": dict(body=(9, 13, 16, 13), head=(21, 9), ears="up", tail=[(5, 12), (2, 10), (1, 7)], legs=[(7, 16, 7, 21), (10, 16, 10, 21), (15, 16, 15, 21), (18, 16, 18, 21)], face="open"),
    "walk_1": dict(body=(9, 13, 16, 13), head=(21, 9), ears="up", tail=[(5, 12), (2, 11), (0, 9)], legs=[(7, 16, 4, 21), (10, 16, 12, 21), (15, 16, 13, 21), (18, 16, 21, 21)], face="open"),
    "walk_2": dict(body=(9, 12, 16, 12), head=(21, 8), ears="up", tail=[(5, 11), (2, 9), (1, 6)], legs=[(7, 15, 8, 21), (10, 15, 9, 20), (15, 15, 16, 21), (18, 15, 17, 20)], face="open"),
    "wary": dict(body=(8, 14, 15, 13), head=(20, 12), ears="back", tail=[(4, 15), (2, 17), (2, 19)], legs=[(6, 17, 5, 21), (9, 17, 9, 21), (14, 16, 14, 21), (17, 15, 21, 18)], face="open"),
    "hungry": dict(body=(9, 13, 15, 14), head=(22, 18), ears="up", tail=[(5, 12), (2, 12), (0, 13)], legs=[(7, 16, 7, 21), (10, 16, 10, 21), (14, 17, 14, 21), (17, 17, 17, 21)], face="lick"),
    "playful": dict(body=(8, 10, 15, 16), head=(22, 14), ears="up", tail=[(5, 8), (4, 4), (6, 1)], legs=[(6, 13, 6, 21), (9, 13, 9, 21), (16, 19, 22, 21), (18, 19, 24, 21)], face="open"),
    "guilty": dict(body=(9, 17, 14, 14), head=(19, 14), ears="down", tail=[(6, 20), (10, 21), (14, 21)], legs=[(9, 20, 12, 21), (15, 17, 15, 21), (17, 17, 17, 21)], face="aside"),
    "afraid": dict(body=(9, 18, 14, 18), head=(19, 19), ears="back", tail=[(6, 20), (10, 21), (13, 21)], legs=[(8, 21, 11, 21), (16, 21, 21, 21)], face="open"),
    "angry": dict(body=(9, 13, 16, 13), head=(22, 13), ears="back", tail=[(5, 11), (3, 7), (3, 3)], legs=[(7, 16, 5, 21), (10, 16, 9, 21), (15, 16, 16, 21), (18, 16, 20, 21)], face="teeth"),
    "proud": dict(body=(9, 17, 14, 13), head=(17, 8), ears="up", tail=[(5, 19), (2, 17), (2, 13)], legs=[(9, 20, 12, 21), (14, 16, 14, 21), (17, 16, 17, 21)], face="shut"),
    "howl": dict(body=(9, 17, 14, 13), head=(17, 7), ears="back", tail=[(5, 20), (2, 21), (0, 20)], legs=[(9, 20, 12, 21), (14, 16, 14, 21), (17, 16, 17, 21)], face="howl"),
    "asleep": dict(body=(10, 18, 15, 17), head=(18, 19), ears="down", tail=[(7, 21), (12, 22), (17, 22)], legs=[], face="shut"),
}


def outline(im):
    """Returns `im` with a dark edge one pixel wide, so it reads on snow as well as grass."""
    wide, high = im.size
    edged = tile(wide, high)
    for y in range(high):
        for x in range(wide):
            if im.getpixel((x, y))[3]:
                edged.putpixel((x, y), im.getpixel((x, y)))
            elif any(0 <= x + dx < wide and 0 <= y + dy < high and im.getpixel((x + dx, y + dy))[3] for dx, dy in ((0, 1), (1, 0), (0, -1), (-1, 0))):
                edged.putpixel((x, y), PAL["night"] + (255,))
    return edged


def god_pose(belief, body, head, ears, tail, legs, face):
    """Returns the canine, 30 by 24 pixels and looking right, in one pose. The parts are explained above GOD; `belief` is one of BELIEFS."""
    im = tile(30, 24)
    draw = ImageDraw.Draw(im)
    fur, light, dark, line = (PAL[name] + (255,) for name in ("bone", "white", "pale", "slate"))  # coat colours
    rx, ry, cx, cy = body
    hx, hy = head
    for k, leg in enumerate(legs):
        draw.line(leg, fill=dark if k % 2 else fur, width=2)
        draw.rectangle((leg[2], leg[3], leg[2] + 2, leg[3]), fill=line)
    draw.line([(rx - 3, ry)] + tail, fill=fur, width=3)
    draw.rectangle((tail[-1][0], tail[-1][1], tail[-1][0] + 1, tail[-1][1] + 1), fill=PAL["gold"] + (255,))
    draw.ellipse((rx - 5, ry - 4, rx + 4, ry + 4), fill=fur)
    draw.ellipse((cx - 5, cy - 4, cx + 4, cy + 4), fill=fur)
    draw.polygon([(rx, ry - 4), (cx, cy - 4), (cx, cy + 3), (rx, ry + 3)], fill=fur)
    draw.line((rx - 2, ry + 3, cx + 2, cy + 3), fill=dark)
    draw.line((cx + 1, cy - 1, hx, hy + 1), fill=fur, width=6)
    for dx, dy in ((0, -2), (2, 0), (1, 2)):  # golden lines, as on the egg
        im.putpixel((rx + dx, ry + dy), PAL["gold"] + (255,))
        im.putpixel((cx + dx - 2, cy + dy), PAL["gold"] + (255,))
    for shift, colour in ((-3, line), (0, dark)):  # far ear, then near ear
        x = hx + shift + 1
        points = {"up": [(x - 2, hy - 2), (x - 1, hy - 7), (x + 2, hy - 2)], "back": [(x - 1, hy - 3), (x - 7, hy - 4), (x - 1, hy)], "down": [(x - 2, hy - 2), (x - 5, hy + 3), (x + 1, hy)]}[ears]
        if shift == 0:
            near = (points, colour)
        else:
            draw.polygon(points, fill=colour)
    draw.ellipse((hx - 4, hy - 4, hx + 3, hy + 3), fill=fur)
    draw.line((hx - 2, hy - 4, hx + 1, hy - 4), fill=light)
    if face == "howl":
        draw.polygon([(hx, hy - 3), (hx + 5, hy - 5), (hx + 6, hy - 3), (hx + 3, hy + 1)], fill=fur)
        draw.line((hx + 3, hy, hx + 6, hy - 2), fill=PAL["blood"] + (255,))
    else:
        draw.rectangle((hx + 2, hy, hx + 6, hy + 2), fill=light)
        rect(im, hx + 6, hy, hx + 6, hy, "ink")
        draw.line((hx + 2, hy + 3, hx + 5, hy + 3), fill=dark)
    draw.polygon(near[0], fill=near[1])
    if face in ("shut", "howl"):
        rect(im, hx, hy - 1, hx + 1, hy - 1, "slate")
    else:
        rect(im, hx, hy - 2, hx + 1, hy - 1, "gold")
        im.putpixel((hx + (0 if face == "aside" else 1), hy - 1), PAL["ink"] + (255,))
    if face == "lick":
        rect(im, hx + 4, hy + 3, hx + 5, hy + 3, "berry")
    if face == "teeth":
        rect(im, hx + 2, hy + 2, hx + 6, hy + 3, "blood")
        for x in (hx + 3, hx + 5):
            rect(im, x, hy + 2, x, hy + 2, "white")
        rect(im, hx - 1, hy - 3, hx + 1, hy - 3, "ink")
        for x in range(rx - 3, cx + 2, 3):  # raised hackles
            draw.polygon([(x, ry - 4), (x + 1, ry - 7), (x + 2, ry - 4)], fill=line)
    if belief == "guardian":  # a broad face and a thick ruff
        draw.ellipse((cx - 4, cy - 5, cx + 5, cy + 4), fill=light)
        draw.rectangle((hx - 4, hy + 1, hx + 4, hy + 4), fill=light)
        rect(im, hx + 4, hy + 1, hx + 5, hy + 1, "ink")
    elif belief == "devourer":  # a long jaw full of teeth
        draw.rectangle((hx, hy + 1, min(29, hx + 7), hy + 4), fill=dark)
        rect(im, hx + 1, hy + 2, min(29, hx + 7), hy + 3, "blood")
        for x in range(hx + 1, min(29, hx + 7), 2):
            rect(im, x, hy + 2, x, hy + 2, "white")
    elif belief == "healer" and face not in ("shut", "howl"):  # pale eyes that shine
        rect(im, hx - 1, hy - 2, hx + 2, hy, "foam")
        rect(im, hx, hy - 2, hx + 1, hy - 1, "white")
    elif belief == "judge":  # a white mask
        rect(im, hx - 1, hy - 4, hx + 4, hy + 2, "white")
        rect(im, hx + 1, hy - 1, hx + 3, hy - 1, "ink")
    return outline(im)


# The slime's poses, in the order of GOD. Each gives: top (how high its body stands, in pixels, at eight places from back to front),
# eyes (centre of the pair), and mood ("" or what shows inside it: "mouth", "drop", "aside", "wide", "spikes", "shut" or "hole").
SLIME = {
    "calm": dict(top=(0, 6, 10, 12, 12, 11, 7, 0), eyes=(18, 14), mood=""),
    "walk_1": dict(top=(1, 4, 7, 10, 12, 13, 10, 1), eyes=(21, 13), mood=""),
    "walk_2": dict(top=(0, 5, 10, 13, 13, 10, 6, 3), eyes=(18, 12), mood=""),
    "wary": dict(top=(4, 7, 8, 7, 5, 9, 13, 0), eyes=(23, 11), mood="wide"),
    "hungry": dict(top=(0, 5, 9, 11, 11, 9, 8, 6), eyes=(16, 13), mood="mouth"),
    "playful": dict(top=(0, 3, 10, 16, 17, 11, 4, 0), eyes=(16, 9), mood="drop"),
    "guilty": dict(top=(2, 4, 6, 7, 7, 6, 4, 2), eyes=(12, 18), mood="aside"),
    "afraid": dict(top=(2, 3, 4, 5, 5, 4, 3, 2), eyes=(16, 19), mood="wide"),
    "angry": dict(top=(0, 9, 12, 14, 14, 13, 10, 0), eyes=(19, 13), mood="spikes"),
    "proud": dict(top=(0, 2, 9, 19, 19, 9, 2, 0), eyes=(16, 7), mood="shut"),
    "howl": dict(top=(0, 3, 12, 18, 18, 12, 3, 0), eyes=(15, 8), mood="hole"),
    "asleep": dict(top=(0, 5, 7, 8, 8, 7, 5, 0), eyes=(17, 18), mood="shut"),
}


def slime_pose(belief, top, eyes, mood):
    """Returns the slime, 30 by 24 pixels and looking right, in one pose. The parts are explained above SLIME; `belief` is one of BELIEFS.
    It is drawn pale, because the game tints it with the colour of what it eats."""
    im = tile(30, 24)
    draw = ImageDraw.Draw(im)
    for x in range(1, 29):
        part = (x - 1) / 27 * 7  # place along `top`
        k = min(6, int(part))  # the control point before it
        ease = (part - k) ** 2 * (3 - 2 * (part - k))  # smooth step between two points
        high = round(top[k] + (top[k + 1] - top[k]) * ease)  # height of its body here
        if mood == "spikes" and x % 5 == 2 and high > 4:
            high = min(21, high + 4)
        for y in range(22 - high, 22):
            deep = (22 - y) / max(1, high)  # 1 at its top, 0 at the ground
            name = "white" if y == 22 - high else "snow" if deep > 0.6 else "frost" if deep > 0.2 else "foam"
            im.putpixel((x, y), PAL[name] + (235,))
    ex, ey = eyes
    cx, cy = (11, 17) if mood != "aside" else (20, 18)  # where beliefs show inside it
    if belief == "guardian":  # a shield of light
        draw.polygon([(cx - 3, cy - 4), (cx + 3, cy - 4), (cx + 3, cy), (cx, cy + 3), (cx - 3, cy)], outline=PAL["gold"] + (255,), fill=PAL["glow"] + (255,))
    elif belief == "devourer":  # a ring of teeth
        draw.ellipse((cx - 4, cy - 3, cx + 4, cy + 3), fill=PAL["blood"] + (255,))
        for dx, dy in ((-3, -2), (-1, -3), (1, -3), (3, -2), (-3, 2), (-1, 3), (1, 3), (3, 2)):
            im.putpixel((cx + dx, cy + dy), PAL["white"] + (255,))
    elif belief == "healer":  # a slow glow
        draw.ellipse((cx - 4, cy - 3, cx + 4, cy + 3), fill=PAL["glow"] + (255,))
        rect(im, cx - 2, cy, cx + 2, cy, "teal")
        rect(im, cx, cy - 2, cx, cy + 2, "teal")
    elif belief == "judge":  # a still face
        draw.ellipse((cx - 3, cy - 4, cx + 3, cy + 3), fill=PAL["bone"] + (255,), outline=PAL["slate"] + (255,))
        rect(im, cx - 2, cy - 1, cx - 1, cy - 1, "ink")
        rect(im, cx + 1, cy - 1, cx + 2, cy - 1, "ink")
        rect(im, cx - 1, cy + 1, cx + 1, cy + 1, "ink")
    for dx in (-3, 2):  # two golden eyes, adrift in it
        if mood == "shut":
            rect(im, ex + dx, ey, ex + dx + 1, ey, "slate")
        else:
            tall = 2 if mood in ("wide", "spikes") else 1  # height of an eye, less one
            rect(im, ex + dx, ey - tall, ex + dx + 1, ey, "ember" if mood == "spikes" else "gold")
            im.putpixel((ex + dx + (0 if mood == "aside" else 1), ey), PAL["ink"] + (255,))
    if mood == "mouth":
        rect(im, ex + 6, ey + 2, ex + 11, ey + 5, "night")
        rect(im, ex + 7, ey + 3, ex + 10, ey + 4, "berry")
    elif mood == "drop":
        draw.ellipse((4, 4, 7, 7), fill=PAL["snow"] + (235,))
        draw.ellipse((25, 7, 27, 9), fill=PAL["snow"] + (235,))
    elif mood == "hole":
        draw.ellipse((ex - 2, ey + 2, ex + 3, ey + 7), fill=PAL["night"] + (255,))
    elif mood == "spikes":
        draw.line((ex - 4, ey - 4, ex - 1, ey - 3), fill=PAL["ink"] + (255,))
        draw.line((ex + 4, ey - 4, ex + 1, ey - 3), fill=PAL["ink"] + (255,))
    return outline(im)


# The serpent's poses, in the order of GOD. Each gives: coils (width of each loop it rests on, lowest first), neck (points from the coils to its head),
# and mood ("" or "tongue", "gape", "sway", "aside", "wide", "strike", "shut" or "rattle").
SERPENT = {
    "calm": dict(coils=(20, 14), neck=[(14, 15), (17, 11), (17, 7), (20, 5)], mood="tongue"),
    "walk_1": dict(coils=(), neck=[(2, 19), (7, 17), (12, 20), (17, 18), (20, 14), (23, 12)], mood=""),
    "walk_2": dict(coils=(), neck=[(2, 20), (7, 20), (12, 17), (17, 18), (20, 15), (23, 13)], mood=""),
    "wary": dict(coils=(20, 14), neck=[(12, 15), (9, 11), (10, 7), (14, 6)], mood="wide"),
    "hungry": dict(coils=(20,), neck=[(14, 18), (18, 14), (20, 14), (22, 16)], mood="gape"),
    "playful": dict(coils=(16,), neck=[(12, 18), (7, 13), (14, 9), (9, 4), (16, 3)], mood="sway"),
    "guilty": dict(coils=(22, 16), neck=[(15, 15), (19, 15), (21, 18)], mood="aside"),
    "afraid": dict(coils=(22, 18, 12), neck=[(12, 13), (14, 12)], mood="wide"),
    "angry": dict(coils=(20, 14), neck=[(13, 15), (9, 10), (13, 5), (20, 6)], mood="strike"),
    "proud": dict(coils=(20, 14), neck=[(14, 15), (15, 10), (15, 4), (18, 3)], mood="shut"),
    "howl": dict(coils=(20, 14), neck=[(14, 15), (18, 13), (20, 10)], mood="rattle"),
    "asleep": dict(coils=(24, 18, 10), neck=[(15, 13), (18, 14)], mood="shut"),
}


def serpent_pose(belief, coils, neck, mood):
    """Returns the serpent, 30 by 24 pixels and looking right, in one pose. The parts are explained above SERPENT; `belief` is one of BELIEFS.
    The rest of its body is drawn by view/world_view.gd, in the same two colours."""
    im = tile(30, 24)
    draw = ImageDraw.Draw(im)
    skin, band, belly = (PAL[name] + (255,) for name in ("sand", "rust", "bone"))  # its colours
    for k, wide in enumerate(coils):
        y = 19 - k * 3  # middle of this loop
        draw.ellipse((14 - wide // 2, y - 2, 14 + wide // 2, y + 2), fill=skin, outline=PAL["clay"] + (255,))
        for x in range(14 - wide // 2 + 3, 14 + wide // 2 - 1, 5):
            draw.rectangle((x, y - 1, x + 1, y + 1), fill=band)
    draw.line(neck, fill=skin, width=4, joint="curve")
    for x, y in neck[1:-1]:
        draw.rectangle((x - 1, y - 1, x + 1, y), fill=band)
        im.putpixel((x, y), PAL["gold"] + (255,))
    hx, hy = neck[-1]  # its head
    if belief == "guardian":  # a broad hood, held open
        draw.ellipse((hx - 6, hy - 2, hx + 1, hy + 9), fill=band)
        draw.ellipse((hx - 5, hy - 1, hx, hy + 8), fill=belly)
        draw.rectangle((hx - 3, hy + 2, hx - 2, hy + 4), fill=PAL["gold"] + (255,))
    draw.ellipse((hx - 3, hy - 2, hx + 3, hy + 2), fill=skin)
    draw.rectangle((hx + 1, hy - 1, hx + 5, hy + 1), fill=skin)
    draw.line((hx + 1, hy + 2, hx + 4, hy + 2), fill=belly)
    if mood in ("gape", "strike") or belief == "devourer":  # its jaw opens, and much too far if people think it hungry
        far = 6 if belief == "devourer" else 4  # how far
        draw.polygon([(hx, hy + 1), (min(29, hx + 7), hy), (min(29, hx + 5), min(23, hy + far))], fill=PAL["blood"] + (255,))
        draw.line((hx, hy + 2, min(29, hx + 5), min(23, hy + far)), fill=skin, width=2)
        for x in (hx + 4, hx + 6):
            rect(im, min(29, x), hy + 1, min(29, x), hy + 2, "white")
    elif mood == "tongue":
        draw.line((hx + 6, hy + 1, min(29, hx + 9), hy + 2), fill=PAL["berry"] + (255,))
    if belief == "judge":  # a white face
        rect(im, hx - 2, hy - 2, hx + 4, hy + 1, "white")
    if mood == "shut":
        rect(im, hx, hy - 1, hx + 1, hy - 1, "slate")
    elif belief == "healer":  # pale eyes that shine
        rect(im, hx - 1, hy - 2, hx + 2, hy, "foam")
        rect(im, hx, hy - 2, hx + 1, hy - 1, "white")
    else:
        rect(im, hx, hy - (2 if mood in ("wide", "strike") else 1), hx + 1, hy - 1, "ember" if mood == "strike" else "gold")
        im.putpixel((hx + (0 if mood == "aside" else 1), hy - 1), PAL["ink"] + (255,))
    if mood == "rattle":
        for k, (x, y) in enumerate(((5, 14), (4, 11), (5, 8), (4, 5))):
            rect(im, x, y, x + 2, y + 2, "gold" if k % 2 else "bone")
    return outline(im)


# What people can make of the god by believing it, in the order of the rows of its sheets; view/art.gd names the same order.
BELIEFS = ["", "guardian", "devourer", "healer", "judge"]
# Each form of the god -> (what draws it in one pose, its poses). Each becomes art/god_FORM.png.
FORMS = {"canine": (god_pose, GOD), "slime": (slime_pose, SLIME), "serpent": (serpent_pose, SERPENT)}


def god_sheet(form):
    """Returns every pose of `form`, one of FORMS, side by side, one row for each of BELIEFS, then the broken shell (32 by 24) at the end of the first row."""
    pose, poses = FORMS[form]
    sheet = Image.new("RGBA", (30 * len(GOD) + 32, 24 * len(BELIEFS)), (0, 0, 0, 0))
    for row, belief in enumerate(BELIEFS):
        for k, parts in enumerate(poses.values()):
            sheet.paste(pose(belief, **parts), (k * 30, row * 24))
    shell = egg_sheet().crop((3 * 32, 0, 4 * 32, 40)).crop((0, 16, 32, 40))  # the lower part of the egg
    for x in range(32):
        for y in range([3, 5, 7, 5, 2, 4, 8, 6][x // 2 % 8]):  # jagged edge
            shell.putpixel((x, y), (0, 0, 0, 0))
    sheet.paste(shell, (30 * len(GOD), 0))
    return sheet


def main():
    """Draws every sheet and the reference picture."""
    art = [
        [ground("leaf", "moss", "grass"), ground("leaf", "moss", "grass", 14), ground("grass", "leaf", "straw"), ground("grass", "leaf", "straw", 14),
         ground("dry", "clay", "straw"), ground("dry", "soil", "straw", 14), ground("snow", "frost", "white"), ground("snow", "frost", "white", 14)],
        [ground("soil", "earth", "clay"), ground("soil", "earth", "clay", 14), ground("stone", "slate", "pale", 12), ground("slate", "night", "stone", 12), ground("earth", "ink", "soil", 12),
         ground("night", "ink", "slate", 10), ground("water", "deep", "foam", 5), ground("water", "deep", "foam", 7)],
        [ground("slate", "stone", "night", 12), ground("slate", "stone", "night", 16), ground("stone", "slate", "pale", 9), bush(False), bush(True), ruin(0), ruin(1), tile()],
        [crop(k) for k in range(4)] + goods()[:4],
        goods()[4:] + [wall(False, False), wall(False, True), wall(True, False), wall(True, True), door(), floor_tile()],
        [fire(0), fire(1), fire(2), stove(0), stove(1)] + furniture()[:3],
        furniture()[3:] + [tile() for _ in range(5)],
    ]  # 16 by 16 tiles, row by row; view/art.gd names their places
    roof = tile(fill="dry")
    for y in (3, 7, 11, 15):
        rect(roof, 0, y, 15, y, "soil")
        for x in range(y % 8 // 2, 16, 5):
            rect(roof, x, y - 3, x, y, "clay")
    art[6][3] = roof
    for k in (1, 2, 3):
        im = tile()  # dirt, more of it each time
        speck(im, ["earth", "soil"], k * 11)
        art[6][3 + k] = im
    atlas = Image.new("RGBA", (8 * T, 10 * T), (0, 0, 0, 0))
    for y, line in enumerate(art):
        for x, im in enumerate(line):
            atlas.paste(im, (x * T, y * T))
    for k in range(4):
        atlas.paste(tree(k), (k * T, 7 * T))
    atlas.save(ROOT / "art/atlas.png")

    # People: one column for each facing and frame; rows are skin, cloth, then four hair styles.
    sheet = Image.new("RGBA", (9 * 16, 6 * 20), (0, 0, 0, 0))
    for facing in range(3):
        for frame in range(3):
            for row, (layer, style) in enumerate([("skin", 0), ("cloth", 0), ("hair", 0), ("hair", 1), ("hair", 2), ("hair", 3)]):
                sheet.paste(person(facing, frame, layer, style), ((facing * 3 + frame) * 16, row * 20))
    sheet.save(ROOT / "art/people.png")
    eggs = egg_sheet()
    eggs.save(ROOT / "art/egg.png")
    gods = [god_sheet(form) for form in FORMS]
    for form, one in zip(FORMS, gods):
        one.save(ROOT / f"art/god_{form}.png")
    icon = tile(40, 40, "night")
    icon.alpha_composite(eggs.crop((96, 0, 128, 40)), (4, 0))
    icon.resize((160, 160), Image.NEAREST).save(ROOT / "art/icon.png")

    # Reference sheet: palette, atlas, people, egg and every form of the god together at four times size.
    ref = Image.new("RGBA", (400, 234 + 124 * len(gods)), PAL["ink"] + (255,))
    draw = ImageDraw.Draw(ref)
    for k, colour in enumerate(PAL.values()):
        draw.rectangle((4 + k % 16 * 18, 4 + k // 16 * 18, 19 + k % 16 * 18, 19 + k // 16 * 18), fill=colour)
    ref.alpha_composite(atlas, (4, 46))
    ref.alpha_composite(sheet, (146, 46))
    ref.alpha_composite(eggs, (146, 176))
    for k, one in enumerate(gods):
        ref.alpha_composite(one, (4, 230 + 124 * k))
    ref.resize((ref.width * 4, ref.height * 4), Image.NEAREST).save(ROOT / "docs/art_reference.png")


main()
