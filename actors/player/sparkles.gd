extends Node2D
## Twinkles around the player: green for a health potion, blue for mana,
## gold for a relic or a level up. A fixed set of twinkles is reused.

const SHEET := preload("res://assets/fx/sparkle.png")
const FRAME := 16
const FRAMES := 4
const TIME := 0.45                 # seconds one twinkle lives
const COUNT := 10
const AREA := Rect2(-16, -40, 32, 40)

var _spots := PackedVector2Array()
var _ages := PackedFloat32Array()
var _color := Color.WHITE


func _ready() -> void:
	_spots.resize(COUNT)
	_ages.resize(COUNT)
	_ages.fill(TIME + 1.0)
	hide()


## Starts `amount` twinkles (at most COUNT) in the given colour, a little apart in time.
func burst(color: Color, amount := COUNT) -> void:
	_color = color
	for i in mini(amount, COUNT):
		_spots[i] = Vector2(randf_range(AREA.position.x, AREA.end.x), randf_range(AREA.position.y, AREA.end.y))
		_ages[i] = -0.04 * i           # negative: waits its turn
	show()


func _process(delta: float) -> void:
	var alive := false
	for i in COUNT:
		if _ages[i] <= TIME:
			_ages[i] += delta
			alive = true
	if not alive:
		hide()
	queue_redraw()


func _draw() -> void:
	for i in COUNT:
		if _ages[i] < 0.0 or _ages[i] > TIME:
			continue
		var frame := mini(int(_ages[i] / TIME * FRAMES), FRAMES - 1)
		draw_texture_rect_region(SHEET, Rect2(_spots[i] - Vector2(FRAME, FRAME) / 2.0, Vector2(FRAME, FRAME)),
			Rect2(frame * FRAME, 0, FRAME, FRAME), _color)
