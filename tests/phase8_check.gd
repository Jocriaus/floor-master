extends Node
## Automated check of Phase 8 (settings, remapping, saving, title, pause, result screens).
## Run: godot --headless --path . res://tests/phase8_check.tscn

const K := Save.Device.KEYBOARD
const C := Save.Device.CONTROLLER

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


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(2)


func _run() -> void:
	_check("checks use their own save files, not the player's",
		Save.settings_path == "user://check_settings.cfg" and Save.records_path == "user://check_records.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.records_path))
	Save.reset_bindings()
	for key: String in Save.records:                 # back to empty, each value keeping its type
		match typeof(Save.records[key]):
			TYPE_STRING: Save.records[key] = ""
			TYPE_BOOL: Save.records[key] = false
			TYPE_FLOAT: Save.records[key] = 0.0
			_: Save.records[key] = 0
	_binding_checks()
	await _settings_screen_checks()
	await _title_checks()
	await _game_checks()
	Save.reset_bindings()
	Save.save_settings()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _binding_checks() -> void:
	_check("default bindings have names", Save.binding_text(&"use_health_potion", K) == "Q"
		and Save.binding_text(&"use_health_potion", C) == "LB" and Save.binding_text(&"slash", K) == "Mouse left"
		and Save.binding_text(&"slash", C) == "X" and Save.binding_text(&"move_up", C) == "L-stick up",
		"%s | %s | %s | %s | %s" % [Save.binding_text(&"use_health_potion", K), Save.binding_text(&"use_health_potion", C),
		Save.binding_text(&"slash", K), Save.binding_text(&"slash", C), Save.binding_text(&"move_up", C)])

	Save.set_binding(&"move_up", _key(KEY_I))
	_check("rebinding the keyboard replaces every key of that action",
		InputMap.event_is_action(_key(KEY_I), &"move_up") and not InputMap.event_is_action(_key(KEY_W), &"move_up")
		and not InputMap.event_is_action(_key(KEY_UP), &"move_up"))
	_check("the controller side of the action is untouched", Save.binding_text(&"move_up", C) == "L-stick up")
	Save.set_binding(&"slash", _pad(JOY_BUTTON_RIGHT_SHOULDER))
	_check("rebinding the controller leaves the mouse and keys", Save.binding_text(&"slash", C) == "RB"
		and Save.binding_text(&"slash", K) == "Mouse left")

	# every kind of event survives being written down and read back
	var kinds_ok := true
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_Y
	motion.axis_value = -1.0
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	for event: InputEvent in [_key(KEY_F), _pad(JOY_BUTTON_Y), motion, mouse]:
		var back := Save.event_from_data(Save.event_to_data(event))
		if back == null or Save.event_text(back) != Save.event_text(event):
			kinds_ok = false
	_check("keys, mouse buttons, pad buttons and sticks all save and load", kinds_ok)
	_check("junk in the file is ignored", Save.event_from_data({"type": "nonsense"}) == null and Save.event_from_data({}) == null)

	# write, wreck, read
	Save.master_volume = 0.4
	Save.save_settings()
	Save.reset_bindings()
	Save.master_volume = 1.0
	_check("reset restores the defaults", InputMap.event_is_action(_key(KEY_W), &"move_up") and Save.binding_text(&"slash", C) == "X")
	Save._load_settings()
	_check("saved bindings and volume come back from the file",
		Save.binding_text(&"move_up", K) == "I" and Save.binding_text(&"slash", C) == "RB" and is_equal_approx(Save.master_volume, 0.4),
		"%s %s %.2f" % [Save.binding_text(&"move_up", K), Save.binding_text(&"slash", C), Save.master_volume])
	Save.reset_bindings()
	Save.master_volume = 1.0


func _settings_screen_checks() -> void:
	var screen: SettingsScreen = load("res://ui/settings.tscn").instantiate()
	add_child(screen)
	await _frames(2)
	_check("the settings screen lists every action for both devices", screen._buttons.size() == Save.REMAPPABLE.size() * 2,
		"%d buttons" % screen._buttons.size())
	var slash_key: Button = screen._buttons[[&"slash", K]]
	_check("buttons show the current binding", slash_key.text == "Mouse left", slash_key.text)

	screen._start_waiting(&"slash", K)
	_check("a picked control waits for input", slash_key.text == "press...")
	screen._input(_pad(JOY_BUTTON_B))
	_check("waiting for a key ignores the controller", Save.binding_text(&"slash", K) == "Mouse left" and slash_key.text == "press...")
	screen._input(_key(KEY_F))
	_check("the next key becomes the binding", Save.binding_text(&"slash", K) == "F" and slash_key.text == "F", slash_key.text)

	screen._start_waiting(&"slash", K)
	screen._input(_key(KEY_K))                   # K is the power slash
	_check("taking a key from an action with a spare leaves it the spare",
		Save.binding_text(&"slash", K) == "K" and Save.binding_text(&"power_slash", K) == "Mouse right"
		and not InputMap.event_is_action(_key(KEY_K), &"power_slash"),
		"slash %s, power slash %s" % [Save.binding_text(&"slash", K), Save.binding_text(&"power_slash", K)])
	screen._start_waiting(&"use_health_potion", K)
	screen._input(_key(KEY_E))                   # E is the only key of the mana potion
	_check("taking an action's only key swaps the two",
		Save.binding_text(&"use_health_potion", K) == "E" and Save.binding_text(&"use_mana_potion", K) == "Q",
		"health %s, mana %s" % [Save.binding_text(&"use_health_potion", K), Save.binding_text(&"use_mana_potion", K)])

	screen._start_waiting(&"pause", C)
	screen._input(_key(KEY_ESCAPE))
	_check("Esc cancels without changing anything", Save.binding_text(&"pause", C) == "Start" and screen._waiting_action == &"")
	screen._start_waiting(&"pause", C)
	screen._input(_pad(JOY_BUTTON_BACK))
	_check("controller buttons can be rebound", Save.binding_text(&"pause", C) == "Back")

	screen.reset_button.pressed.emit()
	_check("Reset controls restores everything", Save.binding_text(&"slash", K) == "Mouse left"
		and Save.binding_text(&"power_slash", K) == "Mouse right" and Save.binding_text(&"pause", C) == "Start")
	screen.volume_slider.value = 0.5
	_check("the volume slider sets the master volume", is_equal_approx(Save.master_volume, 0.5)
		and absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01)
	var closed := [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	screen.back_button.pressed.emit()
	var file := ConfigFile.new()
	_check("Back closes the screen and writes the settings file",
		closed[0] and not screen.visible and file.load(Save.settings_path) == OK
		and is_equal_approx(file.get_value("sound", "master_volume", 0.0), 0.5))
	screen.volume_slider.value = 1.0
	screen.free()


func _title_checks() -> void:
	var title_script: GDScript = load("res://ui/title.gd")
	_check("an empty seed box means a random dungeon", title_script.seed_from_text("  ") == -1)
	_check("a typed number is used as the seed", title_script.seed_from_text(" 12345 ") == 12345)
	var word: int = title_script.seed_from_text("banana")
	_check("a typed word becomes a seed too, always the same one",
		word >= 0 and word == title_script.seed_from_text("banana") and word != title_script.seed_from_text("bananas"))
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(2)
	_check("the title screen opens with New run focused and no records",
		title.new_run_button.has_focus() and title.records_label.text.contains("no runs yet"), title.records_label.text)
	title.settings_button.pressed.emit()
	_check("Settings opens over the title", title.settings.visible and not title.menu.visible)
	title.settings.back_button.pressed.emit()
	_check("and Back returns to the menu", not title.settings.visible and title.menu.visible)
	title.free()


func _boss_room(game: Node2D) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			return game.dungeon.rooms[cell]
	return null


func _game_checks() -> void:
	OS.set_environment("RUN_SEED", "")
	Run.next_seed = 777
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var hud: Control = game.get_node("HUD/Hud")
	_check("the run uses the seed the menu chose", Run.run_seed == 777)
	_check("potion hints show the bound keys", hud.health_potion_key.text == "Q" and hud.mana_potion_key.text == "E",
		"%s %s" % [hud.health_potion_key.text, hud.mana_potion_key.text])
	Save.set_binding(&"use_health_potion", _key(KEY_H))
	_check("hints follow a rebinding", hud.health_potion_key.text == "H")
	Input.parse_input_event(_pad(JOY_BUTTON_DPAD_UP))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("hints switch to the controller when one is used", hud.health_potion_key.text == "LB" and hud.mana_potion_key.text == "RB",
		"%s %s" % [hud.health_potion_key.text, hud.mana_potion_key.text])
	Input.parse_input_event(_key(KEY_F1))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("and back to the keyboard", hud.health_potion_key.text == "H")
	Save.reset_bindings()

	# pause
	await _frames(30)
	_check("the run clock runs", Run.time > 0.2, "%.2f s" % Run.time)
	await _press("pause")
	_check("Pause stops the game and shows the menu with the seed",
		get_tree().paused and game.pause_menu.visible and game.pause_menu.info_label.text.contains("Seed 777"),
		game.pause_menu.info_label.text)
	var clock := Run.time
	var where: Vector2 = game.player.position
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check("nothing moves and the clock stands still while paused", game.player.position == where and Run.time == clock)
	game.pause_menu.settings_button.pressed.emit()
	_check("Settings opens from the pause menu", game.pause_menu.settings.visible and not game.pause_menu.menu.visible)
	game.pause_menu.settings.back_button.pressed.emit()
	await _press("pause")
	_check("Pause again resumes", not get_tree().paused and not game.pause_menu.visible)
	await _frames(10)
	_check("the clock continues", Run.time > clock)

	# death
	Run.add_xp(100)
	Run.kills = 7
	game.player.hurtbox.take_hit(9999999.0, Vector2.ZERO)
	await _frames(30)
	_check("the result screen waits a moment after the death", not game.result_screen.visible)
	await _press("pause")
	_check("no pausing once the run is lost", not get_tree().paused)
	get_tree().paused = false
	await _frames(70)
	var stats: String = game.result_screen.stats_label.text
	_check("death shows the result screen", game.result_screen.visible and game.result_screen.heading.text == "You fell on floor 1",
		game.result_screen.heading.text)
	_check("with the run's numbers", stats.contains("Level   2") and stats.contains("Enemies beaten   7") and stats.contains("Seed   777")
		and stats.contains("new best"), stats.replace("\n", " | "))
	_check("the run is added to the records", Save.records["runs"] == 1 and Save.records["wins"] == 0
		and Save.records["best_floor"] == 1 and Save.records["kills"] == 7, str(Save.records))
	var file := ConfigFile.new()
	_check("and the records file is written", file.load(Save.records_path) == OK and file.get_value("records", "runs", 0) == 1)
	game.free()
	await _frames(2)

	# victory
	Run.next_seed = 777
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.invulnerable = true
	Run.floor_num = Run.FINAL_FLOOR
	game.start_floor()
	await _frames(5)
	var room := _boss_room(game)
	game.player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(5)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(9999999.0, game.player.global_position)
	await _frames(70)
	game.player.global_position = room.global_position + room._free_spot(Room.SIZE / 2.0 + Vector2(0, 20))
	await _frames(10)
	_check("the last stairs show the victory screen", game.result_screen.visible and game.result_screen.heading.text == "The Demon King is dead!",
		game.result_screen.heading.text)
	_check("the win is recorded with its time", Save.records["runs"] == 2 and Save.records["wins"] == 1
		and Save.records["best_floor"] == Run.FINAL_FLOOR and Save.records["fastest_win"] > 0.0, str(Save.records))
	game.free()
	await _frames(2)

	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(2)
	_check("the title screen shows the records", title.records_label.text.contains("Runs 2") and title.records_label.text.contains("Wins 1")
		and title.records_label.text.contains("Best floor 5"), title.records_label.text)
	title.free()
