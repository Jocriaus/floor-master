"""Gives the original hero a new hair style and takes the goggles off his head,
in every frame of every animation, keeping the rest of the sprite as it is.

    python tools/style/rehair_hero.py options          the review sheet docs/design/hero_hair.png
    python tools/style/rehair_hero.py apply <style>    rewrite assets/player/ with that style

How a frame is changed: everything in the head above the body that is not
the face (hair, goggles, their strap, the outline round them) is cleared.
The face stays: skin, eyes, the pupils and the shading round them. Then the
new hair is drawn in two pieces: the back of it behind the face, the fringe
and the side locks in front. Both are placed from where the face is in that
frame, so the hair bobs with the head when he walks. The hair is coloured
with the hero's own four hair tones, edged in the darkest like the original,
and the face gets its black outline back.

The originals are kept in art/player/original/ the first time "apply" runs.
"""
import os
import shutil
import sys
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PLAYER = os.path.join(ROOT, "assets", "player")
KEEP = os.path.join(ROOT, "art", "player", "original")
FRAME = 64


def rgb(hex_text):
    return (int(hex_text[0:2], 16), int(hex_text[2:4], 16), int(hex_text[4:6], 16), 255)


HAIR = rgb("df7126")
HAIR_LIGHT = rgb("ed8a45")
HAIR_DARK = rgb("d75700")
HAIR_DEEP = rgb("6a2b00")
BLACK = (0, 0, 0, 255)
SKIN = {rgb("f8d0b8")[:3], rgb("d8a078")[:3]}
FACE = SKIN | {rgb("e8e8f8")[:3], rgb("06636b")[:3]}
FACE_SHADE = rgb("784040")[:3]
BODY = {rgb(c)[:3] for c in ("f2f2f2", "9badb7", "bcc8cf", "ac3232", "727272")}

SHEETS = {
    "front": ["idle", "front", "slash_front", "slash_idle"],
    "back": ["idle_up", "back", "slash_back"],
    "left": ["idle_left", "left", "slash_left"],
    "right": ["idle_right", "right", "slash_right"],
}
STYLES = ["mop", "swept", "spiky", "ponytail"]
TITLES = {"mop": "A  Fluffy mop", "swept": "B  Swept fringe", "spiky": "C  Short spikes", "ponytail": "D  Tied back"}


# ---------------------------------------------------------------- the hair, as shapes
def hair_shapes(style, view, cx, top, fx=0):
    """Polygons and ellipses (kind, points) for the hair: (behind the face, in front of it).
    cx: the middle of the face; top: the first row of the face. For the side view
    fx is the front edge of the face (it faces left)."""
    back, front = [], []
    if view == "back":
        # seen from behind the hair is all there is of the head
        if style == "spiky":
            back.append(("ell", (cx - 16, top - 12, cx + 16, top + 9)))
            for dx in (-12, -6, 0, 6, 12):
                back.append(("poly", [(cx + dx - 3, top - 9), (cx + dx + 1, top - 16), (cx + dx + 3, top - 9)]))
        else:
            back.append(("ell", (cx - 17, top - 15, cx + 17, top + 9)))
            back.append(("poly", [(cx - 15, top + 4), (cx - 11, top + 11), (cx - 6, top + 7), (cx, top + 12),
                                  (cx + 6, top + 7), (cx + 11, top + 11), (cx + 15, top + 4)]))
        if style == "mop":
            back.append(("poly", [(cx + 3, top - 13), (cx + 11, top - 20), (cx + 10, top - 10)]))
        if style == "swept":
            back.append(("poly", [(cx - 16, top - 6), (cx - 21, top - 2), (cx - 15, top + 2)]))
        if style == "ponytail":
            back.append(("poly", [(cx - 4, top + 6), (cx + 4, top + 6), (cx + 3, top + 17), (cx, top + 19), (cx - 3, top + 17)]))
        return back, front
    if view == "side":
        # facing left: fx is the face's front edge, the head goes back to the right
        if style == "spiky":
            back.append(("ell", (fx - 2, top - 10, fx + 22, top + 5)))
            back.append(("ell", (fx + 8, top - 8, fx + 24, top + 10)))
            for dx in (2, 8, 14, 20):
                back.append(("poly", [(fx + dx - 3, top - 9), (fx + dx + 2, top - 16), (fx + dx + 3, top - 9)]))
            front.append(("poly", [(fx - 2, top - 2), (fx + 9, top - 2), (fx + 7, top + 2), (fx + 3, top + 1), (fx, top + 3)]))
            return back, front
        back.append(("ell", (fx - 2, top - 12, fx + 22, top + 5)))
        back.append(("ell", (fx + 8, top - 10, fx + 24, top + 11)))
        if style == "mop":
            back.append(("poly", [(fx + 10, top - 10), (fx + 17, top - 17), (fx + 16, top - 8)]))
            front.append(("poly", [(fx - 2, top - 3), (fx + 10, top - 3), (fx + 9, top + 2), (fx + 6, top), (fx + 4, top + 3),
                                   (fx + 1, top + 1), (fx - 1, top + 4)]))
        if style == "swept":
            front.append(("poly", [(fx + 12, top - 6), (fx - 4, top - 1), (fx - 2, top + 5), (fx + 2, top + 2), (fx + 10, top)]))
        if style == "ponytail":
            front.append(("poly", [(fx - 2, top - 3), (fx + 9, top - 3), (fx + 8, top), (fx, top + 1)]))
            back.append(("poly", [(fx + 21, top - 3), (fx + 30, top + 1), (fx + 31, top + 11), (fx + 27, top + 14),
                                  (fx + 26, top + 6), (fx + 21, top + 4)]))
        return back, front
    # the front view
    if style == "spiky":
        back.append(("ell", (cx - 15, top - 12, cx + 15, top + 4)))
        for dx in (-12, -6, 0, 6, 12):
            back.append(("poly", [(cx + dx - 3, top - 9), (cx + dx + 1, top - 16), (cx + dx + 3, top - 9)]))
        front.append(("poly", [(cx - 14, top - 2), (cx + 14, top - 2), (cx + 12, top + 2), (cx + 7, top), (cx + 3, top + 3),
                               (cx - 2, top), (cx - 6, top + 3), (cx - 10, top), (cx - 14, top + 2)]))
        return back, front
    back.append(("ell", (cx - 17, top - 15, cx + 17, top + 6)))
    if style == "mop":
        back.append(("poly", [(cx + 6, top - 13), (cx + 14, top - 19), (cx + 12, top - 10)]))
        front.append(("poly", [(cx - 16, top - 4), (cx + 16, top - 4), (cx + 16, top + 1), (cx + 12, top + 4), (cx + 9, top + 1),
                               (cx + 5, top + 5), (cx + 1, top + 1), (cx - 3, top + 5), (cx - 7, top + 1), (cx - 11, top + 4),
                               (cx - 16, top + 1)]))
        front.append(("poly", [(cx - 17, top), (cx - 16, top + 9), (cx - 12, top + 3)]))           # side locks
        front.append(("poly", [(cx + 17, top), (cx + 16, top + 9), (cx + 12, top + 3)]))
    if style == "swept":
        front.append(("poly", [(cx + 16, top - 6), (cx - 16, top - 2), (cx - 15, top + 6), (cx - 8, top + 3), (cx + 2, top + 1),
                               (cx + 16, top + 1)]))
        front.append(("poly", [(cx + 17, top), (cx + 16, top + 6), (cx + 13, top + 2)]))
    if style == "ponytail":
        front.append(("poly", [(cx - 15, top - 4), (cx + 15, top - 4), (cx + 14, top + 1), (cx + 6, top), (cx, top + 2),
                               (cx - 6, top), (cx - 14, top + 1)]))
        back.append(("poly", [(cx + 14, top - 1), (cx + 20, top + 4), (cx + 19, top + 12), (cx + 16, top + 9), (cx + 15, top + 3)]))
    return back, front


def paint(shapes, size):
    """The hair as a mask, filled with the hero's hair tones: edge in the darkest,
    a dark band at the lower right, a light band at the upper left."""
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    for kind, points in shapes:
        if kind == "ell":
            d.ellipse(points, fill=255)
        else:
            d.polygon(points, fill=255)
    m = mask.load()
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = layer.load()

    def inside(x, y):
        return 0 <= x < size and 0 <= y < size and m[x, y] > 0

    for y in range(size):
        for x in range(size):
            if not inside(x, y):
                continue
            if not (inside(x + 1, y) and inside(x - 1, y) and inside(x, y + 1) and inside(x, y - 1)):
                px[x, y] = HAIR_DARK
            elif not (inside(x + 2, y) and inside(x, y + 2)):
                px[x, y] = HAIR_DARK
            elif not (inside(x - 2, y) and inside(x, y - 2)):
                px[x, y] = HAIR_LIGHT
            else:
                px[x, y] = HAIR
    return layer, mask


def strands(layer, mask, view, cx, top, fx):
    """A few strands of light and shadow, so the hair reads as hair."""
    d = ImageDraw.Draw(layer)
    m = mask.load()
    marks = []
    if view == "front":
        marks = [((cx - 9, top - 11), (cx - 5, top - 6), HAIR_LIGHT), ((cx + 2, top - 12), (cx + 5, top - 7), HAIR_LIGHT),
                 ((cx - 2, top - 7), (cx - 4, top - 3), HAIR_DARK), ((cx + 9, top - 8), (cx + 7, top - 4), HAIR_DARK)]
    elif view == "back":
        marks = [((cx - 10, top - 10), (cx - 6, top - 3), HAIR_LIGHT), ((cx + 1, top - 11), (cx + 3, top - 4), HAIR_LIGHT),
                 ((cx - 4, top), (cx - 2, top + 6), HAIR_DARK), ((cx + 7, top - 2), (cx + 9, top + 5), HAIR_DARK)]
    else:
        marks = [((fx + 3, top - 11), (fx + 8, top - 6), HAIR_LIGHT), ((fx + 13, top - 9), (fx + 17, top - 3), HAIR_DARK),
                 ((fx + 16, top), (fx + 19, top + 6), HAIR_DARK)]
    for a, b, colour in marks:
        line = Image.new("L", layer.size, 0)
        ImageDraw.Draw(line).line([a, b], fill=255)
        lp = line.load()
        for y in range(layer.size[1]):
            for x in range(layer.size[0]):
                if lp[x, y] and m[x, y] and layer.getpixel((x, y)) == HAIR:
                    layer.putpixel((x, y), colour)


# ---------------------------------------------------------------- one frame
def body_top(px):
    for y in range(FRAME):
        for x in range(FRAME):
            if px[x, y][3] and px[x, y][:3] in BODY:
                return y
    return FRAME


def rehair(frame, view, style):
    if view == "right":
        flipped = rehair(frame.transpose(Image.FLIP_LEFT_RIGHT), "left", style)
        return flipped.transpose(Image.FLIP_LEFT_RIGHT)
    out = frame.copy()
    px = out.load()
    limit = body_top(px)
    # keep the face; clear everything else in the head
    keep = {}
    for y in range(limit):
        for x in range(FRAME):
            c = px[x, y]
            if c[3] == 0:
                continue
            rgb3 = c[:3]
            if rgb3 in FACE:
                keep[x, y] = c
            elif rgb3 == FACE_SHADE[:3] or rgb3 == (0, 0, 0):
                near = [px[n] for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if 0 <= n[0] < FRAME and 0 <= n[1] < FRAME]
                if rgb3 == (0, 0, 0) and all(n[3] and (n[:3] in FACE or n[:3] == (0, 0, 0)) for n in near):
                    keep[x, y] = c                               # a pupil: black inside the face
                elif rgb3 == FACE_SHADE[:3] and sum(1 for n in near if n[3] and n[:3] in SKIN) >= 1:
                    keep[x, y] = c                               # shading on the face
    skin = [(x, y) for (x, y), c in keep.items() if c[:3] in SKIN]
    head_pixels = [(x, y) for y in range(limit) for x in range(FRAME) if px[x, y][3]]
    for y in range(limit):
        for x in range(FRAME):
            px[x, y] = keep.get((x, y), (0, 0, 0, 0))
    if view == "back" or not skin:
        xs = [x for x, y in head_pixels]
        ys = [y for x, y in head_pixels]
        cx, top, fx = (min(xs) + max(xs)) / 2, min(ys) + 15, 0
        view = "back"
    else:
        main_skin = [(x, y) for x, y in skin if keep[x, y][:3] == rgb("f8d0b8")[:3]] or skin
        xs = [x for x, y in main_skin]
        ys = [y for x, y in main_skin]
        cx, top, fx = (min(xs) + max(xs)) / 2, min(ys), min(xs)
    behind, in_front = hair_shapes(style, "side" if view == "left" else view, cx, top, fx)
    back_layer, back_mask = paint(behind + in_front, FRAME)
    strands(back_layer, back_mask, "side" if view == "left" else view, cx, top, fx)
    front_layer, front_mask = paint(in_front, FRAME) if in_front else (None, None)
    # the hair behind, the face over it, the fringe over the face
    head = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    head.alpha_composite(back_layer)
    face = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    for (x, y), c in keep.items():
        face.putpixel((x, y), c)
    head.alpha_composite(face)
    if front_layer:
        fm = front_mask.load()
        bl = back_layer.load()
        for y in range(FRAME):
            for x in range(FRAME):
                if fm[x, y]:
                    head.putpixel((x, y), bl[x, y])        # the fringe in the tones of the whole hair
    hp = head.load()
    # the face gets its black outline back where it meets nothing
    for (x, y), c in keep.items():
        for n in ((x + 1, y), (x - 1, y), (x, y - 1)):
            if 0 <= n[0] < FRAME and 0 <= n[1] < limit and hp[n][3] == 0:
                hp[n] = BLACK
    for y in range(limit):
        for x in range(FRAME):
            px[x, y] = hp[x, y]
    return out


def sheet(name, view, style, source=PLAYER):
    image = Image.open(os.path.join(source, "character_sprite_%s.png" % name)).convert("RGBA")
    out = Image.new("RGBA", image.size, (0, 0, 0, 0))
    for i in range(image.size[0] // FRAME):
        frame = image.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))
        out.alpha_composite(rehair(frame, view, style), (i * FRAME, 0))
    return out


# ---------------------------------------------------------------- the review sheet
def options():
    sys.path.insert(0, os.path.dirname(__file__))
    import make_style_proposal as style_rules
    scale = 4
    views = [("idle", "front", 0), ("idle_left", "left", 0), ("idle_right", "right", 0), ("idle_up", "back", 0), ("left", "left", 1), ("front", "front", 1)]
    rows = [("Today", None)] + [(TITLES[s], s) for s in STYLES]
    sheet_image = Image.new("RGBA", (1960, 140 + len(rows) * 250), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet_image)
    gold, note = (232, 184, 72, 255), (210, 212, 226, 255)
    style_rules.label(draw, (30, 20), "FLOOR MASTER   THE HERO: NEW HAIR, NO GOGGLES", 28, gold)
    style_rules.label(draw, (30, 58), "The original hero, his face and eyes and clothes untouched. Only the hair changes, in every frame. Pick one. (4x)", 14)
    y = 100
    for title, style_name in rows:
        style_rules.label(draw, (30, y + 100), title.upper(), 14, gold if style_name else note)
        x = 260
        for name, view, index in views:
            image = Image.open(os.path.join(PLAYER, "character_sprite_%s.png" % name)).convert("RGBA")
            frame = image.crop((index * FRAME, 0, (index + 1) * FRAME, FRAME))
            if style_name:
                frame = rehair(frame, view, style_name)
            crop = frame.crop((8, 6, 56, 60))
            panel = Image.new("RGBA", (crop.size[0] * scale + 12, crop.size[1] * scale + 12), (60, 64, 82, 255))
            panel.alpha_composite(crop.resize((crop.size[0] * scale, crop.size[1] * scale), Image.NEAREST), (6, 6))
            sheet_image.alpha_composite(panel, (x, y))
            x += panel.size[0] + 10
        y += 250
    sheet_image.convert("RGB").save(os.path.join(ROOT, "docs", "design", "hero_hair.png"))
    print("wrote docs/design/hero_hair.png")


def apply(style_name):
    os.makedirs(KEEP, exist_ok=True)
    for view, names in SHEETS.items():
        for name in names:
            original = os.path.join(KEEP, "character_sprite_%s.png" % name)
            if not os.path.exists(original):
                shutil.copy(os.path.join(PLAYER, "character_sprite_%s.png" % name), original)
            sheet(name, view, style_name, KEEP).save(os.path.join(PLAYER, "character_sprite_%s.png" % name))
            print("rewrote", name)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "apply":
        apply(sys.argv[2])
    else:
        options()
