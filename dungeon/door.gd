class_name Door
extends Node2D
## One of a room's four doorways. The room art has no door openings, so an open
## door is a strip of floor copied from the room image over the wall, and a
## locked door is the same strip with bars drawn across it.

enum Mode { WALL, OPEN, LOCKED }

const IN_FRONT := 11                   # above the front walls (z 10)
const BEHIND_ACTORS := -4              # above the rugs (z -5), below everyone (z 0)

## Which side this door is on: 1 north, 2 east, 4 south, 8 west.
@export var bit := 1
## The hole in the wall, in room pixels.
@export var gap := Rect2(304, 0, 32, 56)
## The piece of floor in the room image that is copied over the hole.
@export var floor_from := Rect2(304, 64, 32, 56)

var mode := Mode.WALL: set = set_mode

var _patch: Sprite2D
var _blocker: CollisionShape2D


func _ready() -> void:
	# The bars of the south door are in the wall that is drawn in front of
	# everyone, so they go above it. The others are in the back wall and the
	# side walls: whoever stands in front of or beside them is drawn over them.
	z_index = IN_FRONT if bit == DungeonGenerator.SOUTH else BEHIND_ACTORS

	_patch = Sprite2D.new()            # the strip of floor, just above the background
	_patch.centered = false
	_patch.position = gap.position
	_patch.region_enabled = true
	_patch.region_rect = floor_from
	_patch.z_as_relative = false
	_patch.z_index = -9
	add_child(_patch)

	var body := StaticBody2D.new()     # closes the hole when the door is wall or locked
	_blocker = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = gap.size
	_blocker.shape = shape
	_blocker.position = gap.get_center()
	body.add_child(_blocker)
	add_child(body)
	set_mode(mode)


func set_texture(room_texture: Texture2D) -> void:
	_patch.texture = room_texture


## The material that repaints the room's stone on this floor (null for none).
func set_look(look: Material) -> void:
	_patch.material = look


func set_mode(value: Mode) -> void:
	mode = value
	if _patch == null:
		return                         # not in the tree yet; _ready applies it
	_patch.visible = mode != Mode.WALL
	_blocker.set_deferred("disabled", mode == Mode.OPEN)
	queue_redraw()


func is_passable() -> bool:
	return mode == Mode.OPEN


## The patch of floor just inside the room that must stay clear of furniture.
func clearance() -> Rect2:
	var inward := -Vector2(DungeonGenerator.DIRS[bit])
	return Rect2(gap.position + inward * 44.0, gap.size).merge(gap).grow(6.0)


func _draw() -> void:
	if mode != Mode.LOCKED:
		return
	draw_rect(gap, Color(0.08, 0.07, 0.1, 0.55))
	var bar_color := Color(0.62, 0.64, 0.7)
	var vertical_bars := gap.size.x >= gap.size.y or bit == DungeonGenerator.NORTH or bit == DungeonGenerator.SOUTH
	if vertical_bars:
		for x in range(int(gap.position.x) + 3, int(gap.end.x) - 1, 6):
			draw_rect(Rect2(x, gap.position.y, 2, gap.size.y), bar_color)
	else:
		for y in range(int(gap.position.y) + 3, int(gap.end.y) - 1, 6):
			draw_rect(Rect2(gap.position.x, y, gap.size.x, 2), bar_color)
