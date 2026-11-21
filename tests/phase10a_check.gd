extends Node
## Automated check of Phase 10, part one: burn and slow, dash, relics,
## breakable props, the secret basement, the daily seed.
## Run: godot --headless --path . res://tests/phase10a_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")
const SKULL_FIRE := preload("res://actors/enemies/skull_fire.tscn")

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


func _run() -> void:
	await _status_and_dash_checks()
	await _relic_checks()
	await _world_checks()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _dummy(arena: Node2D, at: Vector2, scene: PackedScene = SKELETON, level := 5) -> Enemy:
	var enemy: Enemy = scene.instantiate()        # no target: stands still
	enemy.level = level
	enemy.position = at
	arena.add_child(enemy)
	return enemy


func _status_and_dash_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(300, 200)
	arena.add_child(player)
	var dummy := _dummy(arena, Vector2(500, 300))
	await _frames(40)

	# burn
	dummy.status.apply(Status.Kind.BURN, 2.0, 10.0)
	_check("a burning enemy is tinted", dummy.status.has(Status.Kind.BURN) and dummy.sprite.self_modulate == Status.BURN_TINT)
	await _frames(30)
	dummy.status.apply(Status.Kind.BURN, 1.0, 10.0)       # a shorter one must not shorten or stack it
	await _frames(100)
	_check("burn deals its damage over its time and then ends: 10 per second for 2 s",
		dummy.health.hp == 120.0 - 20.0 and not dummy.status.has(Status.Kind.BURN) and dummy.sprite.self_modulate == Color.WHITE,
		"hp %.0f" % dummy.health.hp)

	# slow
	var normal := dummy.move_speed()
	dummy.status.apply(Status.Kind.SLOW, 1.0)
	_check("a slowed enemy moves at half speed", is_equal_approx(dummy.move_speed(), normal * 0.5))
	await _frames(70)
	_check("slow wears off", is_equal_approx(dummy.move_speed(), normal))
	player.status.apply(Status.Kind.SLOW, 0.5)
	var from := player.position
	Input.action_press("move_right")
	await _frames(24)
	var slowed := player.position.x - from.x
	await _frames(24)
	from = player.position
	await _frames(24)
	Input.action_release("move_right")
	_check("a slowed player moves at half speed, then normally again",
		absf(slowed - 25.0) < 3.0 and absf(player.position.x - from.x - 50.0) < 3.0,
		"%.1f px then %.1f px in 0.4 s" % [slowed, player.position.x - from.x])

	# skull fire sets the player alight
	var skull := _dummy(arena, player.position + Vector2(18, 0), SKULL_FIRE, 1)
	await _frames(35)
	skull.target = player
	for i in 120:
		if player.health.hp < 100.0:
			break
		await _frames(1)
	_check("a skull fire's hit sets the player on fire", player.health.hp == 70.0 and player.status.has(Status.Kind.BURN),
		"hp %.0f" % player.health.hp)
	skull.target = null
	skull.position = Vector2(60, 60)
	await _frames(200)
	_check("the fire burns for 3 s at 4 per second, then goes out",
		player.health.hp == 70.0 - 12.0 and not player.status.has(Status.Kind.BURN), "hp %.0f" % player.health.hp)

	# dash
	player.position = Vector2(200, 200)
	await _frames(2)
	Input.action_press("move_right")
	await _frames(2)
	from = player.position
	Input.action_press("dash")
	await _frames(2)
	Input.action_release("dash")
	_check("dashing makes the player untouchable", player.is_dashing() and not player.hurtbox.take_hit(50.0, Vector2.ZERO))
	await _frames(12)
	var dashed := player.position.x - from.x
	_check("a dash covers about 68 px in a blink", dashed > 60.0 and dashed < 85.0 and not player.is_dashing(), "%.0f px in 0.23 s" % dashed)
	_check("after the dash the player can be hit again", player.hurtbox.can_be_hit())
	from = player.position
	await _tap("dash")
	await _frames(8)
	_check("no second dash inside the cooldown", player.position.x - from.x < 30.0, "%.0f px" % (player.position.x - from.x))
	Input.action_release("move_right")
	await _frames(50)
	Input.action_press("move_up")
	await _frames(2)
	Input.action_release("move_up")
	await _frames(2)
	from = player.position
	await _tap("dash")
	await _frames(12)
	_check("standing still, the dash goes the way the player faces", from.y - player.position.y > 55.0 and absf(player.position.x - from.x) < 1.0,
		"moved %s" % (player.position - from))
	_check("the dash can be rebound; it starts on Space", Save.REMAPPABLE.has(&"dash") and Save.binding_text(&"dash", Save.Device.KEYBOARD) == "Space",
		Save.binding_text(&"dash", Save.Device.KEYBOARD))
	arena.queue_free()
	await _frames(2)


func _relic_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(300, 200)
	arena.add_child(player)
	var dummy := _dummy(arena, Vector2(324, 200), SKELETON, 20)      # 420 HP
	await _frames(40)
	_check("without relics nothing is changed", Run.mod(&"slash_damage") == 1.0 and Run.bonus(&"heal_on_kill") == 0.0)

	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")

	Run.add_relic(&"whetstone")
	Run.add_relic(&"whetstone")
	_check("a relic is held once", Run.relics.size() == 1 and Run.relics[0] == &"whetstone")
	var hp := dummy.health.hp
	await _tap("slash")
	await _frames(35)
	_check("Whetstone: slashes hit 25% harder", is_equal_approx(hp - dummy.health.hp, 12.5), "%.1f" % (hp - dummy.health.hp))

	Run.add_relic(&"ember_blade")
	dummy.position = Vector2(324, 200)
	await _tap("slash")
	await _frames(4)
	_check("Ember Blade: a slash sets the enemy on fire", dummy.status.has(Status.Kind.BURN))
	hp = dummy.health.hp
	await _frames(150)
	_check("that fire burns for 2 s at 4 per second", is_equal_approx(hp - dummy.health.hp, 8.0) and not dummy.status.has(Status.Kind.BURN),
		"%.1f" % (hp - dummy.health.hp))

	Run.add_relic(&"frost_ring")
	dummy.position = Vector2(324, 200)
	await _tap("power_slash")
	await _frames(4)
	_check("Frost Ring: the power slash slows", dummy.status.has(Status.Kind.SLOW) and not dummy.status.has(Status.Kind.BURN))

	var max_hp := player.health.max_hp
	Run.add_relic(&"iron_heart")
	_check("Iron Heart: +40 maximum health", player.health.max_hp == max_hp + 40.0 and player.health.hp == max_hp + 40.0)
	Run.add_relic(&"thick_hide")
	hp = player.health.hp
	player.hurtbox.take_hit(100.0, Vector2.ZERO)
	_check("Thick Hide: 15% less damage", is_equal_approx(hp - player.health.hp, 85.0), "%.1f" % (hp - player.health.hp))
	Run.add_relic(&"vampire_fang")
	hp = player.health.hp
	var victim := _dummy(arena, Vector2(100, 100), SKELETON, 1)
	await _frames(2)
	victim.hurtbox.take_hit(999.0, Vector2.ZERO)
	_check("Vampire Fang: a kill heals 3", is_equal_approx(player.health.hp - hp, 3.0), "%.1f" % (player.health.hp - hp))

	await _frames(60)
	var from := player.position
	Input.action_press("move_left")
	await _frames(30)
	var plain := from.x - player.position.x
	Run.add_relic(&"swift_boots")
	from = player.position
	await _frames(30)
	Input.action_release("move_left")
	_check("Swift Boots: 15% faster", absf((from.x - player.position.x) / plain - 1.15) < 0.03, "%.1f -> %.1f px" % [plain, from.x - player.position.x])

	player.mana = 0.0
	Run.add_relic(&"mana_spring")
	await _frames(60)
	_check("Mana Spring: mana returns twice as fast", absf(player.mana - 4.0) < 0.2, "%.2f in 1 s" % player.mana)
	Run.add_relic(&"wind_charm")
	await _tap("dash")
	_check("Wind Charm: dash again 40% sooner", is_equal_approx(player._dash_cooldown, 0.8 * 0.6) or absf(player._dash_cooldown - 0.48) < 0.05,
		"%.2f s" % player._dash_cooldown)
	Run.add_relic(&"lucky_coin")
	_check("Lucky Coin doubles coin drops", Run.mod(&"coins") == 2.0)

	# handing them out
	Run.start_new(1)
	_check("a new run starts with no relics, and their effects are gone",
		Run.relics.is_empty() and Run.mod(&"slash_damage") == 1.0 and player.hurtbox.damage_scale == 1.0 and player.slash_hitbox.inflicts == Status.Kind.NONE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in Relics.ALL.size():
		seen[Run.next_relic(rng)] = true
	_check("relics are offered without repeats, then run out", seen.size() == Relics.ALL.size() and not seen.has(&"")
		and Run.next_relic(rng) == &"", "%d different" % seen.size())
	var complete := true
	for id: StringName in Relics.ALL:
		var relic: Dictionary = Relics.ALL[id]
		if not (relic.has("title") and relic.has("text") and relic.has("color") and (relic.has("mul") or relic.has("add"))):
			complete = false
	_check("every relic has a name, a description, a colour and an effect", complete)
	arena.queue_free()
	await _frames(2)


func _world_checks() -> void:
	_check("today's seed is the same every time it is asked for", Run.daily_seed() == Run.daily_seed() and Run.daily_seed() >= 0)
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(2)
	_check("the title screen offers the daily run", title.daily_button.visible and title.daily_button.text == "Daily run")
	title.free()

	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	var dungeon: DungeonBuilder = game.dungeon
	player.hurtbox.invulnerable = true

	# no stray hatches as decoration; breakables exist
	var hatches := 0
	var breakable: Breakable = null
	var breakable_room: Room = null
	for cell: Vector2i in dungeon.rooms:
		var room: Room = dungeon.rooms[cell]
		for child in room.sorted.get_children() + room.floor_layer.get_children():
			if child.name.to_lower().contains("secret"):
				hatches += 1
			if child is Breakable and breakable == null:
				breakable = child
				breakable_room = room
	_check("the hatch image is no longer scattered around as decoration", hatches == 0, "%d found" % hatches)
	_check("the templates' barrels and crates are the breakable kind", breakable != null)
	# for the rest, one placed in the open: template barrels may stand against a wall
	breakable_room = dungeon.rooms[Vector2i.ZERO]
	breakable = breakable_room.add_breakable(load("res://objects/props/barrel.tscn"), breakable_room._free_spot(Vector2(200, 250)))
	await _frames(2)
	var grid_cell := breakable_room.to_grid(breakable.global_position + Vector2(0, -6))
	var was_solid := breakable_room.astar.is_point_solid(grid_cell)
	var breaks := int(Sfx.play_counts.get(&"prop_break", 0))
	breakable.hurtbox_for_checks().take_hit(1.0, Vector2.ZERO)
	await _frames(4)
	_check("one hit smashes it, with a sound", breakable.is_broken and int(Sfx.play_counts.get(&"prop_break", 0)) == breaks + 1)
	_check("enemies can then walk where it stood", was_solid and not breakable_room.astar.is_point_solid(grid_cell),
		"%s in %s room at %s, cell %s, solid before %s" % [breakable.name, breakable_room.data["type"], breakable.position, grid_cell, was_solid])
	await _frames(60)
	_check("the wreck is cleaned up", not is_instance_valid(breakable))

	# the secret
	var secret := dungeon.secret_room
	var basement := dungeon.basement
	_check("one combat room hides a sealed hatch", secret != null and secret.data["type"] == "combat" and secret.hatch != null
		and secret.hatch.sealed and not secret.hatch.visible)
	_check("the same seed hides it in the same room", dungeon._pick_secret_cell(game.layout, 12, 1) == secret.cell
		and dungeon._pick_secret_cell(game.layout, 12, 1) == dungeon._pick_secret_cell(game.layout, 12, 1))
	var crate: Breakable = null
	for child in secret.sorted.get_children():
		if child is Breakable and child.position.distance_to(secret.hatch.position) < 20.0:
			crate = child
	_check("a crate stands on the hatch", crate != null)
	_check("the basement is its own room, off the map, with a relic", basement != null and basement.cell == DungeonBuilder.BASEMENT_CELL
		and not game.layout.has(basement.cell) and _relic_in(basement) != null)

	# clear the secret room, then find the hatch
	player.global_position = secret.global_position + secret._free_spot(Vector2(320, 200))
	await _frames(5)
	for e: Enemy in secret.enemies.duplicate():
		e.hurtbox.take_hit(9999.0, player.global_position)
	await _frames(5)
	player.global_position = secret.hatch.global_position + Vector2(0, 40)
	await _frames(60)
	_check("a sealed hatch does nothing", DungeonBuilder.cell_at(player.global_position) == secret.cell)
	crate.hurtbox_for_checks().take_hit(1.0, Vector2.ZERO)
	await _frames(3)
	_check("breaking the crate uncovers the hatch", secret.hatch.visible and not secret.hatch.sealed)
	await _frames(60)
	var map_cell: Vector2i = game.get_node("HUD/Minimap")._current
	player.global_position = secret.hatch.global_position
	await _frames(45)
	_check("stepping on it leads down to the basement", DungeonBuilder.cell_at(player.global_position) == DungeonBuilder.BASEMENT_CELL
		and game.camera.global_position == Vector2(DungeonBuilder.BASEMENT_CELL) * Room.SIZE + Room.SIZE / 2.0,
		"player in %s" % DungeonBuilder.cell_at(player.global_position))
	await _frames(30)
	_check("the minimap stays on the room above", game.get_node("HUD/Minimap")._current == map_cell)
	_check("arriving does not send the player straight back", DungeonBuilder.cell_at(player.global_position) == DungeonBuilder.BASEMENT_CELL)

	var relic := _relic_in(basement)
	var relic_id := relic.relic_id
	var relic_sounds := int(Sfx.play_counts.get(&"relic", 0))
	player.global_position = relic.global_position
	await _frames(6)
	_check("the basement relic can be taken", Run.relics.size() == 1 and Run.relics[0] == relic_id and int(Sfx.play_counts.get(&"relic", 0)) == relic_sounds + 1)
	await _frames(20)
	_check("the HUD shows a gem for it and says what it does",
		hud.relic_row.get_child_count() == 1 and hud.toast.text.contains(Relics.title(relic_id)) and hud.toast.modulate.a > 0.9,
		hud.toast.text.replace("\n", " / "))
	game.pause_menu.pause()
	_check("the pause menu lists held relics", game.pause_menu.info_label.text.contains(Relics.text(relic_id)))
	game.pause_menu.resume()

	player.global_position = basement.hatch.global_position + Vector2(0, -40)
	await _frames(55)
	player.global_position = basement.hatch.global_position
	await _frames(45)
	_check("the hatch in the basement leads back up, beside the first one",
		DungeonBuilder.cell_at(player.global_position) == secret.cell and player.global_position.distance_to(secret.hatch.global_position) < 40.0,
		"player in %s" % DungeonBuilder.cell_at(player.global_position))
	await _frames(60)
	_check("and the player is not pulled down again", DungeonBuilder.cell_at(player.global_position) == secret.cell)

	# the boss relic
	var boss_room: Room = null
	for cell: Vector2i in dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			boss_room = dungeon.rooms[cell]
	player.global_position = boss_room.global_position + boss_room._free_spot(Vector2(320, 310))
	await _frames(5)
	for e: Enemy in boss_room.enemies.duplicate():
		e.hurtbox.take_hit(9999.0, player.global_position)
	await _frames(5)
	var boss_relic := _relic_in(boss_room)
	_check("the boss leaves a different relic", boss_relic != null and boss_relic.relic_id != relic_id and Relics.ALL.has(boss_relic.relic_id))

	# the next floor has its own secret
	Run.floor_num = 2
	game.start_floor()
	await _frames(5)
	_check("each floor gets a new basement and keeps the relics", dungeon.basement != basement and dungeon.secret_room != secret
		and _relic_in(dungeon.basement) != null and _relic_in(dungeon.basement).relic_id != relic_id and Run.relics.size() == 1)
	game.free()


func _relic_in(room: Room) -> RelicPickup:
	for child in room.sorted.get_children():
		if child is RelicPickup and not child.is_queued_for_deletion():
			return child
	return null
