class_name Room
extends Node2D
## One screen of the dungeon: background, walls, four doorways, the contents
## of a template, and the grid enemies use to find their way around furniture.

signal cleared

enum State { UNVISITED, ACTIVE, CLEARED }

const SIZE := Vector2(640, 360)
const CELL := 20                       # path grid cell size in pixels: 32 x 18 cells
const GRID := Vector2i(32, 18)

## Background variants (the three Closed Room images). One is picked per room.
@export var backgrounds: Array[Texture2D] = []
## The image holding the wall pieces that draw in front of actors.
@export var front_walls_texture: Texture2D
## The layout to fill this room with. Set before the room enters the tree.
@export var template: PackedScene

## Where this room sits on the floor grid, and its generator data
## ("type", "mask", "dist"). Set before the room enters the tree.
var cell := Vector2i.ZERO
var data := {"type": "combat", "mask": 0, "dist": 0}
## Per-room random source, so the same seed always furnishes the room the same way.
var rng := RandomNumberGenerator.new()
var state := State.UNVISITED
var astar := AStarGrid2D.new()

var _enemy_points: Array[SpawnPoint] = []
var _front_gap_pieces := {}            # door bit -> the front wall sprite covering that gap

@onready var background: Sprite2D = $Background
@onready var floor_layer: Node2D = $Floor
@onready var sorted: Node2D = $Sorted
@onready var doors: Node2D = $Doors
@onready var front_walls: Node2D = $FrontWalls
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	if not backgrounds.is_empty():
		background.texture = backgrounds[rng.randi() % backgrounds.size()]
	_build_front_walls()
	for door: Door in doors.get_children():
		door.set_texture(background.texture)
		_set_door(door, Door.Mode.OPEN if data["mask"] & door.bit else Door.Mode.WALL)
	if template:
		_fill_from_template()
	_build_path_grid()
	trigger.body_entered.connect(_on_trigger_body_entered)


func door(bit: int) -> Door:
	for d: Door in doors.get_children():
		if d.bit == bit:
			return d
	return null


## Closes every doorway that leads somewhere. Used while enemies are alive.
func lock_doors() -> void:
	for d: Door in doors.get_children():
		if d.mode == Door.Mode.OPEN:
			_set_door(d, Door.Mode.LOCKED)


func unlock_doors() -> void:
	for d: Door in doors.get_children():
		if d.mode == Door.Mode.LOCKED:
			_set_door(d, Door.Mode.OPEN)


func mark_cleared() -> void:
	if state == State.CLEARED:
		return
	state = State.CLEARED
	unlock_doors()
	cleared.emit()
	Events.room_cleared.emit(self)


## The route from one point to another around walls and solid props, as global
## positions. Empty if there is none; callers then head straight for the target.
func find_path(from_global: Vector2, to_global: Vector2) -> PackedVector2Array:
	var points := astar.get_point_path(to_grid(from_global), to_grid(to_global))
	for i in points.size():
		points[i] += global_position
	return points


func to_grid(global_pos: Vector2) -> Vector2i:
	var local := global_pos - global_position
	return Vector2i(clampi(int(local.x / CELL), 0, GRID.x - 1), clampi(int(local.y / CELL), 0, GRID.y - 1))


func _set_door(d: Door, mode: Door.Mode) -> void:
	d.mode = mode
	if _front_gap_pieces.has(d.bit):
		(_front_gap_pieces[d.bit] as Sprite2D).visible = mode == Door.Mode.WALL


## The front wall image is drawn in strips, so the strip over a doorway can be
## hidden when that door exists. Otherwise the player would vanish behind it.
func _build_front_walls() -> void:
	if front_walls_texture == null:
		return
	for d: Door in doors.get_children():
		if d.bit == DungeonGenerator.NORTH:
			continue                   # the front layer has no top wall
		var strip := Rect2(0, 0, d.gap.size.x, SIZE.y) if d.gap.size.x < d.gap.size.y \
			else Rect2(0, d.gap.position.y, SIZE.x, d.gap.size.y)
		if d.gap.size.x < d.gap.size.y:
			strip.position.x = d.gap.position.x
			_add_front_piece(Rect2(strip.position.x, 0, strip.size.x, d.gap.position.y))
			_add_front_piece(Rect2(strip.position.x, d.gap.end.y, strip.size.x, SIZE.y - d.gap.end.y))
		else:
			_add_front_piece(Rect2(0, strip.position.y, d.gap.position.x, strip.size.y))
			_add_front_piece(Rect2(d.gap.end.x, strip.position.y, SIZE.x - d.gap.end.x, strip.size.y))
		_front_gap_pieces[d.bit] = _add_front_piece(d.gap)


func _add_front_piece(region: Rect2) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = front_walls_texture
	piece.centered = false
	piece.region_enabled = true
	piece.region_rect = region
	piece.position = region.position
	front_walls.add_child(piece)
	return piece


## Instantiates the template, replaces each prop spawn point with one of its
## options, and keeps the enemy spawn points for when the player walks in.
func _fill_from_template() -> void:
	var layout := template.instantiate()
	for point: SpawnPoint in layout.get_children():
		if point.kind == SpawnPoint.Kind.ENEMY:
			layout.remove_child(point)
			_enemy_points.append(point)
			continue
		var scene := point.pick(rng)
		if scene == null:
			continue
		var prop: Prop = scene.instantiate()
		prop.position = point.position + Vector2(0.0, prop.base_offset)
		if prop.solid and _blocks_a_doorway(prop):
			prop.free()                # furniture must never seal a door
			continue
		if prop.on_floor:
			_keep_off_the_wall(prop)
			floor_layer.add_child(prop)
		else:
			sorted.add_child(prop)
	layout.queue_free()


## One Unity layout places a tall rug so that it runs up over the top wall.
## Slide such rugs down until they lie on the floor.
func _keep_off_the_wall(rug: Prop) -> void:
	var sprite := rug.get_child(0) as Sprite2D
	if sprite == null:
		return
	var top := rug.position.y + sprite.position.y - sprite.texture.get_height() * sprite.scale.y / 2.0
	var floor_top := 64.0
	if top < floor_top:
		rug.position.y += floor_top - top


func _exit_tree() -> void:
	for point in _enemy_points:
		point.queue_free()             # they were taken out of the template, so free them by hand


func _blocks_a_doorway(prop: Prop) -> bool:
	var rect := _solid_rect(prop)
	for d: Door in doors.get_children():
		if d.mode != Door.Mode.WALL and d.clearance().intersects(rect):
			return true
	return false


## The area a solid prop blocks, in room pixels.
func _solid_rect(prop: Prop) -> Rect2:
	var shape_node: CollisionShape2D = prop.get_node_or_null("Body/CollisionShape2D")
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return Rect2(prop.position, Vector2.ZERO)
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(prop.position + shape_node.position - size / 2.0, size)


## Marks walls and solid props on a 32 x 18 grid. Done once, when the room is built.
func _build_path_grid() -> void:
	astar.region = Rect2i(Vector2i.ZERO, GRID)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) / 2.0          # paths run through cell centres
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for x in GRID.x:
		for y in GRID.y:
			if x == 0 or x == GRID.x - 1 or y < 3 or y == GRID.y - 1:
				astar.set_point_solid(Vector2i(x, y))
	for child in sorted.get_children():
		var prop := child as Prop
		if prop == null or not prop.solid:
			continue
		var rect := _solid_rect(prop)
		var from := Vector2i((rect.position / CELL).floor())
		var to := Vector2i((rect.end / CELL).floor())
		for x in range(maxi(from.x, 0), mini(to.x, GRID.x - 1) + 1):
			for y in range(maxi(from.y, 0), mini(to.y, GRID.y - 1) + 1):
				astar.set_point_solid(Vector2i(x, y))


func _on_trigger_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	Events.room_entered.emit(self)
	if state == State.UNVISITED:
		state = State.ACTIVE
		# Phase 5 spawns enemies here and locks the doors. Until then a room is clear at once.
		mark_cleared()
