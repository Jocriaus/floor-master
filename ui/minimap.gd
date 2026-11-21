class_name Minimap
extends Control
## Draws the floor as small rectangles. Rooms appear once visited; rooms next to
## a visited room show as dim outlines so the player can see where doors lead.

const ROOM_SIZE := Vector2(11, 7)
const STEP := Vector2(13, 9)
const COLORS := {
	"start": Color(0.31, 0.71, 0.54),
	"combat": Color(0.72, 0.75, 0.8),
	"treasure": Color(0.88, 0.7, 0.23),
	"shop": Color(0.36, 0.62, 0.88),
	"boss": Color(0.9, 0.33, 0.29),
}

var _layout := {}
var _visited := {}
var _current := Vector2i.ZERO


func _ready() -> void:
	Events.floor_started.connect(_on_floor_started)
	Events.room_entered.connect(_on_room_entered)


func _on_floor_started(_floor_num: int, layout: Dictionary) -> void:
	_layout = layout
	_visited = {Vector2i.ZERO: true}
	_current = Vector2i.ZERO
	queue_redraw()


func _on_room_entered(room: Room) -> void:
	if not _layout.has(room.cell):
		return                              # the basement is not on the map
	_visited[room.cell] = true
	_current = room.cell
	queue_redraw()


func is_visited(cell: Vector2i) -> bool:
	return _visited.has(cell)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.08, 0.6))
	var centre := size / 2.0 - ROOM_SIZE / 2.0
	for cell: Vector2i in _layout:
		var rect := Rect2(centre + Vector2(cell - _current) * STEP, ROOM_SIZE)
		if not Rect2(Vector2.ZERO, size).encloses(rect):
			continue
		if _visited.has(cell):
			draw_rect(rect, COLORS[_layout[cell]["type"]])
			if cell == _current:
				draw_rect(rect.grow(1.0), Color.WHITE, false, 1.0)
		elif _touches_visited(cell):
			draw_rect(rect, Color(1, 1, 1, 0.25), false, 1.0)


func _touches_visited(cell: Vector2i) -> bool:
	for bit: int in DungeonGenerator.DIRS:
		if _visited.has(cell + DungeonGenerator.DIRS[bit]):
			return true
	return false
