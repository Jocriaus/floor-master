extends Node
## Saves two pictures of gear: the hero page with a hat on, and the hero in a
## shop beside the gear on offer. Nothing here touches the player's save file.
## SHOT_OUT is the file prefix. Writes <prefix>_page.png and <prefix>_shop.png.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	for key: String in ["runs", "wins", "best_floor", "best_level", "kills", "bosses", "elites", "coins", "relics", "secrets", "chests", "gear"]:
		Save.records[key] = 12
	Save.outfit = {&"head": &"party_hat", &"body": &"hero_tunic", &"feet": &"clown_shoes"}
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	var page: HomeScreen = load("res://ui/home.tscn").instantiate()
	add_child(page)
	page.open()
	await _wait(10)
	_save(prefix + "_page.png")
	page.free()

	Run.start_new(12)
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(10)
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "shop":
			game.player.global_position = (game.dungeon.rooms[cell] as Room).global_position + Vector2(420, 215)
	Run.wear_gear(&"wizard_hat")
	Run.wear_gear(&"ember_cloak")
	Run.wear_gear(&"leather_boots")
	await _wait(40)
	_save(prefix + "_shop.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
