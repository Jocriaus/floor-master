"""Draws the small pixel-art images that the Unity project did not have:
weapon icons, the burst of the power slash, sparkles. (The weapons' attack
animations are made with Aseprite: see tools/aseprite/.)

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
    make_burst("assets/fx/magic_burst.png")
    make_sparkle("assets/fx/sparkle.png")
