extends Node
## Automated check of Phase 12: weapons and their swing, magic art, the hero
## screen, game feel (numbers, shake, hit-pause, low-health warning), solid
## tables, the daily best, the pixel font.
## Run: godot --headless --fixed-fps 60 --path . res://tests/phase12_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")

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


func _tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


func _real_wait(ms: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < ms:
		await get_tree().process_frame


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.records_path))
	Save.hero_name = ""
	Save.hero_look = 0
	for key: String in Save.records:                 # back to empty, each value keeping its type
		match typeof(Save.records[key]):
			TYPE_STRING: Save.records[key] = ""
			TYPE_BOOL: Save.records[key] = false
			TYPE_FLOAT: Save.records[key] = 0.0
			_: Save.records[key] = 0
	_asset_checks()
	await _weapon_checks()
	await _hero_checks()
	_daily_checks()
	await _game_checks()
	Save.hero_name = ""
	Save.hero_look = 0
	Save.screen_shake = true
	Save.hit_pause = false
	Save.save_settings()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _asset_checks() -> void:
	var theme: Theme = load("res://ui/theme.tres")
	_check("menus and HUD use the pixel font", theme.default_font != null and theme.default_font.resource_path.ends_with("silkscreen.ttf")
		and FileAccess.file_exists("res://assets/fonts/silkscreen_OFL.txt"))
	var ok := true
	for id: StringName in Weapons.ALL:
		var w: Dictionary = Weapons.ALL[id]
		for key: String in ["title", "text", "price", "icon", "style", "sheet", "frames", "time", "art_reach", "damage", "cooldown", "radius", "offset", "knockback", "delay"]:
			if not w.has(key):
				ok = false
		if w["icon"] == null or (w["icon"] as Texture2D).get_size() != Vector2(16, 16):
			ok = false
		# the attack sheet holds exactly as many 112 x 112 poses as the table says
		if (w["sheet"] as Texture2D).get_size() != Vector2(112 * w["frames"], 112):
			ok = false
		if not is_equal_approx(w["art_reach"], w["offset"] + w["radius"]):
			ok = false
	_check("four weapons, each complete with an icon and its own attack animation", ok and Weapons.ALL.size() == 4 and Weapons.FOR_SALE.size() == 3
		and not Weapons.FOR_SALE.has(Weapons.STARTING))
	var styles := {}
	for id: StringName in Weapons.ALL:
		styles[Weapons.ALL[id]["style"]] = true
	_check("no two weapons attack the same way: slash, stab, thrust, chop", styles.size() == 4, str(styles.keys()))
	_check("the white crescent is gone", not ResourceLoader.exists("res://assets/fx/slash_arc.png"))
	# the white swoosh used two whites found nowhere on the character
	var swoosh_left := 0
	for sheet: String in ["slash_right", "slash_left", "slash_front", "slash_back", "slash_idle"]:
		var image := (load("res://assets/player/character_sprite_%s.png" % sheet) as Texture2D).get_image()
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x, y)
				if c.a > 0.0 and (c.is_equal_approx(Color.WHITE) or c.is_equal_approx(Color8(237, 237, 237))):
					swoosh_left += 1
	_check("the character's attack frames no longer have the white swoosh painted in", swoosh_left == 0, "%d pixels" % swoosh_left)
	_check("the magic and sparkle art have their frames",
		(load("res://assets/fx/magic_burst.png") as Texture2D).get_size() == Vector2(576, 96)
		and (load("res://assets/fx/sparkle.png") as Texture2D).get_size() == Vector2(64, 16))
	var tables_ok := true
	for table: String in ["table_portrait", "table_nakatumba1", "table_nakatumba2"]:
		var prop: Prop = load("res://objects/props/%s.tscn" % table).instantiate()
		var size: Vector2 = ((prop.get_node("Body/CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size
		if size.y < 110.0:
			tables_ok = false
		prop.free()
	# every upright prop stands where its paint ends, not where its image ends
	var bases_ok := true
	for name: String in ["left_chair", "right_chair", "table_portrait", "table_nakatumba1", "knight", "column_1", "barrel", "crate", "chest"]:
		var prop: Prop = load("res://objects/props/%s.tscn" % name).instantiate()
		var sprite := prop.get_child(0) as Sprite2D
		var used := sprite.texture.get_image().get_used_rect()
		var painted_bottom := sprite.position.y + (used.end.y - sprite.texture.get_height() / 2.0) * sprite.scale.y
		if absf(painted_bottom) > 2.0 or not is_equal_approx(-sprite.position.y, prop.base_offset):
			bases_ok = false
			print("      %s: paint ends %.1f px from the base" % [name, painted_bottom])
		prop.free()
	_check("props stand on the bottom of their paint, so nothing in front of them is covered", bases_ok)
	var barrel: Prop = load("res://objects/props/barrel.tscn").instantiate()
	var barrel_size: Vector2 = ((barrel.get_node("Body/CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size
	barrel.free()
	_check("tables are solid over their whole top; upright things still only at the base", tables_ok and barrel_size.y < 22.0)


func _dummy(arena: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = SKELETON.instantiate()
	enemy.level = 40                              # 820 HP: survives everything here
	enemy.stats = enemy.stats.duplicate()         # and stays put, so repeated swings can be counted
	enemy.stats.knockback_taken = 0.0
	enemy.position = at
	arena.add_child(enemy)
	return enemy


func _weapon_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(300, 200)
	arena.add_child(player)
	var near := _dummy(arena, Vector2(324, 200))
	var far := _dummy(arena, Vector2(360, 200))
	player.hurtbox.invulnerable = true            # the dummies hit back when touched
	await _frames(40)
	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")

	# standing still keeps the facing
	await _frames(3)
	_check("stopping after walking right, the hero keeps looking right", player.sprite.animation == &"idle_right", player.sprite.animation)
	for step: Array in [["move_left", &"idle_left"], ["move_up", &"idle_up"], ["move_down", &"idle"], ["move_right", &"idle_right"]]:
		Input.action_press(step[0])
		await _frames(3)
		Input.action_release(step[0])
		await _frames(3)
		_check("after %s the standing animation is %s" % [step[0], step[1]], player.sprite.animation == step[1] and player.sprite.is_playing(),
			player.sprite.animation)
	player.position = Vector2(300, 200)
	_check("every standing animation has frames", player.sprite.sprite_frames.get_frame_count(&"idle_left") == 4
		and player.sprite.sprite_frames.get_frame_count(&"idle_right") == 4 and player.sprite.sprite_frames.get_frame_count(&"idle_up") == 4)

	# sword
	_check("a run starts with the sword", Run.weapon == &"sword")
	await _tap("slash")
	_check("an attack plays the weapon's own animation, turned the way of the attack",
		player.slash_fx.is_playing() and player.slash_fx.visible and is_equal_approx(player.slash_fx.rotation, 0.0)
		and player.slash_fx._sheet == Weapons.ALL[&"sword"]["sheet"] and player.slash_fx.current_frame() <= 1)
	await _frames(6)
	_check("it moves through its poses", player.slash_fx.current_frame() >= 3, "pose %d of 6" % (player.slash_fx.current_frame() + 1))
	await _frames(8)
	_check("the sword's slash is over in under a fifth of a second", not player.slash_fx.is_playing() and not player.slash_fx.visible)
	_check("the sword hits what is close for 10, not what is 60 px away", near.health.hp == 810.0 and far.health.hp == 820.0,
		"%.0f, %.0f" % [near.health.hp, far.health.hp])
	await _frames(30)

	# spear
	Run.set_weapon(&"spear")
	await _tap("slash")
	await _frames(10)
	_check("the spear reaches further: both are hit, for 11", near.health.hp == 799.0 and far.health.hp == 809.0,
		"%.0f, %.0f" % [near.health.hp, far.health.hp])
	_check("the spear plays its thrust, drawn at its own reach",
		player.slash_fx._sheet == Weapons.ALL[&"spear"]["sheet"] and is_equal_approx(player.slash_fx.scale.x, 1.0))
	await _frames(40)

	# facing left the animation is flipped, so attacks still come down
	Input.action_press("move_left")
	await _frames(1)
	Input.action_release("move_left")
	player.position = Vector2(300, 200)
	await _tap("slash")
	_check("facing left, the animation is turned round and flipped", is_equal_approx(absf(player.slash_fx.rotation), PI)
		and player.slash_fx.scale.y < 0.0 and player.slash_fx.scale.x > 0.0)
	await _frames(40)
	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")
	player.position = Vector2(300, 200)
	await _frames(2)

	# greataxe
	Run.set_weapon(&"greataxe")
	far.position = Vector2(360, 400)
	var hp := near.health.hp
	await _tap("slash")
	await _frames(4)
	_check("the greataxe is raised first: nothing is hit in the first tenth of a second", near.health.hp == hp)
	await _frames(8)
	_check("then the chop lands for 19", is_equal_approx(hp - near.health.hp, 19.0), "%.1f" % (hp - near.health.hp))
	await _frames(60)
	hp = near.health.hp
	Input.action_press("slash")
	await _frames(60)
	Input.action_release("slash")
	await _frames(10)
	_check("the greataxe hits for 19, but only twice in a second", is_equal_approx(hp - near.health.hp, 38.0), "%.1f" % (hp - near.health.hp))
	await _frames(60)

	# dagger
	Run.set_weapon(&"dagger")
	hp = near.health.hp
	Input.action_press("slash")
	await _frames(60)
	Input.action_release("slash")
	await _frames(10)
	_check("the dagger hits for 6.5, four times in a second", is_equal_approx(hp - near.health.hp, 26.0), "%.1f" % (hp - near.health.hp))

	# magic
	await _frames(40)
	await _tap("power_slash")
	_check("the power slash plays its burst of light, sized to its reach",
		player.power_ring.is_playing() and player.power_ring.visible and is_equal_approx(player.power_ring.scale.x, 42.0 / 44.0))
	await _frames(30)
	_check("the burst ends", not player.power_ring.is_playing() and not player.power_ring.visible)
	Run.collect(Pickup.Kind.MANA_POTION, 1)
	await _tap("use_mana_potion")
	_check("drinking a potion throws sparkles", player.sparkles.visible)
	await _frames(60)
	_check("the sparkles fade", not player.sparkles.visible)

	# knockback on the player
	near.position = Vector2(60, 60)
	player.hurtbox.invulnerable = false
	var attacker: Enemy = SKELETON.instantiate()
	attacker.position = player.position + Vector2(-18, 0)
	arena.add_child(attacker)
	await _frames(40)
	var from := player.position
	attacker.target = player
	for i in 120:
		await _frames(1)
		if player.health.hp < 100.0:
			break
	await _frames(15)
	_check("a hit shoves the player away from the attacker", player.position.x > from.x + 6.0, "%.1f px" % (player.position.x - from.x))

	Run.start_new(1)
	_check("a new run goes back to the sword", Run.weapon == &"sword" and is_equal_approx((player.slash_shape.shape as CircleShape2D).radius, 25.0))
	arena.queue_free()
	await _frames(2)


func _hero_checks() -> void:
	_check("there are six colour schemes; the first changes nothing", Save.LOOKS.size() == 6 and Save.look()["hue"] == 0.0 and Save.look()["saturation"] == 1.0)
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(2)
	title.hero_button.pressed.emit()
	var home: HomeScreen = title.home
	_check("the title's Hero button opens the hero screen", home.visible and not title.menu.visible)
	_check("it shows the hero walking, a button per colour scheme, and the records",
		home.preview.is_playing() and home._look_buttons.size() == 6 and home.records_label.text.contains("Best floor")
		and home.records_label.text.contains("Today's daily   not played"), home.records_label.text.replace("\n", " | "))
	home._look_buttons[2].pressed.emit()
	_check("choosing Frost recolours the preview", Save.hero_look == 2 and is_equal_approx((home.preview.materials[&"head"] as ShaderMaterial).get_shader_parameter("hue_shift"), 0.5)
		and home._look_buttons[2].button_pressed and not home._look_buttons[0].button_pressed)
	home.name_edit.text = "  Kiri  "
	home.back_button.pressed.emit()
	_check("Back keeps the name, tidied, and returns to the title", Save.hero_name == "Kiri" and not home.visible and title.menu.visible
		and title.records_label.text.begins_with("Kiri has no runs yet"), title.records_label.text.replace("\n", " | "))
	Save.hero_name = ""
	Save.hero_look = 0
	Save._load_settings()
	_check("name and colours are saved to the settings file", Save.hero_name == "Kiri" and Save.hero_look == 2)
	title.free()

	var player: Player = PLAYER.instantiate()
	add_child(player)
	await _frames(2)
	_check("the hero in the game wears the chosen colours", is_equal_approx((player.sprite.materials[&"head"] as ShaderMaterial).get_shader_parameter("hue_shift"), 0.5))
	player.free()


func _daily_checks() -> void:
	var today := Time.get_date_string_from_system(true)
	Run.daily = true
	Run.floor_num = 2
	Run.time = 300.0
	Save._record_daily(false)
	_check("a daily attempt is remembered by the floor reached", Save.daily_text() == "floor 2" and Save.records["daily_date"] == today, Save.daily_text())
	Run.floor_num = 1
	Save._record_daily(false)
	_check("a worse attempt does not replace it", Save.daily_text() == "floor 2")
	Run.floor_num = 5
	Run.time = 100.0
	Save._record_daily(true)
	_check("a win beats any loss", Save.daily_text() == "won in 1:40", Save.daily_text())
	Run.time = 200.0
	Save._record_daily(true)
	Run.floor_num = 5
	Save._record_daily(false)
	_check("a slower win or a later loss does not replace a win", Save.daily_text() == "won in 1:40")
	Run.time = 90.0
	Save._record_daily(true)
	_check("a faster win does", Save.daily_text() == "won in 1:30")
	Save.records["daily_date"] = "2000-01-01"
	_check("yesterday's result does not count for today", Save.daily_text() == "not played")
	Run.floor_num = 1
	Save._record_daily(false)
	_check("a new day starts fresh", Save.daily_text() == "floor 1")
	Run.daily = false
	Run.floor_num = 1


func _room_of_type(game: Node2D, type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == type:
			return game.dungeon.rooms[cell]
	return null


func _game_checks() -> void:
	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	var numbers: Node2D = game.get_node("DamageNumbers")
	player.hurtbox.invulnerable = true

	# the shop's weapon
	var shop := _room_of_type(game, "shop")
	var weapon_item: ShopItem = null
	for child in shop.sorted.get_children():
		if child is ShopItem and child.kind == ShopItem.Kind.WEAPON:
			weapon_item = child
	_check("the shop sells one weapon that is not the sword", weapon_item != null and Weapons.FOR_SALE.has(weapon_item.weapon_id)
		and weapon_item.price == Weapons.ALL[weapon_item.weapon_id]["price"] and weapon_item.price_label.text == str(weapon_item.price))
	var id := weapon_item.weapon_id
	Run.coins = 100
	Run.set_weapon(id)
	player.global_position = weapon_item.global_position
	await _frames(6)
	_check("the weapon already in hand is not sold again", Run.coins == 100 and is_instance_valid(weapon_item))
	player.global_position = shop.global_position + Vector2(60, 100)
	Run.set_weapon(&"sword")
	await _frames(6)
	player.global_position = weapon_item.global_position
	await _frames(6)
	_check("buying a weapon replaces the one in hand", Run.weapon == id and Run.coins == 100 - Weapons.ALL[id]["price"] and not is_instance_valid(weapon_item))
	_check("the HUD shows the weapon and says what it is like", hud.weapon_icon.texture == Weapons.ALL[id]["icon"] and hud.toast.text.contains(Weapons.title(id)),
		hud.toast.text.replace("\n", " / "))

	# no furniture chests beside the real chest or the goods
	var stray := 0
	var small_chests := 0
	var big_chests_outside := 0
	var on_tables := 0
	var on_the_floor := 0
	var sorted_flat := 0
	var routes := 0
	var routes_found := 0
	for run_seed: int in [12, 31, 77]:
		Run.run_seed = run_seed
		for floor_num: int in [1, 3, 5]:
			Run.floor_num = floor_num
			game.start_floor()
			await _frames(3)
			for cell: Vector2i in game.dungeon.rooms:
				var room: Room = game.dungeon.rooms[cell]
				for child in room.sorted.get_children():
					if child is TreasureChest and room.data["type"] != "treasure":
						if child.coins_max <= 3 and child.health_potion_chance < 0.5:
							small_chests += 1
						else:
							big_chests_outside += 1
					if child is Prop and child.tabletop and child.on_floor:
						sorted_flat += 1           # a glass or plate sorted like a standing thing
					if child is Prop and child.solid:
						for thing in child.get_children():
							if thing is Prop and thing.tabletop:
								on_tables += 1
						# a route asked for from a cell the furniture touches must still be found
						var rect := room._solid_rect(child)
						var beside := room.global_position + Vector2(rect.position.x - 3.0, rect.get_center().y)
						if room.astar.is_point_solid(room.to_grid(beside)) and room.to_grid(beside).x > 1:
							routes += 1
							if room.find_path(beside, room.global_position + room._free_spot(Vector2(320, 200))).size() > 0:
								routes_found += 1
				for child in room.floor_layer.get_children():
					if child is Prop and child.tabletop:
						on_the_floor += 1
				if room.data["type"] == "treasure" or room.data["type"] == "shop":
					for child in room.sorted.get_children():
						if child is Prop and not child is TreasureChest and child.scene_file_path.ends_with("props/chest.tscn"):
							stray += 1
	_check("treasure rooms and shops hold no plain chest as furniture", stray == 0, "%d found" % stray)
	_check("chests that furnish ordinary rooms are small treasure chests", small_chests > 0 and big_chests_outside == 0,
		"%d small, %d full-sized" % [small_chests, big_chests_outside])
	_check("glasses and plates stand on a table or lie on the floor, never sorted against the player",
		sorted_flat == 0 and on_tables + on_the_floor > 0, "%d on tables, %d on the floor, %d sorted" % [on_tables, on_the_floor, sorted_flat])
	_check("a walker pressed against furniture finds a route (all but walled-in corners)", routes > 0 and routes_found >= routes * 0.95, "%d of %d" % [routes_found, routes])
	Run.run_seed = 12
	Run.floor_num = 1
	game.start_floor()
	await _frames(3)

	# a small chest pays out a little
	var pocket: TreasureChest = null
	var pocket_room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		for child in (game.dungeon.rooms[cell] as Room).sorted.get_children():
			if pocket == null and child is TreasureChest and child.coins_max <= 3:
				pocket = child
				pocket_room = game.dungeon.rooms[cell]
	if pocket:
		pocket.hurtbox.take_hit(5.0, pocket.global_position + Vector2(0, 20))
		await _frames(4)
		var coins_out := 0
		for child in pocket_room.sorted.get_children():
			if child is Pickup and child.scene_file_path.ends_with("coin.tscn"):
				coins_out += child.amount
		_check("a small chest opens and gives 1 to 3 coins", pocket.is_open and coins_out >= 1 and coins_out <= 3, "%d coins" % coins_out)
	else:
		_check("a small chest opens and gives 1 to 3 coins", false, "no small chest on this floor")

	# damage numbers
	var room := _room_of_type(game, "combat")
	player.global_position = room.global_position + room._free_spot(Vector2(320, 200))
	await _frames(5)
	var enemy: Enemy = room.enemies[0]
	_check("no numbers before anything is hit", numbers.shown() == 0 and numbers.get_child_count() == 24)
	enemy.hurtbox.take_hit(7.0, player.global_position)
	await _frames(2)
	var shown_text := ""
	for label: Label in numbers.get_children():
		if label.visible:
			shown_text = label.text
	_check("a hit floats its damage above the enemy", numbers.shown() == 1 and shown_text == "7", shown_text)
	await _frames(45)
	_check("the number fades away", numbers.shown() == 0)
	for i in 40:
		enemy.hurtbox.take_hit(0.6, player.global_position)
	_check("many hits reuse the same 24 labels", numbers.shown() == 24 and numbers.get_child_count() == 24)

	# shake
	await _frames(50)
	Events.shake.emit(5.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("a heavy blow shakes the camera", game.camera.offset != Vector2.ZERO and game.camera.offset.length() <= 7.1, str(game.camera.offset))
	await _frames(30)
	_check("the shake settles", game.camera.offset == Vector2.ZERO)
	Save.screen_shake = false
	Events.shake.emit(5.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("with impact effects off, nothing shakes", game.camera.offset == Vector2.ZERO)
	Save.screen_shake = true

	# hit-pause
	_check("the checks run without hit-pause unless they ask for it", not Save.hit_pause and Engine.time_scale == 1.0)
	Save.hit_pause = true
	enemy.hurtbox.take_hit(1.0, player.global_position)
	_check("a landed blow slows time to a crawl", Engine.time_scale < 0.1, str(Engine.time_scale))
	await _real_wait(150)
	_check("and lets it go again a moment later", Engine.time_scale == 1.0)
	Save.hit_pause = false

	# low health
	player.hurtbox.invulnerable = false
	_check("no warning at full health", not hud.is_warning_low_health())
	player.health.damage(75.0)
	await _frames(2)
	_check("below 30% health the screen edges pulse and the number turns red",
		hud.is_warning_low_health() and hud.health_label.modulate == hud.LOW_HEALTH_COLOR)
	player.health.heal(40.0)
	await _frames(2)
	_check("healing ends the warning", not hud.is_warning_low_health() and hud.health_label.modulate == hud.HEALTH_COLOR)

	Run.add_xp(100)
	await _frames(2)
	_check("a level up is announced", hud.toast.text.begins_with("Level 2"), hud.toast.text.replace("\n", " / "))

	# the result screen knows the hero
	Save.hero_name = "Kiri"
	game.result_screen.open(false, false)
	_check("the result screen names the hero", game.result_screen.heading.text == "Kiri fell on floor 1", game.result_screen.heading.text)
	game.result_screen.open(true, false)
	_check("also in victory", game.result_screen.heading.text == "Kiri slew the Demon King!", game.result_screen.heading.text)

	# settings
	var settings: SettingsScreen = game.pause_menu.settings
	settings.effects_check.button_pressed = false
	_check("one switch turns shake and hit-pause off together", not Save.screen_shake and not Save.hit_pause)
	settings.effects_check.button_pressed = true
	_check("and on again", Save.screen_shake and Save.hit_pause)
	Save.hit_pause = false
	game.free()
	_check("leaving the game never leaves time slowed", Engine.time_scale == 1.0)
