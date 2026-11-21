extends Node
## State of the current run. Survives scene changes; reset by start_new().

const FINAL_FLOOR := 5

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
## True when the seed came from today's date, the same for every player.
var daily := false
## The weapon in hand: a key of Weapons.ALL.
var weapon: StringName = Weapons.STARTING
var time := 0.0               # seconds played, pauses not counted


func _ready() -> void:
	Events.enemy_died.connect(func(_enemy: Enemy) -> void: kills += 1)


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
	relics.clear()
	_offered.clear()
	set_weapon(Weapons.STARTING)
	Events.relics_changed.emit()
	Events.xp_changed.emit(xp, xp_needed(), level)
	Events.inventory_changed.emit(coins, health_potions, mana_potions)


## XP needed to go from the current level to the next (Unity: level * 100).
func xp_needed() -> int:
	return level * 100


## Adds XP and levels up as many times as it pays for. Leftover XP carries over.
func add_xp(amount: int) -> void:
	xp += amount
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


func set_weapon(id: StringName) -> void:
	weapon = id
	Events.weapon_changed.emit(id)


# ---------------------------------------------------------------- relics

var _offered: Array[StringName] = []       # relics already lying somewhere in this run


func add_relic(id: StringName) -> void:
	if relics.has(id):
		return
	relics.append(id)
	Events.relic_gained.emit(id)
	Events.relics_changed.emit()


## All "mul" values of the held relics for this name, multiplied. 1 if none.
func mod(key: StringName) -> float:
	var total := 1.0
	for id in relics:
		total *= float(Relics.ALL[id].get("mul", {}).get(key, 1.0))
	return total


## All "add" values of the held relics for this name, summed. 0 if none.
func bonus(key: StringName) -> float:
	var total := 0.0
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
