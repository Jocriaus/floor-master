extends Node2D
## The play scene: builds the floor, places the player, and moves the camera
## one screen at a time as the player walks between rooms.

const CAMERA_SLIDE_TIME := 0.25
const RESTART_DELAY := 1.5
const FADE_TIME := 0.3

var layout := {}
var current_cell := Vector2i.ZERO

var _camera_tween: Tween
var _changing_floor := false

@onready var dungeon: DungeonBuilder = $Dungeon
@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var fade: ColorRect = $Transition/Fade


func _ready() -> void:
	var seed_text := OS.get_environment("RUN_SEED")
	Run.start_new(int(seed_text) if seed_text != "" else -1)
	Events.player_died.connect(_on_player_died)
	Events.stairs_taken.connect(_on_stairs_taken)
	start_floor()


func start_floor() -> void:
	layout = DungeonGenerator.generate(Run.run_seed, Run.floor_num)
	var start := dungeon.build(layout, Run.run_seed, Run.floor_num)
	player.global_position = start.global_position + Vector2(320, 200)
	current_cell = Vector2i.ZERO
	camera.global_position = _camera_target(current_cell)
	Events.floor_started.emit(Run.floor_num, layout)
	player.announce()
	print("floor %d, seed %d, %d rooms" % [Run.floor_num, Run.run_seed, layout.size()])


func _physics_process(_delta: float) -> void:
	# the camera follows the player's feet across the line between two rooms
	var cell := DungeonBuilder.cell_at(player.global_position)
	if cell != current_cell and layout.has(cell):
		current_cell = cell
		_slide_camera_to(cell)


func _camera_target(cell: Vector2i) -> Vector2:
	return Vector2(cell) * Room.SIZE + Room.SIZE / 2.0


func _slide_camera_to(cell: Vector2i) -> void:
	if _camera_tween:
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera, "global_position", _camera_target(cell), CAMERA_SLIDE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Until the game over screen exists (Phase 8), dying starts a fresh run.
func _on_player_died() -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


## Fades to black, builds the next floor, fades back in. After the last floor
## the run is won; until the victory screen exists (Phase 8) that restarts it.
func _on_stairs_taken() -> void:
	if _changing_floor:
		return
	_changing_floor = true
	player.set_physics_process(false)
	await create_tween().tween_property(fade, "modulate:a", 1.0, FADE_TIME).finished
	if Run.floor_num >= Run.FINAL_FLOOR:
		Events.run_won.emit()
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
		return
	Run.floor_num += 1
	start_floor()
	player.set_physics_process(true)
	await create_tween().tween_property(fade, "modulate:a", 0.0, FADE_TIME).finished
	_changing_floor = false
