extends Node
## Saves screenshots of the Phase 12 visuals. Nothing here writes settings or records.
## SHOT_OUT is the file prefix. Writes <prefix>_hero.png, _swing.png, _magic.png and _shop.png.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _wait(8)
	title.menu.hide()
	title.home.open()
	title.home._choose_look(2)
	title.home.name_edit.text = "Kiri"
	await _wait(20)
	_save(prefix + "_hero.png")
	Save.hero_look = 0
	title.free()

	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	Save.hit_pause = false

	# a fight: swing the greataxe at enemies, with numbers flying
	var room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "combat" and room == null:
			room = game.dungeon.rooms[cell]
	player.global_position = room.global_position + room._free_spot(Vector2(320, 200))
	await _physics(50)
	Run.set_weapon(&"greataxe")
	for e: Enemy in room.enemies:
		e.target = null
	room.enemies[0].global_position = player.global_position + Vector2(30, 0)
	if room.enemies.size() > 1:
		room.enemies[1].global_position = player.global_position + Vector2(34, -22)
	Input.action_press("move_right")
	await _physics(2)
	Input.action_release("move_right")
	Input.action_press("slash")
	await _physics(5)
	Input.action_release("slash")
	await _wait(1)
	_save(prefix + "_swing.png")

	# the power slash, at low health
	await _physics(60)
	player.health.damage(80.0)
	Input.action_press("power_slash")
	await _physics(9)
	Input.action_release("power_slash")
	await _wait(1)
	_save(prefix + "_magic.png")

	# the shop
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "shop":
			room = game.dungeon.rooms[cell]
	player.health.heal(100.0)
	player.global_position = room.global_position + Vector2(320, 260)
	await get_tree().create_timer(0.6).timeout
	_save(prefix + "_shop.png")
	get_tree().quit()


func _physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
