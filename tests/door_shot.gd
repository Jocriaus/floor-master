extends Node
## Saves pictures of the hero standing in each doorway of a room, the doors
## open and locked. SHOT_OUT is the file prefix; writes <prefix>_<side>.png.
## Nothing here touches the player's files.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	Run.next_seed = 31
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	game.player.hurtbox.invulnerable = true
	game.player.set_physics_process(false)
	var room: Room = game.dungeon.rooms[Vector2i.ZERO]
	for d: Door in room.doors.get_children():
		d.mode = Door.Mode.LOCKED
	var spots := {"north": Vector2(320, 64), "east": Vector2(622, 206), "west": Vector2(18, 206), "south": Vector2(320, 352)}
	for side: String in spots:
		game.player.global_position = room.global_position + spots[side]
		game.player.sprite.play(&"walk_right" if side == "east" else &"walk_left" if side == "west" else &"walk_up" if side == "north" else &"walk_down")
		await _wait(20)
		_save("%s_%s.png" % [prefix, side])
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
