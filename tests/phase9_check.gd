extends Node
## Automated check of Phase 9 (sound effects, music, volume buses).
## It cannot hear; it checks that the right sound is asked for at the right moment.
## Run: godot --headless --path . res://tests/phase9_check.tscn
## (at normal speed, not with --fixed-fps: the gap that stops a sound repeating is real time)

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


func _count(sound: StringName) -> int:
	return int(Sfx.play_counts.get(sound, 0))


## Runs something and reports how many times a sound was asked for meanwhile.
func _played(sound: StringName, before: int) -> int:
	return _count(sound) - before


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _room_of_type(game: Node2D, type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == type:
			return game.dungeon.rooms[cell]
	return null


func _run() -> void:
	# files and buses
	var missing: PackedStringArray = []
	for sound in Sfx.NAMES:
		if not Sfx.has_sound(sound):
			missing.append(sound)
	_check("every sound effect has a file", missing.is_empty(), ", ".join(missing))
	_check("every music track has a file", Music.has_track(&"title") and Music.has_track(&"dungeon") and Music.has_track(&"boss"))
	_check("music files loop", (Music._streams[&"dungeon"] as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
		and (Music._streams[&"dungeon"] as AudioStreamWAV).loop_end > 100000)
	var music_bus := AudioServer.get_bus_index(&"Music")
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	_check("there are Music and SFX buses feeding Master", music_bus > 0 and sfx_bus > 0
		and AudioServer.get_bus_send(music_bus) == &"Master" and AudioServer.get_bus_send(sfx_bus) == &"Master")
	_check("players use those buses", Sfx._players[0].bus == &"SFX" and Music._players[0].bus == &"Music")

	Save.music_volume = 0.5
	Save.sfx_volume = 0.0
	Save.apply_display_and_sound()
	_check("volume settings drive the buses; 0 mutes",
		absf(AudioServer.get_bus_volume_db(music_bus) - linear_to_db(0.5)) < 0.01 and AudioServer.is_bus_mute(sfx_bus)
		and not AudioServer.is_bus_mute(music_bus))
	Save.save_settings()
	Save.music_volume = 1.0
	Save.sfx_volume = 1.0
	Save._load_settings()
	_check("music and sound volumes are saved", is_equal_approx(Save.music_volume, 0.5) and Save.sfx_volume == 0.0)
	Save.music_volume = 0.7
	Save.sfx_volume = 1.0
	Save.apply_display_and_sound()
	Save.save_settings()

	# the pool
	var before := _count(&"slash")
	Sfx.play(&"slash")
	Sfx.play(&"slash")
	_check("the same sound twice in one instant plays once", _played(&"slash", before) == 1)
	Sfx.play(&"no_such_sound")
	_check("an unknown sound is ignored without error", true)
	_check("sounds share a fixed pool of players", Sfx._players.size() == Sfx.VOICES and Sfx.get_child_count() == Sfx.VOICES)

	# title
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	_check("the title screen plays the title music", Music.current == &"title" and Music._players[Music._active].playing)
	var opened := Time.get_ticks_msec()           # wait out the anti-repeat gap of the opening focus sound
	while Time.get_ticks_msec() - opened < 100:
		await get_tree().process_frame
	before = _count(&"ui_click")
	var moves := _count(&"ui_move")
	title.settings_button.grab_focus()
	title.settings_button.pressed.emit()
	_check("buttons click and tick without any code of their own", _played(&"ui_click", before) == 1 and _played(&"ui_move", moves) >= 1, "%d clicks, %d ticks, focus %s" % [_played(&"ui_click", before), _played(&"ui_move", moves), title.settings_button.has_focus()])
	title.free()

	# game
	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	# this check is about the Golem, which now guards floor 3: put it on every floor here
	game.dungeon.bosses.assign([load("res://actors/enemies/golem.tscn")])
	game.start_floor()
	await _frames(5)
	var player: Player = game.player
	_check("starting a floor switches to the dungeon music", Music.current == &"dungeon")
	_check("both music players fade: one in, one out", Music._players[0].playing and Music._players[1].playing)
	await _frames(70)
	_check("after the fade only the new track plays",
		Music._players[Music._active].playing and not Music._players[1 - Music._active].playing
		and absf(Music._players[Music._active].volume_db) < 0.5)

	before = _count(&"slash")
	await _tap("slash")
	_check("slash sound", _played(&"slash", before) == 1)
	await _frames(40)
	before = _count(&"power_slash")
	await _tap("power_slash")
	_check("power slash sound", _played(&"power_slash", before) == 1)

	before = _count(&"player_hurt")
	player.hurtbox.take_hit(10.0, Vector2.ZERO)
	_check("hurt sound", _played(&"player_hurt", before) == 1)
	Run.collect(Pickup.Kind.HEALTH_POTION, 1)
	before = _count(&"drink")
	await _tap("use_health_potion")
	_check("drink sound", _played(&"drink", before) == 1)
	before = _count(&"level_up")
	Run.add_xp(100)
	_check("level up sound", _played(&"level_up", before) == 1)
	player.hurtbox.invulnerable = true

	# a fight
	var unlocks := _count(&"door_unlock")
	var room := _room_of_type(game, "combat")
	before = _count(&"door_lock")
	player.global_position = room.global_position + room._free_spot(Vector2(320, 200))
	await _frames(5)
	_check("doors locking sound", _played(&"door_lock", before) == 1)
	_check("no unlock sound for rooms without a fight", _played(&"door_unlock", unlocks) == 0)
	var hits := _count(&"enemy_hit")
	var deaths := _count(&"enemy_die")
	room.enemies[0].hurtbox.take_hit(1.0, player.global_position)
	_check("enemy hit sound", _played(&"enemy_hit", hits) == 1)
	await _frames(5)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(999.0, player.global_position)
		await _frames(4)
	_check("enemy death sound for each kill", _played(&"enemy_die", deaths) >= 3, "%d" % _played(&"enemy_die", deaths))
	_check("doors opening sound", _played(&"door_unlock", unlocks) == 1)

	# pickups, chest, shop
	Run.coins = 0
	var coin_sounds := _count(&"pickup_coin")
	var potion_sounds := _count(&"pickup_potion")
	var rich: EnemyStats = (load("res://actors/enemies/bat.tres") as EnemyStats).duplicate()
	rich.coin_chance = 1.0
	rich.health_potion_chance = 1.0
	for child in room.sorted.get_children():
		if child is Pickup:
			child.free()
	var spot := room._free_spot(Vector2(320, 200))
	player.global_position = room.global_position + Vector2(60, 100)
	room._drop_loot(spot, rich)
	await _frames(30)
	player.global_position = room.global_position + spot
	await _frames(4)
	player.global_position = room.global_position + spot + Vector2(-10, 4)
	await _frames(4)
	_check("coin and potion pickup sounds", _played(&"pickup_coin", coin_sounds) == 1 and _played(&"pickup_potion", potion_sounds) == 1)

	var treasure := _room_of_type(game, "treasure")
	before = _count(&"chest_open")
	for child in treasure.sorted.get_children():
		if child is TreasureChest:
			child.hurtbox.take_hit(1.0, Vector2.ZERO)
			child.hurtbox.take_hit(1.0, Vector2.ZERO)
	_check("chest sound, once", _played(&"chest_open", before) == 1)

	var shop := _room_of_type(game, "shop")
	var item: ShopItem = null
	for child in shop.sorted.get_children():
		if child is ShopItem and item == null:
			item = child
	Run.coins = 0
	var denies := _count(&"deny")
	var buys := _count(&"buy")
	player.global_position = item.global_position
	await _frames(6)
	_check("refusal sound without coins", _played(&"deny", denies) == 1 and _played(&"buy", buys) == 0)
	player.global_position = shop.global_position + Vector2(60, 100)
	await _frames(4)
	Run.coins = 50
	player.global_position = item.global_position
	await _frames(6)
	_check("purchase sound", _played(&"buy", buys) == 1)

	# boss
	var boss_room := _room_of_type(game, "boss")
	var roars := _count(&"boss_roar")
	player.global_position = boss_room.global_position + boss_room._free_spot(Vector2(320, 310))
	await _frames(5)
	_check("the boss roars and its music starts", _played(&"boss_roar", roars) == 1 and Music.current == &"boss")
	var golem: Golem = boss_room.enemies[0]
	var charges := _count(&"boss_charge")
	var slams := _count(&"boss_slam")
	golem._charge_in = 0.0
	for i in 200:
		if golem._move == Golem.Move.CHARGE_WINDUP:
			break
		await _frames(1)
	_check("charge warning sound", _played(&"boss_charge", charges) == 1)
	for i in 240:
		if golem.state == Enemy.State.CHASING:
			break
		await _frames(1)
	golem._charge_in = 99.0
	player.global_position = golem.global_position + Vector2(30, 0)
	for i in 240:
		if _played(&"boss_slam", slams) > 0:
			break
		await _frames(1)
	_check("slam sound", _played(&"boss_slam", slams) == 1)
	for e: Enemy in boss_room.enemies.duplicate():
		e.hurtbox.take_hit(9999.0, player.global_position)
	await _frames(5)
	_check("the dungeon music returns when the boss room is cleared", Music.current == &"dungeon")

	var stairs_sounds := _count(&"stairs")
	await _frames(70)
	player.global_position = boss_room.global_position + boss_room._free_spot(Room.SIZE / 2.0 + Vector2(0, 20))
	await _frames(6)
	_check("stairs sound", _played(&"stairs", stairs_sounds) == 1)
	await _frames(60)

	# the end
	var over := _count(&"game_over")
	var die := _count(&"player_die")
	player.hurtbox.invulnerable = false
	player.hurtbox.take_hit(99999.0, Vector2.ZERO)
	_check("death sound", _played(&"player_die", die) == 1)
	await _frames(100)
	_check("the result screen brings the game over jingle and stops the music", _played(&"game_over", over) == 1 and Music.current == &"")
	await _frames(60)
	_check("the music has faded to silence", not Music._players[0].playing and not Music._players[1].playing)
	game.free()

	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
