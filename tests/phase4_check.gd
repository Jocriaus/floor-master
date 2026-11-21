extends Node
## Automated check of Phase 4 (generator, doors, moving between rooms, path grid, minimap).
## Run: godot --headless --path . res://tests/phase4_check.tscn

const ACTIONS := {1: "move_up", 2: "move_right", 4: "move_down", 8: "move_left"}

var _failures := 0
var _entered: Array[Vector2i] = []


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _generator_checks() -> void:
	var problems: PackedStringArray = []
	var sizes := {}
	for floor_num: int in [1, 2, 3, 4, 5]:
		for s: int in 300:
			var layout := DungeonGenerator.generate(s, floor_num)
			if layout.is_empty():
				problems.append("empty seed %d floor %d" % [s, floor_num])
				continue
			var n := layout.size()
			sizes[floor_num] = [mini(n, sizes.get(floor_num, [99, 0])[0]), maxi(n, sizes.get(floor_num, [99, 0])[1])]
			var lo := 7 + floor_num * 2
			if n < lo or n > lo + 2:
				problems.append("size %d seed %d floor %d" % [n, s, floor_num])
			var counts := {"start": 0, "combat": 0, "treasure": 0, "shop": 0, "boss": 0}
			var reachable := 0
			for cell: Vector2i in layout:
				var room: Dictionary = layout[cell]
				counts[room["type"]] += 1
				if cell == Vector2i.ZERO or room["dist"] > 0:
					reachable += 1
				var doors := 0
				for bit: int in DungeonGenerator.DIRS:
					var has_neighbour := layout.has(cell + DungeonGenerator.DIRS[bit])
					if has_neighbour != bool(room["mask"] & bit):
						problems.append("mask mismatch seed %d" % s)
					if has_neighbour:
						doors += 1
						if not layout[cell + DungeonGenerator.DIRS[bit]]["mask"] & DungeonGenerator.OPPOSITE[bit]:
							problems.append("one-way door seed %d" % s)
				if room["type"] in ["boss", "treasure", "shop"] and doors != 1:
					problems.append("%s not a dead end, seed %d" % [room["type"], s])
				if room["type"] == "boss" and room["dist"] < 3:
					problems.append("boss too close seed %d" % s)
			if reachable != n:
				problems.append("unreachable rooms seed %d" % s)
			if counts["start"] != 1 or counts["boss"] != 1 or counts["treasure"] != 1 or counts["shop"] != 1:
				problems.append("special room counts %s seed %d" % [counts, s])
			if layout[Vector2i.ZERO]["type"] != "start":
				problems.append("start not at origin seed %d" % s)
	_check("1500 layouts are valid (size, reachable, one of each special room, dead ends, two-way doors)",
		problems.is_empty(), ", ".join(problems.slice(0, 5)))
	print("      room counts per floor: ", sizes)
	_check("same seed gives the same layout", DungeonGenerator.generate(77, 2) == DungeonGenerator.generate(77, 2))
	_check("different seeds give different layouts", DungeonGenerator.generate(77, 2) != DungeonGenerator.generate(78, 2))
	_check("different floors of one seed differ", DungeonGenerator.generate(77, 1) != DungeonGenerator.generate(77, 2))


func _walk_through(game: Node2D, room: Room, bit: int, frames := 70) -> void:
	# stand just inside the doorway, then walk out through it
	var d: Door = room.door(bit)
	var inward := -Vector2(DungeonGenerator.DIRS[bit])
	game.player.global_position = room.global_position + d.gap.get_center() + inward * 46.0 + Vector2(0, 4)
	await _frames(2)
	Input.action_press(ACTIONS[bit])
	await _frames(frames)
	Input.action_release(ACTIONS[bit])
	await _frames(20)


func _run() -> void:
	_generator_checks()

	OS.set_environment("RUN_SEED", "12")
	Events.room_entered.connect(func(room: Room) -> void: _entered.append(room.cell))
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(3)
	var dungeon: DungeonBuilder = game.dungeon
	var start: Room = dungeon.rooms[Vector2i.ZERO]
	_check("builds one room per layout cell", dungeon.rooms.size() == game.layout.size(), "%d rooms" % dungeon.rooms.size())
	_check("player starts in the start room and it is marked entered", _entered == [Vector2i.ZERO], str(_entered))

	# doors match the layout in every room; no solid prop sits in a doorway
	var doors_ok := true
	var clear_ok := true
	for cell: Vector2i in dungeon.rooms:
		var room: Room = dungeon.rooms[cell]
		for d: Door in room.doors.get_children():
			var should_open := bool(game.layout[cell]["mask"] & d.bit)
			if d.is_passable() != should_open:
				doors_ok = false
			if should_open:
				for p in room.sorted.get_children():
					if p is Prop and p.solid and d.clearance().intersects(room._solid_rect(p)):
						clear_ok = false
	_check("every room's doors match the layout", doors_ok)
	_check("no furniture blocks a doorway", clear_ok)

	# pick a direction with a neighbour and one without
	var open_bit := 0
	var wall_bit := 0
	for bit: int in DungeonGenerator.DIRS:
		if start.data["mask"] & bit and open_bit == 0:
			open_bit = bit
		elif not start.data["mask"] & bit and wall_bit == 0:
			wall_bit = bit
	var target: Vector2i = DungeonGenerator.DIRS[open_bit]

	if wall_bit != 0:
		await _walk_through(game, start, wall_bit)
		_check("a side with no neighbour is solid wall", DungeonBuilder.cell_at(game.player.global_position) == Vector2i.ZERO)

	start.lock_doors()
	await _frames(2)
	await _walk_through(game, start, open_bit)
	_check("a locked door stops the player", DungeonBuilder.cell_at(game.player.global_position) == Vector2i.ZERO,
		"player in cell %s" % DungeonBuilder.cell_at(game.player.global_position))
	start.unlock_doors()
	await _frames(2)

	await _walk_through(game, start, open_bit, 110)
	var now := DungeonBuilder.cell_at(game.player.global_position)
	_check("walking through an open door reaches the next room", now == target, "player in cell %s, expected %s" % [now, target])
	_check("the next room announces the player entered", _entered.has(target), str(_entered))
	await _frames(30)
	var want_cam := Vector2(target) * Room.SIZE + Room.SIZE / 2.0
	_check("camera slid to the new room", game.camera.global_position.distance_to(want_cam) < 1.0, str(game.camera.global_position))
	var minimap: Minimap = game.get_node("HUD/Minimap")
	_check("minimap marks the new room visited", minimap.is_visited(target))

	# path grid: route around furniture in a combat room
	var combat: Room = null
	for cell: Vector2i in dungeon.rooms:
		if game.layout[cell]["type"] == "combat":
			combat = dungeon.rooms[cell]
			break
	var from := combat.global_position + Vector2(50, 90)
	var to := combat.global_position + Vector2(590, 310)
	var path := combat.find_path(from, to)
	var path_ok := path.size() > 2
	for point in path:
		if combat.astar.is_point_solid(combat.to_grid(point)):
			path_ok = false
	var solid_cells := 0
	for x in Room.GRID.x:
		for y in Room.GRID.y:
			if combat.astar.is_point_solid(Vector2i(x, y)):
				solid_cells += 1
	_check("path grid finds a route that avoids walls and furniture", path_ok, "%d points, %d solid cells of 576" % [path.size(), solid_cells])
	_check("furniture is on the path grid", solid_cells > 32 * 4 + 14 * 2)

	# a new floor replaces the old one
	Run.floor_num = 2
	game.start_floor()
	await _frames(3)
	_check("starting floor 2 rebuilds the dungeon", dungeon.rooms.size() == DungeonGenerator.generate(12, 2).size()
		and dungeon.get_child_count() == dungeon.rooms.size() + 1, "%d rooms, %d children (one is the basement)" % [dungeon.rooms.size(), dungeon.get_child_count()])

	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
