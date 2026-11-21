extends Node
## Saves screenshots of the Phase 10 mechanics for visual checks.
## SHOT_OUT is the file prefix. Writes <prefix>_crate.png, _hatch.png, _basement.png and _relics.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	var secret: Room = game.dungeon.secret_room
	player.global_position = secret.hatch.global_position + Vector2(-50, 30)
	await _wait(20)
	for e: Enemy in secret.enemies:
		e.status.apply(Status.Kind.BURN, 5.0, 0.1)
	if secret.enemies.size() > 1:
		secret.enemies[1].status.clear()
		secret.enemies[1].status.apply(Status.Kind.SLOW, 5.0)
	await _wait(8)
	_save(prefix + "_crate.png")

	for e: Enemy in secret.enemies.duplicate():
		e.hurtbox.take_hit(9999.0, player.global_position)
	for child in secret.sorted.get_children():
		if child is Breakable and child.position.distance_to(secret.hatch.position) < 20.0:
			child.hurtbox_for_checks().take_hit(1.0, Vector2.ZERO)
	await _wait(4)
	_save(prefix + "_break.png")
	await get_tree().create_timer(1.2).timeout
	_save(prefix + "_hatch.png")

	player.global_position = secret.hatch.global_position
	await get_tree().create_timer(1.2).timeout
	_save(prefix + "_basement.png")

	for id: StringName in [&"whetstone", &"ember_blade", &"frost_ring", &"lucky_coin"]:
		Run.add_relic(id)
	player.status.apply(Status.Kind.BURN, 3.0, 0.1)
	await _wait(30)
	_save(prefix + "_relics.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
