extends Node
## Automated check of the shader effects: that each is attached where it should
## be and is driven by the game the way it is meant to. (What they look like is
## checked by eye with tests/shader_shot.tscn; a headless run draws nothing.)
## Run: godot --headless --fixed-fps 60 --path . res://tests/shaders_check.tscn

const SHADERS := [
	"res://actors/hit_flash.gdshader", "res://objects/shine.gdshader", "res://ui/dungeon_light.gdshader",
	"res://ui/transition.gdshader", "res://ui/logo.gdshader", "res://ui/fog.gdshader",
	"res://ui/bar_shine.gdshader", "res://ui/vignette.gdshader",
]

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


func _shader_path(item: CanvasItem) -> String:
	var material := item.material as ShaderMaterial
	return material.shader.resource_path if material and material.shader else ""


func _run() -> void:
	var all_canvas := true
	for path: String in SHADERS:
		var shader := load(path) as Shader
		if shader == null or not shader.code.begins_with("shader_type canvas_item;"):
			all_canvas = false
	_check("all eight shaders load and are 2D (canvas item) shaders", all_canvas)
	var lighting_before := Save.lighting
	Save.lighting = true

	# title
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	var logo_material := title.logo.material as ShaderMaterial
	_check("the title logo wears the gold shader, told where the letters are",
		_shader_path(title.logo) == "res://ui/logo.gdshader"
		and float(logo_material.get_shader_parameter("top_y")) < float(logo_material.get_shader_parameter("bottom_y"))
		and float(logo_material.get_shader_parameter("top_y")) > 0.05,
		"%.2f to %.2f" % [logo_material.get_shader_parameter("top_y"), logo_material.get_shader_parameter("bottom_y")])
	_check("fog lies over the background and under the menu", _shader_path(title.fog) == "res://ui/fog.gdshader"
		and title.fog.get_index() > title.get_node("Background").get_index() and title.fog.get_index() < title.menu.get_index()
		and title.fog.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# the moving dungeon behind the menu
	var backdrop: SubViewportContainer = title.get_node("Background")
	var visited := {}
	var steps_ok := true
	for i in backdrop.route.size():
		visited[backdrop.route[i]] = true
		var step: Vector2i = backdrop.route[i] - backdrop.route[(i + 1) % backdrop.route.size()]
		if absi(step.x) + absi(step.y) != 1:
			steps_ok = false
	_check("behind the menu is a generated floor, and the camera's route visits every room one neighbour at a time",
		backdrop.layout.size() >= 13 and visited.size() == backdrop.layout.size() and steps_ok
		and backdrop.route[0] == Vector2i.ZERO, "%d rooms, %d steps" % [backdrop.layout.size(), backdrop.route.size()])
	var camera_from: Vector2 = backdrop._camera.position
	await _frames(40)
	_check("the camera drifts", backdrop._camera.position.distance_to(camera_from) > 5.0,
		"%.0f px in 0.7 s" % backdrop._camera.position.distance_to(camera_from))
	_check("the backdrop cannot take clicks meant for the menu, and leaves the run alone",
		backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and Run.floor_num == 1)
	title.free()

	# the play scene
	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	player.hurtbox.invulnerable = true
	_check("the darkness is drawn over the dungeon and under the HUD",
		_shader_path(game.darkness) == "res://ui/dungeon_light.gdshader"
		and (game.get_node("Lighting") as CanvasLayer).layer < (game.get_node("HUD") as CanvasLayer).layer
		and game.darkness.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	await get_tree().process_frame
	var light_at: Vector2 = game._light.get_shader_parameter("light_at")
	_check("the light starts on the player, mid-screen", light_at.distance_to(Vector2(0.5, 0.51)) < 0.05, str(light_at))
	player.global_position += Vector2(160, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	var moved: Vector2 = game._light.get_shader_parameter("light_at")
	_check("the light follows the player across the screen", is_equal_approx(moved.x - light_at.x, 160.0 / 640.0) and is_equal_approx(moved.y, light_at.y),
		"moved %.3f of the screen" % (moved.x - light_at.x))
	_check("the start room is only a little dark", is_equal_approx(game._light.get_shader_parameter("darkness"), 0.3))

	var combat: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "combat" and combat == null and game.dungeon.rooms[cell] != game.dungeon.secret_room:
			combat = game.dungeon.rooms[cell]
	player.global_position = combat.global_position + combat._free_spot(Vector2(320, 200))
	await _frames(45)
	_check("a room with a fight is darker", is_equal_approx(game._light.get_shader_parameter("darkness"), 0.42),
		"%.2f" % game._light.get_shader_parameter("darkness"))

	# enemies
	for e: Enemy in combat.enemies:
		e.target = null
	var plain: Enemy = combat.enemies[0]
	var elite := combat.spawn_enemy(EnemyPools.SKELETON, Vector2(100, 100), true)
	elite.target = null
	await _frames(2)
	_check("an elite shimmers and a plain enemy does not",
		is_equal_approx(elite._flash.get_shader_parameter("shimmer"), 0.75) and float(plain._flash.get_shader_parameter("shimmer")) == 0.0)
	_check("a living enemy is whole", float(plain._flash.get_shader_parameter("dissolve")) == 0.0)
	plain.hurtbox.take_hit(99999.0, player.global_position)
	await _frames(12)
	var partly := float(plain._flash.get_shader_parameter("dissolve"))
	_check("a dead enemy crumbles away bit by bit", partly > 0.2 and partly < 0.8 and plain.modulate.a == 1.0, "%.2f after 0.2 s" % partly)
	await _frames(25)
	_check("and is removed when nothing is left", not is_instance_valid(plain))
	for e: Enemy in combat.enemies.duplicate():
		e.hurtbox.take_hit(99999.0, player.global_position)
	await _frames(35)

	# things to pick up share one shining material
	combat._add_pickup(Room.COIN, Vector2(300, 250), 1)
	combat._add_pickup(Room.HEALTH_POTION, Vector2(340, 250), 1)
	await _frames(2)
	var materials := {}
	var shiny := true
	for child in combat.sorted.get_children():
		if child is Pickup:
			materials[(child as Pickup).sprite.material] = true
			if _shader_path((child as Pickup).sprite) != "res://objects/shine.gdshader":
				shiny = false
	_check("coins and potions shine, all from one shared material", shiny and materials.size() == 1)
	var shop: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "shop":
			shop = game.dungeon.rooms[cell]
	var goods_shine := true
	for child in shop.sorted.get_children():
		if child is ShopItem and _shader_path((child as ShopItem).sprite) != "res://objects/shine.gdshader":
			goods_shine = false
	_check("shop goods shine too", goods_shine)

	# HUD
	var offsets := {}
	var bars_ok := true
	for bar: TextureProgressBar in [hud.health_bar, hud.mana_bar, hud.xp_bar, hud.boss_bar]:
		if _shader_path(bar) != "res://ui/bar_shine.gdshader":
			bars_ok = false
		else:
			offsets[(bar.material as ShaderMaterial).get_shader_parameter("offset")] = true
	_check("each HUD bar has its own glint, starting at a different moment", bars_ok and offsets.size() == 4)
	_check("the low-health glow is a shader as well", _shader_path(hud.vignette) == "res://ui/vignette.gdshader")

	# the basement is the darkest place
	var basement: Room = game.dungeon.basement
	player.global_position = basement.global_position + Vector2(260, 220)
	await _frames(45)
	_check("the basement is the darkest", is_equal_approx(game._light.get_shader_parameter("darkness"), 0.62),
		"%.2f" % game._light.get_shader_parameter("darkness"))

	# switching the lighting off
	Save.lighting = false
	await get_tree().process_frame
	await get_tree().process_frame
	_check("with Shadows off there is no darkness at all", not game.darkness.visible)
	Save.lighting = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check("and on again", game.darkness.visible)
	var settings: SettingsScreen = game.pause_menu.settings
	settings.lighting_check.button_pressed = false
	_check("the settings switch controls it", not Save.lighting)
	settings.lighting_check.button_pressed = true
	Save.save_settings()
	Save.lighting = false
	Save._load_settings()
	_check("and the choice is saved", Save.lighting)

	# the wipe between floors
	_check("the screen starts uncovered", _shader_path(game.fade) == "res://ui/transition.gdshader" and game.wipe_progress() == 0.0
		and game.fade.modulate.a == 1.0)
	var shade_1: Color = game._light.get_shader_parameter("shade")
	Events.stairs_taken.emit()
	await _frames(12)
	var mid: float = game.wipe_progress()
	_check("taking the stairs wipes the screen over", mid > 0.2 and mid < 0.8 and Run.floor_num == 1, "%.2f after 0.2 s" % mid)
	await _frames(16)
	_check("the new floor is built behind the wipe", Run.floor_num == 2 and game.wipe_progress() > 0.5, "%.2f" % game.wipe_progress())
	await _frames(40)
	_check("then the screen is uncovered again", game.wipe_progress() == 0.0)
	var shade_2: Color = game._light.get_shader_parameter("shade")
	_check("floors of one section share the colour of their darkness", shade_1 == shade_2 and shade_2 == game.FLOOR_SHADES[0])
	Run.floor_num = Run.FLOORS_PER_SECTION + 1
	game.start_floor()
	await _frames(2)
	var shade_next: Color = game._light.get_shader_parameter("shade")
	_check("the next section's darkness has its own", shade_next != shade_1 and shade_next == game.FLOOR_SHADES[1])
	Run.floor_num = 2

	game.free()
	Save.lighting = lighting_before
	Save.save_settings()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
