extends Node
## Saves screenshots of the menus. Nothing here writes settings or records.
## SHOT_OUT is the file prefix. Writes <prefix>_title.png, _settings.png, _pause.png and _result.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _wait(10)
	_save(prefix + "_title.png")
	title.menu.hide()
	title.settings.open()
	await _wait(10)
	_save(prefix + "_settings.png")
	title.free()

	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(10)
	game.pause_menu.pause()
	await _wait(10)
	_save(prefix + "_pause.png")
	game.pause_menu.resume()
	Run.kills = 23
	Run.time = 312.0
	game.result_screen.open(false, true)
	await _wait(10)
	_save(prefix + "_result.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
