class_name Projectile
extends Area2D
## Something thrown at the player: flies straight, hurts on touch, and breaks
## on walls and furniture. A dashing player lets it pass through.

enum Look { BONE, FIRE, BLADE }

const LIFETIME := 4.0
const SPIN := 14.0                 # radians per second
const BONE_COLOR := Color(0.93, 0.93, 0.85)
const FIRE_COLOR := Color(1.0, 0.5, 0.1)
const FIRE_CORE := Color(1.0, 0.9, 0.4)
const BLADE_COLOR := Color(0.75, 0.45, 1.0)

var velocity := Vector2.ZERO
var damage := 10.0
var look := Look.BONE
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


func _draw() -> void:
	match look:
		Look.BONE:                           # a spinning bar with a knob at each end
			draw_set_transform(Vector2.ZERO, _angle)
			draw_rect(Rect2(-5, -1, 10, 2), BONE_COLOR)
			draw_circle(Vector2(-5, 0), 2.0, BONE_COLOR)
			draw_circle(Vector2(5, 0), 2.0, BONE_COLOR)
		Look.FIRE:                           # a flickering ball
			draw_circle(Vector2.ZERO, 4.5 + sin(_angle) * 0.8, FIRE_COLOR)
			draw_circle(Vector2.ZERO, 2.2, FIRE_CORE)
		Look.BLADE:                          # a sliver pointing the way it flies
			draw_set_transform(Vector2.ZERO, velocity.angle())
			draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(0, 3), Vector2(-6, 0), Vector2(0, -3)]), BLADE_COLOR)
			draw_line(Vector2(-5, 0), Vector2(6, 0), Color.WHITE, 1.0)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox and hurtbox.take_hit(damage, global_position - velocity.normalized() * 8.0, 0.0, inflicts, inflict_time, inflict_strength):
		queue_free()
