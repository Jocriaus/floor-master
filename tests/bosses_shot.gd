extends Node
## Saves one screenshot per new boss, caught in the middle of an attack.
## SHOT_OUT is the file prefix. Writes <prefix>_1.png, _2.png, _4.png and _5.png (floor numbers).

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	for floor_num: int in [1, 2, 4, 5]:
		Run.floor_num = floor_num
		Run._offered.clear()
		game.start_floor()
		await _wait(4)
		var room: Room = null
		for cell: Vector2i in game.dungeon.rooms:
			if game.layout[cell]["type"] == "boss":
				room = game.dungeon.rooms[cell]
		player.global_position = room.global_position + Vector2(120, 290)
		await _physics(100)
		var boss: Boss = room._boss
		boss.global_position = room.global_position + Vector2(430, 150)
		boss.hurtbox.take_hit(boss.health.max_hp * 0.55, Vector2.ZERO)       # raging, helpers called
		await _physics(40)
		match floor_num:
			1, 5:
				if boss is FloorMaster:
					boss._next_move = 2          # the ring
				else:
					boss._flip = false           # the ring comes on the next alternate
				boss._move_in = 0.0
				await _until(func() -> bool: return _shots(room) >= 10)
				await _physics(22)
			2:
				boss._flip = true
				boss._move_in = 0.0
				await _until(func() -> bool: return boss._step == Boss.Step.WINDUP)
				await _physics(12)
			4:
				boss._flip = true                # ignite first
				boss._move_in = 0.0
				await _until(func() -> bool: return boss._step == Boss.Step.RECOVERING)
				await _until(func() -> bool: return boss.state == Enemy.State.CHASING)
				boss._move_in = 0.0              # then the ring
				await _until(func() -> bool: return _shots(room) >= 10)
				await _physics(26)
		await _wait(2)
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [prefix, floor_num])
	get_tree().quit()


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


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
