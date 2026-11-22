extends Node
## Automated check of Phase 3 (rooms and props).
## Run: godot --headless --path . res://tests/phase3_check.tscn

const ROOM := preload("res://dungeon/room.tscn")
const PLAYER := preload("res://actors/player/player.tscn")
const TEMPLATES := ["start", "1", "2", "3", "4", "5", "boss"]
# spawn points that held only the basement hatch as decoration now yield nothing
const EXPECTED_PROPS := {"start": 10, "1": 31, "2": 35, "3": 26, "4": 19, "5": 18, "boss": 6}
const EXPECTED_ENEMY_POINTS := {"start": 0, "1": 6, "2": 7, "3": 9, "4": 10, "5": 10, "boss": 0}

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _make_room(which: String, room_seed: int) -> Room:
	var room: Room = ROOM.instantiate()
	room.template = load("res://dungeon/templates/room_template_%s.tscn" % which)
	room.rng.seed = room_seed
	room.data = {"type": "start", "mask": 0, "dist": 0}     # a quiet room: the template alone, no extras
	add_child(room)
	return room


func _signature(room: Room) -> String:
	var parts: PackedStringArray = []
	for layer: Node in [room.floor_layer, room.sorted]:
		for child: Node2D in layer.get_children():
			parts.append("%s@%s" % [child.scene_file_path.get_file(), child.position])
	return ",".join(parts)


func _run() -> void:
	# 1. every template fills a room with the Unity number of props, all inside the room
	for which: String in TEMPLATES:
		var room := _make_room(which, 1)
		var props := room.floor_layer.get_children() + room.sorted.get_children()
		var inside := true
		for p: Node2D in props:
			if not Rect2(Vector2.ZERO, Room.SIZE).has_point(p.position):
				inside = false
		var layout := room.template.instantiate()
		var enemy_points := 0
		for point: SpawnPoint in layout.get_children():
			if point.kind == SpawnPoint.Kind.ENEMY:
				enemy_points += 1
		layout.free()
		_check("template %s: %d props, %d enemy points" % [which, EXPECTED_PROPS[which], EXPECTED_ENEMY_POINTS[which]],
			props.size() == EXPECTED_PROPS[which] and enemy_points == EXPECTED_ENEMY_POINTS[which] and inside,
			"got %d props, %d enemy points, inside=%s" % [props.size(), enemy_points, inside])
		room.free()

	# 2. the same seed furnishes a room identically; a different seed does not
	var a := _make_room("2", 42)
	var b := _make_room("2", 42)
	var c := _make_room("2", 43)
	_check("same seed gives the same furniture", _signature(a) == _signature(b))
	_check("different seed gives different furniture", _signature(a) != _signature(c))
	a.free()
	b.free()
	c.free()

	# 3. rugs go on the floor layer, everything else is Y-sorted
	var room := _make_room("1", 5)
	var rugs_ok := room.floor_layer.get_child_count() > 0
	for p: Prop in room.floor_layer.get_children():
		rugs_ok = rugs_ok and p.on_floor
	for p: Prop in room.sorted.get_children():
		rugs_ok = rugs_ok and not p.on_floor
	_check("rugs are on the floor layer, the rest is Y-sorted", rugs_ok)

	# 4. a solid prop stops the player; a rug does not
	var solid: Prop = null
	for p: Prop in room.sorted.get_children():
		if p.solid and p.position.y > 150.0 and p.position.x > 100.0:
			solid = p
			break
	_check("found a solid prop on the floor to test against", solid != null)
	var player: Player = PLAYER.instantiate()
	room.sorted.add_child(player)
	if solid:
		player.position = solid.position + Vector2(-80, -6)
		await get_tree().physics_frame
		Input.action_press("move_right")
		for i in 90:
			await get_tree().physics_frame
		Input.action_release("move_right")
		_check("solid prop blocks the player", player.position.x < solid.position.x,
			"player x %.0f, prop x %.0f" % [player.position.x, solid.position.x])
	var solids := get_tree().get_nodes_in_group("blocks_path").size()
	_check("solid props are in the blocks_path group", solids > 0, "%d in group" % solids)

	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
