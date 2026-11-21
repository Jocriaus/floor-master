class_name RangedEnemy
extends Enemy
## An enemy that keeps its distance and throws things: the bone thrower.
## It walks to within range, backs away when the player comes close, and
## winds up before every throw like any other attack.

@export var projectile: PackedScene
## It stops approaching inside this distance, and may throw from a little beyond it.
@export var preferred_range := 150.0
## It backs away when the player is nearer than this.
@export var too_close := 85.0
@export var projectile_speed := 170.0


func _chase(delta: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO
	var distance := global_position.distance_to(target.global_position)
	if _cooldown == 0.0 and distance <= preferred_range * 1.25:
		_start_windup()
		return Vector2.ZERO
	if distance < too_close:
		return target.global_position.direction_to(global_position) * move_speed()
	if distance > preferred_range:
		return _chase_direction(delta) * move_speed()
	return Vector2.ZERO


## The throw. Aimed at where the player is now, so moving sideways dodges it.
func _strike() -> void:
	state = State.CHASING
	_cooldown = stats.attack_cooldown
	if projectile == null or not is_instance_valid(target):
		return
	var shot: Projectile = projectile.instantiate()
	var from := global_position + Vector2(0.0, -stats.body_height)
	var aim := target.global_position + Vector2(0.0, -14.0)
	shot.velocity = from.direction_to(aim) * projectile_speed
	shot.damage = attack_damage()
	shot.inflicts = stats.inflicts
	shot.inflict_time = stats.inflict_time
	shot.inflict_strength = stats.inflict_strength + level
	get_parent().add_child(shot)
	shot.global_position = from
	Sfx.play(&"throw")
