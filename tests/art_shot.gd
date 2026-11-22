extends Node
## Saves pictures of the game in the new art style: fight rooms of several
## sections, a treasure room and the Floor Master. SHOT_OUT is the file
## prefix; writes <prefix>_1.png onwards. SHOT_STYLE=classic for the old art.
## Nothing here touches the player's files.

const VIEWS := [[4, "combat"], [6, "combat"], [16, "combat"], [26, "combat"], [41, "combat"], [46, "combat"], [2, "treasure"], [5, "boss"]]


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
	for view: Array in VIEWS:
		Run.floor_num = view[0]
		game.start_floor()
		await _wait(5)
		for cell: Vector2i in game.dungeon.rooms:
			var room: Room = game.dungeon.rooms[cell]
			if game.layout[cell]["type"] == view[1] and cell != Vector2i.ZERO:
				game.player.global_position = room.global_position + room._free_spot(Vector2(200, 300))
				await _wait(110)
				shot += 1
				_save("%s_%d.png" % [prefix, shot])
				break
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
