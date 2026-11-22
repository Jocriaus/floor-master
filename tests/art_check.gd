extends Node
## Automated check of the two art styles: the new pictures are complete, each
## enemy, prop and room shows the right set, sizes and colliders stay as they were so
## fights do not change, the style can be switched in the middle of a fight,
## and the choice is saved.
## Run: godot --headless --fixed-fps 60 --path . res://tests/art_check.tscn

const REDRAWN := ["skeleton", "bone_thrower", "bat", "bat_swarmling", "ember_bat", "skull_fire", "wisp", "golemling",
	"haunted_armour", "mimic", "bone_warden", "night_mother", "golem", "ember_skull", "floor_master"]
const NOT_YET := ["demon_king"]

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
	await _on_props()
	await _on_rooms()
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
	_check("all fifteen redrawn creatures have four directions of three frames", complete)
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
		if not is_equal_approx(bottom, -maxf(enemy.stats.hover, 0.0)):
			new_ok = false
			print("      %s does not stand on its feet: %.1f" % [name, bottom])
		var ratio: float = _shown_height(enemy) / classic_heights[name]
		if ratio < 0.5 or ratio > 1.7:
			sizes_ok = false
		print("      %-14s classic %3.0f px tall, new %3.0f" % [name, classic_heights[name], _shown_height(enemy)])
		enemy.free()
	_check("in the new style each of the fifteen shows its own pictures as drawn: no scale, no tint, on a shadow", new_ok)
	_check("no creature is less than half or more than 1.7 times as tall as before, so hit areas still fit", sizes_ok)
	var kept := true
	for name: String in NOT_YET:
		var enemy := _enemy(name)
		await _frames(1)
		if enemy.sprite.sprite_frames != enemy.stats.frames or not is_equal_approx(_shown_height(enemy), classic_heights[name]):
			kept = false
		enemy.free()
	_check("the Demon King, drawn in this style from the start, looks the same in either", kept)

	var master := _enemy("floor_master")
	await _frames(1)
	var glow: Color = (master.sprite.material as ShaderMaterial).get_shader_parameter(&"glow_color")
	_check("the new Floor Master is his own drawing, without the violet glow the copied hero needed", glow.a == 0.0
		and master.sprite.sprite_frames != load("res://actors/player/player_frames.tres"))
	Save.set_art_style(ArtStyle.CLASSIC)
	await _frames(1)
	glow = (master.sprite.material as ShaderMaterial).get_shader_parameter(&"glow_color")
	_check("in the classic style he is the hero's copy with the glow, as before", glow == master.stats.glow
		and master.sprite.sprite_frames == load("res://actors/player/player_frames.tres"))
	master.free()
	Save.set_art_style(ArtStyle.NEW)

	# the mimic must look exactly like the chest it poses as
	var chest_picture := ArtStyle.prop_texture(&"chest").get_image()
	var mimic_picture := (ArtStyle.frames(&"mimic").get_frame_texture(&"walk_down", 0) as AtlasTexture)
	var mimic_image := mimic_picture.atlas.get_image().get_region(Rect2i(mimic_picture.region))
	var chest_paint := chest_picture.get_region(chest_picture.get_used_rect())
	var mimic_paint := mimic_image.get_region(mimic_image.get_used_rect())
	chest_paint.convert(Image.FORMAT_RGBA8)
	mimic_paint.convert(Image.FORMAT_RGBA8)
	_check("the mimic is the chest, pixel for pixel", chest_paint.get_data() == mimic_paint.get_data())
	var statue := ArtStyle.prop_texture(&"knight").get_image()
	var armour_frame := ArtStyle.frames(&"haunted_armour").get_frame_texture(&"walk_down", 0) as AtlasTexture
	var armour := armour_frame.atlas.get_image().get_region(Rect2i(armour_frame.region))
	statue = statue.get_region(statue.get_used_rect())
	armour = armour.get_region(armour.get_used_rect())
	statue.convert(Image.FORMAT_RGBA8)
	armour.convert(Image.FORMAT_RGBA8)
	_check("and the haunted armour is the armour statue, sword and all", statue.get_data() == armour.get_data())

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


## The rectangle a sprite's paint covers, in the space of its prop.
func _paint_of(sprite: Sprite2D) -> Rect2:
	var used := ArtStyle.painted(sprite.texture)
	var corner := sprite.position - sprite.texture.get_size() / 2.0 * sprite.scale
	return Rect2(corner + used.position * sprite.scale, used.size * sprite.scale).abs()


func _on_props() -> void:
	var pictures_there := ResourceLoader.exists(ArtStyle.PROP_FOLDER % "hatch_small")
	for name: StringName in ArtStyle.PROP_PICTURES.values():
		if not ResourceLoader.exists(ArtStyle.PROP_FOLDER % name):
			pictures_there = false
			print("      no new picture %s" % name)
	_check("every classic prop picture has its new one", pictures_there and ArtStyle.PROP_PICTURES.size() == 36)

	var scenes: Array[String] = []
	for folder: String in ["res://objects/props/", "res://objects/decor/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn"):
				scenes.append(folder + file)
	var swapped := 0
	var placed := true
	var same_collider := true
	var restored := true
	var untouched := true
	for path in scenes:
		Save.set_art_style(ArtStyle.CLASSIC)
		var prop: Prop = load(path).instantiate()
		add_child(prop)
		var sprites: Array = prop.get_children().filter(func(node: Node) -> bool: return node is Sprite2D)
		if sprites.is_empty():
			prop.free()
			continue
		var first: Sprite2D = sprites[0]
		var classic := [first.texture, first.position, first.scale]
		var classic_paint := _paint_of(first)
		var body := prop.get_node_or_null("Body/CollisionShape2D") as CollisionShape2D
		var collider_before: Variant = [body.position, (body.shape as RectangleShape2D).size] if body else null
		Save.set_art_style(ArtStyle.NEW)
		if ArtStyle.new_picture_for(classic[0]) == null:
			if first.texture != classic[0] or first.position != classic[1]:
				untouched = false
				print("      %s changed though it has no new picture" % path)
			prop.free()
			continue
		swapped += 1
		var paint := _paint_of(first)
		var others_hidden := sprites.slice(1).all(func(other: Sprite2D) -> bool: return not other.visible)
		var anchor_before := classic_paint.get_center() if prop.on_floor else Vector2(classic_paint.get_center().x, classic_paint.end.y)
		var anchor_now := paint.get_center() if prop.on_floor else Vector2(paint.get_center().x, paint.end.y)
		if first.texture == classic[0] or absf(first.scale.x) != 1.0 or absf(first.scale.y) != 1.0 or not others_hidden \
				or anchor_before.distance_to(anchor_now) > 1.01:
			placed = false
			print("      %s: stands at %s, the classic art at %s" % [path.get_file(), anchor_now, anchor_before])
		if body and [body.position, (body.shape as RectangleShape2D).size] != collider_before:
			same_collider = false
		Save.set_art_style(ArtStyle.CLASSIC)
		if first.texture != classic[0] or first.position != classic[1] or first.scale != classic[2] \
				or not sprites.all(func(other: Sprite2D) -> bool: return other.visible):
			restored = false
		prop.free()
	_check("in the new style every prop with a new picture shows it as drawn, standing where the old one stood",
		placed and swapped >= 30, "%d props" % swapped)
	_check("no prop's collider changes with the style", same_collider)
	_check("back in the classic style each looks exactly as before", restored)
	_check("props already in the style (vase, rubble, the section props) are the same in both", untouched)

	# the treasure chest is the chest scene with a script on top
	Save.set_art_style(ArtStyle.CLASSIC)
	var chest: Node = load("res://objects/treasure_chest.tscn").instantiate()
	add_child(chest)
	Save.set_art_style(ArtStyle.NEW)
	var chest_sprite := chest.get_children().filter(func(node: Node) -> bool: return node is Sprite2D)[0] as Sprite2D
	_check("the treasure chest changes with the style too", chest_sprite.texture == ArtStyle.prop_texture(&"chest"))
	chest.free()

	# the hatch of the stairs
	Save.set_art_style(ArtStyle.CLASSIC)
	var stairs: Stairs = load("res://objects/stairs.tscn").instantiate()
	add_child(stairs)
	var hatch: Sprite2D = stairs.get_node("Sprite2D")
	var classic_size := hatch.texture.get_size() * hatch.scale
	Save.set_art_style(ArtStyle.NEW)
	_check("the hatch of the stairs gets a small hatch drawn at its size", hatch.texture == ArtStyle.prop_texture(&"hatch_small")
		and hatch.scale == Vector2.ONE and hatch.texture.get_size() == classic_size)
	Save.set_art_style(ArtStyle.CLASSIC)
	_check("and the old picture back", hatch.texture.resource_path.ends_with("secret_door.png") and hatch.scale == Vector2(0.5, 0.5))
	stairs.free()
	await _frames(2)


func _on_rooms() -> void:
	var there := true
	for name: StringName in ArtStyle.ROOM_PICTURES.values():
		var picture: Texture2D = load(ArtStyle.ROOM_FOLDER % name)
		if picture == null or picture.get_size() != Vector2(640, 360):
			there = false
	_check("the three room pictures and the front walls have new ones, the same size", there and ArtStyle.ROOM_PICTURES.size() == 4)

	Save.set_art_style(ArtStyle.CLASSIC)
	Save.run_path = "user://check_art_run.cfg"
	Run.next_seed = 12
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.set_deferred("monitorable", false)
	var rooms: Array = game.dungeon.rooms.values() + [game.dungeon.basement]
	var classic := {}
	var walls := {}
	for room: Room in rooms:
		classic[room] = room.background.texture
		var shapes := []
		for shape: CollisionShape2D in room.get_node("Walls").get_children():
			shapes.append([shape.position, (shape.shape as RectangleShape2D).size])
		walls[room] = shapes
	_check("in the classic style the rooms show the classic pictures", rooms.all(func(room: Room) -> bool:
		return (classic[room] as Texture2D).resource_path.begins_with("res://assets/rooms/")))

	Save.set_art_style(ArtStyle.NEW)
	await _frames(1)
	var swapped := true
	var kept_pattern := true
	var front_and_doors := true
	var same_walls := true
	var looks_kept := true
	for room: Room in rooms:
		var picture := room.background.texture
		if picture == classic[room] or not picture.resource_path.begins_with("res://assets/rooms_new/"):
			swapped = false
		if picture != ArtStyle.room_picture(classic[room]):
			kept_pattern = false
		for piece: Sprite2D in room.front_walls.get_children():
			if piece.texture.resource_path != ArtStyle.ROOM_FOLDER % "front_walls":
				front_and_doors = false
		for d: Door in room.doors.get_children():
			if d._patch.texture != picture:
				front_and_doors = false
		var shapes := []
		for shape: CollisionShape2D in room.get_node("Walls").get_children():
			shapes.append([shape.position, (shape.shape as RectangleShape2D).size])
		if shapes != walls[room]:
			same_walls = false
		if room.background.material != FloorThemes.material_of(Run.floor_num):
			looks_kept = false
	_check("switching to the new style repaints every room of the floor at once, the basement too", swapped)
	_check("each room keeps the floor pattern it picked", kept_pattern)
	_check("the walls in front and the door openings are cut from the new pictures", front_and_doors)
	_check("no wall moves", same_walls)
	_check("the section's recolour stays on", looks_kept)

	Run.floor_num = 6
	game.start_floor()
	await _frames(3)
	var built_new := true
	for room: Room in game.dungeon.rooms.values():
		if not room.background.texture.resource_path.begins_with("res://assets/rooms_new/") 				or room.background.material != FloorThemes.material_of(6):
			built_new = false
	_check("a floor built in the new style has the new rooms, in its section's colours", built_new)
	Save.set_art_style(ArtStyle.CLASSIC)
	await _frames(1)
	_check("and switching back brings the classic ones", game.dungeon.rooms.values().all(func(room: Room) -> bool:
		return room.background.texture.resource_path.begins_with("res://assets/rooms/")))
	game.queue_free()
	await _frames(3)
	Save.clear_run()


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
