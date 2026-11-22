"""Draws the art style proposal: docs/design/style_proposal.png.

    python tools/style/make_style_proposal.py

Nothing in the game uses these pictures. They are samples drawn to the
proposed rules, next to the hero they are based on, to be approved before any
game art is changed.

The rules are applied by code, which is what keeps them the same everywhere:
  - a sample is first drawn as flat colour shapes on a transparent canvas;
  - toon() then shades it: pixels near the lower right edge of the silhouette
    take the dark tone of their colour, pixels at the upper left edge the
    light tone (light comes from the upper left, as on the hero);
  - outline() adds the one-pixel black line round the silhouette.
"""
import os
import random
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "docs", "design")

# ---------------------------------------------------------------- the palette
# name: (base, shade, light). The first rows are the hero's own colours.
PALETTE = {
    "skin": ("f8d0b8", "d8a078", "ffe8d8"),
    "hair": ("df7126", "d75700", "ed8a45"),
    "cloth": ("9badb7", "72848f", "bcc8cf"),
    "white": ("f2f2f2", "c4c8d0", "ffffff"),
    "red": ("ac3232", "7a1e26", "d65050"),
    "leather": ("8f563b", "653f2f", "b47850"),
    "bone": ("ece4d0", "b8ac90", "fffaf0"),
    "wood": ("b5763a", "8a4f26", "d99a5a"),
    "stone": ("8a8f9c", "5e6270", "b4b9c6"),
    "iron": ("6e7488", "464a5a", "a0a8bc"),
    "gold": ("e8b848", "b48228", "fff0a0"),
    "purple": ("6846aa", "46286e", "8e6cd0"),
    "green": ("4c9e60", "2c6240", "78c888"),
    "blue": ("466ec8", "2a3f86", "78a0f0"),
    "floor": ("3c4156", "2e3244", "4a5068"),
    "wall": ("514a62", "383244", "6a6280"),
}
BLACK = (0, 0, 0, 255)
INK = (28, 28, 28, 255)          # inner lines: the hero's second black


def rgb(hex_text):
    return (int(hex_text[0:2], 16), int(hex_text[2:4], 16), int(hex_text[4:6], 16), 255)


BASE = {name: rgb(tones[0]) for name, tones in PALETTE.items()}
SHADE = {rgb(tones[0]): rgb(tones[1]) for tones in PALETTE.values()}
LIGHT = {rgb(tones[0]): rgb(tones[2]) for tones in PALETTE.values()}


# ---------------------------------------------------------------- the rules, as code
def canvas(width, height):
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    return image, ImageDraw.Draw(image)


def toon(image, depth=2):
    """Dark tone towards the lower right edge, light tone at the upper left edge."""
    src = image.copy().load()
    out = image.load()
    width, height = image.size

    def solid(x, y):
        return 0 <= x < width and 0 <= y < height and src[x, y][3] > 0

    for y in range(height):
        for x in range(width):
            colour = src[x, y]
            if colour[3] == 0 or colour not in SHADE:
                continue
            near_dark_edge = any(not solid(x + d, y) or not solid(x, y + d) for d in range(1, depth + 1))
            at_light_edge = not solid(x - 1, y) or not solid(x, y - 1)
            if near_dark_edge:
                out[x, y] = SHADE[colour]
            elif at_light_edge:
                out[x, y] = LIGHT[colour]
    return image


def outline(image, colour=BLACK):
    """A one-pixel line round the silhouette, on a canvas one pixel larger each way."""
    width, height = image.size
    grown = Image.new("RGBA", (width + 2, height + 2), (0, 0, 0, 0))
    grown.paste(image, (1, 1))
    src = grown.copy().load()
    out = grown.load()
    for y in range(height + 2):
        for x in range(width + 2):
            if src[x, y][3] > 0:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < width + 2 and 0 <= ny < height + 2 and src[nx, ny][3] > 0:
                    out[x, y] = colour
                    break
    return grown


def finish(image, depth=2):
    return outline(toon(image, depth))


# ---------------------------------------------------------------- characters
def skeleton():
    image, d = canvas(32, 40)
    bone = BASE["bone"]
    d.ellipse((3, 0, 28, 21), fill=bone)                 # the skull: as big as the hero's head
    d.rectangle((9, 17, 22, 24), fill=bone)              # jaw
    d.rectangle((11, 26, 20, 33), fill=bone)             # ribs
    d.rectangle((7, 26, 9, 34), fill=bone)               # arms
    d.rectangle((22, 26, 24, 34), fill=bone)
    d.rectangle((14, 25, 17, 25), fill=bone)             # neck
    d.rectangle((11, 34, 20, 35), fill=bone)             # hips
    d.rectangle((11, 36, 13, 39), fill=bone)             # legs
    d.rectangle((18, 36, 20, 39), fill=bone)
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.ellipse((7, 8, 13, 15), fill=BLACK)                # eye sockets
    d.ellipse((18, 8, 24, 15), fill=BLACK)
    d.point((10, 11), fill=rgb("d65050"))                # a red glint in each
    d.point((21, 11), fill=rgb("d65050"))
    d.rectangle((15, 16, 16, 18), fill=INK)              # nose
    for x in (11, 14, 17, 20):                           # teeth
        d.line((x, 21, x, 24), fill=INK)
    d.line((9, 21, 22, 21), fill=INK)
    for y in (28, 30, 32):                               # ribs
        d.line((12, y, 19, y), fill=INK)
    d.line((15, 26, 15, 33), fill=rgb("b8ac90"))
    return outline(image)


def bat():
    image, d = canvas(44, 26)
    body = BASE["purple"]
    d.polygon([(0, 4), (10, 2), (17, 8), (17, 16), (13, 13), (10, 18), (6, 13), (2, 17)], fill=body)      # left wing
    d.polygon([(43, 4), (33, 2), (26, 8), (26, 16), (30, 13), (33, 18), (37, 13), (41, 17)], fill=body)   # right wing
    d.ellipse((14, 5, 29, 22), fill=body)                # the body is mostly head
    d.polygon([(15, 8), (15, 0), (20, 6)], fill=body)    # ears
    d.polygon([(28, 8), (28, 0), (23, 6)], fill=body)
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.rectangle((17, 10, 19, 13), fill=BASE["gold"])     # eyes
    d.rectangle((24, 10, 26, 13), fill=BASE["gold"])
    d.point((18, 12), fill=BLACK)
    d.point((25, 12), fill=BLACK)
    d.line((19, 17, 24, 17), fill=INK)                   # mouth
    d.point((20, 18), fill=rgb("ffffff"))                # fangs
    d.point((23, 18), fill=rgb("ffffff"))
    for x in (5, 10, 33, 38):                            # wing bones
        d.line((x, 5, x, 11), fill=rgb("46286e"))
    return outline(image)


def golem():
    image, d = canvas(48, 46)
    stone = BASE["stone"]
    d.rectangle((14, 0, 33, 15), fill=stone)             # head: a block
    d.rectangle((6, 14, 41, 34), fill=stone)             # body
    d.rectangle((0, 16, 7, 36), fill=stone)              # arms
    d.rectangle((40, 16, 47, 36), fill=stone)
    d.rectangle((10, 35, 20, 45), fill=stone)            # legs
    d.rectangle((27, 35, 37, 45), fill=stone)
    image = toon(image, 3)
    d = ImageDraw.Draw(image)
    d.rectangle((18, 6, 21, 9), fill=BASE["gold"])       # eyes
    d.rectangle((26, 6, 29, 9), fill=BASE["gold"])
    d.line((19, 12, 28, 12), fill=INK)                   # mouth
    d.line((12, 20, 20, 24), fill=rgb("5e6270"))         # cracks
    d.line((20, 24, 17, 30), fill=rgb("5e6270"))
    d.line((30, 18, 35, 26), fill=rgb("5e6270"))
    d.rectangle((21, 19, 26, 24), fill=BASE["green"])    # moss
    return outline(image)


# ---------------------------------------------------------------- props
def barrel():
    image, d = canvas(22, 28)
    d.rounded_rectangle((0, 2, 21, 27), radius=5, fill=BASE["wood"])
    d.ellipse((1, 0, 20, 7), fill=BASE["wood"])
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.ellipse((2, 1, 19, 6), fill=rgb("d99a5a"))         # the lid, lit from above
    for x in (6, 11, 16):                                # staves
        d.line((x, 8, x, 26), fill=rgb("8a4f26"))
    d.rectangle((0, 9, 21, 10), fill=BASE["iron"])       # hoops
    d.rectangle((0, 21, 21, 22), fill=BASE["iron"])
    d.line((0, 11, 21, 11), fill=rgb("464a5a"))
    d.line((0, 23, 21, 23), fill=rgb("464a5a"))
    return outline(image)


def crate():
    image, d = canvas(26, 26)
    d.rectangle((0, 0, 25, 25), fill=BASE["wood"])
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.rectangle((3, 3, 22, 22), fill=rgb("8a4f26"))      # the panel sits back
    d.rectangle((4, 4, 22, 22), fill=rgb("a56a34"))
    d.line((4, 21, 21, 4), fill=BASE["wood"], width=3)   # the brace
    d.line((4, 22, 22, 4), fill=rgb("8a4f26"))
    for corner in ((1, 1), (24, 1), (1, 24), (24, 24)):  # nails
        d.point(corner, fill=BASE["iron"])
    return outline(image)


def chest():
    image, d = canvas(28, 22)
    d.rounded_rectangle((0, 0, 27, 12), radius=4, fill=BASE["leather"])    # lid
    d.rectangle((0, 10, 27, 21), fill=BASE["wood"])                         # box
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.rectangle((0, 9, 27, 10), fill=BASE["gold"])       # the band between lid and box
    d.rectangle((3, 0, 5, 21), fill=BASE["gold"])        # straps
    d.rectangle((22, 0, 24, 21), fill=BASE["gold"])
    d.line((5, 1, 5, 21), fill=rgb("b48228"))
    d.line((24, 1, 24, 21), fill=rgb("b48228"))
    d.rectangle((12, 8, 15, 13), fill=BASE["gold"])      # lock
    d.point((13, 11), fill=BLACK)
    d.point((14, 11), fill=BLACK)
    return outline(image)


def vase():
    image, d = canvas(16, 22)
    clay = BASE["red"]
    d.ellipse((0, 6, 15, 21), fill=clay)
    d.rectangle((5, 2, 10, 8), fill=clay)
    d.rectangle((3, 0, 12, 2), fill=clay)
    image = toon(image)
    d = ImageDraw.Draw(image)
    d.line((2, 12, 13, 12), fill=BASE["gold"])
    d.line((1, 14, 14, 14), fill=BASE["gold"])
    return outline(image)


def table():
    image, d = canvas(46, 30)
    d.rectangle((0, 0, 45, 17), fill=BASE["wood"])       # top, seen from above
    d.rectangle((0, 18, 45, 21), fill=rgb("8a4f26"))     # its front edge
    d.rectangle((2, 22, 5, 29), fill=BASE["leather"])    # legs
    d.rectangle((40, 22, 43, 29), fill=BASE["leather"])
    image = toon(image, 1)
    d = ImageDraw.Draw(image)
    for y in (5, 11):                                    # boards
        d.line((1, y, 44, y), fill=rgb("a56a34"))
    return outline(image)


def chair():
    image, d = canvas(16, 24)
    d.rectangle((1, 0, 14, 10), fill=BASE["wood"])       # back
    d.rectangle((0, 11, 15, 15), fill=BASE["wood"])      # seat
    d.rectangle((1, 16, 3, 23), fill=BASE["leather"])    # legs
    d.rectangle((12, 16, 14, 23), fill=BASE["leather"])
    image = toon(image, 1)
    d = ImageDraw.Draw(image)
    d.rectangle((4, 2, 11, 8), fill=BASE["red"])         # cushion on the back
    d.line((1, 15, 14, 15), fill=rgb("8a4f26"))
    return outline(image)


def column():
    image, d = canvas(24, 46)
    stone = BASE["stone"]
    d.rectangle((0, 0, 23, 6), fill=stone)               # capital
    d.rectangle((4, 7, 19, 38), fill=stone)              # shaft
    d.rectangle((0, 39, 23, 45), fill=stone)             # base
    image = toon(image, 3)
    d = ImageDraw.Draw(image)
    for x in (8, 12):                                    # flutes
        d.line((x, 8, x, 37), fill=rgb("72788a"))
    d.line((1, 6, 22, 6), fill=rgb("5e6270"))
    d.line((1, 39, 22, 39), fill=rgb("b4b9c6"))
    return outline(image)


def rug(width=96, height=48):
    """Things that lie on the floor get a dark line of their own colour, not black."""
    image, d = canvas(width, height)
    d.rectangle((0, 0, width - 1, height - 1), fill=rgb("7a1e26"))
    d.rectangle((1, 1, width - 2, height - 2), fill=BASE["gold"])
    d.rectangle((3, 3, width - 4, height - 4), fill=BASE["red"])
    d.rectangle((8, 8, width - 9, height - 9), outline=rgb("7a1e26"))
    d.ellipse((width // 2 - 14, height // 2 - 8, width // 2 + 14, height // 2 + 8), fill=rgb("7a1e26"))
    d.ellipse((width // 2 - 10, height // 2 - 5, width // 2 + 10, height // 2 + 5), fill=BASE["gold"])
    return image


def shadow(width):
    image, d = canvas(width, max(width // 3, 4))
    d.ellipse((0, 0, width - 1, image.size[1] - 1), fill=(0, 0, 0, 80))
    return image


# ---------------------------------------------------------------- the room
def floor_tile(variant):
    """Quiet and dark, with joints one tone down: the floor must never compete with what stands on it."""
    image, d = canvas(32, 32)
    d.rectangle((0, 0, 31, 31), fill=BASE["floor"])
    d.line((0, 31, 31, 31), fill=rgb("2e3244"))
    d.line((31, 0, 31, 31), fill=rgb("2e3244"))
    d.line((0, 0, 30, 0), fill=rgb("4a5068"))
    d.line((0, 0, 0, 30), fill=rgb("4a5068"))
    spots = random.Random(variant)
    for i in range(3 + variant):
        x, y = spots.randrange(3, 28), spots.randrange(3, 28)
        d.point((x, y), fill=rgb("2e3244"))
        if spots.random() < 0.5:
            d.point((x + 1, y), fill=rgb("2e3244"))
    if variant == 2:                                     # a crack
        d.line((8, 6, 13, 12), fill=rgb("2e3244"))
        d.line((13, 12, 12, 18), fill=rgb("2e3244"))
    return image


def wall_piece():
    """32 wide, 48 high: a cap seen from above and two rows of the wall's face."""
    image, d = canvas(32, 48)
    d.rectangle((0, 0, 31, 13), fill=rgb("383244"))      # the top of the wall
    d.line((0, 13, 31, 13), fill=BLACK)
    d.rectangle((0, 14, 31, 47), fill=BASE["wall"])
    for row in range(4):                                 # bricks
        y = 14 + row * 8
        d.line((0, y + 7, 31, y + 7), fill=rgb("383244"))
        d.line((0, y, 31, y), fill=rgb("6a6280"))
        for x in ((0, 16) if row % 2 == 0 else (8, 24)):
            d.line((x, y, x, y + 7), fill=rgb("383244"))
    d.line((0, 47, 31, 47), fill=BLACK)
    return image


def room(width_tiles=10, height_tiles=6):
    image = Image.new("RGBA", (width_tiles * 32, 48 + height_tiles * 32), BLACK)
    pick = random.Random(4)
    for tx in range(width_tiles):
        image.paste(wall_piece(), (tx * 32, 0))
        for ty in range(height_tiles):
            image.paste(floor_tile(pick.choice([0, 0, 1, 1, 2])), (tx * 32, 48 + ty * 32))
    # the floor is darker right under the wall
    shade = Image.new("RGBA", (image.size[0], 6), (0, 0, 0, 70))
    image.alpha_composite(shade, (0, 48))
    return image


def put(scene, sprite, x, feet_y, with_shadow=True):
    """Places a sprite with its feet at (x, feet_y), on a shadow."""
    if with_shadow:
        shade = shadow(int(sprite.size[0] * 0.8))
        scene.alpha_composite(shade, (x - shade.size[0] // 2, feet_y - shade.size[1] // 2 - 1))
    scene.alpha_composite(sprite, (x - sprite.size[0] // 2, feet_y - sprite.size[1]))


def hero():
    sheet = Image.open(os.path.join(ROOT, "assets", "player", "character_sprite_idle.png")).convert("RGBA")
    frame = sheet.crop((0, 0, 64, 64))
    return frame.crop(frame.getbbox())


def old(path, scale=1.0, frames=1):
    image = Image.open(os.path.join(ROOT, path)).convert("RGBA")
    if frames > 1:                                       # a sheet of frames: the first
        image = image.crop((0, 0, image.size[0] // frames, image.size[1]))
    image = image.crop(image.getbbox())
    if scale != 1.0:
        image = image.resize((round(image.size[0] * scale), round(image.size[1] * scale)), Image.NEAREST)
    return image


def mock_scene():
    scene = room()
    scene.alpha_composite(rug(), (112, 110))
    put(scene, column(), 40, 104)
    put(scene, column(), 280, 104)
    put(scene, barrel(), 76, 84)
    put(scene, crate(), 104, 82)
    put(scene, chest(), 246, 82)
    put(scene, vase(), 214, 80)
    put(scene, table(), 160, 136)
    put(scene, chair(), 124, 140)
    put(scene, skeleton(), 232, 178)
    put(scene, bat(), 74, 150)
    put(scene, golem(), 282, 214)
    put(scene, hero(), 160, 196)
    return scene


# ---------------------------------------------------------------- the sheet
def label(draw, xy, text, size=18, colour=(236, 236, 244, 255)):
    try:
        font = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "silkscreen.ttf"), size)
    except OSError:
        font = ImageFont.load_default()
    draw.text(xy, text, fill=colour, font=font)


def big(image, scale):
    return image.resize((image.size[0] * scale, image.size[1] * scale), Image.NEAREST)


def lineup(sprites, scale, gap=18, background=(60, 64, 82, 255)):
    width = sum(s.size[0] * scale for s in sprites) + gap * (len(sprites) + 1)
    height = max(s.size[1] for s in sprites) * scale + 24
    strip = Image.new("RGBA", (width, height), background)
    x = gap
    for sprite in sprites:
        scaled = big(sprite, scale)
        strip.alpha_composite(scaled, (x, height - 12 - scaled.size[1]))
        x += scaled.size[0] + gap
    return strip


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGBA", (1960, 1580), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet)
    label(draw, (30, 20), "FLOOR MASTER   ART STYLE PROPOSAL", 28, (232, 184, 72, 255))
    label(draw, (30, 58), "Everything redrawn to the rules of the hero sprite. Samples only: nothing in the game has changed.", 14)

    # 1. the mock room
    label(draw, (30, 100), "1   A ROOM IN THE PROPOSED STYLE   (shown at 3x)", 18)
    sheet.alpha_composite(big(mock_scene(), 3), (30, 132))

    # 2. today, at the same enlargement
    label(draw, (1020, 100), "2   TODAY: THE SAME THINGS AS THEY ARE NOW   (3x)", 18)
    now = [hero(), old("assets/enemies/skeleton_front.png", 1.0, 3), old("assets/enemies/bat_front.png", 1.0, 3),
           old("assets/enemies/golem_front.png", 3.0, 3), old("assets/props/barrel.png"),
           old("assets/props/chest.png"), old("assets/props/column.png", 1.5)]
    sheet.alpha_composite(lineup(now, 3, 12), (1020, 132))
    label(draw, (1020, 468), "Pixels of different sizes side by side: the golem is drawn small and", 13, (200, 200, 214, 255))
    label(draw, (1020, 486), "enlarged 3x, the column 1.5x. Enemies have thin or no outlines and", 13, (200, 200, 214, 255))
    label(draw, (1020, 504), "small heads next to a hero with a black outline and a big head.", 13, (200, 200, 214, 255))

    # 3. proposed, lined up
    label(draw, (1020, 548), "3   PROPOSED: ONE PIXEL SIZE, ONE OUTLINE, ONE LIGHT   (3x)", 18)
    sheet.alpha_composite(lineup([hero(), skeleton(), bat(), golem()], 3), (1020, 580))
    sheet.alpha_composite(lineup([barrel(), crate(), chest(), vase(), column(), chair(), table()], 3, 14), (1020, 750))

    # 4. the rules
    rules = [
        "ONE PIXEL SIZE.  Every picture is drawn at the size it appears. Nothing is enlarged or shrunk in the game.",
        "BLACK OUTLINE.  One pixel, pure black, round everything that stands. Inner lines use the dark tone.",
        "THREE TONES.  Each material has a base, a dark and a light tone. No gradients, no dithering.",
        "LIGHT FROM THE UPPER LEFT.  Dark tone on the lower right edge, light tone on the upper left edge.",
        "BIG HEADS.  Characters are about two heads tall, like the hero. Monsters get big eyes and simple shapes.",
        "A SHADOW UNDER EVERYTHING.  A soft oval under every character and prop ties them to the floor.",
        "QUIET ROOMS.  Floors and walls are dark and low in contrast, with no black lines, so outlined things stand out.",
        "FLAT THINGS HAVE NO BLACK LINE.  Rugs and marks on the floor are edged in a dark tone of their own colour.",
    ]
    label(draw, (30, 950), "4   THE RULES", 18)
    for i, rule in enumerate(rules):
        label(draw, (30, 984 + i * 26), "%d.  %s" % (i + 1, rule), 13)

    # 5. the palette
    label(draw, (30, 1215), "5   ONE PALETTE: 16 MATERIALS, 3 TONES EACH. THE FIRST SIX ARE THE HERO'S OWN COLOURS.", 18)
    x = 30
    for name, tones in PALETTE.items():
        for row, tone in enumerate((tones[2], tones[0], tones[1])):
            draw.rectangle((x, 1250 + row * 34, x + 104, 1250 + row * 34 + 32), fill=rgb(tone))
        label(draw, (x, 1358), name.upper(), 12)
        x += 118

    # 6. how a sample is made
    label(draw, (30, 1404), "6   HOW A PICTURE IS BUILT: FLAT SHAPES, THEN TONES BY RULE, THEN THE OUTLINE   (4x)", 18)
    flat, d = canvas(22, 28)
    d.rounded_rectangle((0, 2, 21, 27), radius=5, fill=BASE["wood"])
    d.ellipse((1, 0, 20, 7), fill=BASE["wood"])
    steps = [flat.copy(), toon(flat.copy()), barrel()]
    sheet.alpha_composite(lineup(steps, 4, background=(26, 28, 38, 255)), (30, 1434))

    sheet.convert("RGB").save(os.path.join(OUT, "style_proposal.png"))
    mock_scene().save(os.path.join(OUT, "style_room.png"))
    print("wrote docs/design/style_proposal.png")


if __name__ == "__main__":
    main()
