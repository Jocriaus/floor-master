class_name EmberSkull
extends Boss
## Floor 4. A great burning skull. It sends out rings of fireballs and sets
## patches of the floor alight under and around the player, so standing still
## is never safe. Everything it does burns. Raging, each ring is followed by a
## second one through the gaps of the first, and more of the floor burns.

const FIRE_PATCH := preload("res://objects/fire_patch.tscn")

@export var ring_count := 10
@export var ring_speed := 115.0
@export var second_ring_delay := 0.45
## Patches per use of "ignite": one under the player, the rest near them.
@export var patches := 3
@export var patches_raging := 5
@export var patch_spread := 70.0


func _choose_move(_distance: float) -> bool:
	if _alternate():
		_begin(&"fire_ring", 0.7, Telegraph.RING)
	else:
		_begin(&"ignite", 0.5)
	return true


func _perform(move_name: StringName) -> void:
	match move_name:
		&"fire_ring":
			_shoot_ring(ring_count, ring_speed, Projectile.Look.FIRE)
			if raging:
				await get_tree().create_timer(second_ring_delay, false, true).timeout
				if state != State.DEAD:
					_shoot_ring(ring_count, ring_speed, Projectile.Look.FIRE, 0.5)
		&"ignite":
			_ignite()


func _ignite() -> void:
	if room == null or not is_instance_valid(target):
		return
	for i in (patches_raging if raging else patches):
		var patch: FirePatch = FIRE_PATCH.instantiate()
		patch.damage = attack_damage() * 0.3
		patch.burn_time = stats.inflict_time
		patch.burn_strength = stats.inflict_strength + level
		var where := target.global_position
		if i > 0:
			where += Vector2.from_angle(randf() * TAU) * randf_range(30.0, patch_spread)
		room.add_to_floor(patch, room.keep_inside(where) - room.global_position)
