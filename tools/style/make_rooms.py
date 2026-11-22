"""Draws the room floors and walls in the new art style, for review.

    python tools/style/make_rooms.py

Writes assets/rooms_new/room_1.png to room_3.png (the three floor patterns a
room may get, in place of the three classic room pictures) and
front_walls.png (the side and bottom walls, which are drawn in front of
everyone). The game shows them when the art style is "New"
(autoload/art_style.gd, ROOM_PICTURES).

The layout is the classic one, to the pixel, because the colliders, the door
gaps and the door patches depend on it:
    a wall top 16 pixels wide all round (20 at the bottom),
    the back wall's face from y 16 to 55,
    floor from y 56 to 339, in tiles of 32 starting at x 16.
The rooms keep to mid greys: the sections of the dungeon recolour them by
brightness alone (dungeon/room_theme.gdshader), so brightness is what has to
carry the drawing. Following the style, the floor is quiet and low in
contrast and nothing on it has a black line.
"""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "rooms_new")
W, H = 640, 360
RIM = 16                   # the wall top on the left, the right and at the top
BOTTOM = 340               # where the bottom wall begins
FACE_END = 56              # the back wall's face runs from RIM to here
TILE = 32


def rgb(hex_text):
    return (int(hex_text[0:2], 16), int(hex_text[2:4], 16), int(hex_text[4:6], 16), 255)


CAP = rgb("8c91a2")         # the top of the walls, seen from above
CAP_LIGHT = rgb("a6abbb")
CAP_DARK = rgb("6e7384")
FACE = rgb("525667")        # the back wall's face
FACE_LIGHT = rgb("62667a")
MORTAR = rgb("3e4150")
EDGE = rgb("26272f")        # the edge of the wall: the one near-black line of a room
FLOOR = [rgb("5a5e6e"), rgb("575b6b"), rgb("5d6172")]      # three tile tones, barely apart
JOINT = rgb("4b4f5d")
JOINT_LIGHT = rgb("666a7b")
WEAR = rgb("515564")
CRACK = rgb("474a58")


def shade_band(image, top, height, strength):
    """Darkens rows of floor right under the back wall: it casts a shadow."""
    px = image.load()
    for y in range(top, top + height):
        amount = strength * (1.0 - (y - top) / height)
        for x in range(RIM, W - RIM):
            r, g, b, a = px[x, y]
            px[x, y] = (int(r * (1 - amount)), int(g * (1 - amount)), int(b * (1 - amount)), a)


def tiles(d, pick, pattern):
    """The floor. "plain": square tiles. "worn": the same, some chipped and
    patched. "flags": long flagstones laid like bricks."""
    if pattern == "flags":
        row = 0
        for y in range(FACE_END, BOTTOM, TILE):
            shift = TILE if row % 2 else 0
            for x in range(RIM - shift, W - RIM, TILE * 2):
                stone(d, max(x, RIM), y, min(x + TILE * 2, W - RIM), min(y + TILE, BOTTOM), pick)
            row += 1
        return
    for y in range(FACE_END, BOTTOM, TILE):
        for x in range(RIM, W - RIM, TILE):
            stone(d, x, y, x + TILE, min(y + TILE, BOTTOM), pick)
            if pattern == "worn" and pick.random() < 0.18:
                # a chipped corner, or a darker patched tile
                if pick.random() < 0.5:
                    cx, cy = x + pick.choice((2, TILE - 9)), y + pick.choice((2, TILE - 9))
                    d.polygon([(cx, cy), (cx + 7, cy), (cx, cy + 7)], fill=WEAR)
                else:
                    d.rectangle((x + 1, y + 1, x + TILE - 2, min(y + TILE, BOTTOM) - 2), fill=WEAR)


def stone(d, x0, y0, x1, y1, pick):
    """One tile: a flat tone, a lit top left edge, a joint at the bottom right, a few marks."""
    d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=pick.choice(FLOOR))
    d.line((x0, y0, x1 - 2, y0), fill=JOINT_LIGHT)
    d.line((x0, y0, x0, y1 - 2), fill=JOINT_LIGHT)
    d.line((x0, y1 - 1, x1 - 1, y1 - 1), fill=JOINT)
    d.line((x1 - 1, y0, x1 - 1, y1 - 1), fill=JOINT)
    for i in range(pick.randrange(1, 4)):                # specks of grit
        sx, sy = pick.randrange(x0 + 3, x1 - 4), pick.randrange(y0 + 3, y1 - 4)
        d.point((sx, sy), fill=JOINT)
    if pick.random() < 0.12:                             # now and then a crack
        sx, sy = pick.randrange(x0 + 4, x1 - 12), pick.randrange(y0 + 4, y1 - 12)
        d.line((sx, sy, sx + 4, sy + 5), fill=CRACK)
        d.line((sx + 4, sy + 5, sx + 3, sy + 10), fill=CRACK)


def back_wall(d, pick):
    """The face of the back wall: five rows of bricks under the wall top."""
    d.rectangle((RIM, RIM, W - RIM - 1, FACE_END - 1), fill=FACE)
    for row in range(5):
        y = RIM + row * 8
        d.line((RIM, y, W - RIM - 1, y), fill=FACE_LIGHT)
        d.line((RIM, y + 7, W - RIM - 1, y + 7), fill=MORTAR)
        offset = 0 if row % 2 == 0 else 12
        for x in range(RIM + offset, W - RIM, 24):
            d.line((x, y, x, y + 7), fill=MORTAR)
            if pick.random() < 0.08:                     # a darker brick here and there
                d.rectangle((x + 1, y + 1, min(x + 23, W - RIM - 1), y + 6), fill=MORTAR)
    d.line((RIM, FACE_END - 1, W - RIM - 1, FACE_END - 1), fill=EDGE)     # where the wall meets the floor


def wall_tops(d):
    """The top of the walls all round, seen from above: large blocks, lit from the upper left."""
    d.rectangle((0, 0, W - 1, RIM - 1), fill=CAP)
    d.rectangle((0, 0, RIM - 1, H - 1), fill=CAP)
    d.rectangle((W - RIM, 0, W - 1, H - 1), fill=CAP)
    d.rectangle((0, BOTTOM, W - 1, H - 1), fill=CAP)
    for x in range(0, W, 32):                            # blocks along the top and the bottom
        for y0, y1 in ((0, RIM - 1), (BOTTOM, H - 1)):
            d.line((x, y0, x, y1), fill=CAP_DARK)
            d.line((x + 1, y0, x + 1, y1), fill=CAP_LIGHT)
    for y in range(0, H, 32):                            # and down the sides
        for x0, x1 in ((0, RIM - 1), (W - RIM, W - 1)):
            d.line((x0, y, x1, y), fill=CAP_DARK)
            d.line((x0, y + 1, x1, y + 1), fill=CAP_LIGHT)
    d.line((0, 0, W - 1, 0), fill=CAP_LIGHT)
    d.line((0, 0, 0, H - 1), fill=CAP_LIGHT)
    # the inner edges: a dark line where the wall top drops to the floor or the face
    d.line((RIM - 1, RIM, RIM - 1, BOTTOM), fill=EDGE)
    d.line((W - RIM, RIM, W - RIM, BOTTOM), fill=EDGE)
    d.line((RIM - 1, RIM - 1, W - RIM, RIM - 1), fill=EDGE)
    d.line((RIM - 1, BOTTOM, W - RIM, BOTTOM), fill=EDGE)


def room(pattern, seed):
    pick = random.Random(seed)
    image = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(image)
    tiles(d, pick, pattern)
    shade_band(image, FACE_END, 10, 0.28)
    d = ImageDraw.Draw(image)
    back_wall(d, pick)
    wall_tops(d)
    return image


def front_walls(background):
    """The walls drawn in front of everyone: the sides and the bottom, cut out of a room picture."""
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for box in ((0, RIM, RIM, H), (W - RIM, RIM, W, H), (0, BOTTOM, W, H)):
        image.paste(background.crop(box), box[:2])
    return image


def main():
    os.makedirs(OUT, exist_ok=True)
    rooms = [room("plain", 1), room("worn", 2), room("flags", 3)]
    for i, picture in enumerate(rooms):
        picture.save(os.path.join(OUT, "room_%d.png" % (i + 1)))
    front_walls(rooms[0]).save(os.path.join(OUT, "front_walls.png"))
    print("wrote assets/rooms_new: room_1.png, room_2.png, room_3.png, front_walls.png")


if __name__ == "__main__":
    main()
