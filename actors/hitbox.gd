class_name Hitbox
extends Area2D
## An area that damages every Hurtbox it touches. Its collision mask decides whose.

@export var damage := 10.0
@export var knockback := 120.0
## An effect every hit brings with it, and for how long. Relics switch this on.
@export var inflicts := Status.Kind.NONE
@export var inflict_time := 0.0
## Damage per second, for burn.
@export var inflict_strength := 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox:
		(area as Hurtbox).take_hit(damage, global_position, knockback, inflicts, inflict_time, inflict_strength)
