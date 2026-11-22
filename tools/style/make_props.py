"""Draws the furniture and decoration in the new art style, for review.

    python tools/style/make_props.py

Writes assets/props_new/<name>.png, the new picture of each prop the game
had before (shown when the art style in the settings is "New"; see
autoload/art_style.gd), and assets/props/<name>.png for the props that exist
only in the new style: the broken table and the props of the lower sections.
Their scenes are written by make_prop_scenes.py. Also writes the review sheet
docs/design/style_props.png.

Every prop is drawn at the size it has on the screen today, so rooms keep
their layout. The rules (tones by edge, black outline) come from
make_style_proposal.py; things that lie flat on the floor are edged in a dark
tone of their own colour instead of black.
"""
import os
import sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import make_style_proposal as style
import make_enemies as creatures
from make_style_proposal import BASE, BLACK, INK, rgb
from make_enemies import Pen, shaded, dark, lit, material

ROOT = style.ROOT
OUT = os.path.join(ROOT, "assets", "props_new")          # the new pictures of props the game had already
NEW_OUT = os.path.join(ROOT, "assets", "props")           # props that exist only in the new style

material("brass", "d8a838", "a07420", "ffe080")
material("glass", "a8d8e8", "6898b0", "e0f8ff")
material("wine", "8c2040", "5a1228", "c04868")
material("cream", "f4ecd8", "c8bc9c", "ffffff")
material("sky", "78a8e0", "4c78b8", "a8d0ff")
material("dusk", "e08858", "a85838", "ffc090")
material("grass", "5ca050", "386c34", "88c878")
material("sea", "3878b0", "245080", "68a8d8")
material("night_sky", "2c2c58", "1c1c3c", "484880")
material("snow", "e8eef8", "b0bcd0", "ffffff")
material("moss", "6aa84f", "3f6e33", "9ccf7a")
material("cap", "c0443a", "862a24", "e8705e")
material("obsidian", "2e2642", "18121f", "6c5a96")
material("toxic", "9ad23c", "5e8a1e", "d2ff7a")
material("lava", "f06a1e", "b03a10", "ffc048")
material("rock", "5a4a44", "3a2e2a", "7e6a60")
material("clay", "b5653a", "8a4526", "d98a55")


# ---------------------------------------------------------------- furniture
def barrel(k=1.25):
    p = Pen(24, 30, k, 1, 1)
    p.draw.rounded_rectangle(p._box(0, 2, 21, 27), radius=round(5 * k), fill=BASE["wood"])
    p.ell(1, 0, 20, 7, BASE["wood"])
    d = shaded(p)
    d.ell(2, 1, 19, 6, lit("wood"))
    for x in (6, 11, 16):
        d.line(x + 0.5, 8, x + 0.5, 27, dark("wood"))
    for y in (9, 21):
        d.rect(0, y, 21, y + 1, BASE["iron"])
        d.line(0, y + 2.4, 22, y + 2.4, dark("iron"))
    return p.finish()


def crate(k=1.15):
    p = Pen(28, 28, k, 1, 1)
    p.rect(0, 0, 25, 25, BASE["wood"])
    d = shaded(p)
    d.rect(3, 3, 22, 22, dark("wood"))
    d.rect(4, 4, 22, 22, rgb("a56a34"))
    d.line(4, 22, 22, 4, BASE["wood"], 4)
    d.line(4, 23, 23, 4, dark("wood"))
    for corner in ((1, 1), (24, 1), (1, 24), (24, 24)):
        d.rect(corner[0], corner[1], corner[0], corner[1], BASE["iron"])
    return p.finish()


def chest():
    return creatures.mimic("front", 0, 1.15)            # the mimic must be indistinguishable


def knight():
    return creatures.haunted_armour("front", 0, 1.3)    # and so must the haunted armour


def column(k=1.35):
    p = Pen(26, 48, k, 1, 1)
    stone = BASE["stone"]
    p.rect(0, 0, 23, 6, stone)
    p.rect(4, 7, 19, 38, stone)
    p.rect(0, 39, 23, 45, stone)
    d = shaded(p)
    for x in (8, 12):
        d.line(x + 0.5, 8, x + 0.5, 38, rgb("72788a"))
    d.line(1, 6.5, 23, 6.5, dark("stone"))
    d.line(1, 39.5, 23, 39.5, lit("stone"))
    return p.finish()


def chair(facing="left", k=1.5):
    if facing == "right":
        return creatures.mirrored(chair("left", k))
    p = Pen(22, 18, k, 1, 1)
    p.rect(0, 0, 3, 11, BASE["wood"])                    # the back, at the left
    p.rect(0, 7, 19, 11, BASE["wood"])                   # seat
    p.rect(1, 12, 3, 15, BASE["leather"])                # legs
    p.rect(16, 12, 18, 15, BASE["leather"])
    d = shaded(p, )
    d.rect(4, 7, 18, 9, BASE["red"])                     # cushion
    d.rect(4, 10, 18, 10, dark("red"))
    d.line(0, 11.5, 20, 11.5, dark("wood"))
    return p.finish()


def table(k=1.25):
    """The long table, seen from above, with a runner down the middle."""
    p = Pen(46, 102, k, 1, 1)
    p.rect(0, 0, 43, 90, BASE["wood"])
    p.rect(0, 91, 43, 94, BASE["wood"])
    p.rect(2, 95, 5, 99, BASE["leather"])
    p.rect(38, 95, 41, 99, BASE["leather"])
    d = shaded(p)
    d.rect(0, 91, 43, 94, dark("wood"))                  # the front edge
    for x in (11, 22, 33):
        d.line(x + 0.5, 1, x + 0.5, 90, rgb("a56a34"))
    d.rect(15, 0, 28, 90, BASE["red"])                   # the runner
    d.rect(15, 0, 16, 90, BASE["gold"])
    d.rect(27, 0, 28, 90, BASE["gold"])
    d.rect(15, 86, 28, 90, dark("red"))
    for y in (10, 45, 78):                               # its pattern
        d.rect(20, y, 23, y + 3, BASE["gold"])
    return p.finish()


def toppled_table(facing="left", k=1.28):
    """A table lying on its side: the top seen edge-on, the legs sticking out."""
    if facing == "right":
        return creatures.mirrored(toppled_table("left", k))
    p = Pen(30, 102, k, 1, 1)
    p.rect(0, 0, 6, 99, BASE["wood"])                    # the table top, on edge
    for y in (5, 91):                                    # legs
        p.rect(7, y, 26, y + 3, BASE["leather"])
    p.rect(20, 9, 22, 90, BASE["leather"])               # the stretcher between them
    d = shaded(p)
    d.line(3.5, 1, 3.5, 99, rgb("a56a34"))
    d.rect(0, 0, 1, 99, lit("wood"))
    return p.finish()


def weapon_rack(k=1.15):
    p = Pen(42, 36, k, 1, 1)
    p.rect(0, 2, 3, 33, BASE["wood"])                    # posts
    p.rect(36, 2, 39, 33, BASE["wood"])
    p.rect(0, 8, 39, 11, BASE["wood"])                   # rails
    p.rect(0, 24, 39, 27, BASE["wood"])
    p.rect(9, 0, 11, 30, BASE["iron"])                   # a sword
    p.rect(6, 8, 14, 9, BASE["gold"])
    p.rect(18, 4, 20, 32, BASE["leather"])               # an axe
    p.ell(13, 1, 25, 10, BASE["iron"])
    p.rect(29, 0, 30, 33, BASE["leather"])               # a spear
    p.poly([(27, 5), (29.5, -1), (32.5, 5)], BASE["iron"])
    d = shaded(p)
    d.rect(18, 4, 20, 32, BASE["leather"])
    d.line(0, 11.5, 40, 11.5, dark("wood"))
    d.line(0, 27.5, 40, 27.5, dark("wood"))
    d.line(10.5, 1, 10.5, 8, lit("iron"))
    return p.finish()


# ---------------------------------------------------------------- small things
def candle(k=1.2):
    p = Pen(14, 20, k, 1, 1)
    p.poly([(4, 4), (6, 0), (8, 4), (6, 6)], BASE["flame"])
    p.rect(4, 6, 7, 13, BASE["cream"])
    p.rect(2, 13, 9, 14, BASE["brass"])
    p.rect(5, 14, 6, 16, BASE["brass"])
    p.rect(1, 16, 10, 17, BASE["brass"])
    d = shaded(p)
    d.rect(5.5, 2, 6, 4, lit("flame"))
    return p.finish()


def candelabra(k=1.2):
    p = Pen(22, 20, k, 1, 1)
    for x in (1, 8, 15):
        p.poly([(x + 0, 4), (x + 1.5, 0), (x + 3, 4), (x + 1.5, 6)], BASE["flame"])
        p.rect(x, 6, x + 2, 10 if x != 8 else 12, BASE["cream"])
    p.rect(0, 10, 18, 11, BASE["brass"])
    p.rect(8, 12, 10, 16, BASE["brass"])
    p.rect(4, 16, 14, 17, BASE["brass"])
    d = shaded(p)
    for x in (1, 8, 15):
        d.rect(x + 1, 2, x + 1.5, 4, lit("flame"))
    return p.finish()


def flag(colour, k=1.15):
    p = Pen(20, 38, k, 1, 1)
    p.rect(0, 0, 17, 1, BASE["brass"])                   # the rod
    p.poly([(1, 2), (17, 2), (17, 34), (9, 28), (1, 34)], BASE[colour])
    d = shaded(p)
    d.rect(2, 4, 15, 5, BASE["gold"])
    d.ell(6, 10, 11, 15, BASE["gold"])                   # the emblem
    d.rect(8, 15, 9, 20, BASE["gold"])
    d.rect(6, 17, 11, 18, BASE["gold"])
    return p.finish()


def plates(two=False, k=1.0):
    p = Pen(24, 22, k, 1, 1)
    p.ell(0, 4, 21, 18, BASE["cream"])
    if two:
        p.ell(6, 0, 21, 10, BASE["cream"])
    d = shaded(p)
    d.ell(0, 4, 21, 18, None, dark("blue"))
    d.ell(4, 7, 17, 15, None, dark("cream"))
    if two:
        d.ell(6, 0, 21, 10, BASE["cream"], dark("blue"))
        d.ell(10, 3, 17, 7, None, dark("cream"))
    else:
        d.ell(7, 8, 14, 13, BASE["leather"])             # a piece of bread
        d.ell(8, 8, 12, 11, lit("leather"))
    return style.outline(p.image, dark("cream"))


def wine_glass(state="standing", k=1.0):
    p = Pen(16, 16, k, 1, 1)
    if state == "standing":
        p.ell(3, 0, 10, 7, BASE["glass"])
        p.rect(6, 7, 7, 12, BASE["glass"])
        p.rect(3, 12, 10, 13, BASE["glass"])
        d = shaded(p)
        d.rect(4, 3, 9, 5, BASE["wine"])
    else:
        p.ell(0, 5, 7, 12, BASE["glass"])                # lying on its side
        p.rect(7, 8, 12, 9, BASE["glass"])
        p.rect(12, 5, 13, 12, BASE["glass"])
        d = shaded(p)
        if state == "spilled":
            d.ell(0, 10, 6, 14, BASE["wine"])
            d.rect(1, 13, 8, 14, dark("wine"))
    return style.outline(p.image, dark("glass"))


def rug(width, height, colour):
    """A rug lies flat: edged in its own dark tone, with a gold band and a medallion."""
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, width - 1, height - 1), fill=dark(colour))
    d.rectangle((1, 1, width - 2, height - 2), fill=BASE["gold"])
    d.rectangle((3, 3, width - 4, height - 4), fill=BASE[colour])
    d.rectangle((8, 8, width - 9, height - 9), outline=dark(colour))
    cx, cy = width // 2, height // 2
    long_side, short_side = (width, height) if width > height else (height, width)
    a, b = (long_side * 0.3, short_side * 0.3) if width > height else (short_side * 0.3, long_side * 0.3)
    d.ellipse((cx - a, cy - b, cx + a, cy + b), fill=dark(colour))
    d.ellipse((cx - a + 4, cy - b + 4, cx + a - 4, cy + b - 4), fill=BASE["gold"])
    d.ellipse((cx - a + 7, cy - b + 7, cx + a - 7, cy + b - 7), fill=BASE[colour])
    for x in range(1, width - 1, 4):                     # the fringe at the two short ends
        if width > height:
            continue
        d.point((x, 0), fill=BASE["cream"])
        d.point((x, height - 1), fill=BASE["cream"])
    return image


def hatch(k=1.0):
    """The trapdoor to the basement. It lies in the floor: no black line.
    At k=0.5 it is the small hatch of the stairs."""
    p = Pen(64, 64, k)
    p.rect(2, 2, 61, 61, dark("stone"))                  # the stone rim
    p.rect(6, 6, 57, 57, BASE["wood"])
    d = p
    for x in (19, 32, 45):
        d.line(x + 0.5, 6, x + 0.5, 57, dark("wood"))
    for y in (14, 44):
        d.rect(6, y, 57, y + 4, BASE["iron"])
        d.rect(6, y + 4, 57, y + 4, dark("iron"))
    d.ell(26, 26, 37, 37, None, BASE["iron"])            # the ring to pull it by
    d.ell(27, 27, 36, 36, None, dark("iron"))
    d.rect(6, 6, 57, 7, lit("wood"))
    d.rect(6, 56, 57, 57, dark("wood"))
    return p.image


def painting(scene, width=72, height=36):
    """A picture in a gold frame. The scenes are a few flat shapes each."""
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, width - 1, height - 1), fill=BLACK)
    d.rectangle((1, 1, width - 2, height - 2), fill=BASE["gold"])
    d.rectangle((1, 1, width - 2, 2), fill=lit("gold"))
    d.rectangle((1, height - 3, width - 2, height - 2), fill=dark("gold"))
    d.rectangle((width - 3, 1, width - 2, height - 2), fill=dark("gold"))
    left, top, right, bottom = 4, 4, width - 5, height - 5
    d.rectangle((left - 1, top - 1, right + 1, bottom + 1), fill=INK)
    mid = (top + bottom) // 2 + 3
    if scene == "mountains":
        d.rectangle((left, top, right, bottom), fill=BASE["dusk"])
        d.ellipse((right - 22, top + 2, right - 12, top + 12), fill=lit("gold"))
        d.polygon([(left, bottom), (left + 16, top + 5), (left + 34, bottom)], fill=BASE["purple"])
        d.polygon([(left + 22, bottom), (left + 42, top + 9), (right, bottom)], fill=dark("purple"))
        d.polygon([(left + 12, top + 10), (left + 16, top + 5), (left + 21, top + 11)], fill=BASE["snow"])
    elif scene == "sea":
        d.rectangle((left, top, right, mid), fill=BASE["sky"])
        d.rectangle((left, mid, right, bottom), fill=BASE["sea"])
        d.ellipse((left + 8, top + 3, left + 18, top + 13), fill=lit("gold"))
        d.polygon([(right - 26, mid), (right - 18, top + 4), (right - 18, mid)], fill=BASE["cream"])
        d.rectangle((right - 28, mid, right - 12, mid + 2), fill=BASE["leather"])
        for x in range(left + 3, right - 2, 9):
            d.line((x, mid + 6, x + 4, mid + 6), fill=lit("sea"))
    elif scene == "forest":
        d.rectangle((left, top, right, mid + 2), fill=BASE["sky"])
        d.rectangle((left, mid + 2, right, bottom), fill=BASE["grass"])
        for x in range(left + 6, right - 4, 11):
            d.rectangle((x + 2, mid - 4, x + 3, mid + 4), fill=BASE["leather"])
            d.ellipse((x - 3, top + 2, x + 8, mid - 1), fill=dark("grass"))
            d.ellipse((x - 2, top + 3, x + 5, mid - 5), fill=BASE["grass"])
    elif scene == "castle":
        d.rectangle((left, top, right, bottom), fill=BASE["night_sky"])
        d.ellipse((left + 6, top + 2, left + 14, top + 10), fill=BASE["cream"])
        d.rectangle((left, bottom - 5, right, bottom), fill=dark("grass"))
        for x, h in ((right - 40, 14), (right - 30, 20), (right - 18, 12)):
            d.rectangle((x, bottom - 5 - h, x + 9, bottom - 5), fill=BASE["stone"])
            d.rectangle((x, bottom - 7 - h, x + 2, bottom - 5 - h), fill=BASE["stone"])
            d.rectangle((x + 7, bottom - 7 - h, x + 9, bottom - 5 - h), fill=BASE["stone"])
            d.rectangle((x + 4, bottom - h, x + 5, bottom - h + 2), fill=lit("gold"))
        for star in ((left + 30, top + 4), (right - 8, top + 6), (left + 44, top + 9)):
            d.point(star, fill=rgb("ffffff"))
    elif scene == "king":
        d.rectangle((left, top, right, bottom), fill=dark("red"))
        cx = (left + right) // 2
        d.rectangle((cx - 12, bottom - 9, cx + 12, bottom), fill=BASE["purple"])
        d.ellipse((cx - 7, top + 6, cx + 7, bottom - 6), fill=BASE["skin"])
        d.polygon([(cx - 7, top + 8), (cx - 7, top + 2), (cx - 3, top + 6), (cx, top + 1), (cx + 3, top + 6), (cx + 7, top + 2),
                   (cx + 7, top + 8)], fill=BASE["gold"])
        d.rectangle((cx - 4, top + 12, cx - 3, top + 13), fill=INK)
        d.rectangle((cx + 3, top + 12, cx + 4, top + 13), fill=INK)
        d.ellipse((cx - 6, top + 15, cx + 6, bottom - 3), fill=BASE["cream"])
    elif scene == "still_life":
        d.rectangle((left, top, right, mid + 3), fill=dark("leather"))
        d.rectangle((left, mid + 3, right, bottom), fill=BASE["wood"])
        cx = (left + right) // 2
        d.ellipse((cx - 16, mid - 4, cx - 4, mid + 6), fill=BASE["red"])
        d.ellipse((cx - 2, mid - 2, cx + 8, mid + 6), fill=BASE["gold"])
        d.rectangle((cx + 12, top + 4, cx + 17, mid + 5), fill=BASE["green"])
        d.rectangle((cx + 13, top + 2, cx + 16, top + 4), fill=BASE["green"])
        d.point((cx - 12, mid - 1), fill=lit("red"))
    elif scene == "cat":
        d.rectangle((left, top, right, bottom), fill=BASE["blue"])
        cx = (left + right) // 2
        d.ellipse((cx - 8, top + 6, cx + 8, bottom - 1), fill=BASE["stone"])
        d.polygon([(cx - 8, top + 11), (cx - 8, top + 3), (cx - 2, top + 8)], fill=BASE["stone"])
        d.polygon([(cx + 8, top + 11), (cx + 8, top + 3), (cx + 2, top + 8)], fill=BASE["stone"])
        d.rectangle((cx - 5, top + 12, cx - 3, top + 14), fill=BASE["gold"])
        d.rectangle((cx + 3, top + 12, cx + 5, top + 14), fill=BASE["gold"])
        d.point((cx, top + 16), fill=BASE["red"])
    return image


# ---------------------------------------------------------------- new furniture
def broken_table(k=1.2):
    """A table smashed in two: the halves seen from above, one sunk lower, a leg broken off."""
    p = Pen(52, 46, k, 1, 1)
    p.poly([(0, 4), (20, 2), (23, 8), (19, 12), (24, 17), (21, 24), (0, 26)], BASE["wood"])
    p.poly([(29, 9), (49, 13), (47, 35), (25, 33), (29, 27), (26, 22), (30, 16)], BASE["wood"])
    p.rect(2, 27, 5, 33, BASE["leather"])                # legs still under the halves
    p.rect(42, 36, 45, 41, BASE["leather"])
    p.poly([(6, 37), (21, 41), (20, 44), (5, 40)], BASE["leather"])      # the leg that broke off
    d = shaded(p)
    for y in (9, 17):
        d.line(1, y + 0.5, 19, y - 0.5, rgb("a56a34"))
    for y in (18, 26):
        d.line(28, y + 0.5, 46, y + 2.5, rgb("a56a34"))
    for x, y in ((24, 3), (26, 6), (25, 28), (23, 35), (14, 32)):          # splinters on the floor
        d.rect(x, y, x + 1, y, lit("wood"))
    d.line(5, 37.5, 9, 35.5, BASE["wood"])               # the splintered end of the leg
    return p.finish()


# ---------------------------------------------------------------- the lower sections: two props each
def mushrooms(k=1.25):
    p = Pen(26, 22, k, 1, 1)
    for x0, y0, w, h in ((0, 6, 11, 7), (9, 0, 14, 9), (16, 9, 8, 6)):
        stem_x = x0 + w // 2 - 1
        p.rect(stem_x, y0 + h - 1, stem_x + 2, 19, BASE["cream"])
        p.ell(x0, y0, x0 + w, y0 + h, BASE["cap"])
    d = shaded(p)
    for x, y in ((3, 8), (6, 7), (12, 2), (16, 3), (19, 5), (13, 5), (19, 11)):
        d.rect(x, y, x + 1, y, BASE["cream"])
    d.rect(0, 19, 24, 20, BASE["moss"])
    return p.finish()


def mossy_log(k=1.2):
    p = Pen(44, 20, k, 1, 1)
    p.rect(4, 4, 38, 17, BASE["wood"])
    p.ell(34, 4, 42, 17, BASE["wood"])                   # the cut end
    p.ell(0, 4, 8, 17, BASE["wood"])
    d = shaded(p)
    d.ell(35, 6, 41, 15, lit("wood"))
    d.ell(37, 8, 39, 13, None, dark("wood"))
    for x in range(8, 34, 6):
        d.line(x, 9.5, x + 4, 9.5, dark("wood"))
    d.poly([(6, 4), (14, 1), (22, 4), (30, 2), (36, 4), (36, 7), (6, 7)], BASE["moss"])     # moss over the top
    d.rect(12, 7, 13, 10, BASE["moss"])
    d.rect(26, 7, 27, 11, BASE["moss"])
    return p.finish()


def ice_crystal(k=1.2):
    p = Pen(26, 36, k, 1, 1)
    p.poly([(7, 33), (5, 10), (10, 0), (14, 10), (13, 33)], BASE["glass"])
    p.poly([(0, 33), (0, 20), (4, 14), (7, 22), (7, 33)], BASE["glass"])
    p.poly([(13, 33), (14, 18), (19, 12), (23, 20), (22, 33)], BASE["glass"])
    p.rect(0, 31, 23, 34, BASE["snow"])
    d = shaded(p)
    d.line(9.5, 3, 9.5, 30, lit("glass"))
    d.line(18.5, 15, 17.5, 30, lit("glass"))
    d.line(3, 18, 3, 30, lit("glass"))
    return p.finish()


def coffin(k=1.2):
    p = Pen(24, 44, k, 1, 1)
    p.poly([(6, 0), (16, 0), (21, 10), (17, 41), (5, 41), (1, 10)], BASE["stone"])
    d = shaded(p)
    d.poly([(7, 3), (15, 3), (18, 11), (15, 38), (7, 38), (4, 11)], rgb("72788a"))
    d.rect(10, 9, 12, 26, BASE["snow"])                  # a cross on the lid, rimed with frost
    d.rect(6, 13, 16, 15, BASE["snow"])
    d.line(2, 10.5, 21, 10.5, dark("stone"))
    return p.finish()


def puddle(width=44, height=18):
    """Water on the floor: flat, edged in its own dark tone."""
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.ellipse((0, 2, width * 0.65, height - 1), fill=dark("sea"))
    d.ellipse((width * 0.4, 0, width - 1, height - 4), fill=dark("sea"))
    d.ellipse((1, 3, width * 0.65 - 1, height - 2), fill=BASE["sea"])
    d.ellipse((width * 0.4 + 1, 1, width - 2, height - 5), fill=BASE["sea"])
    for x, y in ((8, 7), (24, 5), (30, 9)):
        d.line((x, y, x + 5, y), fill=lit("sea"))
    return image


def barnacle_urn(k=1.25):
    p = Pen(22, 28, k, 1, 1)
    p.ell(0, 6, 19, 25, BASE["clay"])
    p.rect(6, 1, 13, 8, BASE["clay"])
    p.rect(4, 0, 15, 2, BASE["clay"])
    d = shaded(p)
    for x, y in ((3, 12), (5, 16), (14, 10), (15, 18), (8, 21), (11, 14)):
        d.ell(x, y, x + 2, y + 2, BASE["cream"])        # barnacles
    for x in (2, 9, 16):                                 # weed hanging from the rim
        d.line(x + 0.5, 1, x + 1.5, 13, BASE["green"])
    return p.finish()


def anvil(k=1.25):
    p = Pen(30, 24, k, 1, 1)
    p.poly([(0, 2), (20, 2), (27, 4), (20, 8), (18, 8), (17, 11), (8, 11), (7, 8), (0, 8)], BASE["iron"])
    p.rect(9, 11, 16, 14, BASE["iron"])
    p.rect(5, 14, 20, 21, BASE["wood"])                  # the stump it sits on
    d = shaded(p)
    d.rect(1, 2, 19, 3, lit("iron"))
    d.ell(6, 15, 19, 18, None, dark("wood"))
    d.rect(23, 4, 24, 5, BASE["lava"])                   # still hot at the horn
    return p.finish()


def lava_crack(width=50, height=22):
    """A crack in the floor with fire below: flat, glowing."""
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    path = [(0, 12), (10, 8), (18, 13), (27, 6), (36, 11), (49, 7)]
    d.line(path, fill=dark("rock"), width=7)
    d.line(path, fill=dark("lava"), width=4)
    d.line(path, fill=BASE["lava"], width=2)
    d.line([(18, 13), (21, 20)], fill=dark("lava"), width=2)
    d.line([(36, 11), (40, 2)], fill=dark("lava"), width=2)
    for x, y in ((10, 8), (27, 6)):
        d.point((x, y), fill=lit("lava"))
    return image


def skull_pile(k=1.2):
    p = Pen(32, 24, k, 1, 1)
    spots = ((0, 11), (9, 12), (18, 11), (4, 4), (13, 3), (22, 5))
    for x, y in spots:
        p.ell(x, y, x + 9, y + 9, BASE["bone"])
    d = shaded(p)
    for x, y in spots:
        d.ell(x + 1, y + 1, x + 8, y + 8, BASE["bone"])
        d.rect(x + 2, y + 3, x + 3, y + 5, BLACK)
        d.rect(x + 6, y + 3, x + 7, y + 5, BLACK)
        d.rect(x + 4.5, y + 6, x + 4.5, y + 7, INK)
    return p.finish()


def sarcophagus(k=1.2):
    p = Pen(26, 46, k, 1, 1)
    p.rect(0, 0, 23, 43, BASE["stone"])
    d = shaded(p)
    d.rect(2, 2, 21, 41, BASE["bone"])                   # the lid: a carved figure
    d.ell(7, 4, 16, 13, lit("bone"))
    d.rect(10, 7, 10, 8, dark("bone"))
    d.rect(13, 7, 13, 8, dark("bone"))
    d.rect(6, 15, 17, 36, BASE["bone"])
    d.line(11.5, 15, 11.5, 36, dark("bone"))
    d.rect(5, 20, 18, 22, BASE["gold"])                  # crossed arms, in gold
    d.rect(2, 38, 21, 41, BASE["gold"])
    return p.finish()


def toxic_barrel(k=1.25):
    p = Pen(24, 30, k, 1, 1)
    p.rect(0, 2, 21, 27, BASE["iron"])
    p.ell(0, 0, 21, 5, BASE["iron"])
    p.poly([(4, 2), (17, 2), (15, 10), (13, 6), (11, 13), (9, 7), (6, 9)], BASE["toxic"])     # ooze over the rim
    d = shaded(p)
    d.rect(0, 15, 21, 17, BASE["toxic"])                 # the warning band
    d.rect(9, 18, 12, 21, BASE["cream"])                 # a skull mark
    d.rect(9, 19, 9, 19, BLACK)
    d.rect(12, 19, 12, 19, BLACK)
    d.rect(0, 25, 21, 25, dark("iron"))
    return p.finish()


def sludge(width=46, height=18):
    image = puddle(width, height)
    pixels = image.load()
    swap = {dark("sea"): dark("toxic"), BASE["sea"]: BASE["toxic"], lit("sea"): lit("toxic")}
    for y in range(height):
        for x in range(width):
            if pixels[x, y] in swap:
                pixels[x, y] = swap[pixels[x, y]]
    ImageDraw.Draw(image).ellipse((10, 5, 14, 9), outline=dark("toxic"))      # a bubble
    return image


def cage(k=1.2):
    p = Pen(24, 40, k, 1, 1)
    p.ell(1, 0, 20, 8, BASE["iron"])                     # the dome
    p.rect(0, 34, 21, 37, BASE["iron"])                  # the floor of it
    for x in (1, 6, 11, 16, 20):
        p.rect(x, 4, x + 1, 34, BASE["iron"])
    d = shaded(p)
    d.ell(4, 2, 17, 6, dark("iron"))
    d.ell(6, 26, 13, 33, BASE["bone"])                   # what is left of the last guest
    d.rect(8, 29, 8, 30, BLACK)
    d.rect(11, 29, 11, 30, BLACK)
    for x in (1, 6, 11, 16, 20):
        d.rect(x, 26, x + 1, 34, BASE["iron"])
    return p.finish()


def candle_stand(k=1.2):
    p = Pen(18, 42, k, 1, 1)
    p.rect(7, 10, 8, 37, BASE["iron"])
    p.rect(1, 9, 14, 10, BASE["iron"])
    p.rect(3, 37, 12, 39, BASE["iron"])
    for x in (1, 6.5, 12):
        p.rect(x, 3, x + 2, 9, BASE["wine"])
        p.poly([(x, 2), (x + 1, -1), (x + 2, 2), (x + 1, 3)], BASE["flame"])
    d = shaded(p)
    for x in (1, 6.5, 12):
        d.rect(x + 1, 9, x + 1, 12, BASE["wine"])        # wax running down
    return p.finish()


def obsidian_spire(k=1.2):
    p = Pen(22, 42, k, 1, 1)
    p.poly([(4, 39), (7, 8), (11, 0), (14, 12), (18, 39)], BASE["obsidian"])
    p.poly([(0, 39), (2, 24), (6, 30), (6, 39)], BASE["obsidian"])
    p.poly([(15, 39), (17, 22), (20, 28), (20, 39)], BASE["obsidian"])
    d = shaded(p)
    d.line(10, 4, 8.5, 34, lit("obsidian"))
    d.rect(11, 18, 11, 20, BASE["gold"])                 # flecks of gold in the glass
    d.rect(9, 28, 9, 28, BASE["gold"])
    return p.finish()


def gold_statue(k=1.2):
    """A winged gargoyle in gold, crouched on a plinth."""
    p = Pen(30, 36, k, 1, 1)
    p.poly([(0, 6), (8, 12), (8, 22), (2, 18)], BASE["gold"])            # wings
    p.poly([(27, 6), (19, 12), (19, 22), (25, 18)], BASE["gold"])
    p.ell(8, 2, 19, 13, BASE["gold"])                    # head
    p.poly([(9, 4), (7, -1), (11, 3)], BASE["gold"])     # horns
    p.poly([(18, 4), (20, -1), (16, 3)], BASE["gold"])
    p.rect(9, 12, 18, 25, BASE["gold"])                  # body
    p.rect(3, 26, 24, 33, BASE["obsidian"])              # plinth
    d = shaded(p)
    d.rect(10, 6, 11, 7, BASE["red"])                    # ruby eyes
    d.rect(16, 6, 17, 7, BASE["red"])
    d.line(11, 10.5, 16, 10.5, dark("gold"))
    d.line(13.5, 14, 13.5, 24, dark("gold"))
    return p.finish()


def demon_statue(k=1.2):
    p = Pen(28, 42, k, 1, 1)
    p.ell(6, 4, 21, 18, BASE["stone"])                   # head
    p.poly([(7, 8), (1, 0), (9, 5)], BASE["bone"])       # horns
    p.poly([(20, 8), (26, 0), (18, 5)], BASE["bone"])
    p.rect(5, 17, 22, 32, BASE["stone"])                 # body
    p.rect(1, 18, 5, 29, BASE["stone"])                  # arms
    p.rect(22, 18, 26, 29, BASE["stone"])
    p.rect(2, 32, 25, 39, BASE["rock"])                  # plinth
    d = shaded(p)
    d.rect(9, 9, 11, 11, BASE["lava"])                   # eyes that glow
    d.rect(16, 9, 18, 11, BASE["lava"])
    d.line(10, 14.5, 17, 14.5, INK)
    d.rect(11, 14, 11, 16, BASE["bone"])                 # fangs
    d.rect(16, 14, 16, 16, BASE["bone"])
    d.line(13.5, 18, 13.5, 31, dark("stone"))
    d.line(4, 34.5, 23, 34.5, dark("rock"))
    return p.finish()


def brimstone(k=1.2):
    p = Pen(30, 20, k, 1, 1)
    for x0, y0, x1, y1 in ((0, 8, 12, 17), (9, 3, 21, 16), (17, 7, 28, 17)):
        p.ell(x0, y0, x1, y1, BASE["rock"])
    d = shaded(p)
    d.line(3, 12, 8, 14, BASE["lava"])                   # cracks with fire inside
    d.line(12, 7, 15, 12, BASE["lava"])
    d.line(15, 12, 19, 11, BASE["lava"])
    d.line(21, 11, 25, 14, BASE["lava"])
    d.rect(14, 9, 14, 9, lit("lava"))
    return p.finish()


# name, picture, section number (Run.section_of + 1), what it is in a room
SECTION_PROPS = [
    ("mushrooms", mushrooms, 2, "decoration"), ("mossy_log", mossy_log, 2, "obstacle"),
    ("ice_crystal", ice_crystal, 3, "obstacle"), ("coffin", coffin, 3, "obstacle"),
    ("puddle", puddle, 4, "on the floor"), ("barnacle_urn", barnacle_urn, 4, "breaks"),
    ("lava_crack", lava_crack, 5, "on the floor"), ("anvil", anvil, 5, "obstacle"),
    ("skull_pile", skull_pile, 6, "obstacle"), ("sarcophagus", sarcophagus, 6, "obstacle"),
    ("sludge", sludge, 7, "on the floor"), ("toxic_barrel", toxic_barrel, 7, "breaks"),
    ("cage", cage, 8, "obstacle"), ("candle_stand", candle_stand, 8, "obstacle"),
    ("obsidian_spire", obsidian_spire, 9, "obstacle"), ("gold_statue", gold_statue, 9, "obstacle"),
    ("demon_statue", demon_statue, 10, "obstacle"), ("brimstone", brimstone, 10, "obstacle"),
]
SECTION_NAMES = {2: "The Mossy Cellars", 3: "The Frozen Crypt", 4: "The Sunken Vaults", 5: "The Ember Depths",
                 6: "The Bone Catacombs", 7: "The Poison Sewers", 8: "The Blood Keep", 9: "The Obsidian Throne",
                 10: "The Demon's Gate"}


def sections_strip(scale, width):
    """One panel per section, coloured like its floor, with its two props on it."""
    panels = []
    for number in range(2, 11):
        things = [(n, draw()) for n, draw, section, kind in SECTION_PROPS if section == number]
        tall = max(t.size[1] for _, t in things) * scale
        panel_width = sum(max(t.size[0] * scale, len(n) * 9) for n, t in things) + 30 * len(things) + 20
        panel_width = max(panel_width, 230)
        tones = style.PALETTE["floor"]
        panel = Image.new("RGBA", (panel_width, tall + 70), rgb(tones[0]))
        draw = ImageDraw.Draw(panel)
        style.label(draw, (10, 8), ("%d  " % number) + SECTION_NAMES[number].upper(), 11, (232, 184, 72, 255))
        x = 14
        for name, thing in things:
            scaled = style.big(thing, scale)
            panel.alpha_composite(scaled, (x, 30 + tall - scaled.size[1]))
            style.label(draw, (x, 40 + tall), name.upper().replace("_", " "), 10, (210, 212, 226, 255))
            x += max(scaled.size[0], len(name) * 9) + 30
        panels.append(panel)
    rows, row, used = [], [], 0
    for panel in panels:
        if used + panel.size[0] + 12 > width:
            rows.append(row)
            row, used = [], 0
        row.append(panel)
        used += panel.size[0] + 12
    rows.append(row)
    height = sum(max(p.size[1] for p in r) + 12 for r in rows)
    strip = Image.new("RGBA", (width, height), (26, 28, 38, 255))
    y = 0
    for r in rows:
        x = 0
        for panel in r:
            strip.alpha_composite(panel, (x, y))
            x += panel.size[0] + 12
        y += max(p.size[1] for p in r) + 12
    return strip


# ---------------------------------------------------------------- everything, with the picture it replaces
PROPS = [
    # name, new picture, the file it replaces, how much the game enlarges that file today (x, y)
    ("barrel", barrel, "assets/props/barrel.png", (1, 1)),
    ("crate", crate, "assets/props/crate.png", (1, 1)),
    ("chest", chest, "assets/props/chest.png", (1, 1)),
    ("knight", knight, "assets/props/knight.png", (1.75, 1.5)),
    ("column", column, "assets/props/column.png", (1.5, 2)),
    ("chair_left", lambda: chair("left"), "assets/props/chair1.png", (1, 1)),
    ("chair_right", lambda: chair("right"), "assets/props/chair2.png", (1, 1)),
    ("weapon_rack", weapon_rack, "assets/props/weapon_rack.png", (0.75, 0.75)),
    ("table", table, "assets/props/table_portrait.png", (0.75, 0.75)),
    ("table_toppled_left", lambda: toppled_table("left"), "assets/props/table_nakatumba1.png", (0.75, 0.75)),
    ("table_toppled_right", lambda: toppled_table("right"), "assets/props/table_nakatumba2.png", (0.75, 0.75)),
    ("candle", candle, "assets/decor/candle.png", (1, 1)),
    ("candelabra", candelabra, "assets/decor/candle1.png", (1, 1)),
    ("flag_red", lambda: flag("red"), "assets/decor/flag1.png", (1, 1)),
    ("flag_blue", lambda: flag("blue"), "assets/decor/flag2.png", (1, 1)),
    ("flag_green", lambda: flag("green"), "assets/decor/flag3.png", (1, 1)),
    ("flag_purple", lambda: flag("purple"), "assets/decor/flag4.png", (1, 1)),
    ("plates", lambda: plates(False), "assets/decor/plates.png", (0.75, 0.75)),
    ("plates_two", lambda: plates(True), "assets/decor/plates2.png", (0.75, 0.75)),
    ("wine_glass", lambda: wine_glass("standing"), "assets/decor/wine_glass.png", (0.75, 0.75)),
    ("wine_glass_fallen", lambda: wine_glass("fallen"), "assets/decor/wine_glass1.png", (0.75, 0.75)),
    ("wine_glass_spilled", lambda: wine_glass("spilled"), "assets/decor/wine_glass2.png", (0.75, 0.75)),
    ("painting_cat", lambda: painting("cat", 32, 32), "assets/decor/painting_1.png", (1, 1)),
    ("painting_mountains", lambda: painting("mountains"), "assets/decor/paintin_2.png", (1, 1)),
    ("painting_sea", lambda: painting("sea"), "assets/decor/paintin_3.png", (1, 1)),
    ("painting_forest", lambda: painting("forest"), "assets/decor/paintin_4.png", (1, 1)),
    ("painting_castle", lambda: painting("castle"), "assets/decor/paintin_5.png", (1, 1)),
    ("painting_king", lambda: painting("king"), "assets/decor/paintin_6.png", (1, 1)),
    ("painting_still_life", lambda: painting("still_life"), "assets/decor/paintin_8.png", (1, 1)),
    ("hatch", hatch, "assets/decor/secret_door.png", (1, 1)),
    ("rug_red", lambda: rug(330, 93, "red"), "assets/decor/rug2.png", (1, 1)),
    ("rug_green", lambda: rug(330, 93, "green"), "assets/decor/rug3.png", (1, 1)),
    ("rug_blue", lambda: rug(330, 93, "blue"), "assets/decor/rug4.png", (1, 1)),
    ("rug_red_tall", lambda: rug(86, 173, "red"), "assets/decor/rug2p.png", (1, 1)),
    ("rug_green_tall", lambda: rug(86, 173, "green"), "assets/decor/rug3p.png", (1, 1)),
    ("rug_blue_tall", lambda: rug(86, 173, "blue"), "assets/decor/rug4p.png", (1, 1)),
]


def today(path, enlarged):
    image = Image.open(os.path.join(ROOT, path)).convert("RGBA")
    image = image.crop(image.getbbox())
    return image.resize((max(round(image.size[0] * enlarged[0]), 1), max(round(image.size[1] * enlarged[1]), 1)), Image.NEAREST)


def pairs_strip(entries, scale, width):
    """Rows of (today, new) pairs on a floor-coloured strip."""
    rows = [[]]
    x = 16
    for name, draw, path, enlarged in entries:
        old, new = today(path, enlarged), draw()
        new = new.crop(new.getbbox())
        need = (old.size[0] + new.size[0]) * scale + 46
        if x + need > width:
            rows.append([])
            x = 16
        rows[-1].append((name, old, new))
        x += need
    heights = [max(max(o.size[1], n.size[1]) for _, o, n in row) * scale + 34 for row in rows]
    strip = Image.new("RGBA", (width, sum(heights)), (60, 64, 82, 255))
    draw = ImageDraw.Draw(strip)
    y = 0
    for row, height in zip(rows, heights):
        x = 16
        for name, old, new in row:
            for picture in (old, new):
                scaled = style.big(picture, scale)
                strip.alpha_composite(scaled, (x, y + height - 22 - scaled.size[1]))
                x += scaled.size[0] + 8
            style.label(draw, (x - (old.size[0] + new.size[0]) * scale - 16, y + height - 18), name.upper().replace("_", " "), 10,
                        (210, 212, 226, 255))
            x += 30
        y += height
    return strip


def review_sheet():
    small = [e for e in PROPS if not e[0].startswith("rug") and not e[0].startswith("table") and e[0] != "hatch"]
    large = [e for e in PROPS if e[0].startswith("table") or e[0] == "hatch"]
    rugs = [e for e in PROPS if e[0].startswith("rug")]
    broken = style.lineup([broken_table(), knight()], 2, 30)
    strips = [("1   FURNITURE AND DECORATION: TODAY ON THE LEFT, NEW ON THE RIGHT   (2x)", pairs_strip(small, 2, 1900)),
              ("2   TABLES AND THE HATCH   (2x)", pairs_strip(large, 2, 1900)),
              ("3   NEW: A BROKEN TABLE, AND THE ARMOUR STATUE (AND THE HAUNTED ARMOUR) NOW HOLDING A SWORD   (2x)", broken),
              ("4   NEW: TWO PROPS FOR EACH LOWER SECTION, SHOWN ON THAT SECTION'S FLOOR COLOUR   (2x)", sections_strip(2, 1900)),
              ("5   RUGS   (1x)", pairs_strip(rugs, 1, 1900))]
    master = [creatures.picture(e) for e in creatures.ENEMIES if e[0] == "floor_master"]
    height = 110 + sum(s.size[1] + 50 for _, s in strips) + 330
    sheet = Image.new("RGBA", (1960, height), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet)
    style.label(draw, (30, 20), "FLOOR MASTER   NEW STYLE: PROPS, AND THE FLOOR MASTER", 28, (232, 184, 72, 255))
    style.label(draw, (30, 58), "Samples for approval. Nothing in the game has changed. Vase, rubble, brazier, bookshelf, spikes and bones already follow the style and stay.", 14)
    y = 96
    for title, strip in strips:
        style.label(draw, (30, y), title, 18)
        sheet.alpha_composite(strip, (30, y + 30))
        y += strip.size[1] + 50
    style.label(draw, (30, y), "6   THE FLOOR MASTER: TODAY (THE HERO ENLARGED, WITH A GLOW) AND THE NEW DRAWING, FOUR DIRECTIONS   (2x)", 18)
    entry = next(e for e in creatures.ENEMIES if e[0] == "floor_master")
    hero = style.hero()
    old = hero.resize((round(hero.size[0] * 1.5), round(hero.size[1] * 1.5)), Image.NEAREST)
    row = [old] + [creatures.trimmed(creatures.picture(entry, direction)) for direction in creatures.DIRECTIONS] + [hero]
    sheet.alpha_composite(style.lineup(row, 2, 26), (30, y + 30))
    walk = style.big(creatures.sheet_of(entry, "front"), 2)
    panel = Image.new("RGBA", (walk.size[0] + 16, walk.size[1] + 12), (60, 64, 82, 255))
    panel.alpha_composite(walk, (8, 6))
    sheet.alpha_composite(panel, (1100, y + 30))
    style.label(draw, (1100, y + 30 + panel.size[1] + 6), "HIS THREE WALKING FRAMES. THE LAST FIGURE ON THE LEFT IS THE HERO, FOR SIZE.", 11, (210, 212, 226, 255))
    sheet.convert("RGB").save(os.path.join(ROOT, "docs", "design", "style_props.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, draw, path, enlarged in PROPS:
        picture = draw()
        picture.save(os.path.join(OUT, name + ".png"))
        old = today(path, enlarged)
        print("%-22s today %3d x %3d   new %3d x %3d" % (name, old.size[0], old.size[1], picture.size[0], picture.size[1]))
    hatch(0.5).save(os.path.join(OUT, "hatch_small.png"))
    broken_table().save(os.path.join(NEW_OUT, "broken_table.png"))
    for name, draw, section, kind in SECTION_PROPS:
        picture = draw()
        picture.save(os.path.join(NEW_OUT, name + ".png"))
        print("%-22s section %2d  %-12s %3d x %3d" % (name, section, kind, picture.size[0], picture.size[1]))
    review_sheet()
    print("wrote docs/design/style_props.png")


if __name__ == "__main__":
    main()
