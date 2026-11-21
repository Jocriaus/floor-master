extends Control
## The always-visible display: health, mana, XP and level, coins, potions, floor.
## It only listens to the Events bus. Nothing in the game calls the HUD.

const BAR_TIME := 0.15               # seconds a bar takes to slide to its new value

@onready var health_bar: TextureProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var mana_bar: TextureProgressBar = %ManaBar
@onready var mana_label: Label = %ManaLabel
@onready var xp_bar: TextureProgressBar = %XpBar
@onready var level_label: Label = %LevelLabel
@onready var coin_label: Label = %CoinLabel
@onready var health_potion_label: Label = %HealthPotionLabel
@onready var mana_potion_label: Label = %ManaPotionLabel
@onready var floor_label: Label = %FloorLabel
@onready var health_potion_key: Label = %HealthPotionKey
@onready var mana_potion_key: Label = %ManaPotionKey
@onready var boss_name: Label = %BossName
@onready var boss_bar: TextureProgressBar = %BossBar


func _ready() -> void:
	Events.player_hp_changed.connect(_on_hp_changed)
	Events.player_mana_changed.connect(_on_mana_changed)
	Events.xp_changed.connect(_on_xp_changed)
	Events.inventory_changed.connect(_on_inventory_changed)
	Events.floor_started.connect(_on_floor_started)
	Events.boss_appeared.connect(_on_boss_appeared)
	Events.bindings_changed.connect(_show_key_hints)
	_show_key_hints()
	_on_xp_changed(Run.xp, Run.xp_needed(), Run.level)
	_on_inventory_changed(Run.coins, Run.health_potions, Run.mana_potions)


func _slide(bar: TextureProgressBar, value: float, max_value: float) -> void:
	bar.max_value = max_value
	create_tween().tween_property(bar, "value", value, BAR_TIME)


func _on_hp_changed(hp: float, max_hp: float) -> void:
	_slide(health_bar, hp, max_hp)
	health_label.text = "%d/%d" % [ceili(hp), ceili(max_hp)]


func _on_mana_changed(mana: float, max_mana: float) -> void:
	_slide(mana_bar, mana, max_mana)
	mana_label.text = "%d/%d" % [int(mana), int(max_mana)]


func _on_xp_changed(xp: int, needed: int, level: int) -> void:
	_slide(xp_bar, xp, needed)
	level_label.text = "Lv %d" % level


func _on_inventory_changed(coins: int, health_potions: int, mana_potions: int) -> void:
	coin_label.text = str(coins)
	health_potion_label.text = "x%d" % health_potions
	mana_potion_label.text = "x%d" % mana_potions
	# dim a potion count the player cannot use
	health_potion_label.modulate.a = 1.0 if health_potions > 0 else 0.5
	mana_potion_label.modulate.a = 1.0 if mana_potions > 0 else 0.5


func _on_floor_started(floor_num: int, _layout: Dictionary) -> void:
	floor_label.text = "Floor %d" % floor_num
	_show_boss(false)


## The boss bar listens to this one boss directly, and hides when it dies.
func _on_boss_appeared(boss: Enemy) -> void:
	boss_name.text = boss.stats.display_name
	boss_bar.max_value = boss.health.max_hp
	boss_bar.value = boss.health.hp
	boss.health.changed.connect(func(hp: float, max_hp: float) -> void: _slide(boss_bar, hp, max_hp))
	boss.health.died.connect(_show_boss.bind(false))
	_show_boss(true)


func _show_boss(shown: bool) -> void:
	boss_name.visible = shown
	boss_bar.visible = shown


## The potion hints name whatever is bound right now, for the device last used.
func _show_key_hints() -> void:
	health_potion_key.text = Save.binding_text(&"use_health_potion", Save.last_device)
	mana_potion_key.text = Save.binding_text(&"use_mana_potion", Save.last_device)
