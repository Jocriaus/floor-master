extends Node
## Saves a picture of the first room of each section, to compare their looks.
## SHOT_OUT is the file prefix. Writes <prefix>_1.png to <prefix>_10.png.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	Run.next_seed = 31
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	for section in 10:
		var floor_num := section * Run.FLOORS_PER_SECTION + 1
		Run.floor_num = floor_num
		game.start_floor()
		await _wait(20)
		_save("%s_%d.png" % [prefix, section + 1])
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
