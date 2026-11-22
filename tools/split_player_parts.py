"""Cuts the hero's sprite sheets into three layers: head, body and feet.

    python tools/split_player_parts.py

For every assets/player/character_sprite_<name>.png it writes
assets/player/parts/character_sprite_<name>_head.png, _body.png and _feet.png,
each the same size as the original with only that part's pixels. Laid over
each other the three give the original picture back exactly. The game shows
them as three sprites, so gear can recolour one part and an artist can redraw
one part without touching the others.

How a pixel is given to a part: hair colours are always head; the shirt and
scarf colours are always body, and the first row they appear on is where the
body starts; shoe colours below that are feet; skin and the neutral greys go
by height (face and goggles above the body line, hands below it). Outline
pixels join whichever part they touch most closely.

It also writes the three SpriteFrames files the game loads, by copying
actors/player/player_frames.tres with the pictures swapped."""
import glob
import os
import re
from collections import deque
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SHEETS = os.path.join(ROOT, "assets", "player")
OUT = os.path.join(SHEETS, "parts")
FRAMES = os.path.join(ROOT, "actors", "player")
FRAME = 64
PARTS = ("head", "body", "feet")

HAIR = {(223, 113, 38), (215, 87, 0), (237, 138, 69), (106, 43, 0)}
SHIRT = {(155, 173, 183), (188, 200, 207), (172, 50, 50)}
SHOES = {(143, 86, 59), (101, 63, 47), (65, 46, 42), (79, 59, 55)}
OUTLINE = {(0, 0, 0), (28, 28, 28), (120, 64, 64)}


def classify(frame):
    """Returns {(x, y): part index} for every painted pixel of one frame."""
    px = frame.load()
    painted = [(x, y) for y in range(FRAME) for x in range(FRAME) if px[x, y][3] > 0]
    shirt_rows = [y for x, y in painted if px[x, y][:3] in SHIRT]
    body_top = min(shirt_rows) if shirt_rows else FRAME
    part = {}
    for x, y in painted:
        colour = px[x, y][:3]
        if colour in OUTLINE:
            continue
        if colour in HAIR:
            part[x, y] = 0
        elif colour in SHIRT:
            part[x, y] = 1
        elif colour in SHOES and y >= body_top + 3:
            part[x, y] = 2
        else:
            part[x, y] = 0 if y < body_top else 1
    # outlines: spread the parts outwards through the outline pixels
    queue = deque(part.keys())
    todo = {p for p in painted if p not in part}
    while queue and todo:
        x, y = queue.popleft()
        for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if near in todo:
                todo.discard(near)
                part[near] = part[x, y]
                queue.append(near)
    for p in todo:                      # a frame of nothing but outline: by height
        part[p] = 0 if p[1] < body_top else 1
    return part


def split(path):
    sheet = Image.open(path).convert("RGBA")
    layers = [Image.new("RGBA", sheet.size, (0, 0, 0, 0)) for _ in PARTS]
    for i in range(sheet.size[0] // FRAME):
        frame = sheet.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))
        for (x, y), index in classify(frame).items():
            layers[index].putpixel((i * FRAME + x, y), frame.getpixel((x, y)))
    name = os.path.splitext(os.path.basename(path))[0]
    for part, layer in zip(PARTS, layers):
        layer.save(os.path.join(OUT, "%s_%s.png" % (name, part)))
    return name


def write_frames(part):
    text = open(os.path.join(FRAMES, "player_frames.tres"), encoding="utf-8").read()
    text = re.sub(r' uid="uid://[a-z0-9]+"', "", text)
    text = re.sub(r'res://assets/player/(character_sprite_\w+)\.png',
                  lambda m: "res://assets/player/parts/%s_%s.png" % (m.group(1), part), text)
    with open(os.path.join(FRAMES, "player_frames_%s.tres" % part), "w", encoding="utf-8", newline="\n") as out:
        out.write(text)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for sheet_path in sorted(glob.glob(os.path.join(SHEETS, "character_sprite_*.png"))):
        print("split", split(sheet_path))
    for part_name in PARTS:
        write_frames(part_name)
        print("wrote player_frames_%s.tres" % part_name)
