extends Node
## Saves screenshots of the HUD, the shop, the treasure room and a power slash.
## SHOT_OUT is the file prefix. Writes <prefix>_shop.png, _treasure.png and _power.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	var player: Player = game.player
	player.hurtbox.take_hit(35.0, Vector2.ZERO)
	Run.add_xp(60)
	Run.collect(Pickup.Kind.COIN, 12)
	Run.collect(Pickup.Kind.HEALTH_POTION, 2)

	var shop := _room(game, "shop")
	player.global_position = shop.global_position + Vector2(320, 250)
	await _wait(40)
	_save(prefix + "_shop.png")

	var treasure := _room(game, "treasure")
	player.global_position = treasure.global_position + Vector2(250, 240)
	await _wait(40)
	for child in treasure.sorted.get_children():
		if child is TreasureChest:
			child.hurtbox.take_hit(1.0, Vector2.ZERO)
	await _wait(30)
	_save(prefix + "_treasure.png")

	Input.action_press("power_slash")
	await _wait(6)
	Input.action_release("power_slash")
	_save(prefix + "_power.png")
	get_tree().quit()


func _room(game: Node2D, type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == type:
			return game.dungeon.rooms[cell]
	return null


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
