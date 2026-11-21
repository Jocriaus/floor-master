"""Prepares the editor pictures taken by plugin.gd for the guide: draws a
numbered box round each part recorded in marks.json, and shrinks the
full-window pictures to a sensible width.

    python tools/editor_shots/annotate.py <folder with the raw pictures> docs/guide/editor

Needs Pillow. The numbers match the lists under each picture in the guide.
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

SRC, OUT = sys.argv[1], sys.argv[2]
FULL_WIDTH = 1600                      # full-window pictures are shrunk to this
BOX = (255, 176, 59, 255)              # amber: stands out on the editor's dark theme
BADGE_TEXT = (24, 20, 12, 255)

os.makedirs(OUT, exist_ok=True)
marks = json.load(open(os.path.join(SRC, "marks.json"), encoding="utf-8"))


def font(size):
    for name in ("arialbd.ttf", "segoeuib.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


for file in sorted(os.listdir(SRC)):
    if not file.endswith(".png"):
        continue
    name = file[:-4]
    image = Image.open(os.path.join(SRC, file)).convert("RGBA")
    if name in marks:
        draw = ImageDraw.Draw(image)
        badge = max(34, image.width // 60)
        face = font(int(badge * 0.62))
        for label, (x, y, w, h) in marks[name].items():
            number = label.split(" ")[0]
            x0, y0, x1, y1 = int(x) + 3, int(y) + 3, int(x + w) - 3, int(y + h) - 3
            for grow in range(4):                                   # a 4-pixel outline
                draw.rectangle((x0 - grow, y0 - grow, x1 + grow, y1 + grow), outline=BOX)
            # the number sits in the box's top right corner, clear of the titles on the left
            bx, by = x1 - badge - 8, y0 + 8
            draw.ellipse((bx, by, bx + badge, by + badge), fill=BOX)
            tw = draw.textlength(number, font=face)
            draw.text((bx + (badge - tw) / 2, by + badge * 0.14), number, font=face, fill=BADGE_TEXT)
    if image.width > FULL_WIDTH:
        image = image.resize((FULL_WIDTH, round(image.height * FULL_WIDTH / image.width)), Image.LANCZOS)
    image.convert("RGB").save(os.path.join(OUT, file), optimize=True)
    print(name, image.size, "marked" if name in marks else "")
