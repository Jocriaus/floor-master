extends Control
## The always-visible display: health, mana, XP and level, coins, potions, floor.
## It only listens to the Events bus. Nothing in the game calls the HUD.

const BAR_TIME := 0.15               # seconds a bar takes to slide to its new value
const TOAST_TIME := 3.0              # seconds a message stays up
const LOW_HEALTH := 0.3              # share of health below which the screen edges glow red
const HEALTH_COLOR := Color(1.0, 1.0, 0.96)
const LOW_HEALTH_COLOR := Color(1.0, 0.4, 0.35)
const RELIC_ICON := preload("res://ui/relic_icon.gd")
const BAR_SHINE := preload("res://ui/bar_shine.gdshader")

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
@onready var status_label: Label = %StatusLabel
@onready var relic_row: HBoxContainer = %RelicRow
@onready var toast: Label = %Toast
@onready var weapon_icon: TextureRect = %WeaponIcon
@onready var vignette: ColorRect = %Vignette

var _pulse: Tween

var _toast_tween: Tween
var _spell_shown: StringName = Spells.STARTING
@onready var boss_bar: TextureProgressBar = %BossBar


func _ready() -> void:
	Events.player_hp_changed.connect(_on_hp_changed)
	Events.player_mana_changed.connect(_on_mana_changed)
	Events.xp_changed.connect(_on_xp_changed)
	Events.inventory_changed.connect(_on_inventory_changed)
	Events.floor_started.connect(_on_floor_started)
	Events.boss_appeared.connect(_on_boss_appeared)
	Events.bindings_changed.connect(_show_key_hints)
	Events.player_status_changed.connect(_on_status_changed)
	Events.relics_changed.connect(_show_relics)
	Events.relic_gained.connect(_on_relic_gained)
	Events.gear_gained.connect(func(id: StringName) -> void:
		show_toast("%s\n%s" % [Gear.title(id), Gear.text(id)]))
	Events.weapon_changed.connect(_on_weapon_changed)
	Events.spell_changed.connect(func(id: StringName) -> void:
		if id != Spells.STARTING or _spell_shown != Spells.STARTING:      # not at the start of a run
			show_toast("%s\n%s\n%d mana" % [Spells.title(id), Spells.text(id), int(Spells.ALL[id]["cost"])])
		_spell_shown = id)
	Events.levelled_up.connect(func(level: int) -> void: show_toast("Level %d\nHealth and mana restored" % level))
	weapon_icon.texture = Weapons.ALL[Run.weapon]["icon"]
	vignette.material.set_shader_parameter(&"strength", 0.0)
	# each bar gets its own copy of the glint, started at a different moment
	var bars: Array[TextureProgressBar] = [health_bar, mana_bar, xp_bar, boss_bar]
	for i in bars.size():
		var glint := ShaderMaterial.new()
		glint.shader = BAR_SHINE
		glint.set_shader_parameter(&"offset", i * 0.27)
		bars[i].material = glint
	_show_relics()
	_show_key_hints()
	_on_xp_changed(Run.xp, Run.xp_needed(), Run.level)
	_on_inventory_changed(Run.coins, Run.health_potions, Run.mana_potions)


func _slide(bar: TextureProgressBar, value: float, max_value: float) -> void:
	bar.max_value = max_value
	create_tween().tween_property(bar, "value", value, BAR_TIME)


func _on_hp_changed(hp: float, max_hp: float) -> void:
	_slide(health_bar, hp, max_hp)
	health_label.text = "%d/%d" % [ceili(hp), ceili(max_hp)]
	_warn_low_health(hp > 0.0 and hp < max_hp * LOW_HEALTH)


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
	show_toast("Floor %d
%s" % [floor_num, FloorThemes.name_of(floor_num)])
	_show_boss(false)


## The boss bar listens to this one boss directly, and hides when it dies.
static func roman(number: int) -> String:
	var text := ""
	var parts := [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"],
		[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	for part: Array in parts:
		while number >= part[0]:
			text += part[1]
			number -= part[0]
	return text


func _on_boss_appeared(boss: Enemy) -> void:
	# from its second coming a boss carries a number: Bone Warden II, III, ...
	boss_name.text = boss.stats.display_name + ("  " + roman(boss.rank + 1) if boss.rank > 0 else "")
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


func _on_status_changed(status: Status) -> void:
	if status.has(Status.Kind.BURN):
		status_label.text = "BURNING"
		status_label.modulate = Status.BURN_TINT
	elif status.has(Status.Kind.SLOW):
		status_label.text = "SLOWED"
		status_label.modulate = Status.SLOW_TINT
	else:
		status_label.text = ""


## One small gem per held relic, in the order they were found.
func _show_relics() -> void:
	for icon in relic_row.get_children():
		icon.queue_free()
	for id in Run.relics:
		var icon := Control.new()
		icon.set_script(RELIC_ICON)
		icon.set("relic_id", id)
		relic_row.add_child(icon)


func _on_relic_gained(id: StringName) -> void:
	show_toast("%s\n%s" % [Relics.title(id), Relics.text(id)])


## A message that fades in below the floor name and out again.
func show_toast(text: String) -> void:
	toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(TOAST_TIME)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)


## Below 30% health the number turns red and the edges of the screen pulse red.
func _warn_low_health(low: bool) -> void:
	health_label.modulate = LOW_HEALTH_COLOR if low else HEALTH_COLOR
	if low == (_pulse != null):
		return
	if _pulse:
		_pulse.kill()
		_pulse = null
		vignette.material.set_shader_parameter(&"strength", 0.0)
	else:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(vignette.material, "shader_parameter/strength", 0.75, 0.5)
		_pulse.tween_property(vignette.material, "shader_parameter/strength", 0.3, 0.5)


func is_warning_low_health() -> bool:
	return _pulse != null


func _on_weapon_changed(id: StringName) -> void:
	weapon_icon.texture = Weapons.ALL[id]["icon"]
	if id != Weapons.STARTING:
		show_toast("%s\n%s" % [Weapons.title(id), Weapons.text(id)])
