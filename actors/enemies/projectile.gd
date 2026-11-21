class_name Projectile
extends Area2D
## Something thrown at the player: flies straight, hurts on touch, and breaks
## on walls and furniture. A dashing player lets it pass through.

const LIFETIME := 4.0
const SPIN := 14.0                 # radians per second
const COLOR := Color(0.93, 0.93, 0.85)

var velocity := Vector2.ZERO
var damage := 10.0
var inflicts := Status.Kind.NONE
var inflict_time := 0.0
var inflict_strength := 0.0

var _age := 0.0
var _angle := 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(func(_body: Node2D) -> void: queue_free())


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_angle += SPIN * delta
	_age += delta
	if _age > LIFETIME:
		queue_free()
	queue_redraw()


## A small spinning bone: a bar with a knob at each end.
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _angle)
	draw_rect(Rect2(-5, -1, 10, 2), COLOR)
	draw_circle(Vector2(-5, 0), 2.0, COLOR)
	draw_circle(Vector2(5, 0), 2.0, COLOR)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox and hurtbox.take_hit(damage, global_position - velocity.normalized() * 8.0, 0.0, inflicts, inflict_time, inflict_strength):
		queue_free()
