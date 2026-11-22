class_name SpikeTrap
extends Area2D
## A plate in the floor whose spikes come up on a timer. It shows the tips for
## a moment first (the warning), and hurts the player once each time it is up.
## It does nothing to enemies: walkers do not know to avoid it.

const DOWN_TIME := 1.7
const WARN_TIME := 0.6
const UP_TIME := 0.8
const KNOCKBACK := 70.0

@export var damage := 8.0
## Where in its cycle the trap starts, in seconds, so that a room's traps do
## not all move together. Set before it enters the tree.
var start_at := 0.0

var _time := 0.0
var _inside: Hurtbox
var _has_hit := false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_time = start_at
	area_entered.connect(func(area: Area2D) -> void:
		if area is Hurtbox:
			_inside = area)
	area_exited.connect(func(area: Area2D) -> void:
		if area == _inside:
			_inside = null)


func is_up() -> bool:
	return fmod(_time, DOWN_TIME + WARN_TIME + UP_TIME) >= DOWN_TIME + WARN_TIME


func is_warning() -> bool:
	var at := fmod(_time, DOWN_TIME + WARN_TIME + UP_TIME)
	return at >= DOWN_TIME and at < DOWN_TIME + WARN_TIME


func _physics_process(delta: float) -> void:
	var was_up := is_up()
	_time += delta
	sprite.frame = 2 if is_up() else 1 if is_warning() else 0
	if not is_up():
		_has_hit = false
		return
	if not was_up:
		Sfx.play(&"spikes")
	if _inside and not _has_hit:
		_has_hit = true                     # once per rise, however long the player stands there
		_inside.take_hit(damage, global_position, KNOCKBACK)
