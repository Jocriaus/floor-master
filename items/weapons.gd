class_name Weapons
## The weapons. The player holds one at a time; shops sell the others.
## Every number is relative to the starting sword (1.0 = the same as the sword),
## except radius and offset, which are pixels: the hit is a circle of that
## radius, that far in front of the player.

const ALL := {
	&"sword": {"title": "Sword", "text": "Balanced in every way", "price": 0,
		"icon": preload("res://assets/weapons/sword.png"), "color": Color(1.0, 1.0, 1.0),
		"damage": 1.0, "cooldown": 1.0, "radius": 25.0, "offset": 20.0, "knockback": 1.0},
	&"dagger": {"title": "Dagger", "text": "Very fast, short, light hits", "price": 22,
		"icon": preload("res://assets/weapons/dagger.png"), "color": Color(0.7, 1.0, 0.8),
		"damage": 0.65, "cooldown": 0.55, "radius": 19.0, "offset": 16.0, "knockback": 0.6},
	&"greataxe": {"title": "Greataxe", "text": "Slow, heavy, wide swings", "price": 30,
		"icon": preload("res://assets/weapons/greataxe.png"), "color": Color(1.0, 0.75, 0.45),
		"damage": 1.9, "cooldown": 1.7, "radius": 32.0, "offset": 22.0, "knockback": 1.7},
	&"spear": {"title": "Spear", "text": "Long reach in a narrow line", "price": 26,
		"icon": preload("res://assets/weapons/spear.png"), "color": Color(0.7, 0.85, 1.0),
		"damage": 1.1, "cooldown": 1.1, "radius": 17.0, "offset": 36.0, "knockback": 1.0},
}
const STARTING: StringName = &"sword"
## What shops can offer.
const FOR_SALE: Array[StringName] = [&"dagger", &"greataxe", &"spear"]


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]
