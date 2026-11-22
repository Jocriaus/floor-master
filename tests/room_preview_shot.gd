extends Node
## Shows the room floors and walls drawn for review (docs/design/rooms/) in
## real rooms, without the game using them: after each floor is built, every
## room's background, front walls and door patches are swapped for the new
## pictures. SHOT_OUT is the file prefix. Writes:
##   <prefix>_old.png and _new.png   the same room, today and with the new rooms
##   <prefix>_door.png               the hero just inside a locked north door
##   <prefix>_dark.png               a fight with the torchlight on
##   <prefix>_s1.png to _s10.png     a fight room of each section of the dungeon
## Nothing here touches the player's files.

const DRAFTS := "res://docs/design/rooms/%s.png"

var _game: Node2D
var _backgrounds: Array[Texture2D] = []
var _front: Texture2D


func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.art_style = ArtStyle.NEW
	Save.lighting = false
	for i in range(1, 4):
		_backgrounds.append(_draft("room_%d" % i))
	_front = _draft("front_walls")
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


func _draft(name: String) -> Texture2D:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DRAFTS % name)))


func _first_combat() -> Vector2i:
	for cell: Vector2i in _game.dungeon.rooms:
		if _game.layout[cell]["type"] == "combat":
			return cell
	return Vector2i.ZERO


## Builds a floor, swaps in the new rooms if asked, and walks into its first fight room.
func _show(floor_num: int, new_rooms: bool) -> void:
	Run.floor_num = floor_num
	_game.start_floor()
	await _wait(4)
	if new_rooms:
		var rooms: Array = _game.dungeon.rooms.values() + [_game.dungeon.basement]
		for room: Room in rooms:
			var index := room.backgrounds.find(room.background.texture)
			var picture := _backgrounds[maxi(index, 0)]
			room.background.texture = picture
			for piece: Sprite2D in room.front_walls.get_children():
				piece.texture = _front
			for d: Door in room.doors.get_children():
				d.set_texture(picture)
	var room: Room = _game.dungeon.rooms[_first_combat()]
	_game.player.global_position = room.global_position + room._free_spot(Vector2(200, 300))
	await _wait(100)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
