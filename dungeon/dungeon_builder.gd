class_name DungeonBuilder
extends Node2D
## Turns a layout from DungeonGenerator into Room scenes, one screen apart.

const ROOM := preload("res://dungeon/room.tscn")

## Which templates each room type can use. Treasure and shop rooms borrow the
## quiet start layout; the room itself adds the chest or the goods.
@export var start_template: PackedScene
@export var combat_templates: Array[PackedScene] = []
@export var boss_template: PackedScene
## One boss per floor, in order. With fewer bosses than floors they repeat.
@export var bosses: Array[PackedScene] = []

var rooms := {}        # Vector2i cell -> Room


## Removes the old floor and builds the new one. Returns the start room.
func build(layout: Dictionary, run_seed: int, floor_num: int) -> Room:
	for old: Room in rooms.values():
		old.queue_free()
	rooms.clear()
	for cell: Vector2i in layout:
		var room: Room = ROOM.instantiate()
		room.name = "Room_%d_%d" % [cell.x, cell.y]
		room.cell = cell
		room.data = layout[cell]
		# each room gets its own seed, so what a room contains never depends on
		# the order the player visits rooms in
		room.rng.seed = hash([run_seed, floor_num, cell])
		room.template = _template_for(room.data["type"], room.rng)
		if room.data["type"] == "boss" and not bosses.is_empty():
			room.boss_scene = bosses[(floor_num - 1) % bosses.size()]
		room.position = Vector2(cell) * Room.SIZE
		add_child(room)
		rooms[cell] = room
	return rooms[Vector2i.ZERO]


func room_at(global_pos: Vector2) -> Room:
	return rooms.get(cell_at(global_pos))


static func cell_at(global_pos: Vector2) -> Vector2i:
	return Vector2i((global_pos / Room.SIZE).floor())


func _template_for(type: String, rng: RandomNumberGenerator) -> PackedScene:
	match type:
		"combat":
			return combat_templates[rng.randi() % combat_templates.size()]
		"boss":
			return boss_template
		_:
			return start_template
