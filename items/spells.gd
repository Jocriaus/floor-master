class_name Spells
## The mana attacks. The hero knows one at a time; it is cast with the power
## slash button and paid for in mana. Every run starts with the Power Slash,
## and every shop sells one of the ten others, which replaces it for the rest
## of the run.
##
## "kind" says how the spell works:
##   ring   a burst round the hero that hits everything inside "radius"
##   bolt   "count" shots the way the hero faces, fanned over "arc" degrees
##   storm  "count" shots in every direction
##   seek   "count" shots, each at one of the nearest enemies
##   mend   no attack: heals "heal" of the hero's maximum health
## "damage" multiplies the hero's slash damage (per shot, for shots). "burn"
## and "slow" are seconds of that effect on whatever is hit. "knockback"
## multiplies how far a ring throws enemies. "look" is how shots are drawn
## (0 bone, 1 fire, 2 blade). "color" is the colour of the scroll in the shop,
## drawn by tools/aseprite/make_spells.lua, which reads this file: keep one
## spell per line pair in this layout.

const STARTING: StringName = &"power_slash"

const ALL := {
	&"power_slash": {"title": "Power Slash", "kind": "ring", "color": "e8b848", "price": 0, "cost": 20.0, "cooldown": 0.9,
		"text": "A heavy burst all round you", "damage": 2.5, "radius": 42.0},
	&"fire_bolt": {"title": "Fire Bolt", "kind": "bolt", "color": "f08228", "price": 24, "cost": 10.0, "cooldown": 0.45,
		"text": "A bolt of fire that burns what it hits", "damage": 1.6, "count": 1, "arc": 0.0, "speed": 300.0, "burn": 2.5, "look": 1},
	&"ice_lance": {"title": "Ice Lance", "kind": "bolt", "color": "a0dcff", "price": 26, "cost": 14.0, "cooldown": 0.6,
		"text": "A fast, hard lance of ice that slows", "damage": 2.2, "count": 1, "arc": 0.0, "speed": 430.0, "slow": 2.0, "look": 2},
	&"spread_shot": {"title": "Spread Shot", "kind": "bolt", "color": "d8d0b0", "price": 26, "cost": 15.0, "cooldown": 0.6,
		"text": "Three shots in a fan", "damage": 1.0, "count": 3, "arc": 36.0, "speed": 280.0, "look": 0},
	&"seeking_sparks": {"title": "Seeking Sparks", "kind": "seek", "color": "ffe65a", "price": 30, "cost": 18.0, "cooldown": 0.7,
		"text": "Three sparks, each at a nearby enemy", "damage": 1.1, "count": 3, "speed": 320.0, "look": 1},
	&"frost_nova": {"title": "Frost Nova", "kind": "ring", "color": "58b4f0", "price": 28, "cost": 25.0, "cooldown": 1.2,
		"text": "A wide burst of cold that slows", "damage": 1.2, "radius": 68.0, "slow": 3.0},
	&"flame_wave": {"title": "Flame Wave", "kind": "ring", "color": "e0462a", "price": 30, "cost": 24.0, "cooldown": 1.1,
		"text": "A burst of fire that sets enemies alight", "damage": 1.5, "radius": 54.0, "burn": 3.0},
	&"shockwave": {"title": "Shockwave", "kind": "ring", "color": "b4b9c6", "price": 24, "cost": 16.0, "cooldown": 0.8,
		"text": "A very wide blast that throws enemies back", "damage": 0.9, "radius": 84.0, "knockback": 2.2},
	&"blade_storm": {"title": "Blade Storm", "kind": "storm", "color": "8e6cd0", "price": 30, "cost": 25.0, "cooldown": 1.0,
		"text": "Ten blades fly out in every direction", "damage": 1.0, "count": 10, "speed": 240.0, "look": 2},
	&"bone_hail": {"title": "Bone Hail", "kind": "storm", "color": "ece4d0", "price": 34, "cost": 35.0, "cooldown": 1.4,
		"text": "Sixteen bones in every direction", "damage": 0.8, "count": 16, "speed": 200.0, "look": 0},
	&"mend": {"title": "Mend", "kind": "mend", "color": "4c9e60", "price": 32, "cost": 30.0, "cooldown": 1.5,
		"text": "Heals a quarter of your health", "heal": 0.25},
}


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]


static func icon(id: StringName) -> Texture2D:
	return load("res://assets/spells/%s.png" % id)


## Every spell a shop may sell: all but the one the hero starts with.
static func for_sale() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in ALL:
		if id != STARTING:
			ids.append(id)
	return ids
