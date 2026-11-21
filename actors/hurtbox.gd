class_name Hurtbox
extends Area2D
## The area where its owner can be hit. Hitboxes look for these.

signal hit(damage: float, from: Vector2, knockback: float)

## The Health node that takes the damage.
@export var health: Health
## Where burn and slow from a hit are sent. Optional.
@export var status: Status
## Seconds of invulnerability after each hit. 0 for enemies.
@export var mercy_time := 0.0

## Cannot be hit at all (dead, or set by the checks).
var invulnerable := false
## Cannot be hit for the moment (dashing).
var dodging := false
## Every hit is multiplied by this. Relics lower it.
var damage_scale := 1.0

var _mercy_left := 0.0


func _physics_process(delta: float) -> void:
	_mercy_left = maxf(_mercy_left - delta, 0.0)


func can_be_hit() -> bool:
	return not invulnerable and not dodging and _mercy_left == 0.0


## Returns true if the hit landed. A hit can bring an effect (burn, slow) with it.
func take_hit(damage: float, from: Vector2, knockback := 0.0,
		effect := Status.Kind.NONE, effect_time := 0.0, effect_strength := 0.0) -> bool:
	if not can_be_hit():
		return false
	_mercy_left = mercy_time
	damage *= damage_scale
	hit.emit(damage, from, knockback)
	if health:
		health.damage(damage)
		# for the floating numbers: above the middle of whatever was hit
		var at := (get_child(0) as Node2D).global_position if get_child_count() > 0 else global_position
		Events.damage_dealt.emit(at, damage, collision_layer == 8)      # layer 8 is the player's
	if status and effect != Status.Kind.NONE:
		status.apply(effect, effect_time, effect_strength)
	return true
