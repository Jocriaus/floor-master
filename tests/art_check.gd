extends Node
## Automated check of the two art styles: the new pictures are complete, each
## enemy shows the right set, sizes stay close so fights do not change, the
## style can be switched in the middle of a fight, and the choice is saved.
## Run: godot --headless --fixed-fps 60 --path . res://tests/art_check.tscn

const REDRAWN := ["skeleton", "bone_thrower", "bat", "bat_swarmling", "ember_bat", "skull_fire", "wisp", "golemling",
	"bone_warden", "night_mother", "golem", "ember_skull"]
const NOT_YET := ["haunted_armour", "mimic", "floor_master", "demon_king"]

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


func _enemy(name: String, elite := false) -> Enemy:
	var enemy: Enemy = load("res://actors/enemies/%s.tscn" % name).instantiate()
	enemy.elite = elite
	add_child(enemy)
	return enemy


## How tall the picture is on the screen: the frame's height times the sprite's scale.
func _shown_height(enemy: Enemy) -> float:
	return enemy.sprite.sprite_frames.get_frame_texture(&"walk_down", 0).get_height() * enemy.sprite.scale.y


func _run() -> void:
	Save.settings_path = "user://check_art.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	_pictures()
	await _on_enemies()
	await _the_setting()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _pictures() -> void:
	var complete := true
	var outlined := true
	for name: String in REDRAWN:
		if not ArtStyle.has(StringName(name)):
			complete = false
			print("      no new pictures for %s" % name)
			continue
		var frames := ArtStyle.frames(StringName(name))
		for animation: StringName in [&"walk_down", &"walk_up", &"walk_left", &"walk_right"]:
			if not frames.has_animation(animation) or frames.get_frame_count(animation) != 3:
				complete = false
				print("      %s: %s is not three frames" % [name, animation])
		# rule 2 of the style: pure black is the outline, so it must be in every picture, at its edge
		var image := (load(ArtStyle.FOLDER % [name, "front"]) as Texture2D).get_image()
		var used := image.get_used_rect()
		var black_on_edge := false
		for x in range(used.position.x, used.end.x):
			for y: int in [used.position.y, used.end.y - 1]:
				if image.get_pixel(x, y) == Color.BLACK:
					black_on_edge = true
		if not black_on_edge:
			outlined = false
			print("      %s has no black outline" % name)
	_check("all twelve redrawn creatures have four directions of three frames", complete)
	_check("every one of them has the black outline", outlined)
	_check("the frames of a creature are built once and shared", ArtStyle.frames(&"bat") == ArtStyle.frames(&"bat"))
	_check("a name with no pictures is not a creature", not ArtStyle.has(&"") and not ArtStyle.has(&"unicorn"))


func _on_enemies() -> void:
	# classic first: exactly as before
	Save.set_art_style(ArtStyle.CLASSIC)
	var classic_heights := {}
	var classic_ok := true
	for name: String in REDRAWN + NOT_YET:
		var enemy := _enemy(name)
		await _frames(1)
		classic_heights[name] = _shown_height(enemy)
		if enemy.sprite.sprite_frames != enemy.stats.frames or not is_equal_approx(enemy.sprite.scale.y, enemy.stats.sprite_scale) \
				or enemy.get_node_or_null("Shadow") != null:
			classic_ok = false
			print("      %s is not in its classic look" % name)
		enemy.free()
	_check("in the classic style every enemy has its old pictures, enlarged as before, and no shadow", classic_ok)

	Save.set_art_style(ArtStyle.NEW)
	var new_ok := true
	var sizes_ok := true
	for name: String in REDRAWN:
		var enemy := _enemy(name)
		await _frames(1)
		if enemy.sprite.sprite_frames != ArtStyle.frames(StringName(name)) or enemy.sprite.scale != Vector2.ONE \
				or enemy.sprite.modulate != Color.WHITE or enemy.get_node_or_null("Shadow") == null:
			new_ok = false
			print("      %s is not in its new look" % name)
		# the picture stands on the enemy's feet: its lower edge is at the node (or above it by the hover)
		var bottom := enemy.sprite.position.y + _shown_height(enemy) / 2.0
		if not is_equal_approx(bottom, -enemy.stats.hover):
			new_ok = false
			print("      %s does not stand on its feet: %.1f" % [name, bottom])
		var ratio: float = _shown_height(enemy) / classic_heights[name]
		if ratio < 0.5 or ratio > 1.7:
			sizes_ok = false
		print("      %-14s classic %3.0f px tall, new %3.0f" % [name, classic_heights[name], _shown_height(enemy)])
		enemy.free()
	_check("in the new style each of the twelve shows its own pictures as drawn: no scale, no tint, on a shadow", new_ok)
	_check("no creature is less than half or more than 1.7 times as tall as before, so hit areas still fit", sizes_ok)
	var kept := true
	for name: String in NOT_YET:
		var enemy := _enemy(name)
		await _frames(1)
		if enemy.sprite.sprite_frames != enemy.stats.frames or not is_equal_approx(_shown_height(enemy), classic_heights[name]):
			kept = false
		enemy.free()
	_check("the four without new pictures keep their look in either style", kept)

	var elite := _enemy("skeleton", true)
	await _frames(1)
	_check("an elite in the new style is still larger and golden", is_equal_approx(elite.sprite.scale.y, Enemy.ELITE_SCALE)
		and elite.sprite.modulate == Enemy.ELITE_TINT)
	elite.free()

	# numbers do not depend on the style
	var numbers := {}
	for style: int in [ArtStyle.CLASSIC, ArtStyle.NEW]:
		Save.set_art_style(style)
		var enemy := _enemy("golem")
		await _frames(1)
		numbers[style] = [enemy.health.max_hp, enemy.attack_damage(), (enemy.hurt_shape.shape as CircleShape2D).radius,
			(enemy.feet.shape as CircleShape2D).radius, (enemy.attack_shape.shape as CircleShape2D).radius]
		enemy.free()
	_check("health, damage and every hit area are the same in both styles", numbers[ArtStyle.CLASSIC] == numbers[ArtStyle.NEW], str(numbers))

	# switching while an enemy is alive
	Save.set_art_style(ArtStyle.CLASSIC)
	var living := _enemy("bat")
	await _frames(2)
	living.sprite.play(&"walk_left")
	living.health.hp = 7.0
	Save.set_art_style(ArtStyle.NEW)
	_check("changing the style redraws a living enemy at once, in the direction it was facing, and leaves its health alone",
		living.sprite.sprite_frames == ArtStyle.frames(&"bat") and living.sprite.animation == &"walk_left"
		and living.sprite.is_playing() and living.health.hp == 7.0 and living.get_node_or_null("Shadow") != null)
	Save.set_art_style(ArtStyle.CLASSIC)
	await _frames(1)
	_check("and back again", living.sprite.sprite_frames == living.stats.frames and living.get_node_or_null("Shadow") == null
		and is_equal_approx(living.sprite.scale.y, living.stats.sprite_scale))
	living.free()

	# the hero's shadow
	var hero: Player = load("res://actors/player/player.tscn").instantiate()
	add_child(hero)
	await _frames(1)
	_check("the hero has no shadow in the classic style", hero.sprite.get_node_or_null("Shadow") == null)
	Save.set_art_style(ArtStyle.NEW)
	await _frames(1)
	_check("and one at their feet in the new style", hero.sprite.get_node_or_null("Shadow") != null
		and (hero.sprite.get_node("Shadow") as Node2D).get_index() == 0)
	hero.free()


func _the_setting() -> void:
	var fresh := (load("res://autoload/save.gd") as GDScript).new() as Node
	_check("a new player starts in the new style", fresh.get("art_style") == ArtStyle.NEW)
	fresh.free()
	Save.set_art_style(ArtStyle.CLASSIC)
	Save.save_settings()
	Save.art_style = ArtStyle.NEW
	Save._load_settings()
	_check("choosing Classic is remembered", Save.art_style == ArtStyle.CLASSIC)
	Save.set_art_style(ArtStyle.NEW)
	Save.save_settings()
	Save.art_style = ArtStyle.CLASSIC
	Save._load_settings()
	_check("and so is New", Save.art_style == ArtStyle.NEW)
	var file := ConfigFile.new()
	file.load(Save.settings_path)
	file.set_value("display", "art_style", "pretty")
	file.save(Save.settings_path)
	Save._load_settings()
	_check("a value that is neither falls back to the default, New", Save.art_style == ArtStyle.NEW)
	file.erase_section_key("display", "art_style")
	file.save(Save.settings_path)
	Save.art_style = ArtStyle.CLASSIC
	Save._load_settings()
	_check("a settings file from before the setting existed gets New", Save.art_style == ArtStyle.NEW)

	var changes := [0]
	Events.art_style_changed.connect(func() -> void: changes[0] += 1)
	var settings: SettingsScreen = load("res://ui/settings.tscn").instantiate()
	add_child(settings)
	settings.open()
	await _frames(2)
	_check("the settings screen shows the choice", settings.art_check.button_pressed and settings.art_check.text == "New art")
	settings.art_check.button_pressed = false
	_check("switching it off chooses Classic and tells the game at once", Save.art_style == ArtStyle.CLASSIC and changes[0] == 1)
	settings.art_check.button_pressed = true
	_check("switching it on chooses New", Save.art_style == ArtStyle.NEW and changes[0] == 2)
	settings.queue_free()
	Save.set_art_style(ArtStyle.CLASSIC)
	await _frames(2)
