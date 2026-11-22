extends Node
## Pictures of the room floors and walls for the review sheet
## (tools/style/make_rooms_sheet.py). SHOT_OUT is the file prefix. Writes:
##   <prefix>_old.png and _new.png   the same room in the classic and the new style
##   <prefix>_door.png               the hero just inside a locked north door
##   <prefix>_dark.png               a fight with the torchlight on
##   <prefix>_s1.png to _s10.png     a fight room of each section of the dungeon
## Nothing here touches the player's files.

var _game: Node2D


func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.art_style = ArtStyle.NEW
	Save.lighting = false
	var prefix := OS.get_environment("SHOT_OUT")
	Run.next_seed = 31
	_game = load("res://game.tscn").instantiate()
	add_child(_game)
	await _wait(5)
	_game.player.hurtbox.invulnerable = true

	await _show(4, false)
	_save(prefix + "_old.png")
	await _show(4, true)
	_save(prefix + "_new.png")

	# a locked north door with the hero right in front of it
	var room: Room = _game.dungeon.rooms[_first_combat()]
	room.lock_doors()
	var north := room.door(DungeonGenerator.NORTH)
	if north == null or north.mode != Door.Mode.LOCKED:
		north = room.door(DungeonGenerator.NORTH)
		north.mode = Door.Mode.LOCKED
	_game.player.global_position = room.global_position + Vector2(320, 66)
	await _wait(30)
	_save(prefix + "_door.png")
	room.unlock_doors()

	Save.lighting = true
	_game._light.set_shader_parameter(&"darkness", 0.42)
	await _show(4, true)
	_save(prefix + "_dark.png")
	Save.lighting = false
	_game._light.set_shader_parameter(&"darkness", 0.0)

	for section in 10:
		await _show(section * Run.FLOORS_PER_SECTION + 1, true)
		_save("%s_s%d.png" % [prefix, section + 1])
	get_tree().quit()


func _first_combat() -> Vector2i:
	for cell: Vector2i in _game.dungeon.rooms:
		if _game.layout[cell]["type"] == "combat":
			return cell
	return Vector2i.ZERO


## Builds a floor in the classic or the new style and walks into its first fight room.
func _show(floor_num: int, new_style: bool) -> void:
	Save.set_art_style(ArtStyle.NEW if new_style else ArtStyle.CLASSIC)
	Run.floor_num = floor_num
	_game.start_floor()
	await _wait(4)
	var room: Room = _game.dungeon.rooms[_first_combat()]
	_game.player.global_position = room.global_position + room._free_spot(Vector2(200, 300))
	await _wait(100)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
