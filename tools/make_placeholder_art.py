"""Draws the small pixel-art images that the Unity project did not have:
weapon icons, the crescent of a slash, the burst of the power slash, sparkles.

Run from the project folder:  python tools/make_placeholder_art.py
Needs Pillow (pip install pillow). Replace any PNG it writes with better art
of the same size and the game uses that instead.
"""
import math
import os
import random

from PIL import Image

random.seed(11)

# ------------------------------------------------------------------ weapon icons
# One character per pixel, 16 x 16. '.' is empty.
PALETTE = {
    "k": (30, 28, 40, 255),      # outline
    "s": (214, 222, 232, 255),   # steel
    "S": (255, 255, 255, 255),   # steel highlight
    "d": (140, 150, 168, 255),   # steel shade
    "w": (140, 92, 52, 255),     # wood
    "W": (176, 124, 72, 255),    # wood light
    "g": (232, 184, 72, 255),    # gold
    "r": (176, 56, 60, 255),     # red wrap
}
ICONS = {
    "sword": [
        "..............kk",
        ".............kSk",
        "............kSsk",
        "...........kSsk.",
        "..........kSsk..",
        ".........kSsk...",
        "........kSsk....",
        ".......kSsk.....",
        "..kk..kSsk......",
        ".kgk.kSsk.......",
        "..kgkksk........",
        "...kgggk........",
        "..kwkgkgk.......",
        ".kwwk.kgk.......",
        "kgwk...kk.......",
        "kkk.............",
    ],
    "dagger": [
        "................",
        "................",
        "................",
        "...........kk...",
        "..........kSk...",
        ".........kSsk...",
        "........kSsk....",
        ".......kSsk.....",
        "....kkkSsk......",
        "....kggsk.......",
        ".....kggk.......",
        "....krkgk.......",
        "...krrk.kk......",
        "..kgrk..........",
        "..kkk...........",
        "................",
    ],
    "greataxe": [
        "................",
        "......kkkk......",
        "....kkSssdkkk...",
        "...kSSsssddkWk..",
        "..kSssssdddkWk..",
        "..kSsssdddkWWk..",
        "..kssssddkWWk...",
        "...kkddkkWWk....",
        ".....kkkWWk.....",
        ".......kWWk.....",
        "......kWWk......",
        ".....kWWk.......",
        "....kWWk........",
        "...kwWk.........",
        "..kgwk..........",
        "..kkk...........",
    ],
    "spear": [
        "............kkk.",
        "...........kSSk.",
        "..........kSssk.",
        ".........kSssk..",
        ".........kssk...",
        "........kWkk....",
        ".......kWrk.....",
        "......kWWk......",
        ".....kWWk.......",
        "....kWWk........",
        "...kWWk.........",
        "..kWWk..........",
        ".kWWk...........",
        "kWWk............",
        "kwk.............",
        "kk..............",
    ],
}


def save(image, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.save(path)
    print(path, image.size)


def make_icons(folder):
    for name, rows in ICONS.items():
        image = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    image.putpixel((x, y), PALETTE[ch])
        save(image, os.path.join(folder, name + ".png"))


# ------------------------------------------------------------------ slash crescent
def make_slash(path, size=48, frames=5):
    """A white crescent sweeping from top to bottom on the right of the frame,
    as seen when swinging towards the right. The game rotates and tints it."""
    sheet = Image.new("RGBA", (size * frames, size), (0, 0, 0, 0))
    centre = (size * 0.18, size * 0.5)
    outer = size * 0.72
    # (start angle, end angle, thickness share, brightness) in degrees, 0 = right
    steps = [(-70, -25, 0.55, 255), (-70, 25, 0.9, 255), (-65, 70, 1.0, 255), (-10, 70, 0.6, 200), (40, 70, 0.3, 130)]
    for f, (a0, a1, thick, alpha) in enumerate(steps):
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - centre[0], y + 0.5 - centre[1]
                r = math.hypot(dx, dy)
                angle = math.degrees(math.atan2(dy, dx))
                if not (a0 <= angle <= a1) or r > outer:
                    continue
                # thickest in the middle of the arc, tapering to a point at both ends
                along = (angle - a0) / (a1 - a0)
                width = size * 0.2 * thick * math.sin(math.pi * along) ** 0.7
                inner = outer - width
                if r < inner or width < 0.8:
                    continue
                edge = (r - inner) / max(width, 0.001)          # 0 at the inside, 1 at the outside
                shade = 255 if edge > 0.45 else 205
                sheet.putpixel((f * size + x, y), (shade, shade, 255, alpha))
    save(sheet, path)


# ------------------------------------------------------------------ magic burst
def make_burst(path, size=96, frames=6):
    """The power slash: a ring of light that widens, with runes on it and a star inside."""
    sheet = Image.new("RGBA", (size * frames, size), (0, 0, 0, 0))
    c = size / 2.0
    for f in range(frames):
        t = f / (frames - 1)
        radius = size * (0.14 + 0.32 * (1 - (1 - t) ** 2))
        thickness = 4.5 * (1 - t) + 1.2
        alpha = int(255 * (1 - t ** 2 * 0.75))
        turn = t * 0.9
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - c, y + 0.5 - c
                r = math.hypot(dx, dy)
                angle = math.atan2(dy, dx)
                pixel = None
                if abs(r - radius) <= thickness / 2.0:                      # the ring
                    pixel = (150, 210, 255, alpha) if abs(r - radius) > thickness / 4.0 else (255, 255, 255, alpha)
                elif abs(r - radius * 0.72) <= 0.7 and f < 4:               # a thin inner ring
                    if int((angle + turn) / (math.pi / 12)) % 2 == 0:       # dashed
                        pixel = (110, 150, 255, int(alpha * 0.8))
                else:
                    # eight rays of a star, shrinking as the ring grows
                    ray = (angle + turn) % (math.pi / 4)
                    ray = min(ray, math.pi / 4 - ray)
                    if r < radius * 0.6 * (1 - t) + 3 and ray * r < 0.9:
                        pixel = (235, 245, 255, alpha)
                if pixel:
                    sheet.putpixel((f * size + x, y), pixel)
        # rune marks riding on the ring
        for k in range(8):
            angle = k * math.pi / 4 + turn * 2
            px, py = c + math.cos(angle) * radius, c + math.sin(angle) * radius
            for ox in (-1, 0, 1):
                for oy in (-1, 0, 1):
                    if abs(ox) + abs(oy) <= 1:
                        x, y = int(px + ox), int(py + oy)
                        if 0 <= x < size and 0 <= y < size:
                            sheet.putpixel((f * size + x, y), (255, 240, 170, alpha))
        # loose sparks thrown outwards on the later frames
        for k in range(10 if f >= 2 else 0):
            angle = random.uniform(0, math.tau)
            dist = radius + random.uniform(2, 8)
            x, y = int(c + math.cos(angle) * dist), int(c + math.sin(angle) * dist)
            if 0 <= x < size and 0 <= y < size:
                sheet.putpixel((f * size + x, y), (190, 225, 255, alpha))
    save(sheet, path)


# ------------------------------------------------------------------ sparkles
def make_sparkle(path, size=16, frames=4):
    """A small four-pointed twinkle that grows and fades. Tinted in the game."""
    sheet = Image.new("RGBA", (size * frames, size), (0, 0, 0, 0))
    lengths = [2, 5, 7, 4]
    alphas = [255, 255, 220, 140]
    for f in range(frames):
        cx, cy = f * size + size // 2, size // 2
        for d in range(-lengths[f], lengths[f] + 1):
            sheet.putpixel((cx + d, cy), (255, 255, 255, alphas[f]))
            sheet.putpixel((cx, cy + d), (255, 255, 255, alphas[f]))
        for d in (-1, 1):
            for e in (-1, 1):
                if lengths[f] >= 4:
                    sheet.putpixel((cx + d, cy + e), (255, 255, 255, alphas[f] // 2))
    save(sheet, path)


if __name__ == "__main__":
    make_icons("assets/weapons")
    make_slash("assets/fx/slash_arc.png")
    make_burst("assets/fx/magic_burst.png")
    make_sparkle("assets/fx/sparkle.png")
