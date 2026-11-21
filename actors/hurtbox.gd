class_name Hurtbox
extends Area2D
## The area where its owner can be hit. Hitboxes look for these.

signal hit(damage: float, from: Vector2, knockback: float)

## The Health node that takes the damage.
@export var health: Health
## Seconds of invulnerability after each hit. 0 for enemies.
@export var mercy_time := 0.0

var invulnerable := false

var _mercy_left := 0.0


func _physics_process(delta: float) -> void:
	_mercy_left = maxf(_mercy_left - delta, 0.0)


func can_be_hit() -> bool:
	return not invulnerable and _mercy_left == 0.0


func take_hit(damage: float, from: Vector2, knockback := 0.0) -> void:
	if not can_be_hit():
		return
	_mercy_left = mercy_time
	hit.emit(damage, from, knockback)
	if health:
		health.damage(damage)
