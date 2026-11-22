"""Draws the placeholder art of the gear pieces: one 24 x 24 picture each, used
both as the icon and, for head pieces, as what the hero wears.

    python tools/make_gear_art.py

Head pieces sit with their lower edge on row 20, so the game can place every
hat with the same offset."""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "gear")
LINE = (30, 24, 38, 255)


def canvas():
    image = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    return image, ImageDraw.Draw(image)


def leather_cap():
    image, d = canvas()
    d.pieslice((3, 7, 20, 32), 180, 360, fill=(146, 96, 54, 255), outline=LINE)
    d.rectangle((3, 18, 20, 20), fill=(104, 66, 38, 255), outline=LINE)
    d.line((7, 11, 10, 9), fill=(186, 134, 84, 255))
    d.point((11, 6), fill=LINE)
    return image


def iron_helm():
    image, d = canvas()
    d.pieslice((3, 4, 20, 34), 180, 360, fill=(150, 158, 172, 255), outline=LINE)
    d.rectangle((3, 17, 20, 20), fill=(96, 104, 120, 255), outline=LINE)
    d.rectangle((11, 5, 12, 20), fill=(200, 206, 216, 255))
    d.line((6, 10, 8, 8), fill=(214, 220, 228, 255))
    d.point((5, 18), fill=(214, 220, 228, 255))
    d.point((18, 18), fill=(214, 220, 228, 255))
    return image


def wizard_hat():
    image, d = canvas()
    d.polygon([(13, 1), (6, 17), (18, 17)], fill=(104, 70, 170, 255), outline=LINE)
    d.ellipse((1, 14, 22, 20), fill=(84, 54, 146, 255), outline=LINE)
    d.rectangle((7, 14, 17, 15), fill=(232, 184, 72, 255))
    d.point((12, 8), fill=(250, 240, 160, 255))
    d.point((10, 11), fill=(250, 240, 160, 255))
    return image


def crown():
    image, d = canvas()
    d.polygon([(4, 20), (4, 10), (8, 15), (12, 8), (16, 15), (20, 10), (20, 20)],
              fill=(236, 190, 70, 255), outline=LINE)
    d.rectangle((4, 18, 20, 20), fill=(200, 150, 50, 255), outline=LINE)
    d.rectangle((11, 14, 13, 16), fill=(214, 60, 70, 255))
    d.point((6, 16), fill=(120, 200, 240, 255))
    d.point((18, 16), fill=(120, 200, 240, 255))
    return image


def cloak():
    image, d = canvas()
    d.polygon([(8, 3), (16, 3), (21, 21), (3, 21)], fill=(62, 130, 84, 255), outline=LINE)
    d.polygon([(10, 6), (14, 6), (15, 21), (9, 21)], fill=(44, 98, 64, 255))
    d.rectangle((10, 3, 14, 5), fill=(232, 184, 72, 255), outline=LINE)
    return image


def chainmail():
    image, d = canvas()
    d.polygon([(2, 6), (8, 3), (16, 3), (22, 6), (20, 11), (18, 10), (18, 21), (6, 21), (6, 10), (4, 11)],
              fill=(150, 158, 172, 255), outline=LINE)
    for y in range(7, 20, 3):
        for x in range(8 + (y % 2), 17, 3):
            d.point((x, y), fill=(92, 100, 116, 255))
    d.arc((9, 0, 15, 6), 0, 180, fill=LINE)
    return image


def boot(leather, cuff):
    image, d = canvas()
    d.polygon([(7, 3), (14, 3), (14, 14), (20, 16), (20, 21), (7, 21)], fill=leather, outline=LINE)
    d.rectangle((7, 3, 14, 6), fill=cuff, outline=LINE)
    d.line((8, 20, 19, 20), fill=LINE)
    d.line((9, 9, 9, 13), fill=tuple(min(c + 50, 255) for c in leather[:3]) + (255,))
    return image


def leather_boots():
    return boot((110, 66, 40, 255), (150, 100, 60, 255))


def duelist_boots():
    return boot((184, 44, 54, 255), (236, 190, 70, 255))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for make in (leather_cap, iron_helm, wizard_hat, crown, cloak, chainmail, leather_boots, duelist_boots):
        make().save(os.path.join(OUT, make.__name__ + ".png"))
        print("wrote", make.__name__)
