extends Node2D
## The burst of light of the power slash: a ring with runes that widens around
## the player. Its frames lie side by side in one image.

const SHEET := preload("res://assets/fx/magic_burst.png")
const FRAME := 96
const FRAMES := 6
const TIME := 0.32
const DRAWN_RADIUS := 44.0         # the ring's radius on the last frame, in pixels

var _age := TIME


func _ready() -> void:
	hide()


## `radius` is how far the power slash reaches, so the art matches the hit.
func play(radius: float) -> void:
	scale = Vector2.ONE * radius / DRAWN_RADIUS
	_age = 0.0
	show()
	queue_redraw()


func is_playing() -> bool:
	return _age < TIME


func _process(delta: float) -> void:
	if not is_playing():
		return
	_age += delta
	if not is_playing():
		hide()
	queue_redraw()


func _draw() -> void:
	if not is_playing():
		return
	var frame := mini(int(_age / TIME * FRAMES), FRAMES - 1)
	draw_texture_rect_region(SHEET, Rect2(Vector2(-FRAME, -FRAME) / 2.0, Vector2(FRAME, FRAME)), Rect2(frame * FRAME, 0, FRAME, FRAME))
