extends Node
## Saves screenshots of every shader effect. Nothing here writes settings or records.
## SHOT_OUT is the file prefix. Writes <prefix>_title.png, _light.png, _dissolve.png,
## _basement.png and _wipe.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await get_tree().create_timer(1.25).timeout      # the logo's streak is over the letters about now
	_save(prefix + "_title.png")
	title.free()

	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _physics(10)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	Save.hit_pause = false

	# a fight: lighting, an elite's glint, pickups shining
	var room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "combat" and room == null and game.dungeon.rooms[cell] != game.dungeon.secret_room:
			room = game.dungeon.rooms[cell]
	player.global_position = room.global_position + Vector2(200, 230)
	await _physics(45)
	for e: Enemy in room.enemies:
		e.target = null
	var elite := room.spawn_enemy(EnemyPools.SKELETON, Vector2(260, 220), true)
	elite.target = null
	for i in 5:
		room._add_pickup(Room.COIN, Vector2(150 + i * 18, 262), 1)
	room._add_pickup(Room.HEALTH_POTION, Vector2(250, 262), 1)
	player.health.damage(40.0)
	await get_tree().create_timer(1.1).timeout
	_save(prefix + "_light.png")

	# enemies half crumbled
	for e: Enemy in room.enemies.duplicate():
		e.global_position = player.global_position + Vector2(40 + randf() * 80, -40 + randf() * 60)
	await _physics(2)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(99999.0, player.global_position)
	await get_tree().create_timer(Enemy.DISSOLVE_TIME * 0.45).timeout
	_save(prefix + "_dissolve.png")

	# the basement is darker
	await _physics(40)
	var basement: Room = game.dungeon.basement
	player.global_position = basement.global_position + Vector2(260, 220)
	game.current_cell = DungeonBuilder.BASEMENT_CELL
	game.camera.global_position = game._camera_target(game.current_cell)
	await get_tree().create_timer(0.9).timeout
	_save(prefix + "_basement.png")

	# the wipe, part of the way across
	game._wipe.set_shader_parameter("progress", 0.5)
	await get_tree().process_frame
	await get_tree().process_frame
	_save(prefix + "_wipe.png")
	get_tree().quit()


func _physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
