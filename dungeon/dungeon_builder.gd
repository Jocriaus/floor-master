class_name DungeonBuilder
extends Node2D
## Turns a layout from DungeonGenerator into Room scenes, one screen apart.

const ROOM := preload("res://dungeon/room.tscn")
## The secret basement sits far outside the floor grid, where no room can be.
const BASEMENT_CELL := Vector2i(60, 60)

## Which templates each room type can use. Treasure and shop rooms borrow the
## quiet start layout; the room itself adds the chest or the goods.
@export var start_template: PackedScene
@export var combat_templates: Array[PackedScene] = []
@export var boss_template: PackedScene
## One boss per floor, in order. With fewer bosses than floors they repeat.
@export var bosses: Array[PackedScene] = []
## The boss of the last floor (Run.FINAL_FLOOR).
@export var final_boss: PackedScene

var rooms := {}        # Vector2i cell -> Room
## The room that hides the hatch, and the basement it leads to. One of each per floor.
var secret_room: Room
var basement: Room


## Removes the old floor and builds the new one. Returns the start room.
func build(layout: Dictionary, run_seed: int, floor_num: int) -> Room:
	for old: Room in rooms.values():
		old.queue_free()
	rooms.clear()
	if basement:
		basement.queue_free()
	var secret_cell := _pick_secret_cell(layout, run_seed, floor_num)
	for cell: Vector2i in layout:
		var room: Room = ROOM.instantiate()
		room.name = "Room_%d_%d" % [cell.x, cell.y]
		room.cell = cell
		room.data = layout[cell]
		# each room gets its own seed, so what a room contains never depends on
		# the order the player visits rooms in
		room.rng.seed = hash([run_seed, floor_num, cell])
		room.floor_num = floor_num
		room.template = _template_for(room.data["type"], room.rng)
		if room.data["type"] == "boss" and not bosses.is_empty():
			room.boss_scene = _boss_for(run_seed, floor_num)
		if cell == secret_cell:
			room.has_secret = true
			room.basement_arrival = Vector2(BASEMENT_CELL) * Room.SIZE + Vector2(320, 225)
			secret_room = room
		room.position = Vector2(cell) * Room.SIZE
		add_child(room)
		rooms[cell] = room
	_build_basement(run_seed, floor_num)
	return rooms[Vector2i.ZERO]


## Down to the last floor the bosses come in their order, round and round.
## The last floor has its own. Below it, in the endless floors, any of them
## may come, picked by the seed.
func _boss_for(run_seed: int, floor_num: int) -> PackedScene:
	if final_boss and floor_num == Run.FINAL_FLOOR:
		return final_boss
	if floor_num > Run.FINAL_FLOOR:
		var any: Array[PackedScene] = bosses.duplicate()
		if final_boss:
			any.append(final_boss)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([run_seed, floor_num, "boss"])
		return any[rng.randi() % any.size()]
	return bosses[(floor_num - 1) % bosses.size()]


## One combat room per floor hides the way down. Chosen by the seed alone.
func _pick_secret_cell(layout: Dictionary, run_seed: int, floor_num: int) -> Vector2i:
	var combat: Array[Vector2i] = []
	for cell: Vector2i in layout:
		if layout[cell]["type"] == "combat":
			combat.append(cell)
	combat.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, floor_num, "secret"])
	return combat[rng.randi() % combat.size()]


## A closed room with a relic and a hatch back up to where the player came from.
func _build_basement(run_seed: int, floor_num: int) -> void:
	basement = ROOM.instantiate()
	basement.name = "Basement"
	basement.cell = BASEMENT_CELL
	basement.data = {"type": "basement", "mask": 0, "dist": 0}
	basement.floor_num = floor_num
	basement.rng.seed = hash([run_seed, floor_num, "basement"])
	basement.position = Vector2(BASEMENT_CELL) * Room.SIZE
	add_child(basement)
	basement.hatch.travel_to = secret_room.hatch.global_position + Vector2(0, 26)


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
