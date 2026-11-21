class_name NightMother
extends Boss
## Floor 2. A huge bat. She swoops across the room along a marked lane and
## calls small bats to keep the player busy. Raging, every swoop is followed
## at once by a second one, aimed again.

@export var swoop_speed := 340.0
@export var swoop_time := 0.7
@export var swoop_rest := 0.8
## The small bats she calls, and how many at a time.
@export var brood: PackedScene
@export var brood_count := 3
## She stops calling when this many enemies are in the room.
@export var brood_limit := 6

var _second_swoop := false


func _choose_move(_distance: float) -> bool:
	if brood and room and room.enemies.size() < brood_limit and _alternate():
		_begin(&"brood", 0.7, Telegraph.RING)
	else:
		_begin(&"swoop", 0.6, Telegraph.LANE, swoop_speed * swoop_time)
	return true


func _perform(move_name: StringName) -> void:
	match move_name:
		&"swoop":
			_charge(swoop_speed, swoop_time, swoop_rest)
		&"brood":
			_summon(brood, brood_count)


func _after_move(move_name: StringName) -> bool:
	if raging and move_name == &"swoop" and not _second_swoop:
		_second_swoop = true
		_begin(&"swoop", 0.35, Telegraph.LANE, swoop_speed * swoop_time)
		return true
	_second_swoop = false
	return false
