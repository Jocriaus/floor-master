class_name BoneWarden
extends Boss
## Floor 1. A giant skeleton that teaches the basics of a boss fight:
## up close it swings (the red circle), from afar it throws three bones in a
## fan. Raging, it calls two skeletons and adds a ring of bones in all directions.

@export var volley_speed := 190.0
@export var ring_speed := 140.0
@export var ring_count := 10


func _choose_move(distance: float) -> bool:
	if distance < 60.0:
		return false                        # close enough to swing instead
	if raging and _alternate():
		_begin(&"ring", 0.7, Telegraph.RING)
	else:
		_begin(&"volley", 0.6)
	return true


func _perform(move_name: StringName) -> void:
	match move_name:
		&"volley":
			_shoot_spread(3, 36.0, volley_speed)
		&"ring":
			_shoot_ring(ring_count, ring_speed)
