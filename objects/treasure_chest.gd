class_name TreasureChest
extends Prop
## A chest. Slash it once and the loot jumps out. The numbers below are the
## treasure room's; the chests that furnish other rooms get smaller ones.

signal opened(chest: TreasureChest)

const OPENED_TINT := Color(0.45, 0.45, 0.5)

@export var coins_min := 8
@export var coins_max := 14
## How many separate coin pickups the coins are split into.
@export var coin_piles := 4
@export_range(0.0, 1.0) var health_potion_chance := 1.0
## How often a piece of gear the player does not own yet comes out as well.
@export_range(0.0, 1.0) var gear_chance := 0.35
@export_range(0.0, 1.0) var mana_potion_chance := 0.5

var is_open := false

@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	super()
	hurtbox.hit.connect(_on_hit)


func _on_hit(_damage: float, _from: Vector2, _knockback: float) -> void:
	if is_open:
		return
	is_open = true
	Sfx.play(&"chest_open")
	hurtbox.set_deferred("monitorable", false)
	# a squash, then the chest stays behind, darker, as a sign it is empty
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 0.8), 0.07)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)
	tween.parallel().tween_property(self, "modulate", OPENED_TINT, 0.2)
	opened.emit(self)
