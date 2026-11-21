extends Node2D
## Walk around one furnished room. Press Play to get a random template,
## or set the TEMPLATE environment variable (start, 1-5, boss) to pick one.
## With SHOT_OUT set, saves a screenshot to that path and quits (used for checks).

const ROOM := preload("res://dungeon/room.tscn")
const PLAYER := preload("res://actors/player/player.tscn")
const TEMPLATES := ["start", "1", "2", "3", "4", "5", "boss"]


func _ready() -> void:
	var which := OS.get_environment("TEMPLATE")
	if which == "":
		which = TEMPLATES[randi() % TEMPLATES.size()]
	var seed_text := OS.get_environment("ROOM_SEED")

	var room: Room = ROOM.instantiate()
	room.template = load("res://dungeon/templates/room_template_%s.tscn" % which)
	room.rng.seed = int(seed_text) if seed_text != "" else randi()
	add_child(room)

	var player: Player = PLAYER.instantiate()
	player.position = Vector2(320, 200)
	room.sorted.add_child(player)
	print("template %s, seed %d, %d props, %d solid" % [which, room.rng.seed,
		room.sorted.get_child_count() + room.floor_layer.get_child_count() - 1,
		get_tree().get_nodes_in_group("blocks_path").size()])

	var shot := OS.get_environment("SHOT_OUT")
	if shot != "":
		for i in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()
