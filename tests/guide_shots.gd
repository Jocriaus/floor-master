extends Node
## Takes the screenshots used in the learning guide. Nothing here writes settings or records.
## Run with a window (not headless), from the project folder:
##   godot --path . res://tests/guide_shots.tscn
## Writes PNGs into docs/guide/shots/.

const OUT := "res://docs/guide/shots/"

var game: Node2D
var player: Player


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Save.hit_pause = false
	Save.lighting = true
	var look := Save.hero_look
	var hero := Save.hero_name
	Save.hero_look = 0
	Save.hero_name = ""

	# ---- menus
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _seconds(1.25)
	_save("title")
	title.menu.hide()
	title.home.open()
	title.home._choose_look(3)
	title.home.name_edit.text = "Kiri"
	await _seconds(0.3)
	_save("hero")
	Save.hero_look = 0
	title.home.hide()
	title.settings.open()
	await _seconds(0.2)
	_save("settings")
	title.free()

	# ---- the same start room with collision shapes drawn, for the chapters on bodies and hitboxes
	get_tree().debug_collisions_hint = true
	OS.set_environment("RUN_SEED", "12")
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _physics(20)
	player = game.player
	Run.set_weapon(&"sword")
	Input.action_press("move_right")
	await _physics(3)
	Input.action_release("move_right")
	Input.action_press("slash")
	await _physics(4)
	Input.action_release("slash")
	await get_tree().process_frame
	_save("shapes")
	game.free()
	get_tree().debug_collisions_hint = false
	await _physics(3)

	# ---- the game
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _physics(20)
	player = game.player
	player.hurtbox.invulnerable = true
	_save("start")

	# the whole floor from above: rooms edge to edge
	var cells: Array = game.layout.keys()
	var bounds := Rect2(Vector2(cells[0]) * Room.SIZE, Room.SIZE)
	for cell: Vector2i in cells:
		bounds = bounds.merge(Rect2(Vector2(cell) * Room.SIZE, Room.SIZE))
	var zoom := minf(640.0 / bounds.size.x, 360.0 / bounds.size.y) * 0.96
	game.get_node("HUD").hide()
	game.set_process(false)
	game.set_physics_process(false)
	game.darkness.hide()
	game.camera.zoom = Vector2(zoom, zoom)
	game.camera.global_position = bounds.get_center()
	await _seconds(0.3)
	_save("floor")
	game.camera.zoom = Vector2.ONE
	game.get_node("HUD").show()
	game.set_process(true)
	game.set_physics_process(true)
	await _physics(2)

	# a fight: locked doors, enemies, an elite, numbers
	var room := _room("combat")
	player.global_position = room.global_position + Vector2(240, 230)
	await _physics(60)
	for e: Enemy in room.enemies:
		e.target = null
	var elite := room.spawn_enemy(EnemyPools.SKELETON, Vector2(300, 215), true)
	elite.target = null
	room.spawn_enemy(EnemyPools.MIMIC, Vector2(420, 250))
	for i in 4:
		room._add_pickup(Room.COIN, Vector2(180 + i * 18, 270), 1)
	Run.add_relic(&"whetstone")
	Run.add_relic(&"frost_ring")
	await _seconds(0.8)
	Run.set_weapon(&"greataxe")
	Input.action_press("move_right")
	await _physics(3)
	Input.action_release("move_right")
	player.global_position = room.global_position + Vector2(262, 222)
	Input.action_press("slash")
	await _physics(13)
	Input.action_release("slash")
	await get_tree().process_frame
	_save("fight")

	# enemies crumbling
	await _physics(40)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(99999.0, player.global_position)
	await _seconds(Enemy.DISSOLVE_TIME * 0.5)
	_save("dissolve")
	await _physics(50)

	# shop
	room = _room("shop")
	player.global_position = room.global_position + Vector2(320, 262)
	Run.collect(Pickup.Kind.COIN, 24)
	await _seconds(1.0)
	_save("shop")

	# basement
	var basement: Room = game.dungeon.basement
	player.global_position = basement.global_position + Vector2(250, 225)
	game.current_cell = DungeonBuilder.BASEMENT_CELL
	game.camera.global_position = game._camera_target(game.current_cell)
	await _seconds(1.0)
	_save("basement")

	# the wipe
	game._wipe.set_shader_parameter("progress", 0.5)
	await get_tree().process_frame
	await get_tree().process_frame
	_save("wipe")
	game._wipe.set_shader_parameter("progress", 0.0)

	# a boss in the middle of a warned attack
	Run.floor_num = 4
	Run._offered.clear()
	game.start_floor()
	await _physics(5)
	room = _room("boss")
	player.global_position = room.global_position + Vector2(130, 290)
	await _physics(100)
	var boss: Boss = room._boss
	boss.global_position = room.global_position + Vector2(440, 150)
	boss._flip = true                         # the next move: light the floor
	boss._move_in = 0.0
	await _until(func() -> bool: return boss._step == Boss.Step.RECOVERING)
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING)
	boss._move_in = 0.0                       # then: the ring, caught while its warning shows and after
	await _until(func() -> bool: return boss._step == Boss.Step.WINDUP)
	await _physics(20)
	_save("boss_warning")
	await _until(func() -> bool: return _shots(room) >= 10)
	await _physics(24)
	_save("boss")

	# pause and result, drawn over the game
	game.pause_menu.pause()
	await _seconds(0.2)
	_save("pause")
	game.pause_menu.resume()
	Run.kills = 41
	Run.time = 612.0
	game.result_screen.open(false, true)
	await _seconds(0.2)
	_save("result")

	Save.hero_look = look
	Save.hero_name = hero
	get_tree().quit()


func _room(type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if game.layout[cell]["type"] == type and room != game.dungeon.secret_room:
			return room
	return null


func _shots(room: Room) -> int:
	var n := 0
	for child in room.sorted.get_children():
		if child is Projectile:
			n += 1
	return n


func _until(test: Callable) -> void:
	for i in 1500:
		if test.call():
			return
		await get_tree().physics_frame


func _physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _seconds(time: float) -> void:
	await get_tree().create_timer(time, true, false, true).timeout


func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("saved ", name)
