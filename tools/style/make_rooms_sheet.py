"""Builds the review sheet of the room floors and walls, docs/design/style_rooms.png,
from the pictures of tools/style/make_rooms.py and the shots of the preview scene:

    python tools/style/make_rooms.py
    SHOT_OUT=<folder>/rp godot --path . res://tests/room_preview_shot.tscn
    python tools/style/make_rooms_sheet.py <folder>
"""
import os
import sys
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import make_style_proposal as style

ROOT = style.ROOT
SECTIONS = ["The Stone Halls", "The Mossy Cellars", "The Frozen Crypt", "The Sunken Vaults", "The Ember Depths",
            "The Bone Catacombs", "The Poison Sewers", "The Blood Keep", "The Obsidian Throne", "The Demon's Gate"]


def main(shots):
    def shot(name):
        return Image.open(os.path.join(shots, "rp_%s.png" % name)).convert("RGBA")

    sheet = Image.new("RGBA", (1960, 1820), (26, 28, 38, 255))
    draw = ImageDraw.Draw(sheet)
    gold = (232, 184, 72, 255)
    note = (200, 200, 214, 255)
    style.label(draw, (30, 20), "FLOOR MASTER   NEW STYLE: ROOM FLOORS AND WALLS", 28, gold)
    style.label(draw, (30, 58), "For approval. Shown in real rooms by a preview scene; the game does not use these pictures yet. Same layout as today to the pixel, so walls, doors and furniture stay where they are.", 14)

    style.label(draw, (30, 96), "1   THE SAME ROOM: TODAY, AND WITH THE NEW FLOOR AND WALLS   (1x)", 18)
    sheet.alpha_composite(shot("old"), (30, 126))
    sheet.alpha_composite(shot("new"), (690, 126))
    style.label(draw, (30, 492), "Quiet mid greys, low contrast, no black lines on the floor: the outlined furniture and creatures stand out. The wall tops are lighter blocks; one dark line marks where a wall drops to the floor.", 12, note)

    style.label(draw, (30, 530), "2   WITH THE TORCHLIGHT ON   (1x)", 18)
    sheet.alpha_composite(shot("dark"), (30, 560))
    style.label(draw, (690, 530), "3   FIXED: THE HERO IS DRAWN IN FRONT OF A NORTH DOOR'S BARS   (2x)", 18)
    door = shot("door").crop((240, 0, 400, 120))
    sheet.alpha_composite(door.resize((320, 240), Image.NEAREST), (690, 560))
    style.label(draw, (1030, 570), "The bars of every door used to be drawn above", 12, note)
    style.label(draw, (1030, 588), "everyone. The south, east and west doors are in", 12, note)
    style.label(draw, (1030, 606), "the wall in front, so that is right for them; the", 12, note)
    style.label(draw, (1030, 624), "north door is in the back wall, so now its bars", 12, note)
    style.label(draw, (1030, 642), "are drawn behind whoever stands in front of it.", 12, note)
    style.label(draw, (1030, 660), "This is already in the game, in both art styles.", 12, gold)

    style.label(draw, (30, 950), "4   THREE FLOOR PATTERNS, ONE PICKED PER ROOM: SQUARE TILES, WORN TILES, FLAGSTONES   (half size, and a corner at 2x)", 18)
    x = 30
    for i in (1, 2, 3):
        room = Image.open(os.path.join(ROOT, "docs", "design", "rooms", "room_%d.png" % i)).convert("RGBA")
        sheet.alpha_composite(room.resize((320, 180), Image.LANCZOS), (x, 980))
        sheet.alpha_composite(room.crop((0, 0, 160, 90)).resize((320, 180), Image.NEAREST), (x + 330, 980))
        x += 650

    style.label(draw, (30, 1190), "5   EACH SECTION RECOLOURS THE SAME PICTURES, AS IT DOES TODAY   (half size)", 18)
    for i in range(10):
        thumb = shot("s%d" % (i + 1)).resize((360, 203), Image.LANCZOS)
        px, py = 30 + (i % 5) * 380, 1222 + (i // 5) * 290
        sheet.alpha_composite(thumb, (px, py))
        style.label(draw, (px, py + 210), "%d  %s   floors %d-%d" % (i + 1, SECTIONS[i].upper(), i * 5 + 1, i * 5 + 5), 11, note)
    sheet.convert("RGB").save(os.path.join(ROOT, "docs", "design", "style_rooms.png"))
    print("wrote docs/design/style_rooms.png")


if __name__ == "__main__":
    main(sys.argv[1])
