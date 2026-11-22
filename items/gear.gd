class_name Gear
## Gear: pieces the hero owns for good. A relic lasts one run; a piece of gear,
## once bought in a shop or found in a treasure chest, is kept in the save file
## and can be worn in every run after that, one piece per slot.
##
## Effects use the same names as relics ("mul" multiplies, "add" adds), and
## Run.mod() and Run.bonus() count the worn gear in, so no other code needs to
## know that gear exists.
##
## Gear shows on the hero, whose picture is three layers (HeroSprite): a head
## piece is a hat drawn over the head, and a body or feet piece dyes its layer
## in the piece's "dye" colour.

const SLOTS: Array[StringName] = [&"head", &"body", &"feet"]
const SLOT_TITLES := {&"head": "Head", &"body": "Body", &"feet": "Feet"}
## Where a head piece sits, measured from the middle of the hero's sprite.
const HAT_OFFSET := Vector2(0, -19)

const ALL := {
	&"leather_cap": {"slot": &"head", "title": "Leather Cap", "text": "+10 maximum health", "price": 20,
		"add": {"max_hp": 10.0}},
	&"iron_helm": {"slot": &"head", "title": "Iron Helm", "text": "Take 8% less damage", "price": 40,
		"mul": {"damage_taken": 0.92}},
	&"wizard_hat": {"slot": &"head", "title": "Wizard Hat", "text": "Mana returns 30% faster", "price": 35,
		"mul": {"mana_regen": 1.3}},
	&"crown": {"slot": &"head", "title": "Crown", "text": "Enemies drop 25% more coins", "price": 55,
		"mul": {"coins": 1.25}},
	&"cloak": {"slot": &"body", "title": "Traveller's Cloak", "text": "Move 6% faster", "price": 30,
		"dye": Color(0.3, 0.62, 0.38), "mul": {"speed": 1.06}},
	&"chainmail": {"slot": &"body", "title": "Chainmail", "text": "+25 maximum health", "price": 45,
		"dye": Color(0.62, 0.66, 0.74), "add": {"max_hp": 25.0}},
	&"leather_boots": {"slot": &"feet", "title": "Leather Boots", "text": "Dash again 15% sooner", "price": 30,
		"dye": Color(0.34, 0.2, 0.12), "mul": {"dash_cooldown": 0.85}},
	&"duelist_boots": {"slot": &"feet", "title": "Duelist Boots", "text": "Slashes hit 10% harder", "price": 50,
		"dye": Color(0.72, 0.16, 0.2), "mul": {"slash_damage": 1.1}},
}


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]


static func icon(id: StringName) -> Texture2D:
	return load("res://assets/gear/%s.png" % id)


## The pieces of one slot, in table order.
static func in_slot(slot: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in ALL:
		if ALL[id]["slot"] == slot:
			ids.append(id)
	return ids


## All "mul" values of the worn pieces for this name, multiplied. 1 if none.
static func mul(key: StringName) -> float:
	var total := 1.0
	for id: StringName in Save.gear_worn.values():
		total *= float(ALL[id].get("mul", {}).get(key, 1.0))
	return total


## All "add" values of the worn pieces for this name, summed. 0 if none.
static func add(key: StringName) -> float:
	var total := 0.0
	for id: StringName in Save.gear_worn.values():
		total += float(ALL[id].get("add", {}).get(key, 0.0))
	return total


## A piece the player does not own yet, or an empty name when there is none.
static func next_unowned(rng: RandomNumberGenerator) -> StringName:
	var open: Array[StringName] = []
	for id: StringName in ALL:
		if not Save.gear_owned.has(id):
			open.append(id)
	if open.is_empty():
		return &""
	return open[rng.randi() % open.size()]
