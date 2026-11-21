extends Node
## Saves screenshots of the real game scene for visual checks.
## SHOT_OUT is the file prefix. Writes <prefix>_open.png, _locked.png and _doorway.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(10)
	_save(prefix + "_open.png")

	var start: Room = game.dungeon.rooms[Vector2i.ZERO]
	start.lock_doors()
	await _wait(5)
	_save(prefix + "_locked.png")
	start.unlock_doors()

	# stand in the first open doorway
	for d: Door in start.doors.get_children():
		if d.is_passable():
			game.player.global_position = start.global_position + d.gap.get_center() + Vector2(0, 6)
			break
	await _wait(5)
	_save(prefix + "_doorway.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
