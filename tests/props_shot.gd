extends Node
## Saves pictures of fight rooms with their extra props and traps.
## SHOT_OUT is the file prefix. Writes <prefix>_1.png to <prefix>_3.png.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	Run.next_seed = 31
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	Run.floor_num = 4
	game.start_floor()
	game.player.hurtbox.set_deferred("monitorable", false)
	await _wait(5)
	var shot := 0
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if room.data["type"] != "combat" or shot >= 3:
			continue
		shot += 1
		game.player.global_position = room.global_position + room._free_spot(Vector2(320, 300))
		await _wait(80)
		_save("%s_%d.png" % [prefix, shot])
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
