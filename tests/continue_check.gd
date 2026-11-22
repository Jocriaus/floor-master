extends Node
## Automated check of Continue: the run is written when a floor begins, the
## title screen offers it, the play scene picks it up, and a finished run is gone.
## Also checks the hero's three picture layers.
## Run: godot --headless --fixed-fps 60 --path . res://tests/continue_check.tscn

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


func _new_game() -> Node2D:
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.set_deferred("monitorable", false)      # nothing may hurt the tester
	return game


func _relic_in(room: Room) -> StringName:
	for child in room.sorted.get_children():
		if child is RelicPickup:
			return child.relic_id
	return &""


func _new_title() -> Control:
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	return title


func _run() -> void:
	Save.run_path = "user://check_continue.cfg"
	Save.settings_path = "user://check_continue_settings.cfg"
	Save.clear_run()
	await _layers()
	await _continue()
	Save.clear_run()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## A value never set on a material reads as null: that is "not dyed" too.
func _dye(material_of_part: ShaderMaterial) -> float:
	var value: Variant = material_of_part.get_shader_parameter(&"dye")
	return float(value) if value != null else 0.0


func _layers() -> void:
	# the three part sheets, laid over each other, are the original sheet
	var whole_ok := true
	var each_has_paint := true
	for sheet: String in ["idle", "idle_left", "front", "back", "slash_left", "slash_back"]:
		var original := (load("res://assets/player/character_sprite_%s.png" % sheet) as Texture2D).get_image()
		original.convert(Image.FORMAT_RGBA8)
		var rebuilt := Image.create(original.get_width(), original.get_height(), false, Image.FORMAT_RGBA8)
		for part: String in ["feet", "body", "head"]:
			var layer := (load("res://assets/player/parts/character_sprite_%s_%s.png" % [sheet, part]) as Texture2D).get_image()
			layer.convert(Image.FORMAT_RGBA8)
			if layer.get_used_rect().size == Vector2i.ZERO:
				each_has_paint = false
			for y in layer.get_height():
				for x in layer.get_width():
					var pixel := layer.get_pixel(x, y)
					if pixel.a > 0.0:
						if rebuilt.get_pixel(x, y).a > 0.0:
							whole_ok = false                # two parts claim one pixel
						rebuilt.set_pixel(x, y, pixel)
		for y in original.get_height():
			for x in original.get_width():
				var wanted := original.get_pixel(x, y)
				if wanted.a != rebuilt.get_pixel(x, y).a or (wanted.a > 0.0 and wanted != rebuilt.get_pixel(x, y)):
					whole_ok = false
	_check("head, body and feet together are exactly the original picture, and no pixel is in two parts", whole_ok)
	_check("every part sheet has something painted on it", each_has_paint)

	Save.gear_owned.clear()
	Save.gear_worn.clear()
	Run.start_new(1)
	var player: Player = load("res://actors/player/player.tscn").instantiate()
	add_child(player)
	await _frames(2)
	var hero: HeroSprite = player.sprite
	_check("the hero is three layers, feet under body under head, and the hat on top",
		hero.layers[&"feet"] == hero and (hero.layers[&"body"] as Node).get_index() < (hero.layers[&"head"] as Node).get_index()
		and hero.hat.get_index() > (hero.layers[&"head"] as Node).get_index())
	var frames_ok := true
	for part in HeroSprite.PARTS:
		var frames: SpriteFrames = (hero.layers[part] as AnimatedSprite2D).sprite_frames
		for animation in (load("res://actors/player/player_frames.tres") as SpriteFrames).get_animation_names():
			if not frames.has_animation(animation) or frames.get_frame_count(animation) != \
					(load("res://actors/player/player_frames.tres") as SpriteFrames).get_frame_count(animation):
				frames_ok = false
	_check("every layer has every animation, with the same number of frames", frames_ok)
	hero.play(&"walk_left")
	hero.frame = 2
	_check("the layers stay on the same animation and frame", (hero.layers[&"head"] as AnimatedSprite2D).animation == &"walk_left"
		and (hero.layers[&"head"] as AnimatedSprite2D).frame == 2 and (hero.layers[&"body"] as AnimatedSprite2D).frame == 2)
	var body: ShaderMaterial = hero.materials[&"body"]
	var feet: ShaderMaterial = hero.materials[&"feet"]
	var head: ShaderMaterial = hero.materials[&"head"]
	_check("with nothing on, no layer is dyed", _dye(body) == 0.0 and _dye(feet) == 0.0)
	Save.own_gear(&"cloak")
	_check("a body piece dyes the body layer in its colour and leaves the others",
		_dye(body) == 1.0 and body.get_shader_parameter(&"dye_color") == Gear.ALL[&"cloak"]["dye"]
		and _dye(feet) == 0.0 and _dye(head) == 0.0)
	Save.own_gear(&"leather_boots")
	_check("boots dye the feet layer", _dye(feet) == 1.0
		and feet.get_shader_parameter(&"dye_color") == Gear.ALL[&"leather_boots"]["dye"])
	Save.wear(&"body", &"")
	_check("taking a piece off takes the dye off", _dye(body) == 0.0)
	hero.flash(Color.WHITE, 1.0, 0.5)
	await _frames(2)
	var amounts: Array[float] = []
	for part in HeroSprite.PARTS:
		amounts.append(float((hero.materials[part] as ShaderMaterial).get_shader_parameter(&"amount")))
	_check("a hit flashes all three layers together", amounts[0] > 0.5 and amounts[0] == amounts[1] and amounts[1] == amounts[2], str(amounts))
	hero.tint(Color.RED)
	_check("a status tint covers all three layers", (hero.layers[&"head"] as CanvasItem).self_modulate == Color.RED
		and hero.self_modulate == Color.RED)
	player.queue_free()
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	await _frames(2)


func _continue() -> void:
	_check("with no saved run there is nothing to continue", not Save.has_run())
	var title := await _new_title()
	_check("the title screen then has no Continue button, and New run has the focus",
		not title.continue_button.visible and title.new_run_button.has_focus())
	title.queue_free()
	await _frames(2)

	Run.next_seed = 12
	Run.continuing = false
	var game := await _new_game()
	_check("starting a run writes it at once", Save.has_run() and int(Save.load_run()["run"]["floor"]) == 1
		and int(Save.load_run()["run"]["seed"]) == 12)
	# play a little: loot, a level, a relic, a weapon, a wound, then the next floor
	Run.coins = 37
	Run.health_potions = 2
	Run.mana_potions = 1
	Run.add_xp(130)
	Run.add_relic(&"iron_heart")
	Run.next_relic(RandomNumberGenerator.new())
	Run.set_weapon(&"spear")
	Run.kills = 9
	Run.time = 84.0
	await _frames(2)
	game.player.health.hp = 41.0
	game.player.mana = 12.0
	var max_hp: float = game.player.health.max_hp
	var max_mana: float = game.player.max_mana
	_check("nothing is written in the middle of a floor", int(Save.load_run()["run"]["coins"]) == 0)
	Run.floor_num = 2
	game.start_floor()
	await _frames(3)
	var layout_before: Dictionary = game.layout.duplicate(true)
	var offered := Run._offered.duplicate()
	var basement_relic: StringName = _relic_in(game.dungeon.basement)
	_check("reaching the next floor writes the run again", int(Save.load_run()["run"]["floor"]) == 2
		and int(Save.load_run()["run"]["coins"]) == 37)
	Run.coins = 500                         # earned on floor 2 and then lost by leaving
	game.queue_free()
	await _frames(3)

	title = await _new_title()
	_check("the title screen offers the run, says where it stands, and gives it the focus",
		title.continue_button.visible and title.continue_button.text.contains("floor 2")
		and title.continue_button.text.contains("level 2") and title.continue_button.has_focus(), title.continue_button.text)
	title.queue_free()
	await _frames(2)

	Run.start_new(999)                      # whatever was in memory is gone, as after closing the game
	Run.continuing = true
	game = await _new_game()
	_check("Continue brings back the seed, the floor and the same map", Run.run_seed == 12 and Run.floor_num == 2
		and game.layout == layout_before)
	_check("and the level, XP, coins, potions, kills and time of the moment the floor began",
		Run.level == 2 and Run.xp == 30 and Run.coins == 37 and Run.health_potions == 2 and Run.mana_potions == 1
		and Run.kills == 9 and Run.time >= 84.0 and Run.time < 86.0, "level %d, %d xp, %d coins" % [Run.level, Run.xp, Run.coins])
	_check("and the relics, the relics already seen, and the weapon", Run.relics == [&"iron_heart"] and Run._offered == offered
		and Run.weapon == &"spear")
	_check("the basement holds the same relic as before, and no relic was used up by continuing",
		_relic_in(game.dungeon.basement) == basement_relic and basement_relic != &"" and Run._offered == offered)
	_check("and the hero's health and mana", is_equal_approx(game.player.health.hp, 41.0) and is_equal_approx(game.player.health.max_hp, max_hp)
		and game.player.mana >= 12.0 and game.player.mana < 14.0 and is_equal_approx(game.player.max_mana, max_mana),
		"%.0f of %.0f" % [game.player.health.hp, game.player.health.max_hp])
	_check("the relic's effect is back as well", is_equal_approx((game.player.slash_shape.shape as CircleShape2D).radius, Weapons.ALL[&"spear"]["radius"]))
	var hud: Control = game.get_node("HUD/Hud")
	_check("the HUD shows the continued run", hud.relic_row.get_child_count() == 1 and hud.weapon_icon.texture == Weapons.ALL[&"spear"]["icon"])
	_check("Continue is used up: the next run from the result screen is a new one", not Run.continuing)
	_check("the continued run is still on disk while it goes on", Save.has_run())

	# the end of a run
	game._end_run(false)
	await _frames(2)
	_check("a run that ends cannot be continued", not Save.has_run())
	game.queue_free()
	await _frames(3)
	Run.next_seed = 12
	game = await _new_game()
	_check("a new run is written again", Save.has_run() and int(Save.load_run()["run"]["floor"]) == 1)
	game._on_player_died()
	_check("dying removes the run at once, before the result screen", not Save.has_run())
	game.queue_free()
	await _frames(3)

	# files that are not what they should be
	var file := ConfigFile.new()
	file.set_value("run", "seed", 5)
	file.save(Save.run_path)
	_check("a file without the hero's health is not a run", not Save.has_run())
	file.set_value("hero", "hp", 0.0)
	file.set_value("hero", "max_hp", 100.0)
	file.set_value("hero", "mana", 5.0)
	file.set_value("hero", "max_mana", 50.0)
	file.save(Save.run_path)
	_check("nor is one whose hero is dead", not Save.has_run())
	file.set_value("hero", "hp", "lots")
	file.save(Save.run_path)
	_check("nor one with text where a number belongs", not Save.has_run())
	file.set_value("hero", "hp", 60.0)
	file.set_value("run", "floor", 99)
	file.set_value("run", "level", -4)
	file.set_value("run", "coins", -50)
	file.set_value("run", "weapon", "laser")
	file.set_value("run", "relics", ["whetstone", "golden_socks", "whetstone", 3])
	file.set_value("run", "offered", "all of them")
	file.save(Save.run_path)
	Run.restore(Save.load_run()["run"])
	_check("odd values are brought into range and unknown names dropped", Run.floor_num == Run.FINAL_FLOOR and Run.level == 1
		and Run.coins == 0 and Run.weapon == Weapons.STARTING and Run.relics == [&"whetstone"] and Run._offered.is_empty(),
		"floor %d, level %d, %s, %s" % [Run.floor_num, Run.level, Run.weapon, Run.relics])
	var garbage := FileAccess.open(Save.run_path, FileAccess.WRITE)
	garbage.store_string("this is not a config file [[[")
	garbage.close()
	_check("a file that cannot be read is no run", not Save.has_run())
	Save.clear_run()
	Save.clear_run()
	_check("clearing twice is harmless", not Save.has_run())
	Run.start_new(1)
