extends Node
## Saves screenshots of a fight for visual checks.
## SHOT_OUT is the file prefix. Writes <prefix>_fight.png, _hit.png and _loot.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	game.player.hurtbox.invulnerable = true
	var room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		var candidate: Room = game.dungeon.rooms[cell]
		if candidate.data["type"] == "combat" and (room == null or candidate._enemy_points.size() > room._enemy_points.size()):
			room = candidate
	game.player.global_position = room.global_position + room._free_spot(Vector2(320, 200))
	await _wait(100)
	_save(prefix + "_fight.png")

	for e: Enemy in room.enemies:
		e.hurtbox.take_hit(1.0, game.player.global_position, 150.0)
	await _wait(2)
	_save(prefix + "_hit.png")

	var rich: EnemyStats = (load("res://actors/enemies/bat.tres") as EnemyStats).duplicate()
	rich.coin_chance = 1.0
	rich.health_potion_chance = 1.0
	room._drop_loot(Vector2(200, 250), rich)
	rich.health_potion_chance = 0.0
	rich.mana_potion_chance = 1.0
	room._drop_loot(Vector2(260, 250), rich)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(999.0, game.player.global_position, 0.0)
	await _wait(8)
	_save(prefix + "_loot.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
