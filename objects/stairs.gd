class_name Stairs
extends Area2D
## The hatch that opens when a boss dies. Stepping on it leads to the next floor.

const ARM_TIME := 0.8              # seconds before the hatch reacts at all

var _ready_to_use := false
var _armed := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ARM_TIME)
	await get_tree().create_timer(ARM_TIME, false, true).timeout
	_ready_to_use = true
	# if the player already stands on it, they must step off first: no surprise trips
	_armed = not has_overlapping_bodies()


func _on_body_entered(body: Node2D) -> void:
	if _armed and body is Player:
		_armed = false
		Events.stairs_taken.emit()


func _on_body_exited(_body: Node2D) -> void:
	if _ready_to_use:
		_armed = true
