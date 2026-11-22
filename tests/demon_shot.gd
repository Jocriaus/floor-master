extends Node
## Saves a picture of the Demon King's fight on floor 50 and of the title menu.
## SHOT_OUT is the file prefix. Writes <prefix>_king.png and <prefix>_menu.png.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _wait(20)
	_save(prefix + "_menu.png")
	title.free()
	Run.next_seed = 21
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	game.player.hurtbox.invulnerable = true
	Run.floor_num = Run.FINAL_FLOOR
	game.start_floor()
	await _wait(5)
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			var room: Room = game.dungeon.rooms[cell]
			game.player.global_position = room.global_position + Vector2(200, 290)
			await _wait(100)
			room._boss._move_in = 0.0
			await _wait(95)
	_save(prefix + "_king.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
