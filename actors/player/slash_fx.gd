extends Node2D
## The crescent that sweeps in front of the player with every slash.
## One image holds its frames side by side; this node shows them in turn,
## turned to face the swing and sized and coloured for the weapon.

const SHEET := preload("res://assets/fx/slash_arc.png")
const FRAME := 48                  # pixels per frame, square
const FRAMES := 5
const TIME := 0.16                 # seconds for the whole sweep
const PIVOT := Vector2(8.6, 24.0)  # the point in a frame the crescent swings around
const DRAWN_REACH := 45.0          # how far the art reaches from the pivot at scale 1, in sword terms

var _age := TIME


func _ready() -> void:
	hide()


## `reach` is how far the hit extends in front of the player, in pixels.
func play(direction: Vector2, reach: float, color: Color) -> void:
	rotation = direction.angle()
	scale = Vector2.ONE * reach / DRAWN_REACH
	modulate = color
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
	draw_texture_rect_region(SHEET, Rect2(-PIVOT, Vector2(FRAME, FRAME)), Rect2(frame * FRAME, 0, FRAME, FRAME))
