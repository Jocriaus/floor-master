extends Node
## Automated check of Phase 2 (player). Drives the player with simulated input.
## Run: godot --headless --path . res://tests/phase2_check.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var run_state := get_tree().root.get_node("Run")
	var events := get_tree().root.get_node("Events")
	run_state.start_new(1)
	var scene: Node = load("res://tests/player_test.tscn").instantiate()
	add_child(scene)
	var player: Player = scene.get_node("Player")
	var dummy_health: Health = scene.get_node("Dummy/Health")
	await _frames(2)

	# 1. straight speed
	var start := player.position
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	var dx := player.position.x - start.x
	_check("moves right at 125 px/s", absf(dx - 125.0) < 4.0, "moved %.1f px in 1 s" % dx)
	_check("faces right", player.facing == Vector2.RIGHT)

	# 2. diagonal is not faster
	start = player.position
	Input.action_press("move_left")
	Input.action_press("move_up")
	await _frames(30)
	Input.action_release("move_left")
	Input.action_release("move_up")
	var dist := player.position.distance_to(start)
	_check("diagonal speed equals straight speed", absf(dist - 62.5) < 3.0, "moved %.1f px in 0.5 s" % dist)

	# 3. slash hits the dummy for 10
	player.position = Vector2(366, 200)
	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")
	Input.action_press("slash")
	await _frames(2)
	Input.action_release("slash")
	await _frames(20)
	_check("slash deals 10 at level 1", is_equal_approx(dummy_health.hp, 30.0), "dummy hp %.0f" % dummy_health.hp)

	# 4. slash away from the dummy misses
	Input.action_press("move_left")
	await _frames(1)
	Input.action_release("move_left")
	player.position = Vector2(340, 200)
	await _frames(40)
	Input.action_press("slash")
	await _frames(2)
	Input.action_release("slash")
	await _frames(20)
	_check("slash facing away misses", is_equal_approx(dummy_health.hp, 30.0), "dummy hp %.0f" % dummy_health.hp)

	# 5. levelling: 250 xp -> level 2 with 150 carried over, +100 max hp, damage 20
	run_state.add_xp(250)
	_check("250 xp gives level 2 with 150 left", run_state.level == 2 and run_state.xp == 150, "level %d xp %d" % [run_state.level, run_state.xp])
	_check("level 2 max hp is 200", is_equal_approx(player.health.max_hp, 200.0), "max hp %.0f" % player.health.max_hp)
	player.position = Vector2(366, 200)
	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")
	await _frames(40)
	Input.action_press("slash")
	await _frames(2)
	Input.action_release("slash")
	await _frames(20)
	_check("slash deals 20 at level 2", is_equal_approx(dummy_health.hp, 10.0), "dummy hp %.0f" % dummy_health.hp)

	# 6. cooldown: holding slash for 1 s swings twice
	dummy_health.set_max(1000.0, true)
	await _frames(40)
	Input.action_press("slash")
	await _frames(60)
	Input.action_release("slash")
	await _frames(20)
	var swings := (1000.0 - dummy_health.hp) / 20.0
	_check("holding slash for 1 s swings twice", is_equal_approx(swings, 2.0), "%.0f swings" % swings)

	# 7. walls stop the player
	player.position = Vector2(60, 200)
	Input.action_press("move_left")
	await _frames(90)
	Input.action_release("move_left")
	_check("left wall stops the player", player.position.x > 20.0 and player.position.x < 30.0, "x = %.1f" % player.position.x)

	# 8. damage, mercy time and death
	var died := [false]
	events.player_died.connect(func() -> void: died[0] = true)
	player.hurtbox.take_hit(30.0, Vector2.ZERO)
	player.hurtbox.take_hit(30.0, Vector2.ZERO)
	_check("second hit inside mercy time is ignored", is_equal_approx(player.health.hp, 170.0), "hp %.0f" % player.health.hp)
	await _frames(40)
	player.hurtbox.take_hit(500.0, Vector2.ZERO)
	_check("player dies at 0 hp and announces it", died[0] and player.health.is_dead())
	start = player.position
	Input.action_press("move_right")
	await _frames(20)
	Input.action_release("move_right")
	_check("dead player does not move", player.position == start)

	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
