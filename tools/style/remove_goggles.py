"""Takes the goggles off the hero's head, in every frame of every animation,
and fills where they were with his own hair. Nothing else of the sprite changes.

    python tools/style/remove_goggles.py preview      docs/design/hero_no_goggles.png, to look at first
    python tools/style/remove_goggles.py apply        rewrites assets/player/character_sprite_*.png

After "apply", run tools/split_player_parts.py so the head, body and feet
layers the game shows are cut again from the new sheets. The sheets as they
were are kept in art/player/original/ the first time "apply" runs.

What counts as goggles: the four greys of the lenses and rims and the brown
of the strap, anywhere in the head (above the first row of the shirt). From
the side the strap is drawn in the face's dark brown as it runs back over
the hair; those pixels go too, but not the same brown round the face and
the ear, which always touches skin.

How the hole is filled: each pixel takes the hair colour just above it, so
the strands of the hair simply carry on down, and a light strand stops after
two rows. A pixel at the edge of the head gets the hair's dark edge colour.
"""
import os
import shutil
import sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PLAYER = os.path.join(ROOT, "assets", "player")
KEEP = os.path.join(ROOT, "art", "player", "original")
FRAME = 64


def rgb(hex_text):
    return (int(hex_text[0:2], 16), int(hex_text[2:4], 16), int(hex_text[4:6], 16))


HAIR, HAIR_LIGHT, HAIR_DARK, HAIR_DEEP = rgb("df7126"), rgb("ed8a45"), rgb("d75700"), rgb("6a2b00")
HAIR_ALL = {HAIR, HAIR_LIGHT, HAIR_DARK, HAIR_DEEP}
GOGGLES = {rgb("b0b0b0"), rgb("d3d3d3"), rgb("8d8d8d"), rgb("1c1c1c"), rgb("653f2f")}
STRAP_OR_FACE = rgb("784040")
SKIN = {rgb("f8d0b8"), rgb("d8a078")}
BODY = {rgb(c) for c in ("f2f2f2", "9badb7", "bcc8cf", "ac3232", "727272")}


def body_top(px):
    for y in range(FRAME):
        for x in range(FRAME):
            if px[x, y][3] and px[x, y][:3] in BODY:
                return y
    return FRAME


def clean(frame):
    out = frame.copy()
    px = out.load()
    limit = body_top(px)

    def colour(x, y):
        if 0 <= x < FRAME and 0 <= y < FRAME and px[x, y][3]:
            return px[x, y][:3]
        return None

    def near(x, y):
        return [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]

    gone = {(x, y) for y in range(limit) for x in range(FRAME) if colour(x, y) in GOGGLES}
    # the strap from the side: the face's brown, over hair, touching no skin
    changed = True
    while changed:
        changed = False
        for y in range(limit):
            for x in range(FRAME):
                if (x, y) in gone or colour(x, y) != STRAP_OR_FACE:
                    continue
                around = [colour(*n) for n in near(x, y)]
                if any(c in SKIN for c in around):
                    continue
                hairy = sum(1 for n, c in zip(near(x, y), around) if c in HAIR_ALL or n in gone)
                if hairy >= 2:
                    gone.add((x, y))
                    changed = True
    # fill, from the top down, with the hair above
    for y in range(limit):
        for x in range(FRAME):
            if (x, y) not in gone:
                continue
            at_edge = any(colour(*n) is None for n in near(x, y))
            above = colour(x, y - 1)
            if at_edge:
                fill = HAIR_DARK
            elif above in HAIR_ALL and (x, y - 1) not in gone:
                fill = above if above != HAIR_DEEP else HAIR_DARK
            elif above in HAIR_ALL:
                # carried down from an earlier fill; a light strand stops after two rows
                run = 1
                while (x, y - 1 - run) in gone and colour(x, y - 1 - run) == above:
                    run += 1
                fill = HAIR if above == HAIR_LIGHT and run >= 2 else above
            else:
                fill = HAIR
            px[x, y] = fill + (255,)
    return out


def clean_sheet(path):
    image = Image.open(path).convert("RGBA")
    out = Image.new("RGBA", image.size, (0, 0, 0, 0))
    for i in range(image.size[0] // FRAME):
        out.alpha_composite(clean(image.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))), (i * FRAME, 0))
    return out


NAMES = ["idle", "idle_left", "idle_right", "idle_up", "front", "back", "left", "right",
         "slash_front", "slash_back", "slash_left", "slash_right", "slash_idle"]


def preview():
    rows = []
    for name in ("idle", "front", "back", "left", "right", "slash_left"):
        source = os.path.join(KEEP if os.path.exists(os.path.join(KEEP, "character_sprite_%s.png" % name)) else PLAYER,
                              "character_sprite_%s.png" % name)
        before = Image.open(source).convert("RGBA")
        rows.append((before, clean_sheet(source)))
    scale = 3
    width = max(b.size[0] for b, a in rows) * scale
    sheet = Image.new("RGBA", (width * 2 + 60, len(rows) * (FRAME * scale + 10) + 20), (60, 64, 82, 255))
    y = 10
    for before, after in rows:
        sheet.alpha_composite(before.resize((before.size[0] * scale, FRAME * scale), Image.NEAREST), (20, y))
        sheet.alpha_composite(after.resize((after.size[0] * scale, FRAME * scale), Image.NEAREST), (width + 40, y))
        y += FRAME * scale + 10
    sheet.convert("RGB").save(os.path.join(ROOT, "docs", "design", "hero_no_goggles.png"))
    print("wrote docs/design/hero_no_goggles.png")


def apply():
    os.makedirs(KEEP, exist_ok=True)
    for name in NAMES:
        path = os.path.join(PLAYER, "character_sprite_%s.png" % name)
        kept = os.path.join(KEEP, "character_sprite_%s.png" % name)
        if not os.path.exists(kept):
            shutil.copy(path, kept)
        clean_sheet(kept).save(path)
        print("took the goggles off", name)


if __name__ == "__main__":
    apply() if len(sys.argv) > 1 and sys.argv[1] == "apply" else preview()
