class_name Relics
## The relics: passive items that last for the whole run. This is the one table
## to edit to add or rebalance one.
##
## "mul" values multiply a number of the game (1.25 = +25%); "add" values are
## added to one. The code asks Run.mod("name") and Run.bonus("name"); it never
## asks which relic the player holds, so a new relic needs no new code as long
## as it uses existing names.

const ALL := {
	&"whetstone": {"title": "Whetstone", "text": "Slashes hit 25% harder", "color": Color(0.8, 0.82, 0.88),
		"mul": {"slash_damage": 1.25}},
	&"swift_boots": {"title": "Swift Boots", "text": "Move 15% faster", "color": Color(0.45, 0.8, 0.5),
		"mul": {"speed": 1.15}},
	&"vampire_fang": {"title": "Vampire Fang", "text": "Each kill heals 3 health", "color": Color(0.85, 0.2, 0.3),
		"add": {"heal_on_kill": 3.0}},
	&"ember_blade": {"title": "Ember Blade", "text": "Slashes set enemies on fire", "color": Color(1.0, 0.55, 0.2),
		"add": {"slash_burn_time": 2.0}},
	&"frost_ring": {"title": "Frost Ring", "text": "The power slash slows enemies", "color": Color(0.55, 0.8, 1.0),
		"add": {"power_slow_time": 2.5}},
	&"mana_spring": {"title": "Mana Spring", "text": "Mana returns twice as fast", "color": Color(0.35, 0.45, 1.0),
		"mul": {"mana_regen": 2.0}},
	&"iron_heart": {"title": "Iron Heart", "text": "+40 maximum health", "color": Color(0.9, 0.4, 0.45),
		"add": {"max_hp": 40.0}},
	&"lucky_coin": {"title": "Lucky Coin", "text": "Enemies drop twice the coins", "color": Color(1.0, 0.85, 0.3),
		"mul": {"coins": 2.0}},
	&"thick_hide": {"title": "Thick Hide", "text": "Take 15% less damage", "color": Color(0.65, 0.5, 0.35),
		"mul": {"damage_taken": 0.85}},
	&"wind_charm": {"title": "Wind Charm", "text": "Dash again 40% sooner", "color": Color(0.7, 1.0, 0.95),
		"mul": {"dash_cooldown": 0.6}},
}


static func title(id: StringName) -> String:
	return ALL[id]["title"]


static func text(id: StringName) -> String:
	return ALL[id]["text"]


static func color(id: StringName) -> Color:
	return ALL[id]["color"]
