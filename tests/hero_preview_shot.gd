extends Node
## Shows the hero drawn for review (docs/design/hero/) in the game, without
## the game using it: the hero's three layers are given animations built from
## the draft sheets. SHOT_OUT is the file prefix. Writes:
##   <prefix>_room.png    a fight in the new style
##   <prefix>_gear.png    with a hat, a dyed body and dyed boots
##   <prefix>_page.png    the hero page with outfits
## Nothing here touches the player's files.

const DRAFT := "res://docs/design/hero/parts/character_sprite_%s_%s.png"
const SHEET_OF := {&"idle": "idle", &"idle_left": "idle_left", &"idle_right": "idle_right", &"idle_up": "idle_up",
	&"walk_down": "front", &"walk_up": "back", &"walk_left": "left", &"walk_right": "right",
	&"slash_down": "slash_front", &"slash_up": "slash_back", &"slash_left": "slash_left", &"slash_right": "slash_right",
	&"slash_idle": "slash_idle"}


func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.art_style = ArtStyle.NEW
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	var drafts := {}
	for part: StringName in HeroSprite.PARTS:
		drafts[part] = _frames(part)

	Run.next_seed = 31
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	_dress(game.player.sprite, drafts)
	game.player.hurtbox.invulnerable = true
	Run.floor_num = 4
	game.start_floor()
	await _wait(4)
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "combat":
			var room: Room = game.dungeon.rooms[cell]
			game.player.global_position = room.global_position + room._free_spot(Vector2(320, 260))
			break
	await _wait(100)
	_save(prefix + "_room.png")
	Run.wear_gear(&"wizard_hat")
	Run.wear_gear(&"cloak")
	Run.wear_gear(&"duelist_boots")
	await _wait(10)
	_save(prefix + "_gear.png")
	game.queue_free()
	await _wait(3)

	for key: String in ["runs", "wins", "best_floor", "best_level", "kills", "bosses", "elites", "coins", "relics", "secrets", "chests", "gear"]:
		Save.records[key] = 12
	Save.outfit = {&"head": &"party_hat", &"body": &"hero_tunic", &"feet": &"clown_shoes"}
	var page: HomeScreen = load("res://ui/home.tscn").instantiate()
	add_child(page)
	_dress(page.preview, drafts)
	page.open()
	await _wait(10)
	_save(prefix + "_page.png")
	get_tree().quit()


## The draft sheets of one layer as the animations the hero plays, with the
## frame counts and speeds of today's animations.
func _frames(part: StringName) -> SpriteFrames:
	var classic: SpriteFrames = HeroSprite.FRAMES[part]
	var built := SpriteFrames.new()
	built.remove_animation(&"default")
	for animation: StringName in classic.get_animation_names():
		var sheet := ImageTexture.create_from_image(Image.load_from_file(
			ProjectSettings.globalize_path(DRAFT % [SHEET_OF[animation], part])))
		built.add_animation(animation)
		built.set_animation_loop(animation, classic.get_animation_loop(animation))
		built.set_animation_speed(animation, classic.get_animation_speed(animation))
		for i in classic.get_frame_count(animation):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(i * 64, 0, 64, 64)
			built.add_frame(animation, frame)
	return built


func _dress(hero: HeroSprite, drafts: Dictionary) -> void:
	var playing := hero.animation
	for part: StringName in HeroSprite.PARTS:
		(hero.layers[part] as AnimatedSprite2D).sprite_frames = drafts[part]
	hero.play(playing)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
