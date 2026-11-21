extends Node2D
## The play scene: builds the floor, places the player, moves the camera one
## screen at a time as the player walks between rooms, and ends the run.

const CAMERA_SLIDE_TIME := 0.25
const RESULT_DELAY := 1.2            # seconds between the death and the result screen
const FADE_TIME := 0.3
const SHAKE_DECAY := 28.0            # px of shake lost per second
const FREEZE_SCALE := 0.05           # how slow time runs during a hit-pause

var layout := {}
var current_cell := Vector2i.ZERO
var run_over := false

var _camera_tween: Tween
var _changing_floor := false
var _shake := 0.0
var _frozen := false

@onready var dungeon: DungeonBuilder = $Dungeon
@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var fade: ColorRect = $Transition/Fade
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var result_screen: CanvasLayer = $ResultScreen


func _ready() -> void:
	# the title screen leaves the wanted seed in Run.next_seed; RUN_SEED is for the checks
	var seed_text := OS.get_environment("RUN_SEED")
	Run.start_new(int(seed_text) if seed_text != "" else Run.next_seed)
	Events.player_died.connect(_on_player_died)
	Events.stairs_taken.connect(_on_stairs_taken)
	Events.hatch_taken.connect(_on_hatch_taken)
	Events.shake.connect(shake)
	Events.player_hit.connect(func(_damage: float) -> void: shake(4.0))
	Events.enemy_died.connect(func(_enemy: Enemy) -> void: shake(1.5))
	Events.damage_dealt.connect(_on_damage_dealt)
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


func _process(delta: float) -> void:
	if not run_over:
		Run.time += delta            # stops while paused, because this node stops
	if _shake > 0.0:
		_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake


## Rattles the camera. `strength` is the first jolt in pixels; it fades in a fraction of a second.
func shake(strength: float) -> void:
	if Save.screen_shake:
		_shake = maxf(_shake, strength)


## A hit-pause: time nearly stops for a few hundredths of a second when a blow
## lands, which makes it feel heavier. The timer ignores the slowed time.
func _on_damage_dealt(_at: Vector2, _amount: float, to_player: bool) -> void:
	if not Save.hit_pause or _frozen:
		return
	_frozen = true
	Engine.time_scale = FREEZE_SCALE
	await get_tree().create_timer(0.07 if to_player else 0.035, true, false, true).timeout
	Engine.time_scale = 1.0
	_frozen = false


func _exit_tree() -> void:
	Engine.time_scale = 1.0          # never leave the whole game slowed down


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


func _end_run(won: bool) -> void:
	if run_over:
		return
	run_over = true
	pause_menu.allowed = false
	var new_best := Save.record_run(won)
	Events.run_ended.emit(won)
	result_screen.open(won, new_best)


func _on_player_died() -> void:
	pause_menu.allowed = false
	await get_tree().create_timer(RESULT_DELAY).timeout
	_end_run(false)


## Fades to black and builds the next floor, or ends the run after the last one.
func _on_stairs_taken() -> void:
	if _changing_floor or run_over:
		return
	_changing_floor = true
	pause_menu.allowed = false
	player.set_physics_process(false)
	if Run.floor_num >= Run.FINAL_FLOOR:
		Events.run_won.emit()
		_end_run(true)
		return
	await create_tween().tween_property(fade, "modulate:a", 1.0, FADE_TIME).finished
	Run.floor_num += 1
	start_floor()
	player.set_physics_process(true)
	await create_tween().tween_property(fade, "modulate:a", 0.0, FADE_TIME).finished
	_changing_floor = false
	pause_menu.allowed = true


## A hatch to or from the basement: fade out, move, fade in. The camera jumps
## instead of sliding, since the basement is nowhere near the floor.
func _on_hatch_taken(target: Vector2) -> void:
	if _changing_floor or run_over:
		return
	_changing_floor = true
	pause_menu.allowed = false
	player.set_physics_process(false)
	await create_tween().tween_property(fade, "modulate:a", 1.0, FADE_TIME).finished
	player.global_position = target
	current_cell = DungeonBuilder.cell_at(target)
	if _camera_tween:
		_camera_tween.kill()
	camera.global_position = _camera_target(current_cell)
	player.set_physics_process(true)
	await create_tween().tween_property(fade, "modulate:a", 0.0, FADE_TIME).finished
	_changing_floor = false
	pause_menu.allowed = true
