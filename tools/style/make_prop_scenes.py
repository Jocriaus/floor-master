"""Writes the scenes of the props that exist only in the new art style (the
broken table and the props of the lower sections), from their pictures.

    python tools/style/make_props.py         (draws the pictures first)
    python tools/style/make_prop_scenes.py

Each scene is objects/props/<name>.tscn. The picture is placed so that the
bottom of its paint is at the node's origin, the point Y-sort compares, and
its middle is at x = 0. A solid prop gets a collider: over its whole top for
things seen from above, at its base for things that stand upright.
Run it again after redrawing a picture: positions and colliders follow.
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")

# name: (script, collider). Collider "top" covers what is seen from above,
# "upright" only the foot of the thing, None makes it something to walk over or past.
PROPS = {
    "broken_table": ("prop", "top"),
    "mushrooms": ("prop", None),
    "mossy_log": ("prop", "upright"),
    "ice_crystal": ("prop", "upright"),
    "coffin": ("prop", "top"),
    "puddle": ("floor", None),
    "barnacle_urn": ("breakable", "upright"),
    "lava_crack": ("floor", None),
    "anvil": ("prop", "upright"),
    "skull_pile": ("prop", "upright"),
    "sarcophagus": ("prop", "top"),
    "sludge": ("floor", None),
    "toxic_barrel": ("breakable", "upright"),
    "cage": ("prop", "upright"),
    "candle_stand": ("prop", "upright"),
    "obsidian_spire": ("prop", "upright"),
    "gold_statue": ("prop", "upright"),
    "demon_statue": ("prop", "upright"),
    "brimstone": ("prop", "upright"),
}
SCRIPTS = {"prop": "res://objects/prop.gd", "floor": "res://objects/prop.gd", "breakable": "res://objects/breakable.gd"}


def scene(name, kind, collider):
    image = Image.open(os.path.join(ROOT, "assets", "props", name + ".png"))
    width, height = image.size
    x0, y0, x1, y1 = image.getbbox()
    painted_width, painted_height = x1 - x0, y1 - y0
    if kind == "floor":
        sprite_x, sprite_y = width / 2 - round((x0 + x1) / 2), height / 2 - round((y0 + y1) / 2)
    else:
        sprite_x, sprite_y = width / 2 - round((x0 + x1) / 2), height / 2 - y1
    lines = ["[gd_scene format=3]", "",
             '[ext_resource type="Script" path="%s" id="1"]' % SCRIPTS[kind],
             '[ext_resource type="Texture2D" path="res://assets/props/%s.png" id="2"]' % name]
    if collider:
        if collider == "top":
            size = (round(painted_width * 0.9), round(painted_height * 0.85))
        else:
            size = (round(painted_width * 0.8), round(min(max(painted_height * 0.4, 10), 22)))
        lines += ["", '[sub_resource type="RectangleShape2D" id="shape"]', "size = Vector2(%d, %d)" % size]
    title = "".join(part.capitalize() for part in name.split("_"))
    lines += ["", '[node name="%s" type="Node2D"]' % title, 'script = ExtResource("1")',
              "base_offset = %g" % (0 if kind == "floor" else painted_height / 2)]
    if kind == "floor":
        lines.append("on_floor = true")
    if collider:
        lines.append("solid = true")
    if kind == "breakable":
        lines += ["coin_chance = 0.4", "potion_chance = 0.06"]
    lines += ["", '[node name="Sprite2D" type="Sprite2D" parent="."]',
              "position = Vector2(%g, %g)" % (sprite_x, sprite_y), 'texture = ExtResource("2")']
    if collider:
        lines += ["", '[node name="Body" type="StaticBody2D" parent="."]', "",
                  '[node name="CollisionShape2D" type="CollisionShape2D" parent="Body"]',
                  "position = Vector2(0, %g)" % (-size[1] / 2), 'shape = SubResource("shape")']
    with open(os.path.join(ROOT, "objects", "props", name + ".tscn"), "w", encoding="utf-8", newline="\n") as out:
        out.write("\n".join(lines) + "\n")
    return painted_width, painted_height


if __name__ == "__main__":
    for prop_name, (script, solid_part) in PROPS.items():
        print("%-16s %-9s %-8s painted %d x %d" % ((prop_name, script, solid_part or "-") + scene(prop_name, script, solid_part)))
