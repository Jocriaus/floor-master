extends Node
## Automated check of the extra props: what fight rooms get on top of their
## template (and the props of each lower section), that none of it closes a
## passage, the spike trap, the vase, the smaller tables, the icon.
## Run: godot --headless --fixed-fps 60 --path . res://tests/props_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SPIKES := preload("res://objects/spike_trap.tscn")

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


func _run() -> void:
	Save.run_path = "user://check_props_run.cfg"
	await _rooms()
	await _section_props()
	await _spike_trap()
	await _vase()
	_tables_and_icon()
	Save.clear_run()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _scene_of(node: Node) -> String:
	return node.scene_file_path.get_file().get_basename()


func _rooms() -> void:
	Run.next_seed = 12
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.set_deferred("monitorable", false)
	var counts := {}
	var fight_rooms := 0
	var rooms_with_extras := 0
	var extras_elsewhere := 0
	var spikes_on_floor_one := 0
	var spikes_near_doors := 0
	var cut_off := 0
	var doors_checked := 0
	var first_layout := ""
	var same_again := true
	for run_seed: int in [12, 31, 77]:
		for floor_num: int in [1, 2, 4]:
			Run.run_seed = run_seed
			Run.floor_num = floor_num
			game.start_floor()
			await _frames(3)
			var described := ""
			for cell: Vector2i in game.dungeon.rooms:
				var room: Room = game.dungeon.rooms[cell]
				var extras := 0
				for child in room.sorted.get_children() + room.floor_layer.get_children():
					var kind := _scene_of(child)
					if not ["vase", "rubble", "brazier", "bookshelf", "bones", "spike_trap", "broken_table"].has(kind):
						continue
					extras += 1
					counts[kind] = int(counts.get(kind, 0)) + 1
					described += "%s %s %s|" % [cell, kind, (child as Node2D).position]
					if kind == "spike_trap":
						if floor_num == 1:
							spikes_on_floor_one += 1
						for d: Door in room.doors.get_children():
							if d.clearance().grow(40.0).has_point((child as Node2D).position):
								spikes_near_doors += 1
				if room.data["type"] == "combat":
					fight_rooms += 1
					if extras > 0:
						rooms_with_extras += 1
				elif extras > 0:
					extras_elsewhere += 1
				# every doorway that leads somewhere can still be walked to from the middle of the room
				for d: Door in room.doors.get_children():
					if not d.is_passable():
						continue
					doors_checked += 1
					var from := room.global_position + room._free_spot(Room.SIZE / 2.0)
					if room.find_path(from, room.global_position + d.clearance().get_center()).is_empty():
						cut_off += 1
			if run_seed == 12 and floor_num == 2:
				first_layout = described
	Run.run_seed = 12
	Run.floor_num = 2
	game.start_floor()
	await _frames(3)
	var described_again := ""
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		for child in room.sorted.get_children() + room.floor_layer.get_children():
			if ["vase", "rubble", "brazier", "bookshelf", "bones", "spike_trap", "broken_table"].has(_scene_of(child)):
				described_again += "%s %s %s|" % [cell, _scene_of(child), (child as Node2D).position]
	same_again = described_again == first_layout and first_layout != ""
	_check("fight rooms get extra props", rooms_with_extras >= fight_rooms * 0.9, "%d of %d rooms" % [rooms_with_extras, fight_rooms])
	_check("every kind of extra turns up, the broken table among them", counts.size() == 7, str(counts))
	_check("start, treasure, shop and boss rooms get none", extras_elsewhere == 0, "%d rooms" % extras_elsewhere)
	_check("the first floor has no spike traps, later floors do", spikes_on_floor_one == 0 and int(counts.get("spike_trap", 0)) > 0)
	_check("no trap lies just inside a door", spikes_near_doors == 0, "%d" % spikes_near_doors)
	_check("no extra closes the way to a door", cut_off == 0 and doors_checked > 100, "%d of %d doors cut off" % [cut_off, doors_checked])
	_check("the same seed places the same extras", same_again)
	var doors_ok := true
	for cell: Vector2i in game.dungeon.rooms:
		for d: Door in (game.dungeon.rooms[cell] as Room).doors.get_children():
			var wanted := Door.IN_FRONT if d.bit == DungeonGenerator.SOUTH else Door.BEHIND_ACTORS
			if d.z_index != wanted:
				doors_ok = false
	_check("the bars of the north, east and west doors are drawn behind whoever stands by them; the south door's in front, with its wall",
		doors_ok and Door.BEHIND_ACTORS > -5 and Door.BEHIND_ACTORS < 0 and Door.IN_FRONT > 10)
	var walls_ok := true
	var with_front := 0
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if room.front_walls.get_child_count() > 0:
			with_front += 1
		for piece: Sprite2D in room.front_walls.get_children():
			# only the bottom wall is drawn in front of everyone, never a side wall
			if piece.region_rect.position.y < Room.SIZE.y - 30.0 or piece.region_rect.size.y > 30.0:
				walls_ok = false
	_check("only the bottom wall is drawn in front of everyone: a player in a side doorway is not covered by the side wall",
		walls_ok and with_front > 0)
	game.queue_free()
	await _frames(3)


func _section_props() -> void:
	var own := {}                           # section number -> its props
	var every: Array[String] = []
	for section in 10:
		own[section] = FloorThemes.ALL[section].get("props", [])
		every.append_array(own[section])
	_check("nine sections have two props of their own, all different, each with a scene", every.size() == 18
		and every.all(func(name: String) -> bool: return every.count(name) == 1 and ResourceLoader.exists(Room.SECTION_PROP % name)))
	Run.next_seed = 12
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.set_deferred("monitorable", false)
	var stray := 0
	var missing: Array[String] = []
	var cut_off := 0
	var overlapping := 0
	var by_doors := 0
	for floor_num in [6, 11, 16, 21, 26, 31, 36, 41, 46, 51]:
		var section := Run.section_of(floor_num) % 10
		var found := {}
		for run_seed: int in [12, 31]:
			Run.run_seed = run_seed
			Run.floor_num = floor_num
			game.start_floor()
			await _frames(3)
			for cell: Vector2i in game.dungeon.rooms:
				var room: Room = game.dungeon.rooms[cell]
				var solids: Array[Rect2] = []
				for child in room.sorted.get_children() + room.floor_layer.get_children():
					var kind := _scene_of(child)
					if every.has(kind):
						found[kind] = true
						if not own[section].has(kind):
							stray += 1
						for d: Door in room.doors.get_children():
							if d.is_passable() and d.clearance().intersects(Rect2((child as Node2D).position - Vector2(8, 8), Vector2(16, 16))):
								by_doors += 1
					if child is Prop and (child as Prop).solid and child.get_parent() == room.sorted:
						var rect := room._solid_rect(child)
						if every.has(kind) or kind == "broken_table":
							for other in solids:
								if other.intersects(rect.grow(-1.0)):
									overlapping += 1
						solids.append(rect)
				for d: Door in room.doors.get_children():
					if d.is_passable() and room.find_path(room.global_position + room._free_spot(Room.SIZE / 2.0),
							room.global_position + d.clearance().get_center()).is_empty():
						cut_off += 1
		for name: String in own[section]:
			if not found.has(name):
				missing.append("%s on floor %d" % [name, floor_num])
	_check("each section's props turn up on its floors", missing.is_empty(), str(missing))
	_check("and nowhere else; the endless floors start again with none", stray == 0, "%d out of place" % stray)
	_check("no section prop stands in a doorway", by_doors == 0, "%d" % by_doors)
	_check("no section prop or broken table is placed on top of other furniture", overlapping == 0, "%d" % overlapping)
	_check("every door can still be reached on every deep floor", cut_off == 0, "%d cut off" % cut_off)
	game.queue_free()
	await _frames(3)

	# the two that break
	for name: String in ["barnacle_urn", "toxic_barrel"]:
		var prop: Breakable = load(Room.SECTION_PROP % name).instantiate()
		add_child(prop)
		await _frames(2)
		var solid_first := prop.solid
		prop.hurtbox_for_checks().take_hit(1.0, Vector2.ZERO, 0.0)
		await _frames(2)
		_check("the %s is in the way, and one hit breaks it" % name.replace("_", " "), solid_first and prop.is_broken)
		await _frames(60)


func _spike_trap() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(300, 300)
	arena.add_child(player)
	var trap: SpikeTrap = SPIKES.instantiate()
	trap.position = Vector2(300, 300)
	trap.damage = 10.0
	arena.add_child(trap)
	await _frames(20)
	var full := player.health.hp
	_check("spikes that are down hurt nobody standing on them", not trap.is_up() and trap.sprite.frame == 0 and player.health.hp == full)
	var warned := false
	var guard := 0
	while not trap.is_up() and guard < 400:
		guard += 1
		if trap.is_warning() and trap.sprite.frame == 1:
			warned = true
			_check_once("the tips show for a moment and still do no harm", player.health.hp == full)
		await _frames(1)
	_check("the trap warns before it comes up", warned)
	await _frames(3)
	_check("spikes that come up hurt the player standing on them", trap.is_up() and trap.sprite.frame == 2
		and is_equal_approx(player.health.hp, full - 10.0), "%.0f of %.0f" % [player.health.hp, full])
	player.position = Vector2(300, 300)
	await _frames(20)
	_check("but only once each time they come up", is_equal_approx(player.health.hp, full - 10.0))
	guard = 0
	while trap.is_up() and guard < 400:
		guard += 1
		await _frames(1)
	player.position = Vector2(300, 300)
	await _frames(4)                        # past the short mercy time after a hit
	guard = 0
	while not trap.is_up() and guard < 400:
		guard += 1
		player.position = Vector2(300, 300)
		await _frames(1)
	await _frames(3)
	_check("the next rise hurts again", player.health.hp < full - 10.0, "%.0f" % player.health.hp)
	var before := player.health.hp
	player.position = Vector2(400, 300)
	await _frames(200)
	_check("someone beside the trap is never hurt", player.health.hp == before)
	arena.queue_free()
	await _frames(2)


var _said := {}

func _check_once(label: String, ok: bool) -> void:
	if not _said.has(label):
		_said[label] = true
		_check(label, ok)


func _vase() -> void:
	var vase: Breakable = load("res://objects/props/vase.tscn").instantiate()
	add_child(vase)
	await _frames(2)
	_check("a vase is solid and in the way until it is broken", vase.solid and vase.is_in_group("blocks_path"))
	vase.hurtbox_for_checks().take_hit(1.0, Vector2.ZERO, 0.0)
	await _frames(2)
	_check("one hit breaks it and clears the way", vase.is_broken and not vase.solid and not vase.is_in_group("blocks_path"))
	await _frames(60)
	_check("and it is gone", not is_instance_valid(vase))


func _tables_and_icon() -> void:
	var small := true
	for table: String in ["table_portrait", "table_nakatumba1", "table_nakatumba2"]:
		var prop: Prop = load("res://objects/props/%s.tscn" % table).instantiate()
		var sprite := prop.get_child(0) as Sprite2D
		var size: Vector2 = ((prop.get_node("Body/CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size
		var painted := Vector2(sprite.texture.get_image().get_used_rect().size) * sprite.scale
		# three quarters of the size, and solid over what is painted (a few pixels of the far edge are left to stand behind)
		if not is_equal_approx(sprite.scale.x, 0.75) or size.x > painted.x + 1.0 or size.y > painted.y + 1.0 or size.y < painted.y * 0.9:
			small = false
			print("      %s: collider %s, painted %s" % [table, size, painted])
		prop.free()
	_check("tables are three quarters of their old size, and solid over what is painted", small)
	var icon_path := str(ProjectSettings.get_setting("application/config/icon"))
	var icon := load(icon_path) as Texture2D
	_check("the project's icon is the sword picture", icon_path == "res://icon.png" and icon != null and icon.get_size() == Vector2(256, 256))
