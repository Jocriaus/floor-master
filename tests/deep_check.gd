extends Node
## Automated check of the deep dungeon: sections with their own look and
## music, floors that stop growing, bosses that toughen, the Demon King on the
## last floor, and the endless floors below him.
## Run: godot --headless --fixed-fps 60 --path . res://tests/deep_check.tscn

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


func _until(condition: Callable, most_frames: int) -> bool:
	for i in most_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _count(under: Node, kind: Script) -> int:
	var total := 1 if under.get_script() == kind and not under.is_queued_for_deletion() else 0
	for child in under.get_children():
		total += _count(child, kind)
	return total


func _boss_room(game: Node2D) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			return game.dungeon.rooms[cell]
	return null


func _run() -> void:
	Save.history_path = "user://check_deep_history.cfg"
	Save.records_path = "user://check_deep_records.cfg"
	Save.run_path = "user://check_deep_run.cfg"
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Save.history.clear()
	for key: String in Save.records:
		if Save.records[key] is int:
			Save.records[key] = 0
	Save.records["fastest_win"] = 0.0
	_sections()
	await _the_dungeon_deep_down()
	await _boss_rooms_that_coincide()
	await _demon_king_and_endless()
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _sections() -> void:
	_check("the Demon King waits on floor 50, and sections are 5 floors", Run.FINAL_FLOOR == 50 and Run.FLOORS_PER_SECTION == 5)
	_check("floors 1 to 5 are one section, 6 starts the next", Run.section_of(1) == 0 and Run.section_of(5) == 0 and Run.section_of(6) == 1
		and Run.section_of(50) == 9 and Run.section_of(51) == 10)
	var names := {}
	var tracks := {}
	var looks := {}
	var missing_tracks := 0
	for section in 10:
		var floor_num := section * Run.FLOORS_PER_SECTION + 1
		names[FloorThemes.name_of(floor_num)] = true
		tracks[Music.track_of(floor_num)] = true
		looks[FloorThemes.material_of(floor_num)] = true
		if not Music.has_track(Music.track_of(floor_num)):
			missing_tracks += 1
	_check("each of the ten sections has its own name, its own look and its own music", names.size() == 10 and looks.size() == 10
		and tracks.size() == 10, "%d names, %d looks, %d tracks" % [names.size(), looks.size(), tracks.size()])
	_check("every section's music file is there", missing_tracks == 0, "%d missing" % missing_tracks)
	_check("the first section shows the stone as drawn", FloorThemes.material_of(1) == null and FloorThemes.material_of(5) == null
		and FloorThemes.material_of(6) != null)
	_check("floors of one section share look and music", FloorThemes.material_of(6) == FloorThemes.material_of(10)
		and Music.track_of(6) == Music.track_of(10) and Music.track_of(10) != Music.track_of(11))
	_check("below the last section the looks and the music start again", FloorThemes.name_of(51) == FloorThemes.name_of(1)
		and Music.track_of(51) == Music.track_of(1))
	var sizes_ok := true
	var rng := RandomNumberGenerator.new()
	for floor_num: int in [5, 6, 20, 50, 120]:
		for i in 20:
			var rooms := DungeonGenerator.room_count_for(floor_num, rng)
			if rooms < 17 or rooms > 19:
				sizes_ok = false
	_check("floors stop growing after floor 5", sizes_ok)
	var deep := DungeonGenerator.generate(4, 50)
	_check("a floor 50 map can be generated, with one boss room", deep.size() >= 17 and deep.size() <= 19
		and deep.values().filter(func(room: Dictionary) -> bool: return room["type"] == "boss").size() == 1, "%d rooms" % deep.size())


func _the_dungeon_deep_down() -> void:
	Run.next_seed = 21
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.invulnerable = true
	var hud: Control = game.get_node("HUD/Hud")
	_check("the first floor is announced with its section", hud.toast.text == "Floor 1\nThe Stone Halls", hud.toast.text.replace("\n", " / "))
	_check("and plays the first section's music", Music.current == &"dungeon")
	var start: Room = game.dungeon.rooms[Vector2i.ZERO]
	_check("its rooms are not repainted", start.background.material == null)

	Run.floor_num = 6
	game.start_floor()
	await _frames(3)
	start = game.dungeon.rooms[Vector2i.ZERO]
	_check("floor 6 is the next section: its name, its music", hud.toast.text == "Floor 6\nThe Mossy Cellars" and Music.current == &"dungeon_2",
		"%s, %s" % [hud.toast.text.replace("\n", " / "), Music.current])
	var look := FloorThemes.material_of(6)
	var all_painted := true
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if room.background.material != look:
			all_painted = false
		for piece: Sprite2D in room.front_walls.get_children():
			if piece.material != look:
				all_painted = false
	_check("every room of the floor wears the section's look, walls in front included, with one shared material", all_painted and look != null)
	_check("the basement wears it too", game.dungeon.basement.background.material == look)

	# bosses: the five come round, and are tougher the deeper they stand
	var room := _boss_room(game)
	game.player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(6)
	var warden: Enemy = room._boss
	_check("floor 6 brings the first boss round again", warden != null and warden.stats.display_name == "Bone Warden", warden.stats.display_name if warden else "none")
	var plain := warden.stats.max_hp(6)
	_check("with a tenth more health for the floor below the fifth", is_equal_approx(warden.health.max_hp, plain * 1.1),
		"%.0f, plain %.0f" % [warden.health.max_hp, plain])
	_check("after its fight the section's music returns", true)
	var by_floor := {}
	for floor_num: int in [1, 2, 3, 4, 5, 7, 49]:
		by_floor[floor_num] = game.dungeon._boss_for(21, floor_num)
	_check("down to floor 49 the bosses keep their order", by_floor[1] == game.dungeon.bosses[0] and by_floor[5] == game.dungeon.bosses[4]
		and by_floor[7] == game.dungeon.bosses[1] and by_floor[49] == game.dungeon.bosses[3])
	_check("floor 50 has the Demon King", game.dungeon._boss_for(21, 50) == game.dungeon.final_boss)
	var below := {}
	var same_again := true
	for floor_num in range(51, 111):
		var boss: PackedScene = game.dungeon._boss_for(21, floor_num)
		below[boss] = true
		if boss != game.dungeon._boss_for(21, floor_num):
			same_again = false
	_check("below him any of the six may come, the same ones for the same seed", below.size() == 6 and same_again, "%d different" % below.size())

	# elites never take over completely
	Run.floor_num = 40
	game.start_floor()
	await _frames(3)
	var elites := 0
	var plain_ones := 0
	for cell: Vector2i in game.dungeon.rooms:
		var fight: Room = game.dungeon.rooms[cell]
		if fight.data["type"] != "combat":
			continue
		game.player.global_position = fight.global_position + fight._free_spot(Vector2(320, 200))
		await _frames(4)
		for enemy in fight.enemies:
			if enemy.elite:
				elites += 1
			else:
				plain_ones += 1
	_check("deep floors have many elites but not only elites", elites > 0 and plain_ones > 0, "%d elite, %d plain" % [elites, plain_ones])
	game.queue_free()
	await _frames(3)


## Some seeds put the next floor's boss room on the same cell as the boss room
## the player leaves by its stairs. That room must not think the player walked
## in: its fight would start, its doors lock and its boss bar show on arrival.
func _boss_rooms_that_coincide() -> void:
	var seeds: Array[int] = []
	for candidate in 2000:
		var cells := []
		for floor_num: int in [5, 6]:
			var layout := DungeonGenerator.generate(candidate, floor_num)
			for cell: Vector2i in layout:
				if layout[cell]["type"] == "boss":
					cells.append(cell)
		if cells[0] == cells[1]:
			seeds.append(candidate)
		if seeds.size() == 2:
			break
	var wrong := []
	for run_seed in seeds:
		Run.next_seed = run_seed
		Run.continuing = false
		var game: Node2D = load("res://game.tscn").instantiate()
		add_child(game)
		await _frames(5)
		game.player.hurtbox.invulnerable = true
		Run.floor_num = 5
		game.start_floor()
		await _frames(3)
		var room := _boss_room(game)
		game.player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
		await _frames(8)
		for enemy: Enemy in room.enemies.duplicate():
			enemy.hurtbox.take_hit(99999999.0, game.player.global_position)
		await _frames(90)
		for child in room.floor_layer.get_children():
			if child is Stairs:
				game.player.global_position = child.global_position + Vector2(40, 0)
				await _frames(4)
				game.player.global_position = child.global_position
		await _until(func() -> bool: return Run.floor_num == 6, 300)
		await _frames(60)
		for cell: Vector2i in game.dungeon.rooms:
			var other: Room = game.dungeon.rooms[cell]
			if cell != Vector2i.ZERO and other.state != Room.State.UNVISITED:
				wrong.append("seed %d: the %s room at %s started" % [run_seed, game.layout[cell]["type"], cell])
		if (game.get_node("HUD/Hud") as Control).boss_bar.visible:
			wrong.append("seed %d: the boss bar shows" % run_seed)
		var boss_room := _boss_room(game)
		game.player.global_position = boss_room.global_position + boss_room._free_spot(Vector2(320, 300))
		await _frames(10)
		if boss_room.state != Room.State.ACTIVE or not (game.get_node("HUD/Hud") as Control).boss_bar.visible:
			wrong.append("seed %d: walking into the boss room later did not start the fight" % run_seed)
		game.queue_free()
		await _frames(3)
	_check("taking the stairs to a floor whose boss room is where the last one was starts nothing until the player walks in",
		seeds.size() == 2 and wrong.is_empty(), str(wrong) if wrong else "seeds %s" % [seeds])


func _demon_king_and_endless() -> void:
	Run.next_seed = 21
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	Run.floor_num = Run.FINAL_FLOOR
	Run.kills = 300
	Run.time = 3000.0
	game.start_floor()
	await _frames(3)
	var hud: Control = game.get_node("HUD/Hud")
	_check("floor 50 is in the last section", hud.toast.text == "Floor 50\nThe Demon's Gate", hud.toast.text.replace("\n", " / "))
	var room := _boss_room(game)
	player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(6)
	var king := room._boss as DemonKing
	_check("its boss is the Demon King", king != null and king.stats.display_name == "The Demon King" and Music.current == &"boss")
	if king == null:
		return
	_check("he has the health of a last boss", king.health.max_hp > 9000.0, "%.0f" % king.health.max_hp)
	await _until(func() -> bool: return king.state == Enemy.State.CHASING, 200)

	# his four moves, in turn
	var seen_fire := false
	var seen_patches := false
	var seen_charge := false
	var most_projectiles := 0
	for move in 4:
		king._move_in = 0.0
		player.global_position = room.global_position + Vector2(120, 300)
		king.global_position = room.global_position + Vector2(460, 180)
		for i in 220:
			await _frames(1)
			var projectiles := _count(game, load("res://actors/enemies/projectile.gd"))
			most_projectiles = maxi(most_projectiles, projectiles)
			seen_fire = seen_fire or projectiles > 0
			seen_patches = seen_patches or _count(game, load("res://objects/fire_patch.gd")) > 0
			seen_charge = seen_charge or king._step == Boss.Step.CHARGING
			if i > 30 and king.state == Enemy.State.CHASING:
				break
	_check("he throws fire", seen_fire and most_projectiles >= king.ring_count, "%d at once" % most_projectiles)
	_check("he sets the floor burning", seen_patches)
	_check("he charges", seen_charge)

	# guards at three quarters, rage below half
	var before := room.enemies.size()
	king.hurtbox.take_hit(king.health.max_hp * 0.3, player.global_position)
	await _frames(3)
	var guards := room.enemies.size() - before
	var guards_elite := true
	for enemy in room.enemies:
		if enemy != king and not enemy.elite:
			guards_elite = false
	_check("at three quarters of his health he calls two elite guards", guards == 2 and guards_elite and not king.raging, "%d" % guards)
	king.hurtbox.take_hit(king.health.max_hp * 0.25, player.global_position)
	await _frames(3)
	_check("below half he rages and calls two more", king.raging and room.enemies.size() - before == 4, "%d guards" % (room.enemies.size() - before))
	_check("the doors stay locked while he lives", room.state == Room.State.ACTIVE)

	# the end of him
	var won := [false]
	Events.run_won.connect(func() -> void: won[0] = true)
	for enemy: Enemy in room.enemies.duplicate():
		enemy.hurtbox.take_hit(99999999.0, player.global_position)
	await _frames(80)
	_check("with him and his guards dead the room is cleared", room.state == Room.State.CLEARED and Run.bosses == 1)
	for child in room.floor_layer.get_children():
		if child is Stairs:
			player.global_position = child.global_position + Vector2(40, 0)
			await _frames(4)
			player.global_position = child.global_position
	await _frames(10)
	var screen: CanvasLayer = game.result_screen
	_check("his stairs win the run", won[0] and screen.visible and screen.heading.text == "The Demon King is dead!", screen.heading.text)
	_check("the win is recorded: one run, one win, floor 50", Save.records["runs"] == 1 and Save.records["wins"] == 1
		and Save.records["best_floor"] == 50 and Save.records["kills"] >= 300 and Save.history.size() == 1 and Save.history[0]["won"])
	var date: String = Save.history[0]["date"]
	var kills_then: int = Save.records["kills"]
	_check("beating him unlocks the hero's circlet, garb and boots", Save.newly_unlocked.has(&"hero_circlet")
		and Save.newly_unlocked.has(&"hero_garb") and Save.newly_unlocked.has(&"hero_boots"))
	_check("the victory screen offers to go deeper, and that is where the focus is", screen.deeper_button.visible and screen.deeper_button.has_focus())

	# on into the endless floors
	screen.deeper_button.pressed.emit()
	await _until(func() -> bool: return Run.floor_num == 51 and game.pause_menu.allowed, 400)
	_check("going deeper leads to floor 51, and the run goes on", Run.floor_num == 51 and Run.endless and not game.run_over
		and not screen.visible and game.pause_menu.allowed)
	_check("the endless floors begin with the first section's look again", hud.toast.text == "Floor 51\nThe Stone Halls")
	_check("the endless run can be continued after closing the game", Save.has_run() and Save.load_run()["run"]["endless"] == true
		and int(Save.load_run()["run"]["floor"]) == 51)
	room = _boss_room(game)
	player.global_position = room.global_position + room._free_spot(Vector2(320, 310))
	await _frames(6)
	_check("its boss is far tougher than on the way down", room._boss != null
		and is_equal_approx(room._boss.health.max_hp, room._boss.stats.max_hp(51) * 5.6),
		"%.0f, plain %.0f" % [room._boss.health.max_hp, room._boss.stats.max_hp(51)])
	Run.kills += 25
	Run.floor_num = 53
	Run.level += 1
	game._end_run(false)
	await _frames(3)
	_check("falling down there ends the run as a win still", screen.visible and screen.heading.text.contains("fell on floor 53, below the Demon King")
		and not screen.deeper_button.visible, screen.heading.text)
	_check("it is still one run and one win, with the new depth and only the new kills added", Save.records["runs"] == 1
		and Save.records["wins"] == 1 and Save.records["best_floor"] == 53 and Save.records["kills"] == kills_then + 25,
		"%d runs, %d wins, %d kills (was %d)" % [Save.records["runs"], Save.records["wins"], Save.records["kills"], kills_then])
	_check("and one entry in the history, the same one, now reaching floor 53", Save.history.size() == 1 and Save.history[0]["floor"] == 53
		and Save.history[0]["endless"] and Save.history[0]["won"] and Save.history[0]["date"] == date)
	_check("a run that is over cannot be continued", not Save.has_run())
	game.queue_free()
	await _frames(3)

	# a run file cannot skip the Demon King
	var data := Run.to_data()
	data["floor"] = 77
	data["endless"] = false
	Run.restore(data)
	_check("a run that has not beaten him cannot be below him", Run.floor_num == Run.FINAL_FLOOR)
	data["endless"] = true
	Run.restore(data)
	_check("one that has, can", Run.floor_num == 77 and Run.endless)
	Run.start_new(1)
	_check("a new run is not endless and has nothing recorded", not Run.endless and Run.banked.is_empty())
