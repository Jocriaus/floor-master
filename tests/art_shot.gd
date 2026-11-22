extends Node
## Saves pictures of fights in the new art style: two fight rooms and the
## first four bosses. SHOT_OUT is the file prefix; writes <prefix>_1.png to _6.png.
## Nothing here touches the player's files.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.lighting = false
	Save.art_style = ArtStyle.NEW if OS.get_environment("SHOT_STYLE") != "classic" else ArtStyle.CLASSIC
	var prefix := OS.get_environment("SHOT_OUT")
	Run.next_seed = 31
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	game.player.hurtbox.invulnerable = true
	var shot := 0
	Run.floor_num = 4
	game.start_floor()
	await _wait(5)
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if room.data["type"] == "combat" and shot < 2:
			shot += 1
			game.player.global_position = room.global_position + room._free_spot(Vector2(320, 300))
			await _wait(90)
			_save("%s_%d.png" % [prefix, shot])
	for floor_num in range(1, 5):
		Run.floor_num = floor_num
		game.start_floor()
		await _wait(5)
		for cell: Vector2i in game.dungeon.rooms:
			if game.layout[cell]["type"] == "boss":
				game.player.global_position = (game.dungeon.rooms[cell] as Room).global_position + Vector2(200, 290)
				await _wait(110)
				shot += 1
				_save("%s_%d.png" % [prefix, shot])
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
