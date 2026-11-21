extends Node2D
## Plays a weapon's attack animation in front of the player: the weapon itself,
## slashing, stabbing, thrusting or chopping, depending on which it is.
##
## An animation is one image with its poses side by side, drawn for an attack
## towards the right with the hand's pivot in the middle of each frame. This
## node shows the poses in turn, turned to face the way of the attack.

const FRAME := 112                 # pixels per frame, square

var _sheet: Texture2D
var _frames := 1
var _time := 0.1
var _age := 1.0


func _ready() -> void:
	hide()


## Starts the attack animation of `weapon` (an entry of Weapons.ALL) towards `direction`.
func play(direction: Vector2, weapon: Dictionary) -> void:
	_sheet = weapon["sheet"]
	_frames = weapon["frames"]
	_time = weapon["time"]
	rotation = direction.angle()
	# the art is drawn for one reach; if the weapon's numbers were changed, grow or shrink with them
	var size: float = (weapon["offset"] + weapon["radius"]) / weapon["art_reach"]
	# Facing left, a plain half turn would swing the weapon upwards. Flipping it
	# as well keeps every attack coming down, as it does facing right.
	scale = Vector2(size, -size if direction.x < 0.0 else size)
	_age = 0.0
	show()
	queue_redraw()


func is_playing() -> bool:
	return _age < _time


## Which pose is showing, from 0.
func current_frame() -> int:
	return mini(int(_age / _time * _frames), _frames - 1)


func _process(delta: float) -> void:
	if not is_playing():
		return
	_age += delta
	if not is_playing():
		hide()
	queue_redraw()


func _draw() -> void:
	if not is_playing() or _sheet == null:
		return
	draw_texture_rect_region(_sheet, Rect2(Vector2(-FRAME, -FRAME) / 2.0, Vector2(FRAME, FRAME)),
		Rect2(current_frame() * FRAME, 0, FRAME, FRAME))
