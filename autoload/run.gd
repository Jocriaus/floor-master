extends Node
## State of the current run. Survives scene changes; reset by start_new().

## The Demon King waits on this floor. Beating him wins the run; the player
## may then go on into the endless floors below.
const FINAL_FLOOR := 50
## The dungeon is cut into sections of this many floors. Each section has its
## own look (FloorThemes) and its own music.
const FLOORS_PER_SECTION := 5

## The seed the next run should use; -1 picks one at random. Set by the menus.
var next_seed := -1
var run_seed := 0
var floor_num := 1
var level := 1
var xp := 0
var coins := 0
var health_potions := 0
var mana_potions := 0
var kills := 0
## The relics held, as keys of Relics.ALL, in the order they were found.
var relics: Array[StringName] = []
## The gear worn in this run: slot -> key of Gear.ALL. Empty at the start of
## every run (but for the outfit chosen on the hero page, which does nothing).
var gear_worn := {}
## Gear that already lies somewhere in this run, so nothing is offered twice.
var gear_seen: Array[StringName] = []
## Counted during the run and added to the lifetime records when it ends;
## those records are what unlocks gear.
var bosses := 0
var elites := 0
var coins_collected := 0
var secrets := 0
var chests := 0
var gear_found := 0
## True when the seed came from today's date, the same for every player.
var daily := false
## The weapon in hand: a key of Weapons.ALL.
var weapon: StringName = Weapons.STARTING
## The mana attack the hero knows: a key of Spells.ALL.
var spell: StringName = Spells.STARTING
var time := 0.0               # seconds played, pauses not counted
## True once the Demon King is beaten and the player has gone on below him.
var endless := false
## What of this run has already been added to the lifetime records: a won run
## is recorded at the victory, and again (the difference only) when the
## endless floors finally end it. Empty until the first recording.
var banked := {}
## Set by the title screen's Continue button: the play scene then picks up the
## saved run instead of starting a new one.
var continuing := false


func _ready() -> void:
	Events.enemy_died.connect(func(enemy: Enemy) -> void:
		kills += 1
		if enemy.elite:
			elites += 1)
	Events.hatch_taken.connect(func(_target: Vector2) -> void:
		if _secret_floor != floor_num:      # down and back up is one secret
			_secret_floor = floor_num
			secrets += 1)


func start_new(seed_override := -1) -> void:
	run_seed = seed_override if seed_override >= 0 else randi()
	floor_num = 1
	level = 1
	xp = 0
	coins = 0
	health_potions = 0
	mana_potions = 0
	kills = 0
	time = 0.0
	bosses = 0
	elites = 0
	coins_collected = 0
	secrets = 0
	chests = 0
	gear_found = 0
	_secret_floor = 0
	endless = false
	banked = {}
	relics.clear()
	_offered.clear()
	gear_seen.clear()
	gear_worn.clear()
	for slot: StringName in Save.outfit:    # the chosen look: worn from the start, changes nothing
		gear_worn[slot] = Save.outfit[slot]
	Events.gear_changed.emit()
	set_weapon(Weapons.STARTING)
	set_spell(Spells.STARTING)
	Events.relics_changed.emit()
	Events.xp_changed.emit(xp, xp_needed(), level)
	Events.inventory_changed.emit(coins, health_potions, mana_potions)


## Everything a saved run needs from here, as plain data for the save file.
func to_data() -> Dictionary:
	var relic_names: Array[String] = []
	for id in relics:
		relic_names.append(String(id))
	var offered_names: Array[String] = []
	for id in _offered:
		offered_names.append(String(id))
	var seen_names: Array[String] = []
	for id in gear_seen:
		seen_names.append(String(id))
	var worn_names := {}
	for slot: StringName in gear_worn:
		worn_names[String(slot)] = String(gear_worn[slot])
	return {"seed": run_seed, "floor": floor_num, "level": level, "xp": xp, "coins": coins,
		"health_potions": health_potions, "mana_potions": mana_potions, "kills": kills, "time": time,
		"daily": daily, "weapon": String(weapon), "spell": String(spell), "relics": relic_names, "offered": offered_names,
		"endless": endless, "banked": banked, "gear": worn_names, "gear_seen": seen_names, "bosses": bosses, "elites": elites,
		"coins_collected": coins_collected, "secrets": secrets, "chests": chests, "gear_found": gear_found}


## Puts a saved run back. Whatever the file says is brought into range, and
## names the tables do not know are dropped.
func restore(data: Dictionary) -> void:
	run_seed = int(data.get("seed", 0))
	endless = data.get("endless") is bool and data.get("endless")
	banked = {}
	var stored_bank: Variant = data.get("banked")
	if stored_bank is Dictionary:
		for key: Variant in stored_bank:
			if stored_bank[key] is int or stored_bank[key] is float:
				banked[str(key)] = maxi(int(stored_bank[key]), 0)
	# below the Demon King only for a run that has beaten him
	floor_num = clampi(int(data.get("floor", 1)), 1, 9999 if endless else FINAL_FLOOR)
	level = maxi(int(data.get("level", 1)), 1)
	xp = clampi(int(data.get("xp", 0)), 0, xp_needed() - 1)
	coins = maxi(int(data.get("coins", 0)), 0)
	health_potions = maxi(int(data.get("health_potions", 0)), 0)
	mana_potions = maxi(int(data.get("mana_potions", 0)), 0)
	kills = maxi(int(data.get("kills", 0)), 0)
	time = maxf(float(data.get("time", 0.0)), 0.0)
	daily = bool(data.get("daily", false))
	relics.clear()
	_offered.clear()
	for entry: Variant in _as_array(data.get("relics")):
		var id := StringName(str(entry))
		if Relics.ALL.has(id) and not relics.has(id):
			relics.append(id)
	for entry: Variant in _as_array(data.get("offered")):
		var id := StringName(str(entry))
		if Relics.ALL.has(id) and not _offered.has(id):
			_offered.append(id)
	bosses = maxi(int(data.get("bosses", 0)), 0)
	elites = maxi(int(data.get("elites", 0)), 0)
	coins_collected = maxi(int(data.get("coins_collected", 0)), 0)
	secrets = maxi(int(data.get("secrets", 0)), 0)
	chests = maxi(int(data.get("chests", 0)), 0)
	gear_found = maxi(int(data.get("gear_found", 0)), 0)
	_secret_floor = 0
	gear_seen.clear()
	gear_worn.clear()
	for entry: Variant in _as_array(data.get("gear_seen")):
		var id := StringName(str(entry))
		if Gear.ALL.has(id) and not gear_seen.has(id):
			gear_seen.append(id)
	var worn: Variant = data.get("gear")
	if worn is Dictionary:
		for key: Variant in worn:
			var slot := StringName(str(key))
			var id := StringName(str(worn[key]))
			# a piece must exist, fit the slot and be unlocked: the file cannot hand out gear
			if Gear.SLOTS.has(slot) and Gear.ALL.has(id) and Gear.ALL[id]["slot"] == slot and Gear.is_unlocked(id):
				gear_worn[slot] = id
	Events.gear_changed.emit()
	var weapon_id := StringName(str(data.get("weapon", "")))
	set_weapon(weapon_id if Weapons.ALL.has(weapon_id) else Weapons.STARTING)
	var spell_id := StringName(str(data.get("spell", "")))
	set_spell(spell_id if Spells.ALL.has(spell_id) else Spells.STARTING)
	Events.relics_changed.emit()
	Events.xp_changed.emit(xp, xp_needed(), level)
	Events.inventory_changed.emit(coins, health_potions, mana_potions)


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


## The run as one number, for the history and for comparing runs: how deep,
## how much was beaten, and for a win how fast.
const SCORE_PER_FLOOR := 1000
const SCORE_PER_LEVEL := 100
const SCORE_PER_KILL := 10
const SCORE_PER_ELITE := 50
const SCORE_PER_BOSS := 300
const SCORE_PER_SECRET := 200
const SCORE_FOR_WIN := 3000
## A win under this many seconds earns two more points for every second saved.
const SCORE_PAR_TIME := 7200.0


## Which section of the dungeon a floor is in, counted from 0.
static func section_of(floor_number: int) -> int:
	return (maxi(floor_number, 1) - 1) / FLOORS_PER_SECTION


func score(won: bool) -> int:
	var total := (floor_num - 1) * SCORE_PER_FLOOR + (level - 1) * SCORE_PER_LEVEL + kills * SCORE_PER_KILL \
		+ elites * SCORE_PER_ELITE + bosses * SCORE_PER_BOSS + secrets * SCORE_PER_SECRET + coins_collected
	if won:
		total += SCORE_FOR_WIN + SCORE_PER_FLOOR + roundi(maxf(SCORE_PAR_TIME - time, 0.0) * 2.0)
	return total


## XP needed to go from the current level to the next (Unity: level * 100).
func xp_needed() -> int:
	return level * 100


## Adds XP and levels up as many times as it pays for. Leftover XP carries over.
func add_xp(amount: int) -> void:
	xp += roundi(amount * mod(&"xp"))
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		Events.levelled_up.emit(level)
	Events.xp_changed.emit(xp, xp_needed(), level)


## Adds a picked-up item to the run.
func collect(kind: Pickup.Kind, amount: int) -> void:
	match kind:
		Pickup.Kind.COIN:
			coins += amount
			coins_collected += amount
		Pickup.Kind.HEALTH_POTION:
			health_potions += amount
		Pickup.Kind.MANA_POTION:
			mana_potions += amount
	Events.inventory_changed.emit(coins, health_potions, mana_potions)


## Pays if the run has enough coins. Returns whether it did.
func spend_coins(price: int) -> bool:
	if coins < price:
		return false
	coins -= price
	Events.inventory_changed.emit(coins, health_potions, mana_potions)
	return true


## Takes one potion out of the bag. Returns false if there is none.
func take_potion(kind: Pickup.Kind) -> bool:
	match kind:
		Pickup.Kind.HEALTH_POTION when health_potions > 0:
			health_potions -= 1
		Pickup.Kind.MANA_POTION when mana_potions > 0:
			mana_potions -= 1
		_:
			return false
	Events.inventory_changed.emit(coins, health_potions, mana_potions)
	return true


func set_spell(id: StringName) -> void:
	spell = id
	Events.spell_changed.emit(id)


func set_weapon(id: StringName) -> void:
	weapon = id
	Events.weapon_changed.emit(id)


# ---------------------------------------------------------------- gear

var _secret_floor := 0                     # the floor whose basement was already counted


## Puts a piece on, in place of whatever was in its slot. The old piece is gone.
func wear_gear(id: StringName) -> void:
	if not Gear.ALL.has(id):
		return
	gear_worn[Gear.ALL[id]["slot"]] = id
	if not gear_seen.has(id):
		gear_seen.append(id)
	if not Gear.is_outfit(id):
		gear_found += 1
	Events.gear_gained.emit(id)
	Events.gear_changed.emit()


## The piece worn in a slot, or an empty name.
func worn(slot: StringName) -> StringName:
	return gear_worn.get(slot, &"")


# ---------------------------------------------------------------- relics

var _offered: Array[StringName] = []       # relics already lying somewhere in this run


func add_relic(id: StringName) -> void:
	if relics.has(id):
		return
	relics.append(id)
	Events.relic_gained.emit(id)
	Events.relics_changed.emit()


## All "mul" values of the held relics and the worn gear for this name,
## multiplied. 1 if none.
func mod(key: StringName) -> float:
	var total := Gear.mul(key)
	for id in relics:
		total *= float(Relics.ALL[id].get("mul", {}).get(key, 1.0))
	return total


## All "add" values of the held relics and the worn gear for this name,
## summed. 0 if none.
func bonus(key: StringName) -> float:
	var total := Gear.add(key)
	for id in relics:
		total += float(Relics.ALL[id].get("add", {}).get(key, 0.0))
	return total


## Picks a relic the run has not seen yet, or an empty name when none is left.
func next_relic(rng: RandomNumberGenerator) -> StringName:
	var open: Array[StringName] = []
	for id: StringName in Relics.ALL:
		if not relics.has(id) and not _offered.has(id):
			open.append(id)
	if open.is_empty():
		return &""
	var pick := open[rng.randi() % open.size()]
	_offered.append(pick)
	return pick


## The seed everyone gets today (UTC), so daily runs can be compared.
static func daily_seed() -> int:
	return absi(hash("floor-master " + Time.get_date_string_from_system(true)))
