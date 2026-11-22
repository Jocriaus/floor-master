"""Draws every enemy and boss in the new art style.

    python tools/style/make_enemies.py

Writes assets/enemies_new/<name>_<direction>.png: three walking frames side by
side, for front, back, left and right. The game shows these when the art style
in the settings is "New" (autoload/art_style.gd). It also writes the review
sheet docs/design/style_enemies.png.

To change a creature by hand, open its files under art/enemies_new/ in
Aseprite (tools/aseprite/build_art.bat makes them from the sheets) and export
over the .png; running this script again redraws every sheet from scratch.

Every creature is a function of (direction, frame, k). k is its size: the
shapes are laid out on a small base grid and multiplied by k before they are
drawn, so a boss is a real large drawing with the same one-pixel outline, not
a small picture enlarged. The rules themselves (tones by edge, black outline)
come from make_style_proposal.py.
"""
import math
import os
import sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import make_style_proposal as style
from make_style_proposal import BASE, BLACK, INK, rgb

ROOT = style.ROOT
OUT = os.path.join(ROOT, "assets", "enemies_new")       # what the game loads in the new art style
DIRECTIONS = ("front", "back", "left", "right")
FRAMES = 3


def material(name, base, shade, light):
    style.PALETTE[name] = (base, shade, light)
    BASE[name] = rgb(base)
    style.SHADE[rgb(base)] = rgb(shade)
    style.LIGHT[rgb(base)] = rgb(light)


material("ice", "cfe4f5", "8fb0cc", "f4fbff")           # the bone thrower, the wisp's skull
material("ember", "e0662a", "a03c14", "ffa050")         # the ember bat
material("night", "4a2c7a", "2e1850", "7048a8")         # the Night Mother
material("flame", "f08228", "c8501e", "ffb450")
material("wisp", "58b4f0", "2c78c8", "c8f0ff")


def dark(name):
    return rgb(style.PALETTE[name][1])


def lit(name):
    return rgb(style.PALETTE[name][2])


class Pen:
    """Draws shapes given on the base grid, multiplied by k. (ox, oy) moves everything."""

    def __init__(self, width, height, k, ox=0.0, oy=0.0, image=None):
        self.k, self.ox, self.oy = k, ox, oy
        self.image = image or Image.new("RGBA", (math.ceil(width * k), math.ceil(height * k)), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)

    def on(self, image):
        return Pen(0, 0, self.k, self.ox, self.oy, image)

    def _at(self, x, y):
        return round((x + self.ox) * self.k), round((y + self.oy) * self.k)

    def _box(self, x0, y0, x1, y1):
        ax, ay = self._at(x0, y0)
        bx, by = self._at(x1 + 1, y1 + 1)
        return ax, ay, max(bx - 1, ax), max(by - 1, ay)

    def rect(self, x0, y0, x1, y1, fill):
        self.draw.rectangle(self._box(x0, y0, x1, y1), fill=fill)

    def ell(self, x0, y0, x1, y1, fill=None, line=None):
        self.draw.ellipse(self._box(x0, y0, x1, y1), fill=fill, outline=line)

    def poly(self, points, fill):
        self.draw.polygon([self._at(x, y) for x, y in points], fill=fill)

    def line(self, x0, y0, x1, y1, fill, width=1.0):
        self.draw.line([self._at(x0, y0), self._at(x1, y1)], fill=fill, width=max(1, round(width * self.k * 0.6)))

    def finish(self):
        return style.outline(self.image)


def shaded(pen):
    """Applies the tones and gives back a pen that draws details on top."""
    style.toon(pen.image, max(1, round(2 * pen.k)))
    return pen.on(pen.image)


def mirrored(image):
    return image.transpose(Image.FLIP_LEFT_RIGHT)


# ---------------------------------------------------------------- skeleton, bone thrower, Bone Warden
def skeleton(direction, frame, k=1.0, look="plain"):
    if direction == "right":
        return mirrored(skeleton("left", frame, k, look))
    bone = BASE["ice"] if look == "thrower" else BASE["bone"]
    bone_dark = dark("ice") if look == "thrower" else dark("bone")
    p = Pen(34, 48, k, 1, 7)
    bob = (0, 1, 0)[frame]
    lift_left, lift_right = (0, 2, 0)[frame], (0, 0, 2)[frame]
    side = direction == "left"
    p.ell(3, bob, 28, 21 + bob, bone)                    # the skull, as big as the hero's head
    if side:
        p.rect(6, 17 + bob, 18, 24 + bob, bone)          # jaw, pushed forward
        p.rect(12, 26, 19, 33, bone)                     # ribs seen from the side
        p.rect(14, 25, 17, 26, bone)
        p.rect(12, 34, 19, 35, bone)
        stride = (0, 2, -2)[frame]
        p.rect(12 - stride, 36, 14 - stride, 39, bone)
        p.rect(17 + stride, 36, 19 + stride, 39, bone)
    else:
        p.rect(9, 17 + bob, 22, 24 + bob, bone)
        p.rect(14, 25, 17, 26, bone)
        p.rect(11, 26, 20, 33, bone)
        p.rect(7, 26 + (frame == 1), 9, 34 + (frame == 1), bone)       # arms swing a little
        p.rect(22, 26 + (frame == 2), 24, 34 + (frame == 2), bone)
        p.rect(11, 34, 20, 35, bone)
        p.rect(11, 36, 13, 39 - lift_left, bone)
        p.rect(18, 36, 20, 39 - lift_right, bone)
    if look == "warden":
        p.poly([(7, 3 + bob), (7, -5 + bob), (11, bob - 1), (15.5, -6 + bob), (20, bob - 1), (24, -5 + bob), (24, 3 + bob)], BASE["gold"])
        if not side:
            p.ell(3, 23, 11, 30, BASE["iron"])           # shoulder plates
            p.ell(20, 23, 28, 30, BASE["iron"])
        else:
            p.ell(10, 23, 20, 30, BASE["iron"])
    d = shaded(p)
    glint = rgb("ff5a3c") if look == "warden" else rgb("d65050")
    if look == "thrower":
        d.rect(3, 5 + bob, 28, 7 + bob, BASE["red"])     # a headband tells it from the plain one
        d.rect(4, 8 + bob, 27, 8 + bob, dark("red"))
    if look == "warden":
        d.rect(14.5, -1 + bob, 16.5, 1 + bob, BASE["red"])      # the gem of the crown
    if direction == "front":
        d.ell(7, 8 + bob, 13, 15 + bob, BLACK)           # eye sockets
        d.ell(18, 8 + bob, 24, 15 + bob, BLACK)
        d.rect(10, 11 + bob, 10, 11 + bob, glint)
        d.rect(21, 11 + bob, 21, 11 + bob, glint)
        d.rect(15, 16 + bob, 16, 18 + bob, INK)          # nose
        d.line(9, 21 + bob, 22.5, 21 + bob, INK)
        for x in (11, 14, 17, 20):                       # teeth
            d.line(x + 0.5, 21 + bob, x + 0.5, 24.5 + bob, INK)
        for y in (28, 30, 32):                           # ribs
            d.line(12, y + 0.5, 20, y + 0.5, INK)
        d.line(15.5, 26, 15.5, 34, bone_dark)
    elif direction == "back":
        d.line(16, 3 + bob, 13, 9 + bob, bone_dark)      # a crack in the back of the skull
        d.line(13, 9 + bob, 15, 13 + bob, bone_dark)
        for y in (28, 30, 32):
            d.line(12, y + 0.5, 20, y + 0.5, INK)
        d.rect(15, 26, 16, 35, bone_dark)                # the spine
    else:
        d.ell(5, 8 + bob, 11, 15 + bob, BLACK)
        d.rect(7, 11 + bob, 7, 11 + bob, glint)
        d.rect(3, 16 + bob, 4, 18 + bob, INK)
        d.line(6, 21 + bob, 16, 21 + bob, INK)
        for x in (8, 11, 14):
            d.line(x + 0.5, 21 + bob, x + 0.5, 24.5 + bob, INK)
        for y in (28, 30, 32):
            d.line(13, y + 0.5, 19, y + 0.5, INK)
        swing = (0, 1, -1)[frame]
        d.rect(14 + swing, 27, 16 + swing, 34, lit("ice") if look == "thrower" else lit("bone"))     # the near arm
        d.line(13.5 + swing, 27, 13.5 + swing, 35, INK)
        d.line(17.5 + swing, 27, 17.5 + swing, 35, INK)
    return p.finish()


# ---------------------------------------------------------------- bat, swarmling, ember bat, Night Mother
def bat(direction, frame, k=1.0, look="plain"):
    if direction == "right":
        return mirrored(bat("left", frame, k, look))
    name = {"plain": "purple", "ember": "ember", "mother": "night"}[look]
    body = BASE[name]
    p = Pen(46, 34, k, 1, 7)
    t = (0, 5, 10)[frame]                                # how far the wing tips have come down
    p.poly([(0, 2 + t), (10, 2 + t * 0.4), (17, 8), (17, 16), (13, 13 + t * 0.3), (10, 18 + t * 0.4),
            (6, 13 + t * 0.6), (2, 17 + t * 0.8)], body)
    p.poly([(43, 2 + t), (33, 2 + t * 0.4), (26, 8), (26, 16), (30, 13 + t * 0.3), (33, 18 + t * 0.4),
            (37, 13 + t * 0.6), (41, 17 + t * 0.8)], body)
    p.ell(14, 5, 29, 22, body)                           # the body is mostly head
    p.poly([(15, 9), (15, 0), (20, 6)], body)            # ears
    p.poly([(28, 9), (28, 0), (23, 6)], body)
    if direction == "left":
        p.ell(11, 12, 17, 18, body)                      # the snout
    if look == "mother":
        p.poly([(16, 5), (16, -4), (19, 1), (21.5, -6), (24, 1), (27, -4), (27, 5)], BASE["gold"])
    d = shaded(p)
    eye = rgb("ff3c3c") if look == "mother" else BASE["gold"]
    for x in (5, 10, 33, 38):                            # wing bones
        d.line(x + 0.5, 5 + t * 0.6, x + 0.5, 11 + t * 0.6, dark(name))
    if direction == "front":
        d.rect(17, 10, 19, 13, eye)
        d.rect(24, 10, 26, 13, eye)
        d.rect(18, 12, 18, 12, BLACK)
        d.rect(25, 12, 25, 12, BLACK)
        d.line(19, 17.5, 25, 17.5, INK)
        d.rect(20, 18, 20, 18 + (look == "mother"), rgb("ffffff"))      # fangs
        d.rect(23, 18, 23, 18 + (look == "mother"), rgb("ffffff"))
        if look == "mother":
            d.rect(20.5, -1, 22.5, 1, BASE["red"])
    elif direction == "back":
        d.line(21.5, 8, 21.5, 20, dark(name), 1.5)       # the fur parts down the back
        d.line(17, 4, 18, 8, dark(name))
        d.line(26, 4, 25, 8, dark(name))
    else:
        d.rect(15, 10, 17, 13, eye)
        d.rect(15, 12, 15, 12, BLACK)
        d.line(12, 17.5, 17, 17.5, INK)
        d.rect(13, 18, 13, 18 + (look == "mother"), rgb("ffffff"))
    return p.finish()


# ---------------------------------------------------------------- golemling, Golem
def golem(direction, frame, k=1.0, look="ling"):
    if direction == "right":
        return mirrored(golem("left", frame, k, look))
    stone = BASE["stone"]
    p = Pen(50, 48, k, 1, 1)
    lift_left, lift_right = (0, 3, 0)[frame], (0, 0, 3)[frame]
    side = direction == "left"
    if side:
        p.rect(11, 0, 33, 15, stone)                     # head
        p.rect(8, 14, 39, 34, stone)                     # body, a little narrower from the side
        stride = (0, 3, -3)[frame]
        p.rect(13 - stride, 35, 22 - stride, 45, stone)
        p.rect(25 + stride, 35, 34 + stride, 45, stone)
    else:
        p.rect(14, 0, 33, 15, stone)
        p.rect(6, 14, 41, 34, stone)
        p.rect(0, 16 + (frame == 1), 7, 36 + (frame == 1), stone)       # arms
        p.rect(40, 16 + (frame == 2), 47, 36 + (frame == 2), stone)
        p.rect(10, 35, 20, 45 - lift_left, stone)
        p.rect(27, 35, 37, 45 - lift_right, stone)
    d = shaded(p)
    crack = dark("stone")
    heart = BASE["gold"] if look == "boss" else BASE["green"]
    if direction == "front":
        d.rect(18, 6, 21, 9, BASE["gold"])               # eyes
        d.rect(26, 6, 29, 9, BASE["gold"])
        d.line(19, 12.5, 29, 12.5, INK)
        d.line(12, 20, 20, 24, crack)
        d.line(20, 24, 17, 30, crack)
        d.line(30, 18, 35, 26, crack)
        d.rect(21, 19, 26, 24, heart)                    # moss, or the boss's glowing core
        if look == "boss":
            d.rect(22.5, 20.5, 24.5, 22.5, lit("gold"))
            d.line(2, 20, 5, 28, crack)
            d.line(43, 22, 45, 31, crack)
            d.rect(8, 16, 12, 18, BASE["green"])
            d.rect(34, 28, 39, 31, BASE["green"])
    elif direction == "back":
        d.line(16, 4, 22, 10, crack)
        d.line(12, 18, 18, 30, crack)
        d.line(30, 16, 28, 24, crack)
        d.line(28, 24, 34, 31, crack)
        d.rect(20, 18, 28, 22, BASE["green"])
        d.rect(22, 23, 25, 25, BASE["green"])
    else:
        d.rect(13, 6, 16, 9, BASE["gold"])
        d.line(11, 12.5, 19, 12.5, INK)
        d.line(26, 18, 30, 27, crack)
        swing = (0, 2, -2)[frame]
        d.rect(19 + swing, 16, 27 + swing, 36, lit("stone"))            # the near arm
        d.rect(21 + swing, 18, 27 + swing, 36, stone)
        d.rect(25 + swing, 18, 27 + swing, 36, crack)
        d.line(18.5 + swing, 16, 18.5 + swing, 37, INK)
        d.line(28 + swing, 16, 28 + swing, 37, INK)
        d.line(18.5 + swing, 37, 28 + swing, 37, INK)
    return p.finish()


# ---------------------------------------------------------------- skull fire, wisp, Ember Skull
def skull_fire(direction, frame, k=1.0, look="fire"):
    if direction == "right":
        return mirrored(skull_fire("left", frame, k, look))
    flame = "wisp" if look == "wisp" else "flame"
    skull = BASE["ice"] if look == "wisp" else BASE["bone"]
    p = Pen(28, 37, k, 1, 1)
    a, b, c = ((0, 2, 1), (2, 0, 2), (1, 1, 0))[frame]   # the flame flickers
    p.poly([(3, 22), (1, 12 + a), (5, 15), (6, 5 + b), (10, 12), (12.5, c), (15, 11), (19, 4 + a), (20, 15),
            (24, 11 + b), (22, 22)], BASE[flame])
    p.ell(4, 14, 21, 30, skull)
    p.rect(8, 27, 17, 33, skull)
    d = shaded(p)
    d.poly([(8, 16), (9, 10 + b), (11.5, 13), (12.5, 5 + c), (14.5, 12), (17, 9 + a), (17, 16)], lit(flame))
    d.ell(4, 14, 21, 30, skull)                          # the skull again, over the inner flame
    d.rect(8, 27, 17, 33, skull)
    d.ell(15, 16, 21, 28, dark("ice") if look == "wisp" else dark("bone"))
    d.ell(4, 14, 19, 29, skull)
    d.rect(8, 28, 16, 33, skull)
    d.ell(4, 14, 21, 30, None, INK)
    glow = lit(flame)
    if direction == "front":
        d.ell(7, 18, 11, 23, BLACK)
        d.ell(14, 18, 18, 23, BLACK)
        d.rect(9, 20, 9, 20, glow)
        d.rect(16, 20, 16, 20, glow)
        d.rect(12, 24, 13, 25, INK)
        d.line(8, 29.5, 18, 29.5, INK)
        for x in (10, 12.5, 15):
            d.line(x + 0.5, 29.5, x + 0.5, 33.5, INK)
    elif direction == "back":
        d.line(13, 16, 11, 21, dark("bone"))
        d.line(11, 21, 13, 25, dark("bone"))
    else:
        d.ell(6, 19, 9, 23, BLACK)
        d.rect(7, 21, 7, 21, glow)
        d.rect(4, 24, 5, 25, INK)
        d.line(7, 29.5, 15, 29.5, INK)
        for x in (9, 11.5):
            d.line(x + 0.5, 29.5, x + 0.5, 33.5, INK)
    return p.finish()


# ---------------------------------------------------------------- the Floor Master
material("pale", "d8d0e8", "a89cc0", "f4f0ff")
material("shadow", "3c2c5c", "241838", "5c4888")


def floor_master(direction, frame, k=1.5, look=None):
    """A dark knight with the hero's outline: the same wild hair and goggles,
    in violet armour with a cape, red eyes and a pale blade."""
    if direction == "right":
        return mirrored(floor_master("left", frame, k))
    p = Pen(44, 50, k, 4, 6)
    bob = (0, 1, 0)[frame]
    lift_left, lift_right = (0, 2, 0)[frame], (0, 0, 2)[frame]
    side = direction == "left"
    hair, armour, cape = BASE["shadow"], BASE["night"], BASE["purple"]
    sway = (0, 1, -1)[frame]
    if side:
        p.poly([(18, 25), (30, 25), (36 + sway, 42), (20, 42)], cape)        # the cape trails behind
    else:
        p.poly([(6, 25), (29, 25), (33 + sway, 42), (2 - sway, 42)], cape)
    p.ell(3, bob, 32, 19 + bob, hair)                                       # the hair, wider than the head
    for spike in ([(6, 5), (1, -3), (11, 2)], [(13, 2), (15, -5), (20, 1)], [(23, 2), (31, -4), (28, 7)],
                  [(1, 9), (-3, 14), (3, 16)], [(34, 9), (38, 14), (32, 16)]):
        p.poly([(x, y + bob) for x, y in spike], hair)
    if direction != "back":
        if side:
            p.ell(3, 10 + bob, 15, 24 + bob, BASE["pale"])                  # the face, turned
            p.ell(10, 1 + bob, 32, 21 + bob, hair)                          # the hair covers the back of the head
        else:
            p.ell(8, 9 + bob, 27, 25 + bob, BASE["pale"])                   # the face
    if side:
        p.rect(13, 25, 23, 35, armour)
        p.ell(12, 23, 22, 30, BASE["iron"])
        stride = (0, 2, -2)[frame]
        p.rect(13 - stride, 36, 17 - stride, 41, hair)
        p.rect(19 + stride, 36, 23 + stride, 41, hair)
    else:
        p.rect(10, 25, 25, 35, armour)
        p.ell(5, 23, 13, 30, BASE["iron"])                                  # shoulder plates
        p.ell(22, 23, 30, 30, BASE["iron"])
        p.rect(6, 29 + (frame == 1), 9, 36 + (frame == 1), armour)          # arms
        p.rect(26, 29 + (frame == 2), 29, 36 + (frame == 2), armour)
        p.rect(12, 36, 16, 41 - lift_left, hair)                            # legs
        p.rect(19, 36, 23, 41 - lift_right, hair)
    if direction == "front":
        p.poly([(29, 33), (31, 33), (35, 13), (33, 11)], BASE["ice"])       # the blade, held up
    elif direction == "left":
        p.poly([(11, 33), (13, 33), (6, 14), (4, 15)], BASE["ice"])
    d = shaded(p)
    eye = rgb("ff3c3c")
    if direction == "front":
        d.ell(9, 5 + bob, 16, 10 + bob, BASE["iron"])                       # the goggles, pushed up
        d.ell(19, 5 + bob, 26, 10 + bob, BASE["iron"])
        d.ell(11, 6 + bob, 14, 9 + bob, rgb("ff8c5a"))
        d.ell(21, 6 + bob, 24, 9 + bob, rgb("ff8c5a"))
        d.rect(16, 7 + bob, 19, 8 + bob, dark("iron"))
        d.rect(11, 15 + bob, 14, 18 + bob, eye)                             # the eyes
        d.rect(21, 15 + bob, 24, 18 + bob, eye)
        d.rect(12, 16 + bob, 12, 16 + bob, rgb("ffffff"))
        d.rect(22, 16 + bob, 22, 16 + bob, rgb("ffffff"))
        d.line(15, 22.5 + bob, 21, 22.5 + bob, INK)
        d.rect(10, 31, 25, 32, BASE["gold"])                                # belt
        d.rect(16, 30, 19, 33, lit("gold"))
        d.line(17.5, 25, 17.5, 30, dark("night"))
        d.rect(28, 33, 32, 34, BASE["gold"])                                # the guard of the blade
        d.rect(6, 36 + (frame == 1), 9, 37 + (frame == 1), BASE["pale"])    # hands
        d.rect(26, 34 + (frame == 2), 29, 36 + (frame == 2), BASE["pale"])
    elif direction == "back":
        d.line(17.5, 4 + bob, 15, 12 + bob, dark("shadow"))
        d.line(24, 6 + bob, 22, 14 + bob, dark("shadow"))
        d.poly([(8, 25), (27, 25), (30 + sway, 38), (5 - sway, 38)], cape)   # the cape covers the back; the boots show below
        d.line(17.5, 26, 17.5 + sway, 38, dark("purple"))
        d.line(11, 26, 9 - sway, 38, dark("purple"))
        d.line(24, 26, 26 + sway, 38, dark("purple"))
        d.rect(8, 24, 27, 25, BASE["gold"])
    else:
        d.ell(4, 5 + bob, 11, 10 + bob, BASE["iron"])
        d.ell(6, 6 + bob, 9, 9 + bob, rgb("ff8c5a"))
        d.rect(7, 15 + bob, 10, 18 + bob, eye)
        d.rect(8, 16 + bob, 8, 16 + bob, rgb("ffffff"))
        d.line(6, 22.5 + bob, 10, 22.5 + bob, INK)
        d.rect(13, 31, 23, 32, BASE["gold"])
        d.rect(10, 33, 14, 34, BASE["gold"])
        swing = (0, 1, -1)[frame]
        d.rect(15 + swing, 28, 18 + swing, 35, armour)
        d.rect(15 + swing, 35, 18 + swing, 36, BASE["pale"])
        d.line(14.5 + swing, 28, 14.5 + swing, 36, INK)
    return p.finish()


# ---------------------------------------------------------------- the two that pose as furniture
material("steel", "c8d0dc", "8890a0", "f4f8ff")


def haunted_armour(direction="front", frame=0, k=1.3):
    """A suit of armour on a plinth, a sword held point down at its side. It
    stands still as a statue, so one picture serves every direction."""
    p = Pen(34, 52, k, 1, 1)
    iron = BASE["iron"]
    p.ell(11, 0, 18, 7, BASE["red"])                     # plume
    p.ell(7, 4, 22, 19, iron)                            # helmet
    p.ell(2, 17, 11, 25, iron)                           # shoulders
    p.ell(18, 17, 27, 25, iron)
    p.rect(8, 18, 21, 33, iron)                          # chest
    p.rect(3, 23, 7, 35, iron)                           # arms
    p.rect(22, 23, 26, 31, iron)                         # the right arm is bent to hold the sword
    p.rect(9, 34, 13, 45, iron)                          # legs
    p.rect(16, 34, 20, 45, iron)
    p.rect(7, 44, 13, 47, iron)                          # boots
    p.rect(16, 44, 22, 47, iron)
    p.rect(3, 47, 30, 50, BASE["stone"])                 # the plinth
    p.rect(27, 29, 28, 33, BASE["leather"])              # the sword: grip, guard, blade
    p.rect(25, 33, 30, 34, BASE["gold"])
    p.poly([(26.5, 35), (29.5, 35), (29.5, 45), (28, 47.5), (26.5, 45)], BASE["steel"])
    p.ell(26.5, 27, 28.5, 29, BASE["gold"])              # pommel
    d = shaded(p)
    d.rect(10, 10, 19, 11, BLACK)                        # the visor
    d.rect(14, 9, 15, 16, BLACK)
    d.rect(8, 30, 21, 31, BASE["gold"])                  # belt
    d.rect(13.5, 29.5, 15.5, 31.5, lit("gold"))
    d.line(14.5, 19, 14.5, 29, dark("iron"))
    d.line(8, 23.5, 21, 23.5, dark("iron"))
    d.rect(2, 34, 7, 36, dark("iron"))                   # gauntlets
    d.rect(22, 30, 27, 33, dark("iron"))                 # the right gauntlet, closed round the grip
    d.rect(27, 30, 28, 32, BASE["leather"])
    d.line(28, 36, 28, 45, lit("steel"))                 # the fuller of the blade
    return p.finish()


def mimic(direction="front", frame=0, k=1.15):
    """It poses as a chest, so it is the chest, drawn the same way."""
    p = Pen(30, 24, k, 1, 1)
    p.draw.rounded_rectangle(p._box(0, 0, 27, 12), radius=round(4 * k), fill=BASE["leather"])
    p.rect(0, 10, 27, 21, BASE["wood"])
    d = shaded(p)
    d.rect(0, 9, 27, 10, BASE["gold"])
    d.rect(3, 0, 5, 21, BASE["gold"])
    d.rect(22, 0, 24, 21, BASE["gold"])
    d.rect(5, 1, 5, 21, dark("gold"))
    d.rect(24, 1, 24, 21, dark("gold"))
    d.rect(12, 8, 15, 13, BASE["gold"])
    d.rect(13, 11, 14, 11, BLACK)
    return p.finish()


# ---------------------------------------------------------------- every enemy of the game
ENEMIES = [
    # file name, title, how it is drawn, k, look, what it is in the game
    ("skeleton", "Skeleton", skeleton, 1.0, "plain", "enemy"),
    ("bone_thrower", "Bone Thrower", skeleton, 1.0, "thrower", "enemy"),
    ("bat", "Bat", bat, 0.8, "plain", "enemy"),
    ("bat_swarmling", "Bat Swarm", bat, 0.55, "plain", "enemy"),
    ("ember_bat", "Ember Bat", bat, 0.8, "ember", "enemy"),
    ("skull_fire", "Skull Fire", skull_fire, 1.0, "fire", "enemy"),
    ("wisp", "Wisp", skull_fire, 1.0, "wisp", "enemy"),
    ("golemling", "Golemling", golem, 1.0, "ling", "enemy"),
    ("haunted_armour", "Haunted Armour", haunted_armour, 1.3, None, "enemy"),
    ("mimic", "Mimic", mimic, 1.15, None, "enemy"),
    ("bone_warden", "Bone Warden", skeleton, 2.0, "warden", "boss"),
    ("night_mother", "Night Mother", bat, 2.0, "mother", "boss"),
    ("golem", "Golem", golem, 2.0, "boss", "boss"),
    ("ember_skull", "Ember Skull", skull_fire, 2.5, "fire", "boss"),
    ("floor_master", "The Floor Master", floor_master, 1.5, None, "boss"),
]


def picture(entry, direction="front", frame=0):
    name, title, draw, k, look, kind = entry
    if look is None:
        return draw(direction, frame, k)
    return draw(direction, frame, k, look)


def sheet_of(entry, direction):
    frames = [picture(entry, direction, f) for f in range(FRAMES)]
    width = max(f.size[0] for f in frames)
    height = max(f.size[1] for f in frames)
    width += width % 2                                    # even, so the picture sits on whole pixels when centred
    sheet = Image.new("RGBA", (width * FRAMES, height), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        sheet.alpha_composite(frame, (i * width + (width - frame.size[0]) // 2, height - frame.size[1]))
    return sheet


def trimmed(image):
    return image.crop(image.getbbox())


def review_sheet():
    scale = 2
    sheet = Image.new("RGBA", (1960, 1640), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet)
    style.label(draw, (30, 20), "FLOOR MASTER   NEW STYLE: ENEMIES AND BOSSES", 28, (232, 184, 72, 255))
    style.label(draw, (30, 58), "Samples for approval, shown at 2x beside the hero. Nothing in the game has changed.", 14)

    def row(title, entries, top, with_hero=True):
        style.label(draw, (30, top), title, 18)
        floor = Image.new("RGBA", (1900, 260), (60, 64, 82, 255))
        x = 20
        things = ([("hero", "Hero", None, 0, None, "hero")] if with_hero else []) + entries
        for entry in things:
            sprite = trimmed(style.hero() if entry[0] == "hero" else picture(entry))
            scaled = style.big(sprite, scale)
            shade = style.big(style.shadow(int(sprite.size[0] * 0.8)), scale)
            floor.alpha_composite(shade, (x + (scaled.size[0] - shade.size[0]) // 2, 226 - shade.size[1] // 2))
            floor.alpha_composite(scaled, (x, 226 - scaled.size[1]))
            style.label(ImageDraw.Draw(floor), (x, 238), entry[1].upper(), 11, (210, 212, 226, 255))
            x += max(scaled.size[0], len(entry[1]) * 9) + 26
        sheet.alpha_composite(floor, (30, top + 30))

    row("1   THE TEN ENEMIES", [e for e in ENEMIES if e[5] == "enemy"], 96)
    row("2   THE BOSSES   (the Demon King was drawn in this style from the start)", [e for e in ENEMIES if e[5] == "boss"], 400)

    # today, at the sizes the game shows them
    style.label(draw, (30, 704), "3   TODAY, AT THE SAME ENLARGEMENT: SMALL DRAWINGS BLOWN UP 2 TO 5 TIMES", 18)
    today = [style.hero(), style.old("assets/enemies/skeleton_front.png", 2.0, 3), style.old("assets/enemies/bat_front.png", 2.0, 3),
             style.old("assets/enemies/skull_fire_front.png", 1.0, 3), style.old("assets/enemies/golem_front.png", 1.5, 3),
             style.old("assets/enemies/skeleton_front.png", 4.0, 3), style.old("assets/enemies/bat_front.png", 5.0, 3),
             style.old("assets/enemies/golem_front.png", 3.0, 3), style.old("assets/enemies/skull_fire_front.png", 3.0, 3)]
    sheet.alpha_composite(style.lineup(today, scale, 22), (30, 734))

    # the walk cycles
    style.label(draw, (30, 1010), "4   EVERY CREATURE HAS FOUR DIRECTIONS AND THREE WALKING FRAMES   (front, back, left, right)", 18)
    y = 1044
    x = 30
    for name in ("skeleton", "bat", "golemling", "skull_fire"):
        entry = next(e for e in ENEMIES if e[0] == name)
        block_width = 0
        for row_index, direction in enumerate(DIRECTIONS):
            strip = style.big(sheet_of(entry, direction), scale)
            panel = Image.new("RGBA", (strip.size[0] + 12, strip.size[1] + 8), (60, 64, 82, 255))
            panel.alpha_composite(strip, (6, 4))
            sheet.alpha_composite(panel, (x, y + row_index * (panel.size[1] + 6)))
            block_width = max(block_width, panel.size[0])
        x += block_width + 24
    sheet.convert("RGB").save(os.path.join(ROOT, "docs", "design", "style_enemies.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    for entry in ENEMIES:
        for direction in DIRECTIONS:
            sheet_of(entry, direction).save(os.path.join(OUT, "%s_%s.png" % (entry[0], direction)))
        print("drew", entry[0], picture(entry).size)
    review_sheet()
    print("wrote docs/design/style_enemies.png")


if __name__ == "__main__":
    main()
