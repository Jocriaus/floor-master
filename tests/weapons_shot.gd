extends Node
## Saves a screenshot of each weapon in the middle of its attack.
## SHOT_OUT is the file prefix. Writes <prefix>_<weapon>.png, the sword also facing left and down.

func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _physics(10)
	var player: Player = game.player
	Save.hit_pause = false
	# weapon, direction to face, physics frames to wait after starting the attack
	var shots := [
		[&"sword", "move_right", 5], [&"dagger", "move_right", 3], [&"spear", "move_right", 5],
		[&"greataxe", "move_right", 13], [&"sword", "move_left", 5], [&"greataxe", "move_down", 13],
	]
	for shot: Array in shots:
		Run.set_weapon(shot[0])
		await _physics(60)
		Input.action_press(shot[1])
		await _physics(2)
		Input.action_release(shot[1])
		player.global_position = Vector2(320, 210)
		await _physics(2)
		Input.action_press("slash")
		await _physics(shot[2])
		Input.action_release("slash")
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [prefix, shot[0], shot[1]])
	get_tree().quit()


func _physics(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
