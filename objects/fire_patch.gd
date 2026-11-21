class_name FirePatch
extends Area2D
## A patch of burning floor. It shows as a faint ring for a moment (the warning),
## then burns for a few seconds, hurting and igniting the player while they stand in it.

const RADIUS := 20.0
const WARN_TIME := 0.7
const BURN_FOR := 4.0
const TICK := 0.4

var damage := 5.0
var burn_time := 2.0
var burn_strength := 3.0

var _age := 0.0
var _tick := 0.0
var _inside: Hurtbox


func _ready() -> void:
	area_entered.connect(func(area: Area2D) -> void:
		if area is Hurtbox:
			_inside = area)
	area_exited.connect(func(area: Area2D) -> void:
		if area == _inside:
			_inside = null)


func is_burning() -> bool:
	return _age >= WARN_TIME


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > WARN_TIME + BURN_FOR:
		queue_free()
		return
	if is_burning():
		_tick -= delta
		if _tick <= 0.0 and _inside:
			_tick = TICK
			_inside.take_hit(damage, global_position, 0.0, Status.Kind.BURN, burn_time, burn_strength)
	queue_redraw()


func _draw() -> void:
	if not is_burning():
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 28, Color(1.0, 0.4, 0.1, 0.7), 1.5)
		draw_circle(Vector2.ZERO, RADIUS * _age / WARN_TIME, Color(1.0, 0.4, 0.1, 0.2))
		return
	var fade := clampf((WARN_TIME + BURN_FOR - _age) / 0.6, 0.0, 1.0)     # dies down at the end
	var flicker := 0.85 + sin(_age * 23.0) * 0.1
	draw_circle(Vector2.ZERO, RADIUS, Color(1.0, 0.35, 0.05, 0.45 * fade))
	draw_circle(Vector2.ZERO, RADIUS * 0.6 * flicker, Color(1.0, 0.7, 0.15, 0.55 * fade))
	draw_circle(Vector2.ZERO, RADIUS * 0.25 * flicker, Color(1.0, 0.95, 0.6, 0.6 * fade))
