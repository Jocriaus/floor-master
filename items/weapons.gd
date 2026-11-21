class_name Weapons
## The weapons. The player holds one at a time; shops sell the others.
##
## How a weapon fights is all in this table:
##   damage, cooldown, knockback   relative to the sword (1.0 = the same)
##   radius, offset                the hit is a circle of that radius, that many pixels in front
##   delay                         seconds between starting the attack and the hit landing
##   sheet, frames, time           the attack animation: an image with `frames` poses side by
##                                 side, each 112 x 112, played over `time` seconds
##   art_reach                     the reach (offset + radius) the animation was drawn for; if
##                                 radius or offset change, the animation is scaled to match
## The animations are made in Aseprite: the sources are in art/weapons/, and
## tools/aseprite/build_art.bat exports them to the sheets named here.

const ALL := {
	&"sword": {"title": "Sword", "text": "A balanced slash", "price": 0, "style": "slash",
		"icon": preload("res://assets/weapons/sword.png"),
		"sheet": preload("res://assets/fx/attack_sword.png"), "frames": 6, "time": 0.18, "art_reach": 45.0,
		"damage": 1.0, "cooldown": 1.0, "radius": 25.0, "offset": 20.0, "knockback": 1.0, "delay": 0.0},
	&"dagger": {"title": "Dagger", "text": "Quick stabs, short and light", "price": 22, "style": "stab",
		"icon": preload("res://assets/weapons/dagger.png"),
		"sheet": preload("res://assets/fx/attack_dagger.png"), "frames": 4, "time": 0.12, "art_reach": 35.0,
		"damage": 0.65, "cooldown": 0.55, "radius": 19.0, "offset": 16.0, "knockback": 0.6, "delay": 0.0},
	&"greataxe": {"title": "Greataxe", "text": "Raised, then a slow heavy chop", "price": 30, "style": "chop",
		"icon": preload("res://assets/weapons/greataxe.png"),
		"sheet": preload("res://assets/fx/attack_greataxe.png"), "frames": 7, "time": 0.315, "art_reach": 54.0,
		"damage": 1.9, "cooldown": 1.7, "radius": 32.0, "offset": 22.0, "knockback": 1.7, "delay": 0.14},
	&"spear": {"title": "Spear", "text": "A long thrust in a narrow line", "price": 26, "style": "thrust",
		"icon": preload("res://assets/weapons/spear.png"),
		"sheet": preload("res://assets/fx/attack_spear.png"), "frames": 5, "time": 0.18, "art_reach": 53.0,
		"damage": 1.1, "cooldown": 1.1, "radius": 17.0, "offset": 36.0, "knockback": 1.0, "delay": 0.05},
}
const STARTING: StringName = &"sword"
## What shops can offer.
const FOR_SALE: Array[StringName] = [&"dagger", &"greataxe", &"spear"]


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]
