extends Node2D
## The expanding ring drawn for a moment when the player uses the power slash.

const TIME := 0.22
const COLOR := Color(0.55, 0.75, 1.0)

var _radius := 0.0
var _alpha := 0.0


func play(radius: float) -> void:
	_radius = radius * 0.4
	_alpha = 0.9
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "_radius", radius, TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "_alpha", 0.0, TIME)


func _process(_delta: float) -> void:
	if _alpha > 0.0 or visible:
		visible = _alpha > 0.0
		queue_redraw()


func _draw() -> void:
	if _alpha > 0.0:
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, Color(COLOR, _alpha), 3.0)
