extends Node
## Automated check of Phase 7 (the Golem boss, boss bar, stairs, next floor).
## Run: godot --headless --path . res://tests/phase7_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const GOLEM := preload("res://actors/enemies/golem.tscn")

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
	await _duel_checks()
	await _game_checks()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Waits until the test function returns true, at most max_frames. Returns frames waited, or -1.
func _until(test: Callable, max_frames: int) -> int:
	for i in max_frames:
		if test.call():
			return i
		await _frames(1)
	return -1


func _duel_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(500, 300)
	arena.add_child(player)
	player.health.set_max(1000.0, true)
	var golem: Golem = GOLEM.instantiate()
	golem.position = Vector2(200, 300)
	arena.add_child(golem)                            # no target yet
	await _frames(80)
	_check("Golem at level 1: 300 HP, hits for 60", golem.health.hp == 300.0 and golem.stats.damage(1) == 60.0)

	golem.hurtbox.take_hit(10.0, Vector2(180, 300), 300.0)
	await _frames(10)
	_check("hits neither push nor interrupt the boss",
		golem.position == Vector2(200, 300) and golem.state == Enemy.State.CHASING, "%s state %d" % [golem.position, golem.state])

	# slam
	player.position = Vector2(236, 300)
	golem._charge_in = 99.0
	golem.target = player
	await _frames(6)
	_check("in reach it winds up a slam", golem.state == Enemy.State.WINDING_UP)
	await _frames(20)
	_check("the slam takes over half a second to land", player.health.hp == 1000.0)
	await _frames(25)
	_check("the slam hits for 60", player.health.hp == 940.0, "hp %.0f" % player.health.hp)
	await _until(func() -> bool: return golem.state == Enemy.State.WINDING_UP, 200)
	player.position = Vector2(500, 300)
	await _frames(50)
	_check("walking out of the circle avoids the slam", player.health.hp == 940.0, "hp %.0f" % player.health.hp)

	# charge
	golem.position = Vector2(200, 300)
	golem._charge_in = 0.2
	var waited := await _until(func() -> bool: return golem._move == Golem.Move.CHARGE_WINDUP, 60)
	_check("from a distance it prepares a charge", waited >= 0, "after %d frames" % waited)
	var from := golem.position
	await _frames(20)
	_check("it stands still while the lane is shown", golem.position == from)
	await _until(func() -> bool: return golem._move == Golem.Move.CHARGING, 60)
	player.position = Vector2(330, 300)               # stand in the lane
	await _until(func() -> bool: return golem._move == Golem.Move.RECOVERING, 120)
	var ran := golem.position.distance_to(from)
	_check("the charge covers the lane fast", ran > 150.0, "%.0f px" % ran)
	_check("a player in the lane is hit once for 60", player.health.hp == 880.0, "hp %.0f" % player.health.hp)
	var rest := golem.position
	player.position = Vector2(60, 60)
	await _frames(40)
	_check("after a charge it stands worn out", golem.position == rest and golem._move == Golem.Move.RECOVERING)
	await _frames(40)
	_check("then it chases again", golem.state == Enemy.State.CHASING and golem.position != rest)

	# rage
	var calm_speed := golem.move_speed()
	golem.hurtbox.take_hit(130.0, Vector2.ZERO)
	_check("no rage above half health", not golem.raging, "hp %.0f" % golem.health.hp)
	golem.hurtbox.take_hit(20.0, Vector2.ZERO)
	_check("below half health it rages and moves 1.4x as fast",
		golem.raging and is_equal_approx(golem.move_speed(), calm_speed * 1.4), "hp %.0f" % golem.health.hp)
	golem.hurtbox.take_hit(999.0, Vector2.ZERO)
	_check("killing it pays 50 XP", Run.xp == 50, "xp %d" % Run.xp)
	arena.queue_free()
	await _frames(45)


func _boss_room(game: Node2D) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			return game.dungeon.rooms[cell]
	return null


func _golem(room: Room) -> Golem:
	for e: Enemy in room.enemies:
		if e is Golem:
			return e
	return null


func _stairs(room: Room) -> Stairs:
	for child in room.floor_layer.get_children():
		if child is Stairs:
			return child
	return null


func _game_checks() -> void:
	OS.set_environment("RUN_SEED", "12")
	var won := [false]
	Events.run_won.connect(func() -> void: won[0] = true)
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	# this check is about the Golem, which now guards floor 3: put it on every floor here
	game.dungeon.bosses.assign([load("res://actors/enemies/golem.tscn")])
	game.start_floor()
	await _frames(5)
	var player: Player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	player.hurtbox.invulnerable = true
	_check("no boss bar outside a boss fight", not hud.boss_bar.visible)

	var room := _boss_room(game)
	player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(5)
	var golem := _golem(room)
	_check("the boss room holds exactly the Golem", golem != null and room.enemies.size() == 1, "%d enemies" % room.enemies.size())
	_check("the doors lock for the boss fight", room.state == Room.State.ACTIVE and not room.door(room.data["mask"]).is_passable())
	_check("the boss bar shows its name and health",
		hud.boss_bar.visible and hud.boss_name.text == "Golem" and hud.boss_bar.max_value == 300.0 and hud.boss_bar.value == 300.0,
		"%s %.0f/%.0f" % [hud.boss_name.text, hud.boss_bar.value, hud.boss_bar.max_value])

	# it gets to a player hiding in every corner, columns or not
	var reached := true
	for corner: Vector2 in [Vector2(50, 100), Vector2(590, 100), Vector2(590, 310), Vector2(50, 310)]:
		player.global_position = room.global_position + room._free_spot(corner)
		var took := await _until(func() -> bool: return golem._in_reach != null, 900)
		if took < 0:
			reached = false
			print("      stuck at %s going for %s" % [golem.position, corner])
	_check("the Golem reaches the player in every corner of its room", reached)

	golem.hurtbox.take_hit(100.0, player.global_position)
	await _frames(12)
	_check("the boss bar follows its health", absf(hud.boss_bar.value - 200.0) < 1.0, "%.0f" % hud.boss_bar.value)
	golem.hurtbox.take_hit(60.0, player.global_position)
	await _frames(3)
	_check("raging calls two bats into the fight", golem.raging and room.enemies.size() == 3, "%d enemies" % room.enemies.size())

	# stand where the stairs will appear, then finish the fight
	var stairs_spot := room.global_position + room._free_spot(Room.SIZE / 2.0 + Vector2(0, 20))
	player.global_position = stairs_spot
	golem.hurtbox.take_hit(999.0, player.global_position)
	await _frames(3)
	_check("the room stays locked until the bats are dead too",
		room.state == Room.State.ACTIVE and _stairs(room) == null and not hud.boss_bar.visible)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(999.0, player.global_position)
	await _frames(4)
	var stairs := _stairs(room)
	_check("clearing the boss room opens the doors and the stairs", room.state == Room.State.CLEARED and stairs != null)
	var loot := 0
	for child in room.sorted.get_children():
		if child is Pickup:
			loot += 1
	_check("the boss leaves coins and a health potion", loot >= 2, "%d pickups" % loot)

	var level := Run.level
	var hp := player.health.hp
	await _frames(80)
	_check("stairs that appear under the player wait", Run.floor_num == 1)
	player.global_position = stairs_spot + Vector2(60, 0)
	await _frames(4)
	player.global_position = stairs_spot
	await _frames(60)
	_check("stepping onto the stairs leads to floor 2", Run.floor_num == 2 and game.layout == DungeonGenerator.generate(12, 2))
	_check("the player arrives in the new start room with level and health kept",
		DungeonBuilder.cell_at(player.global_position) == Vector2i.ZERO and Run.level == level and player.health.hp == hp)
	_check("the HUD shows the new floor", hud.floor_label.text == "Floor 2")
	await _frames(30)
	_check("the screen is uncovered again", game.wipe_progress() == 0.0)

	room = _boss_room(game)
	player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(5)
	_check("the floor 2 Golem is tougher: 320 HP", _golem(room) != null and _golem(room).health.max_hp == 320.0)

	# the last floor ends the run
	Run.floor_num = Run.FINAL_FLOOR
	game.start_floor()
	await _frames(5)
	room = _boss_room(game)
	player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(5)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(9999999.0, player.global_position)
	await _frames(70)
	player.global_position = room.global_position + room._free_spot(Room.SIZE / 2.0 + Vector2(0, 20))
	await _frames(40)
	_check("the stairs of the last floor win the run", won[0] and Run.floor_num == Run.FINAL_FLOOR)
	game.free()
