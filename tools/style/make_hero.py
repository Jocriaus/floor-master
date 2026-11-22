"""Draws the hero in the new art style: every animation, as whole frames and
as the three layers (head, body, feet) the game shows them in.

    python tools/style/make_hero.py [--shots <folder with the preview pictures>]

Writes, into docs/design/hero/:
    character_sprite_<sheet>.png            the whole hero, a row of 64 x 64 frames
    parts/character_sprite_<sheet>_<part>.png   the same rows, one layer each
with the sheet names and frame counts of assets/player/, so the animations
the game builds from them (tools/build_player_frames.gd, split_player_parts.py)
fit without change. Also writes the review sheet docs/design/style_hero.png.

How a frame is made: each layer is drawn as flat shapes on its own canvas,
shaded by the style's rule (make_style_proposal.toon), and given its details.
The layers are laid over each other (feet, body, head), the black outline is
drawn round the whole hero, and each outline pixel is given to the layer it
touches. So the three layers put back together are exactly the whole hero,
and a body or feet piece of gear can dye its layer without touching the rest.

The hero keeps the frame of the classic sprite: 64 x 64, the feet on row 57,
the top of the hair where a hat sits (items/gear.gd HAT_OFFSET). He is drawn
on the same grid as the Floor Master, his dark copy.
"""
import os
import sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import make_style_proposal as style
from make_style_proposal import BASE, BLACK, INK, rgb
from make_enemies import Pen, dark, lit, material

ROOT = style.ROOT
OUT = os.path.join(ROOT, "docs", "design", "hero")
# with --shots <folder>, the review sheet also shows the pictures of tests/hero_preview_shot.tscn
SHOTS = sys.argv[sys.argv.index("--shots") + 1] if "--shots" in sys.argv else None
SIZE = 64
PARTS = ("feet", "body", "head")          # drawn in this order

material("eye", "0e6e78", "06454c", "3ca8b4")
material("shorts", "6e7488", "4c5164", "8e94a8")
material("vest", "9badb7", "72848f", "bcc8cf")      # the hero's own grey-blue
material("lens", "b8c4cc", "8c98a0", "e8f0f4")

# sheet name: (animation pose, direction, number of frames)
SHEETS = {
    "idle": ("idle", "front", 5), "idle_up": ("idle", "back", 4), "idle_left": ("idle", "left", 4), "idle_right": ("idle", "right", 4),
    "front": ("walk", "front", 4), "back": ("walk", "back", 4), "left": ("walk", "left", 4), "right": ("walk", "right", 4),
    "slash_front": ("slash", "front", 6), "slash_back": ("slash", "back", 6), "slash_left": ("slash", "left", 6),
    "slash_right": ("slash", "right", 6), "slash_idle": ("cast", "front", 5),
}


# ---------------------------------------------------------------- one pose
def pose_numbers(pose, frame):
    """How the frame moves the hero: upper body sink, which foot is forward, where the hands are."""
    sink, step, reach = 0, 0, 0
    if pose == "idle":
        sink = (0, 1, 1, 0, 0)[frame % 5] if frame < 5 else 0
    elif pose == "walk":
        step = (0, 1, 0, -1)[frame]                       # 1: the left foot forward, -1: the right
        sink = (0, 1, 0, 1)[frame]
    elif pose == "slash":
        reach = (-2, -2, 2, 2, 1, 0)[frame]               # arm back, then forward, then home
        sink = (0, 0, 1, 1, 0, 0)[frame]
        step = (0, 0, 1, 1, 0, 0)[frame]
    elif pose == "cast":
        reach = (-3, -3, -3, 1, 0)[frame]                 # both hands up, then down
        sink = (0, 0, 0, 1, 0)[frame]
    return sink, step, reach


# The hero is laid out on the same base grid as the Floor Master
# (make_enemies.floor_master), who is his dark copy: hair from row 0 with
# spikes above it, the face from row 9, the body from 25, shoes ending on 41.
# OX and OY put that grid in the 64 x 64 frame with the feet on row 57.
OX, OY = 14, 16


def pens():
    return tuple(Pen(SIZE, SIZE, 1.0, OX, OY) for _ in PARTS)


def hair(head, s, back=False, side=False):
    """The wild orange hair, with the tuft at the top right."""
    if side:
        head.ell(4, s, 31, 19 + s, BASE["hair"])
        spikes = ([(9, 3), (7, -4), (14, 1)], [(16, 1), (20, -5), (23, 2)], [(24, 3), (31, -5), (29, 8)],
                  [(29, 9), (35, 12), (30, 15)], [(27, 15), (33, 20), (26, 21)])
    else:
        head.ell(3, s, 32, 19 + s, BASE["hair"])
        spikes = ([(6, 5), (2, -2), (11, 2)], [(13, 2), (15, -4), (20, 1)], [(23, 2), (31, -5), (28, 7)],
                  [(2, 9), (-2, 14), (4, 16)], [(33, 9), (37, 14), (31, 16)])
    for spike in spikes:
        head.poly([(x, y + s) for x, y in spike], BASE["hair"])
    if back:
        head.ell(4, 8 + s, 31, 24 + s, BASE["hair"])        # seen from behind the hair covers the head


def draw_front(back, pose, frame):
    """The hero seen from the front (or, with back=True, from behind)."""
    sink, step, reach = pose_numbers(pose, frame)
    feet, body, head = pens()
    s = sink

    # feet: two shoes; the stepping one is lifted by two rows
    feet.rect(11, 38 - (2 if step > 0 else 0), 17, 41 - (2 if step > 0 else 0), BASE["leather"])
    feet.rect(18, 38 - (2 if step < 0 else 0), 24, 41 - (2 if step < 0 else 0), BASE["leather"])

    # body: the arms first, then the shirt over them
    raise_left = 6 if pose == "cast" and reach < 0 else 0
    raise_right = 6 if (pose in ("cast", "slash") and reach < 0) else 0
    swing_left = (0, -1, 0, 1)[frame] if pose == "walk" else 0
    strike = 3 if (pose == "slash" and reach > 0) else 0
    body.ell(5, 23 + s, 13, 30 + s, BASE["white"])                               # shoulders
    body.ell(22, 23 + s, 30, 30 + s, BASE["white"])
    body.rect(6, 28 + s - raise_left + swing_left, 9, 33 + s - raise_left + swing_left, BASE["white"])
    body.rect(26, 28 + s - raise_right - swing_left + strike, 29, 33 + s - raise_right - swing_left + strike, BASE["white"])
    body.rect(6, 33 + s - raise_left + swing_left, 9, 35 + s - raise_left + swing_left, BASE["skin"])     # hands
    body.rect(26 - (2 if strike else 0), 33 + s - raise_right - swing_left + strike,
              29 - (2 if strike else 0), 35 + s - raise_right - swing_left + strike, BASE["skin"])
    body.rect(10, 25 + s, 25, 35, BASE["white"])                                 # the shirt
    if not back:
        body.rect(12, 28 + s, 23, 35, BASE["vest"])                              # the vest, open at the front
    else:
        body.rect(11, 27 + s, 24, 35, BASE["vest"])
    body.rect(11, 35, 24, 37, BASE["shorts"])

    # head: the hair, then the face in front of it
    hair(head, s, back=back)
    if not back:
        head.ell(8, 9 + s, 27, 25 + s, BASE["skin"])

    toned = {part: style.toon(pen.image, 2 if part == "head" else 1) for part, pen in zip(PARTS, (feet, body, head))}
    d_body, d_head = body.on(toned["body"]), head.on(toned["head"])

    d_body.rect(12, 25 + s, 23, 26 + s, BASE["red"])                             # the scarf
    if back:
        d_body.rect(16, 27 + s, 18, 31 + s, BASE["red"])                         # its ends down the back
        d_body.rect(18, 27 + s, 18, 31 + s, dark("red"))
        d_body.line(17.5, 32 + s, 17.5, 35, dark("vest"))
    else:
        d_body.rect(16, 26 + s, 19, 28 + s, BASE["red"])                         # the knot
        d_body.rect(19, 27 + s, 19, 28 + s, dark("red"))
        d_body.line(17.5, 29 + s, 17.5, 35, dark("vest"))                        # the vest's opening
        d_body.rect(12, 27 + s, 12, 34, lit("vest"))
    d_body.line(11, 37.4, 24, 37.4, dark("shorts"))

    if back:
        d_head.rect(3, 7 + s, 32, 8 + s, dark("leather"))                        # the goggles' strap round the back
        d_head.line(9, 3 + s, 13, 8 + s, lit("hair"))
        d_head.line(20, 4 + s, 24, 9 + s, lit("hair"))
        d_head.line(12, 13 + s, 16, 18 + s, dark("hair"))
        d_head.line(22, 13 + s, 25, 18 + s, dark("hair"))
    else:
        d_head.rect(3, 7 + s, 32, 8 + s, dark("leather"))                        # the strap across the hair
        for x0 in (9, 19):                                                       # the goggles, pushed up
            d_head.ell(x0, 4 + s, x0 + 7, 10 + s, INK)
            d_head.ell(x0 + 1, 5 + s, x0 + 6, 9 + s, BASE["lens"])
            d_head.rect(x0 + 2, 6 + s, x0 + 3, 6 + s, lit("lens"))
        d_head.rect(16, 6 + s, 18, 7 + s, INK)
        for x in (9, 14, 19, 24):                                                # the fringe over the forehead
            d_head.poly([(x, 10 + s), (x + 5, 10 + s), (x + 2.5, 13.5 + s)], BASE["hair"])
            d_head.line(x + 2.5, 11 + s, x + 2.5, 13 + s, dark("hair"))
        for x0 in (11, 21):                                                      # the eyes
            d_head.rect(x0, 15 + s, x0 + 3, 18 + s, BLACK)
            d_head.rect(x0 + 1, 15 + s, x0 + 3, 17 + s, BASE["eye"])
            d_head.rect(x0 + 1, 15 + s, x0 + 1, 15 + s, rgb("ffffff"))
        d_head.rect(16, 21 + s, 19, 21 + s, dark("skin"))                         # the mouth
        d_head.rect(9, 19 + s, 10, 19 + s, rgb("f4a8a0"))                         # cheeks
        d_head.rect(25, 19 + s, 26, 19 + s, rgb("f4a8a0"))
    return toned


def draw_side(pose, frame):
    """The hero seen from the left. The right is the mirror image."""
    sink, step, reach = pose_numbers(pose, frame)
    feet, body, head = pens()
    s = sink
    stride = (0, 2, 0, -2)[frame] if pose == "walk" else (1 if step else 0)

    feet.rect(11 - stride, 38, 17 - stride, 41, BASE["leather"])                 # the far foot
    feet.rect(17 + stride, 38, 23 + stride, 41, BASE["leather"])                 # the near foot

    body.rect(13, 25 + s, 23, 35, BASE["white"])
    body.rect(16, 27 + s, 23, 35, BASE["vest"])
    body.rect(13, 35, 23, 37, BASE["shorts"])
    swing = (0, -3, 0, 3)[frame] if pose == "walk" else (-4 if reach < 0 else (-6 if reach > 0 else 0))
    lift = 6 if reach < 0 else 0
    body.ell(14, 23 + s, 22, 30 + s, BASE["white"])                              # the near shoulder
    body.rect(16 + swing, 28 + s - lift, 19 + swing, 33 + s - lift, BASE["white"])
    body.rect(16 + swing, 33 + s - lift, 19 + swing, 35 + s - lift, BASE["skin"])

    hair(head, s, side=True)
    head.ell(11, 1 + s, 31, 22 + s, BASE["hair"])                                # the back of the head
    head.ell(2, 9 + s, 17, 24 + s, BASE["skin"])                                 # the face, turned left

    toned = {part: style.toon(pen.image, 2 if part == "head" else 1) for part, pen in zip(PARTS, (feet, body, head))}
    d_body, d_head = body.on(toned["body"]), head.on(toned["head"])
    d_body.rect(10, 25 + s, 18, 26 + s, BASE["red"])                             # the scarf, its ends flying back
    d_body.rect(22, 26 + s, 25, 28 + s, BASE["red"])
    d_body.line(15.5 + swing, 28 + s - lift, 15.5 + swing, 34 + s - lift, BLACK)  # the arm's edge
    d_body.line(13, 37.4, 23, 37.4, dark("shorts"))
    d_head.rect(10, 7 + s, 31, 8 + s, dark("leather"))                           # the strap
    d_head.ell(4, 4 + s, 11, 10 + s, INK)                                        # one lens shows from the side
    d_head.ell(5, 5 + s, 10, 9 + s, BASE["lens"])
    d_head.rect(6, 6 + s, 7, 6 + s, lit("lens"))
    for x in (4, 9):                                                             # the fringe
        d_head.poly([(x, 10 + s), (x + 5, 10 + s), (x + 2.5, 13.5 + s)], BASE["hair"])
    d_head.rect(6, 15 + s, 9, 18 + s, BLACK)                                     # the eye
    d_head.rect(6, 15 + s, 8, 17 + s, BASE["eye"])
    d_head.rect(6, 15 + s, 6, 15 + s, rgb("ffffff"))
    d_head.rect(4, 21 + s, 6, 21 + s, dark("skin"))                              # the mouth
    d_head.rect(10, 19 + s, 11, 19 + s, rgb("f4a8a0"))
    d_head.rect(14, 15 + s, 15, 18 + s, dark("skin"))                            # the ear
    return toned


# ---------------------------------------------------------------- layers, outline, split
def assemble(toned):
    """Lays the layers over each other, outlines the whole hero, and splits the result back into layers."""
    whole = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    owner = {}
    for part in PARTS:
        layer = toned[part]
        whole.alpha_composite(layer)
        px = layer.load()
        for y in range(SIZE):
            for x in range(SIZE):
                if px[x, y][3] > 0:
                    owner[x, y] = part                    # the last layer drawn there owns it
    px = whole.load()
    for (x, y) in list(owner):
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < SIZE and 0 <= ny < SIZE and (nx, ny) not in owner:
                px[nx, ny] = BLACK
    # give each outline pixel to the layer it touches, the highest one first
    rank = {part: i for i, part in enumerate(PARTS)}
    for y in range(SIZE):
        for x in range(SIZE):
            if px[x, y][3] > 0 and (x, y) not in owner:
                near = [owner[n] for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if n in owner]
                owner[x, y] = max(near, key=lambda part: rank[part])
    layers = {part: Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0)) for part in PARTS}
    for (x, y), part in owner.items():
        layers[part].putpixel((x, y), px[x, y])
    return whole, layers


def frame(pose, direction, index):
    if direction == "left":
        toned = draw_side(pose, index)
    elif direction == "right":
        whole, layers = frame(pose, "left", index)
        return whole.transpose(Image.FLIP_LEFT_RIGHT), {p: l.transpose(Image.FLIP_LEFT_RIGHT) for p, l in layers.items()}
    else:
        toned = draw_front(direction == "back", pose, index)
    return assemble(toned)


def sheets():
    """Every sheet: (whole row, {part: row})."""
    made = {}
    for name, (pose, direction, count) in SHEETS.items():
        whole_row = Image.new("RGBA", (SIZE * count, SIZE), (0, 0, 0, 0))
        part_rows = {p: Image.new("RGBA", (SIZE * count, SIZE), (0, 0, 0, 0)) for p in PARTS}
        for i in range(count):
            whole, layers = frame(pose, direction, i)
            whole_row.alpha_composite(whole, (i * SIZE, 0))
            for p in PARTS:
                part_rows[p].alpha_composite(layers[p], (i * SIZE, 0))
        made[name] = (whole_row, part_rows)
    return made


# ---------------------------------------------------------------- review sheet
def review(made):
    scale = 2
    rows = ["idle", "front", "back", "left", "right", "slash_front", "slash_left", "slash_idle"]
    gold, note = (232, 184, 72, 255), (200, 200, 214, 255)
    sheet = Image.new("RGBA", (1960, 2420 if SHOTS else 2040), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet)
    style.label(draw, (30, 20), "FLOOR MASTER   NEW STYLE: THE HERO", 28, gold)
    style.label(draw, (30, 58), "For approval. The game does not use these pictures yet. Same frame size, frame counts and layout as today, so gear, hats and weapons fit as they do.", 14)
    style.label(draw, (30, 96), "1   EVERY ANIMATION: TODAY ON THE LEFT, NEW ON THE RIGHT   (2x)", 18)
    y = 130
    for name in rows:
        old = Image.open(os.path.join(ROOT, "assets", "player", "character_sprite_%s.png" % name)).convert("RGBA")
        new = made[name][0]
        style.label(draw, (30, y + 60), name.upper().replace("_", " "), 12, note)
        for column, picture in enumerate((old, new)):
            crop = picture.crop((0, 4, picture.size[0], 60))
            big = style.big(crop, scale)
            panel = Image.new("RGBA", (big.size[0] + 12, big.size[1] + 12), (60, 64, 82, 255))
            panel.alpha_composite(big, (6, 6))
            sheet.alpha_composite(panel, (180 + column * 870, y))
        y += 56 * scale + 30
    style.label(draw, (30, y + 10), "2   THE THREE LAYERS OF A FRAME (HEAD, BODY, FEET), WHICH GEAR DYES AND HATS SIT ON   (4x)", 18)
    whole, layers = frame("idle", "front", 0)
    tints = {"head": (255, 110, 110, 255), "body": (110, 230, 110, 255), "feet": (110, 150, 255, 255)}
    x = 30
    for picture in [whole] + [layers[p] for p in ("head", "body", "feet")]:
        big = style.big(picture.crop((8, 8, 56, 60)), 4)
        panel = Image.new("RGBA", (big.size[0] + 12, big.size[1] + 12), (60, 64, 82, 255))
        panel.alpha_composite(big, (6, 6))
        sheet.alpha_composite(panel, (x, y + 44))
        x += panel.size[0] + 16
    masks = Image.new("RGBA", (48, 52), (0, 0, 0, 0))
    for part in PARTS:
        solid = Image.new("RGBA", (48, 52), tints[part])
        masks.paste(solid, (0, 0), layers[part].crop((8, 8, 56, 60)))
    big = style.big(masks, 4)
    panel = Image.new("RGBA", (big.size[0] + 12, big.size[1] + 12), (60, 64, 82, 255))
    panel.alpha_composite(big, (6, 6))
    sheet.alpha_composite(panel, (x, y + 44))
    style.label(draw, (x + panel.size[0] + 20, y + 60), "Laid over each other, the three layers are", 12, note)
    style.label(draw, (x + panel.size[0] + 20, y + 78), "exactly the whole hero: every pixel in one.", 12, note)
    if SHOTS:
        top = y + 300
        style.label(draw, (30, top), "3   IN THE GAME: A FIGHT ROOM, WITH A HAT AND DYED CLOTHES AND BOOTS (4x), AND THE HERO PAGE", 18)
        room = Image.open(os.path.join(SHOTS, "hp_room.png")).convert("RGBA")
        gear = Image.open(os.path.join(SHOTS, "hp_gear.png")).convert("RGBA")
        page = Image.open(os.path.join(SHOTS, "hp_page.png")).convert("RGBA")
        sheet.alpha_composite(room.crop((280, 210, 360, 290)).resize((320, 320), Image.NEAREST), (30, top + 34))
        sheet.alpha_composite(gear.crop((280, 210, 360, 290)).resize((320, 320), Image.NEAREST), (370, top + 34))
        sheet.alpha_composite(page.crop((40, 10, 600, 350)), (720, top + 34))
        sheet = sheet.crop((0, 0, sheet.size[0], top + 34 + 360))
    else:
        sheet = sheet.crop((0, 0, sheet.size[0], y + 280))
    sheet.convert("RGB").save(os.path.join(ROOT, "docs", "design", "style_hero.png"))


def main():
    made = sheets()
    os.makedirs(os.path.join(OUT, "parts"), exist_ok=True)
    for name, (whole_row, part_rows) in made.items():
        whole_row.save(os.path.join(OUT, "character_sprite_%s.png" % name))
        for part, row in part_rows.items():
            row.save(os.path.join(OUT, "parts", "character_sprite_%s_%s.png" % (name, part)))
    review(made)
    print("wrote %d sheets to %s, and docs/design/style_hero.png" % (len(made), OUT))


if __name__ == "__main__":
    main()
