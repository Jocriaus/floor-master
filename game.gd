extends Node2D
## The play scene: builds the floor, places the player, moves the camera one
## screen at a time as the player walks between rooms, and ends the run.

const CAMERA_SLIDE_TIME := 0.25
const RESULT_DELAY := 1.2            # seconds between the death and the result screen
const FADE_TIME := 0.4              # seconds the wipe takes to cover or uncover the screen
const TRANSITION := preload("res://ui/transition.gdshader")
const LIGHT := preload("res://ui/dungeon_light.gdshader")
const SCREEN := Vector2(640, 360)
## How dark the far corners of each kind of room get (0 = no darkness).
const DARKNESS := {"start": 0.3, "treasure": 0.3, "shop": 0.3, "combat": 0.42, "boss": 0.5, "basement": 0.62}
## The colour of the dark on each floor: colder at the top of the dungeon, hotter further down.
const FLOOR_SHADES: Array[Color] = [
	Color(0.02, 0.02, 0.07), Color(0.04, 0.02, 0.08), Color(0.05, 0.035, 0.02),
	Color(0.08, 0.015, 0.01), Color(0.05, 0.0, 0.08),
]
## Where the player starts a floor: the middle of the start room.
const START_SPOT := Vector2(320, 200)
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
@onready var darkness: ColorRect = $Lighting/Darkness

var _wipe := ShaderMaterial.new()
var _light := ShaderMaterial.new()
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var result_screen: CanvasLayer = $ResultScreen


func _ready() -> void:
	# the title screen leaves the wanted seed in Run.next_seed; RUN_SEED is for the checks
	var seed_text := OS.get_environment("RUN_SEED")
	var saved := Save.load_run() if Run.continuing else {}
	Run.continuing = false                  # one use: the next run from here is a new one
	if saved.is_empty():
		Run.start_new(int(seed_text) if seed_text != "" else Run.next_seed)
	else:
		Run.restore(saved["run"])
	# the wipe between floors: the Fade rectangle is always there, its shader decides how much shows
	_wipe.shader = TRANSITION
	_wipe.set_shader_parameter(&"progress", 0.0)
	fade.material = _wipe
	fade.modulate.a = 1.0
	# torchlight: a full-screen rectangle that darkens everything far from the player
	_light.shader = LIGHT
	_light.set_shader_parameter(&"darkness", DARKNESS["start"])
	_light.set_shader_parameter(&"light_at", Vector2(0.5, 0.5))
	darkness.material = _light
	darkness.color = Color.WHITE
	Events.room_entered.connect(_on_room_entered)
	Events.player_died.connect(_on_player_died)
	Events.stairs_taken.connect(_on_stairs_taken)
	Events.hatch_taken.connect(_on_hatch_taken)
	Events.shake.connect(shake)
	Events.player_hit.connect(func(_damage: float) -> void: shake(4.0))
	Events.enemy_died.connect(func(_enemy: Enemy) -> void: shake(1.5))
	Events.damage_dealt.connect(_on_damage_dealt)
	result_screen.deeper_chosen.connect(go_deeper)
	if not saved.is_empty():
		var hero: Dictionary = saved["hero"]
		player.restore(hero["hp"], hero["max_hp"], hero["mana"], hero["max_mana"])
	start_floor()


func start_floor() -> void:
	# written before the floor is built: building hands out the floor's relics,
	# and a continued run must be handed the same ones
	Save.save_run(player)                   # Continue returns to the start of this floor
	layout = DungeonGenerator.generate(Run.run_seed, Run.floor_num)
	# into the start room (always the cell at 0, 0) before the floor is built,
	# so no new room is built round the spot the player stood on the old floor
	player.global_position = START_SPOT
	var start := dungeon.build(layout, Run.run_seed, Run.floor_num)
	player.global_position = start.global_position + START_SPOT
	current_cell = Vector2i.ZERO
	camera.global_position = _camera_target(current_cell)
	_light.set_shader_parameter(&"shade", FLOOR_SHADES[Run.section_of(Run.floor_num) % FLOOR_SHADES.size()])
	Events.floor_started.emit(Run.floor_num, layout)
	player.announce()
	print("floor %d, seed %d, %d rooms" % [Run.floor_num, Run.run_seed, layout.size()])


func _process(delta: float) -> void:
	if not run_over:
		Run.time += delta            # stops while paused, because this node stops
	# tell the lighting shader where the player is on the screen, as 0..1
	darkness.visible = Save.lighting
	var on_screen := player.global_position + Vector2(0, -16) - camera.global_position + SCREEN / 2.0
	_light.set_shader_parameter(&"light_at", on_screen / SCREEN)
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


## How much of the screen the wipe covers: 0 none, 1 all.
func wipe_progress() -> float:
	return _wipe.get_shader_parameter(&"progress")


## Covers (1.0) or uncovers (0.0) the screen. Callers await it.
func _wipe_to(amount: float) -> void:
	await create_tween().tween_property(_wipe, "shader_parameter/progress", amount, FADE_TIME).finished


## Each kind of room has its own gloom; it eases over as the player walks in.
func _on_room_entered(room: Room) -> void:
	var target: float = DARKNESS.get(room.data["type"], 0.4)
	create_tween().tween_property(_light, "shader_parameter/darkness", target, 0.5)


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
	Save.clear_run()
	pause_menu.allowed = false
	# whoever falls in the endless floors has beaten the Demon King: still a win
	var counts_as_win := won or Run.endless
	var new_best := Save.record_run(counts_as_win)
	Events.run_ended.emit(counts_as_win)
	result_screen.open(counts_as_win, new_best)


## From the victory screen: on into the endless floors. The run was recorded
## as won; it goes on from where it stands until the hero falls.
func go_deeper() -> void:
	if not run_over or Run.endless or Run.floor_num != Run.FINAL_FLOOR:
		return
	Run.endless = true
	run_over = false
	result_screen.hide()
	await _wipe_to(1.0)
	Run.floor_num += 1
	start_floor()
	player.set_physics_process(true)
	await _wipe_to(0.0)
	_changing_floor = false
	pause_menu.allowed = true


func _on_player_died() -> void:
	Save.clear_run()                        # at once: closing the game now must not undo the death
	pause_menu.allowed = false
	await get_tree().create_timer(RESULT_DELAY).timeout
	_end_run(false)


## Wipes the screen black and builds the next floor, or ends the run after the last one.
func _on_stairs_taken() -> void:
	if _changing_floor or run_over:
		return
	_changing_floor = true
	pause_menu.allowed = false
	player.set_physics_process(false)
	if Run.floor_num == Run.FINAL_FLOOR and not Run.endless:
		Events.run_won.emit()
		_end_run(true)                      # the result screen offers to go deeper
		return
	await _wipe_to(1.0)
	Run.floor_num += 1
	start_floor()
	player.set_physics_process(true)
	await _wipe_to(0.0)
	_changing_floor = false
	pause_menu.allowed = true


## A hatch to or from the basement: wipe out, move, wipe in. The camera jumps
## instead of sliding, since the basement is nowhere near the floor.
func _on_hatch_taken(target: Vector2) -> void:
	if _changing_floor or run_over:
		return
	_changing_floor = true
	pause_menu.allowed = false
	player.set_physics_process(false)
	await _wipe_to(1.0)
	player.global_position = target
	current_cell = DungeonBuilder.cell_at(target)
	if _camera_tween:
		_camera_tween.kill()
	camera.global_position = _camera_target(current_cell)
	player.set_physics_process(true)
	await _wipe_to(0.0)
	_changing_floor = false
	pause_menu.allowed = true
