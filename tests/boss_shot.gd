extends Node
## Saves screenshots of the boss fight for visual checks.
## SHOT_OUT is the file prefix. Writes <prefix>_slam.png, _charge.png and _stairs.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	var room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			room = game.dungeon.rooms[cell]
	player.global_position = room.global_position + Vector2(320, 300)
	await _wait(10)
	var golem: Golem = room.enemies[0]

	# slam: stand next to it
	golem._charge_in = 99.0
	player.global_position = golem.global_position + Vector2(40, 10)
	await _until(func() -> bool: return golem.state == Enemy.State.WINDING_UP)
	await _wait(6)
	_save(prefix + "_slam.png")

	# charge: stand far away
	player.global_position = room.global_position + Vector2(80, 300)
	await _until(func() -> bool: return golem.state == Enemy.State.CHASING)
	golem.global_position = room.global_position + Vector2(480, 150)
	golem._charge_in = 0.0
	await _until(func() -> bool: return golem._move == Golem.Move.CHARGE_WINDUP)
	await _wait(6)
	_save(prefix + "_charge.png")

	golem.hurtbox.take_hit(200.0, player.global_position)
	await _wait(10)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(999.0, player.global_position)
	await get_tree().create_timer(1.2).timeout
	_save(prefix + "_stairs.png")
	get_tree().quit()


func _until(test: Callable) -> void:
	for i in 2000:
		if test.call():
			return
		await get_tree().physics_frame


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
