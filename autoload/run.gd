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
