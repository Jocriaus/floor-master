class_name Gear
## Gear: what the hero wears on head, body and feet.
##
## Every run starts with nothing on. Pieces are found in treasure chests and
## bought in shops during the run, are worn at once (replacing what was in that
## slot) and are lost when the run ends, like relics. What lasts between runs
## is which pieces CAN turn up: each piece has an "unlock" condition on the
## player's lifetime records (Save.records), and only unlocked pieces are put
## into chests and shops. Nothing is stored for this: a piece is unlocked
## exactly when the records satisfy its condition.
##
## Effects use the same names as relics ("mul" multiplies, "add" adds);
## Run.mod() and Run.bonus() count the worn gear in.
##
## The last fifteen rows are outfits, five per slot: no effect at all, chosen on the hero page
## once unlocked, and worn from the start of a run until real gear replaces them.
##
## Looks: "shape" and "colors" (main, trim) are what tools/aseprite/make_gear.lua
## draws the picture from. It reads this file, so keep one piece per line pair
## in exactly this layout. A head piece's picture is also the hat on the hero;
## body and feet pieces dye their layer of the hero in the main colour.

const SLOTS: Array[StringName] = [&"head", &"body", &"feet"]
const SLOT_TITLES := {&"head": "Head", &"body": "Body", &"feet": "Feet"}
## Where a head piece sits, measured from the middle of the hero's sprite.
const HAT_OFFSET := Vector2(0, -19)
## How each kind of unlock condition reads; %d is the number to reach.
const UNLOCK_TEXTS := {
	"start": "Always available",
	"runs": "Finish %d runs",
	"wins": "Win %d runs",
	"best_floor": "Reach floor %d",
	"best_level": "Reach level %d in a run",
	"kills": "Beat %d enemies in total",
	"bosses": "Beat %d bosses in total",
	"elites": "Beat %d elite enemies in total",
	"coins": "Collect %d coins in total",
	"relics": "Find %d relics in total",
	"secrets": "Find %d secret basements",
	"chests": "Open %d treasure chests",
	"gear": "Wear %d pieces of gear in total",
	"fast_win": "Win a run in under %d minutes",
}

const ALL := {
	# ------------------------------------------------------------ head
	&"leather_cap": {"slot": &"head", "title": "Leather Cap", "shape": "cap", "colors": ["92603a", "684226"], "price": 15,
		"text": "+10 maximum health", "add": {"max_hp": 10.0}, "unlock": ["start", 0]},
	&"iron_helm": {"slot": &"head", "title": "Iron Helm", "shape": "helm", "colors": ["969eac", "606878"], "price": 30,
		"text": "Take 8% less damage", "mul": {"damage_taken": 0.92}, "unlock": ["best_floor", 2]},
	&"wizard_hat": {"slot": &"head", "title": "Wizard Hat", "shape": "hat", "colors": ["6846aa", "e8b848"], "price": 30,
		"text": "Mana returns 30% faster", "mul": {"mana_regen": 1.3}, "unlock": ["best_level", 3]},
	&"crown": {"slot": &"head", "title": "Crown", "shape": "crown", "colors": ["ecbe46", "d63c46"], "price": 45,
		"text": "Enemies drop 25% more coins", "mul": {"coins": 1.25}, "unlock": ["wins", 1]},
	&"scout_hood": {"slot": &"head", "title": "Scout Hood", "shape": "hood", "colors": ["3e8254", "2c6240"], "price": 25,
		"text": "Move 5% faster", "mul": {"speed": 1.05}, "unlock": ["runs", 3]},
	&"bandana": {"slot": &"head", "title": "Red Bandana", "shape": "band", "colors": ["c8323c", "8c1e28"], "price": 20,
		"text": "Slashes hit 6% harder", "mul": {"slash_damage": 1.06}, "unlock": ["kills", 25]},
	&"horned_helm": {"slot": &"head", "title": "Horned Helm", "shape": "horned", "colors": ["7c8494", "ece4d0"], "price": 45,
		"text": "Slashes hit 12% harder", "mul": {"slash_damage": 1.12}, "unlock": ["bosses", 3]},
	&"miner_cap": {"slot": &"head", "title": "Miner Cap", "shape": "cap", "colors": ["e0b030", "fff0a0"], "price": 25,
		"text": "Enemies drop 15% more coins", "mul": {"coins": 1.15}, "unlock": ["coins", 100]},
	&"frost_hood": {"slot": &"head", "title": "Frost Hood", "shape": "hood", "colors": ["78b4e6", "d2ecff"], "price": 35,
		"text": "The power slash slows for 1 second", "add": {"power_slow_time": 1.0}, "unlock": ["relics", 3]},
	&"ember_circlet": {"slot": &"head", "title": "Ember Circlet", "shape": "band", "colors": ["f08228", "ffd25a"], "price": 40,
		"text": "Slashes burn for 1 second", "add": {"slash_burn_time": 1.0}, "unlock": ["best_floor", 4]},
	&"sage_hat": {"slot": &"head", "title": "Sage Hat", "shape": "hat", "colors": ["2e62b4", "c8dcff"], "price": 35,
		"text": "+20 maximum mana", "add": {"max_mana": 20.0}, "unlock": ["best_level", 5]},
	&"knight_helm": {"slot": &"head", "title": "Knight Helm", "shape": "helm", "colors": ["5a78aa", "c8d2e6"], "price": 45,
		"text": "+30 maximum health", "add": {"max_hp": 30.0}, "unlock": ["kills", 150]},
	&"bone_crown": {"slot": &"head", "title": "Bone Crown", "shape": "crown", "colors": ["e6dcc8", "786450"], "price": 40,
		"text": "Each kill heals 1 health", "add": {"heal_on_kill": 1.0}, "unlock": ["elites", 5]},
	&"shadow_hood": {"slot": &"head", "title": "Shadow Hood", "shape": "hood", "colors": ["3c3250", "6e5a8c"], "price": 35,
		"text": "Dash again 15% sooner", "mul": {"dash_cooldown": 0.85}, "unlock": ["secrets", 1]},
	&"scholar_cap": {"slot": &"head", "title": "Scholar Cap", "shape": "cap", "colors": ["284682", "e8b848"], "price": 35,
		"text": "Gain 15% more experience", "mul": {"xp": 1.15}, "unlock": ["runs", 10]},
	&"master_crown": {"slot": &"head", "title": "Master Crown", "shape": "crown", "colors": ["b4283c", "ecbe46"], "price": 60,
		"text": "Take 12% less damage", "mul": {"damage_taken": 0.88}, "unlock": ["wins", 3]},
	# ------------------------------------------------------------ body
	&"padded_vest": {"slot": &"body", "title": "Padded Vest", "shape": "shirt", "colors": ["b89668", "8c6e46"], "price": 15,
		"text": "+10 maximum health", "add": {"max_hp": 10.0}, "unlock": ["start", 0]},
	&"cloak": {"slot": &"body", "title": "Traveller's Cloak", "shape": "cloak", "colors": ["4c9e60", "e8b848"], "price": 25,
		"text": "Move 6% faster", "mul": {"speed": 1.06}, "unlock": ["runs", 1]},
	&"chainmail": {"slot": &"body", "title": "Chainmail", "shape": "armor", "colors": ["9ea8bc", "5c6474"], "price": 35,
		"text": "+25 maximum health", "add": {"max_hp": 25.0}, "unlock": ["best_floor", 3]},
	&"apprentice_robe": {"slot": &"body", "title": "Apprentice Robe", "shape": "cloak", "colors": ["466ec8", "c8dcff"], "price": 30,
		"text": "+15 maximum mana", "add": {"max_mana": 15.0}, "unlock": ["kills", 75]},
	&"thief_jacket": {"slot": &"body", "title": "Thief Jacket", "shape": "shirt", "colors": ["46465a", "b4b4c8"], "price": 30,
		"text": "Enemies drop 20% more coins", "mul": {"coins": 1.2}, "unlock": ["chests", 3]},
	&"brawler_wrap": {"slot": &"body", "title": "Brawler Wrap", "shape": "shirt", "colors": ["c84632", "ffd2a0"], "price": 30,
		"text": "Slashes hit 8% harder", "mul": {"slash_damage": 1.08}, "unlock": ["bosses", 1]},
	&"scale_mail": {"slot": &"body", "title": "Scale Mail", "shape": "armor", "colors": ["5a966e", "2c5a40"], "price": 40,
		"text": "Take 10% less damage", "mul": {"damage_taken": 0.9}, "unlock": ["elites", 1]},
	&"ember_cloak": {"slot": &"body", "title": "Ember Cloak", "shape": "cloak", "colors": ["e66e28", "ffd25a"], "price": 45,
		"text": "Slashes burn for 1.5 seconds", "add": {"slash_burn_time": 1.5}, "unlock": ["best_floor", 5]},
	&"frost_robe": {"slot": &"body", "title": "Frost Robe", "shape": "cloak", "colors": ["8cc8f0", "ffffff"], "price": 45,
		"text": "The power slash slows for 1.5 seconds", "add": {"power_slow_time": 1.5}, "unlock": ["relics", 10]},
	&"plate_armor": {"slot": &"body", "title": "Plate Armor", "shape": "armor", "colors": ["c8d2e6", "6e7896"], "price": 55,
		"text": "+45 maximum health", "add": {"max_hp": 45.0}, "unlock": ["kills", 300]},
	&"vampire_cape": {"slot": &"body", "title": "Vampire Cape", "shape": "cloak", "colors": ["961e32", "281420"], "price": 50,
		"text": "Each kill heals 2 health", "add": {"heal_on_kill": 2.0}, "unlock": ["bosses", 6]},
	&"wind_tunic": {"slot": &"body", "title": "Wind Tunic", "shape": "shirt", "colors": ["50beb4", "d2fff0"], "price": 45,
		"text": "Dash again 20% sooner", "mul": {"dash_cooldown": 0.8}, "unlock": ["secrets", 3]},
	&"arcane_robe": {"slot": &"body", "title": "Arcane Robe", "shape": "cloak", "colors": ["8246c8", "f0c8ff"], "price": 50,
		"text": "Mana returns 50% faster", "mul": {"mana_regen": 1.5}, "unlock": ["best_level", 7]},
	&"gilded_plate": {"slot": &"body", "title": "Gilded Plate", "shape": "armor", "colors": ["e6be46", "a07828"], "price": 55,
		"text": "Enemies drop 30% more coins", "mul": {"coins": 1.3}, "unlock": ["coins", 700]},
	&"scholar_coat": {"slot": &"body", "title": "Scholar Coat", "shape": "shirt", "colors": ["283c78", "e8b848"], "price": 45,
		"text": "Gain 20% more experience", "mul": {"xp": 1.2}, "unlock": ["runs", 20]},
	&"champion_mail": {"slot": &"body", "title": "Champion Mail", "shape": "armor", "colors": ["b43232", "ecbe46"], "price": 60,
		"text": "Slashes hit 15% harder", "mul": {"slash_damage": 1.15}, "unlock": ["wins", 2]},
	# ------------------------------------------------------------ feet
	&"worn_shoes": {"slot": &"feet", "title": "Worn Shoes", "shape": "boot", "colors": ["a08260", "6e5840"], "price": 15,
		"text": "Move 3% faster", "mul": {"speed": 1.03}, "unlock": ["start", 0]},
	&"leather_boots": {"slot": &"feet", "title": "Leather Boots", "shape": "boot", "colors": ["6e4228", "96643c"], "price": 25,
		"text": "Dash again 15% sooner", "mul": {"dash_cooldown": 0.85}, "unlock": ["gear", 3]},
	&"duelist_boots": {"slot": &"feet", "title": "Duelist Boots", "shape": "boot", "colors": ["b82c36", "ecbe46"], "price": 45,
		"text": "Slashes hit 10% harder", "mul": {"slash_damage": 1.1}, "unlock": ["elites", 15]},
	&"iron_greaves": {"slot": &"feet", "title": "Iron Greaves", "shape": "greave", "colors": ["969eac", "606878"], "price": 30,
		"text": "+15 maximum health", "add": {"max_hp": 15.0}, "unlock": ["chests", 10]},
	&"swift_sandals": {"slot": &"feet", "title": "Swift Sandals", "shape": "boot", "colors": ["e6c850", "fff0b4"], "price": 45,
		"text": "Move 8% faster", "mul": {"speed": 1.08}, "unlock": ["fast_win", 15]},
	&"miner_boots": {"slot": &"feet", "title": "Miner Boots", "shape": "boot", "colors": ["b48c32", "5a4628"], "price": 30,
		"text": "Enemies drop 15% more coins", "mul": {"coins": 1.15}, "unlock": ["coins", 300]},
	&"mage_slippers": {"slot": &"feet", "title": "Mage Slippers", "shape": "boot", "colors": ["8250be", "e8b848"], "price": 40,
		"text": "+15 maximum mana", "add": {"max_mana": 15.0}, "unlock": ["best_level", 9]},
	&"frost_treads": {"slot": &"feet", "title": "Frost Treads", "shape": "greave", "colors": ["8cc8f0", "ffffff"], "price": 35,
		"text": "The power slash slows for 1 second", "add": {"power_slow_time": 1.0}, "unlock": ["gear", 10]},
	&"ember_soles": {"slot": &"feet", "title": "Ember Soles", "shape": "boot", "colors": ["e66e28", "501e14"], "price": 40,
		"text": "Slashes burn for 1 second", "add": {"slash_burn_time": 1.0}, "unlock": ["kills", 500]},
	&"spiked_boots": {"slot": &"feet", "title": "Spiked Boots", "shape": "greave", "colors": ["4b4b5a", "d2d2dc"], "price": 40,
		"text": "Slashes hit 6% harder", "mul": {"slash_damage": 1.06}, "unlock": ["bosses", 10]},
	&"guardian_greaves": {"slot": &"feet", "title": "Guardian Greaves", "shape": "greave", "colors": ["5a78aa", "c8d2e6"], "price": 50,
		"text": "Take 7% less damage", "mul": {"damage_taken": 0.93}, "unlock": ["kills", 800]},
	&"pilgrim_sandals": {"slot": &"feet", "title": "Pilgrim Sandals", "shape": "boot", "colors": ["e6e6dc", "b4a078"], "price": 45,
		"text": "Each kill heals 1 health", "add": {"heal_on_kill": 1.0}, "unlock": ["relics", 20]},
	&"shadow_steps": {"slot": &"feet", "title": "Shadow Steps", "shape": "boot", "colors": ["322840", "6e5a8c"], "price": 50,
		"text": "Dash again 25% sooner", "mul": {"dash_cooldown": 0.75}, "unlock": ["secrets", 6]},
	&"scholar_shoes": {"slot": &"feet", "title": "Scholar Shoes", "shape": "boot", "colors": ["283c78", "e8b848"], "price": 40,
		"text": "Gain 10% more experience", "mul": {"xp": 1.1}, "unlock": ["runs", 35]},
	&"gold_boots": {"slot": &"feet", "title": "Gold Boots", "shape": "greave", "colors": ["e6be46", "a07828"], "price": 55,
		"text": "Enemies drop 25% more coins", "mul": {"coins": 1.25}, "unlock": ["coins", 1500]},
	&"master_treads": {"slot": &"feet", "title": "Master Treads", "shape": "greave", "colors": ["b4283c", "ecbe46"], "price": 60,
		"text": "Move 10% faster", "mul": {"speed": 1.1}, "unlock": ["wins", 5]},
	# ------------------------------------------------------------ outfits: looks only
	&"flower_crown": {"slot": &"head", "title": "Flower Crown", "shape": "band", "colors": ["f078b4", "64c864"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["chests", 25]},
	&"top_hat": {"slot": &"head", "title": "Top Hat", "shape": "tophat", "colors": ["282832", "c8323c"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["gear", 25]},
	&"party_hat": {"slot": &"head", "title": "Party Hat", "shape": "hat", "colors": ["f078b4", "ffe65a"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["runs", 2]},
	&"pumpkin_cap": {"slot": &"head", "title": "Pumpkin Cap", "shape": "cap", "colors": ["f08c28", "50a03c"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["kills", 50]},
	&"halo": {"slot": &"head", "title": "Halo", "shape": "band", "colors": ["fff0a0", "ffffff"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["wins", 4]},
	&"royal_robe": {"slot": &"body", "title": "Royal Robe", "shape": "cloak", "colors": ["783cb4", "ecbe46"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["bosses", 15]},
	&"pajamas": {"slot": &"body", "title": "Pajamas", "shape": "shirt", "colors": ["a0c8f0", "ffffff"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["best_level", 12]},
	&"hero_tunic": {"slot": &"body", "title": "Hero Tunic", "shape": "shirt", "colors": ["50aa46", "e8b848"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["runs", 7]},
	&"ghost_sheet": {"slot": &"body", "title": "Ghost Sheet", "shape": "cloak", "colors": ["f0f0f5", "b4b4c8"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["secrets", 2]},
	&"festival_coat": {"slot": &"body", "title": "Festival Coat", "shape": "shirt", "colors": ["d246b4", "ffe65a"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["coins", 2500]},
	&"bunny_slippers": {"slot": &"feet", "title": "Bunny Slippers", "shape": "boot", "colors": ["f5aac8", "ffffff"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["elites", 30]},
	&"clown_shoes": {"slot": &"feet", "title": "Clown Shoes", "shape": "boot", "colors": ["e63232", "ffe65a"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["runs", 15]},
	&"beach_sandals": {"slot": &"feet", "title": "Beach Sandals", "shape": "boot", "colors": ["3cc8dc", "fff0b4"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["fast_win", 10]},
	&"snow_boots": {"slot": &"feet", "title": "Snow Boots", "shape": "greave", "colors": ["e6f0ff", "8cb4f0"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["relics", 30]},
	&"lucky_socks": {"slot": &"feet", "title": "Lucky Socks", "shape": "boot", "colors": ["46b464", "ffffff"], "price": 0,
		"text": "Looks only", "outfit": true, "unlock": ["chests", 15]},
}


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]


static func icon(id: StringName) -> Texture2D:
	return load("res://assets/gear/%s.png" % id)


## The colour a body or feet piece dyes its layer of the hero in.
static func dye(id: StringName) -> Color:
	return Color(ALL[id]["colors"][0])


static func is_outfit(id: StringName) -> bool:
	return ALL[id].get("outfit", false)


## The pieces of one slot, in table order: real gear, or the outfits.
static func in_slot(slot: StringName, outfits := false) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in ALL:
		if ALL[id]["slot"] == slot and is_outfit(id) == outfits:
			ids.append(id)
	return ids


# ---------------------------------------------------------------- unlocking

## What must be done to unlock a piece, in words.
static func unlock_text(id: StringName) -> String:
	var unlock: Array = ALL[id]["unlock"]
	var words: String = UNLOCK_TEXTS[unlock[0]]
	return words % unlock[1] if words.contains("%d") else words


## Whether the given lifetime records (Save.records) unlock a piece.
static func is_unlocked(id: StringName, records: Dictionary = Save.records) -> bool:
	var unlock: Array = ALL[id]["unlock"]
	match unlock[0]:
		"start":
			return true
		"fast_win":
			var fastest := float(records.get("fastest_win", 0.0))
			return fastest > 0.0 and fastest < float(unlock[1]) * 60.0
		_:
			return float(records.get(unlock[0], 0)) >= float(unlock[1])


## Every unlocked piece, in table order.
static func unlocked(records: Dictionary = Save.records) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in ALL:
		if is_unlocked(id, records):
			ids.append(id)
	return ids


## A piece of real gear that is unlocked, not worn and not already lying
## somewhere in this run. An empty name when there is none.
static func next_find(rng: RandomNumberGenerator) -> StringName:
	var open: Array[StringName] = []
	for id: StringName in ALL:
		if not is_outfit(id) and is_unlocked(id) and not Run.gear_seen.has(id):
			open.append(id)
	if open.is_empty():
		return &""
	var pick := open[rng.randi() % open.size()]
	Run.gear_seen.append(pick)
	return pick


# ---------------------------------------------------------------- effects

## All "mul" values of the worn pieces for this name, multiplied. 1 if none.
static func mul(key: StringName) -> float:
	var total := 1.0
	for id: StringName in Run.gear_worn.values():
		total *= float(ALL[id].get("mul", {}).get(key, 1.0))
	return total


## All "add" values of the worn pieces for this name, summed. 0 if none.
static func add(key: StringName) -> float:
	var total := 0.0
	for id: StringName in Run.gear_worn.values():
		total += float(ALL[id].get("add", {}).get(key, 0.0))
	return total
