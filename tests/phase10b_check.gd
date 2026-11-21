extends Node
## Automated check of Phase 10, part two: the seven new enemies, elites, and
## the threat budget with its per-floor pools.
## Run: godot --headless --path . res://tests/phase10b_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")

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


func _until(test: Callable, max_frames: int) -> int:
	for i in max_frames:
		if test.call():
			return i
		await _frames(1)
	return -1


func _run() -> void:
	_pool_checks()
	await _enemy_checks()
	await _room_checks()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _pool_checks() -> void:
	var ok := true
	var names := {}
	for floor_num: int in EnemyPools.FLOORS:
		for entry: Array in EnemyPools.FLOORS[floor_num]:
			var stats := EnemyPools.stats_of(entry[0])
			if stats == null or stats.threat <= 0.0 or stats.frames == null or entry[1] <= 0:
				ok = false
			else:
				names[stats.display_name] = true
	_check("every pool entry is a real enemy with a threat cost and art", ok)
	_check("the pools hold ten kinds of enemy", names.size() == 10, ", ".join(names.keys()))

	var floor_1 := EnemyPools.for_floor(1).map(func(e: Array) -> String: return EnemyPools.stats_of(e[0]).display_name)
	_check("floor 1 only brings the simple enemies", not floor_1.has("Mimic") and not floor_1.has("Haunted Armour")
		and not floor_1.has("Golemling") and not floor_1.has("Bone Thrower") and floor_1.has("Bat") and floor_1.has("Skeleton"), str(floor_1))
	var floor_5 := EnemyPools.for_floor(5).map(func(e: Array) -> String: return EnemyPools.stats_of(e[0]).display_name)
	_check("floor 5 brings the heavy ones and drops the plain bat and skeleton",
		floor_5.has("Haunted Armour") and floor_5.has("Golemling") and not floor_5.has("Bat") and not floor_5.has("Skeleton"), str(floor_5))
	_check("floors beyond the table use the last pool", EnemyPools.for_floor(9) == EnemyPools.for_floor(5))

	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_check("nothing is picked when nothing is affordable", EnemyPools.pick(EnemyPools.for_floor(5), 0.5, rng) == null)
	var affordable := true
	var seen := {}
	for i in 300:
		var scene := EnemyPools.pick(EnemyPools.for_floor(5), 2.0, rng)
		if scene == null or EnemyPools.stats_of(scene).threat > 2.0:
			affordable = false
		else:
			seen[EnemyPools.stats_of(scene).display_name] = true
	_check("picks never cost more than the budget left", affordable and seen.size() >= 2, str(seen.keys()))
	var counts := {"Bat": 0, "Skull Fire": 0}
	for i in 2000:
		var stats := EnemyPools.stats_of(EnemyPools.pick(EnemyPools.for_floor(1), 99.0, rng))
		if counts.has(stats.display_name):
			counts[stats.display_name] += 1
	_check("weights decide how often each comes: bats about four times as often as skull fires on floor 1",
		counts["Bat"] > counts["Skull Fire"] * 3 and counts["Bat"] < counts["Skull Fire"] * 5.5, str(counts))


func _spawn(arena: Node2D, scene: PackedScene, at: Vector2, target: Node2D = null, as_elite := false) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.elite = as_elite
	enemy.position = at
	enemy.target = target
	arena.add_child(enemy)
	return enemy


func _enemy_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(100, 300)
	arena.add_child(player)
	player.health.set_max(2000.0, true)
	await _frames(2)

	# elite
	var plain := _spawn(arena, EnemyPools.SKELETON, Vector2(500, 60))
	var elite := _spawn(arena, EnemyPools.SKELETON, Vector2(540, 60), null, true)
	await _frames(2)
	_check("an elite has 2.5x the health, hits 1.3x as hard, and is bigger and golden",
		elite.health.max_hp == plain.health.max_hp * 2.5 and is_equal_approx(elite.attack_damage(), plain.attack_damage() * 1.3)
		and is_equal_approx(elite.sprite.scale.y, plain.sprite.scale.y * 1.25) and elite.sprite.modulate == Enemy.ELITE_TINT,
		"%.0f HP, %.0f damage" % [elite.health.max_hp, elite.attack_damage()])
	var xp := Run.xp + Run.level * 1000
	plain.hurtbox.take_hit(9999.0, Vector2.ZERO)
	var plain_xp := Run.xp + Run.level * 1000 - xp
	Run.start_new(1)
	elite.hurtbox.take_hit(9999.0, Vector2.ZERO)
	_check("an elite is worth three times the XP", Run.xp == 60 and plain_xp == 20, "%d vs %d" % [Run.xp, plain_xp])

	# golemling
	var golemling := _spawn(arena, EnemyPools.GOLEMLING, Vector2(300, 60))
	await _frames(40)
	golemling.hurtbox.take_hit(10.0, Vector2(280, 40), 200.0)
	await _frames(20)
	_check("the golemling is tough, slow and hard to shove", golemling.health.max_hp == 90.0 and golemling.stats.speed < 60.0
		and golemling.position.distance_to(Vector2(300, 60)) < 8.0, "pushed %.1f px" % golemling.position.distance_to(Vector2(300, 60)))
	golemling.queue_free()

	# ember bat and wisp
	var ember := _spawn(arena, EnemyPools.EMBER_BAT, player.position + Vector2(16, 0), player)
	await _until(func() -> bool: return player.status.has(Status.Kind.BURN), 150)
	_check("the ember bat's bite sets the player on fire", player.status.has(Status.Kind.BURN) and player.health.hp == 2000.0 - 15.0,
		"hp %.0f" % player.health.hp)
	ember.queue_free()
	player.status.clear()
	var wisp := _spawn(arena, EnemyPools.WISP, Vector2(420, 300), player)
	var off_line := 0.0
	for i in 150:
		await _frames(1)
		off_line = maxf(off_line, absf(wisp.position.y - 300.0))
		if player.status.has(Status.Kind.SLOW):
			break
	_check("the wisp weaves on its way instead of flying straight", off_line > 12.0, "%.0f px off the straight line" % off_line)
	await _until(func() -> bool: return player.status.has(Status.Kind.SLOW), 200)
	_check("the wisp's touch slows the player", player.status.has(Status.Kind.SLOW))
	wisp.queue_free()
	player.status.clear()
	await _frames(40)

	# bat swarm stats
	var swarm := EnemyPools.stats_of(EnemyPools.BAT_SWARM)
	_check("swarm bats are weak but come four at a time for one cost", swarm.group_size == 4 and swarm.max_hp(1) == 10.0 and swarm.damage(1) == 5.0)

	# bone thrower
	player.position = Vector2(100, 300)
	var thrower: RangedEnemy = _spawn(arena, EnemyPools.BONE_THROWER, Vector2(420, 300), player)
	var hp := player.health.hp
	var waited := await _until(func() -> bool: return _projectile(arena) != null, 400)
	var bone := _projectile(arena)
	_check("the bone thrower walks into range and throws", waited >= 0 and bone != null
		and thrower.position.distance_to(player.position) > 100.0 and thrower.position.distance_to(player.position) < 200.0,
		"from %.0f px" % thrower.position.distance_to(player.position))
	_check("it did not hit by touch", player.health.hp == hp)
	await _until(func() -> bool: return player.health.hp < hp, 120)
	await _frames(2)
	_check("the bone hits for 15 and is used up", player.health.hp == hp - 15.0 and not is_instance_valid(bone), "took %.0f" % (hp - player.health.hp))

	hp = player.health.hp
	await _until(func() -> bool: return _projectile(arena) != null, 300)
	player.hurtbox.dodging = true
	await _frames(120)
	player.hurtbox.dodging = false
	_check("a dodging player lets the bone fly through", player.health.hp == hp)

	await _until(func() -> bool: return _projectile(arena) != null, 300)
	bone = _projectile(arena)
	player.position = Vector2(100, 80)                 # step out of the line of fire
	await _frames(100)
	_check("a bone that misses is gone after a while or flies on", player.health.hp == hp)

	thrower._cooldown = 99.0
	player.position = thrower.position + Vector2(-40, 0)
	var gap := thrower.position.distance_to(player.position)
	await _frames(40)
	_check("it backs away when the player comes close", thrower.position.distance_to(player.position) > gap + 15.0,
		"%.0f -> %.0f px" % [gap, thrower.position.distance_to(player.position)])
	thrower.queue_free()
	for child in arena.get_children():
		if child is Projectile:
			child.queue_free()

	# walls stop bones
	var wall := StaticBody2D.new()
	var wall_shape := CollisionShape2D.new()
	wall_shape.shape = RectangleShape2D.new()
	(wall_shape.shape as RectangleShape2D).size = Vector2(20, 200)
	wall.add_child(wall_shape)
	wall.position = Vector2(300, 300)
	arena.add_child(wall)
	var shot: Projectile = load("res://actors/enemies/projectile.tscn").instantiate()
	shot.velocity = Vector2(-200, 0)
	shot.position = Vector2(400, 300)
	arena.add_child(shot)
	await _frames(50)
	_check("walls and furniture stop a bone", not is_instance_valid(shot))
	wall.queue_free()

	# the disguised ones
	player.position = Vector2(100, 300)
	var armour := _spawn(arena, EnemyPools.HAUNTED_ARMOUR, Vector2(500, 300), player)
	var mimic := _spawn(arena, EnemyPools.MIMIC, Vector2(500, 100), player)
	await _frames(90)
	_check("haunted armour and mimic stand still, fully visible, like furniture",
		armour.is_dormant() and mimic.is_dormant() and armour.position == Vector2(500, 300) and mimic.position == Vector2(500, 100)
		and armour.modulate.a == 1.0)
	player.position = Vector2(440, 300)
	await _frames(3)
	_check("the armour wakes when the player comes within 70 px", not armour.is_dormant() and mimic.is_dormant())
	player.position = Vector2(100, 300)
	mimic.hurtbox.take_hit(1.0, Vector2.ZERO)
	_check("hitting a mimic gives it away", not mimic.is_dormant())
	await _frames(60)
	_check("once awake they give chase; the mimic is fast", mimic.position.distance_to(Vector2(500, 100)) > 60.0 and mimic.stats.speed > 100.0,
		"mimic moved %.0f px" % mimic.position.distance_to(Vector2(500, 100)))
	armour.queue_free()
	mimic.queue_free()
	var patient := _spawn(arena, EnemyPools.MIMIC, Vector2(500, 100), player)
	patient._state_time = 0.3
	await _frames(25)
	_check("a disguise that is never found drops by itself after a while", not patient.is_dormant() and patient.stats.wake_after == 6.0)
	arena.queue_free()
	await _frames(3)


func _projectile(arena: Node2D) -> Projectile:
	for child in arena.get_children():
		if child is Projectile and not child.is_queued_for_deletion():
			return child
	return null


func _room_checks() -> void:
	# every combat room of two whole runs keeps to its budget and its floor's pool
	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	var rooms_checked := 0
	var problems: PackedStringArray = []
	var kinds := {}
	var elites := 0
	var groups_ok := true
	for run_seed: int in [12, 99]:
		Run.run_seed = run_seed
		for floor_num: int in [1, 2, 3, 4, 5]:
			Run.floor_num = floor_num
			game.start_floor()
			await _frames(3)
			var allowed := EnemyPools.for_floor(floor_num).map(func(e: Array) -> String: return EnemyPools.stats_of(e[0]).display_name)
			for cell: Vector2i in game.dungeon.rooms:
				var room: Room = game.dungeon.rooms[cell]
				if room.data["type"] != "combat":
					continue
				player.global_position = room.global_position + room._free_spot(Vector2(320, 200))
				await _frames(4)
				rooms_checked += 1
				var spent := 0.0
				var per_kind := {}
				for e: Enemy in room.enemies:
					spent += e.stats.threat / e.stats.group_size * (Room.ELITE_COST if e.elite else 1.0)
					per_kind[e.stats.display_name] = int(per_kind.get(e.stats.display_name, 0)) + 1
					kinds[e.stats.display_name] = true
					if e.elite:
						elites += 1
					if not allowed.has(e.stats.display_name):
						problems.append("%s on floor %d" % [e.stats.display_name, floor_num])
					if e.level != floor_num:
						problems.append("level %d on floor %d" % [e.level, floor_num])
				if int(per_kind.get("Bat Swarm", 0)) % 4 != 0:
					groups_ok = false
				var want := Room.BASE_THREAT + floor_num * Room.THREAT_PER_FLOOR
				if room.threat_budget < want or room.threat_budget > want + Room.THREAT_SPREAD:
					problems.append("budget %.1f on floor %d" % [room.threat_budget, floor_num])
				if spent > room.threat_budget + 0.01 or room.enemies.is_empty():
					problems.append("spent %.1f of %.1f" % [spent, room.threat_budget])
				if room.enemies.size() > room._enemy_points.size() * 4:
					problems.append("more enemies than spawn points allow")
				for e: Enemy in room.enemies.duplicate():
					e.hurtbox.take_hit(99999.0, player.global_position)
				await _frames(2)
				if room.state != Room.State.CLEARED:
					problems.append("room did not clear on floor %d" % floor_num)
	_check("%d combat rooms over two runs all keep to their budget, pool and level" % rooms_checked,
		problems.is_empty() and rooms_checked > 60, ", ".join(problems.slice(0, 6)))
	_check("all ten kinds of enemy turn up", kinds.size() == 10, "%d: %s" % [kinds.size(), ", ".join(kinds.keys())])
	_check("swarm bats always come in fours", groups_ok)
	_check("some enemies come as elites, but not many", elites >= 2 and elites < rooms_checked, "%d elites in %d rooms" % [elites, rooms_checked])

	# locked in with a statue: it must reveal itself
	Run.floor_num = 1
	game.start_floor()
	await _frames(3)
	var room: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "combat" and room == null:
			room = game.dungeon.rooms[cell]
	player.global_position = room.global_position + Vector2(60, 300)
	await _frames(4)
	var armour := room.spawn_enemy(EnemyPools.HAUNTED_ARMOUR, room._free_spot(Vector2(560, 100)))
	await _frames(3)
	var others: Array[Enemy] = room.enemies.duplicate()
	others.erase(armour)
	_check("a disguised enemy across the room stays hidden while others fight", armour.is_dormant())
	for e in others:
		e.hurtbox.take_hit(99999.0, player.global_position)
	await _frames(3)
	_check("when only disguised enemies are left they reveal themselves, so the room can be cleared",
		not armour.is_dormant() and room.state == Room.State.ACTIVE)

	# elite loot
	Run.coins = 0
	for child in room.sorted.get_children():
		if child is Pickup:
			child.free()
	var poor: EnemyStats = (load("res://actors/enemies/bat.tres") as EnemyStats).duplicate()
	poor.coin_chance = 0.0
	poor.coins_min = 2
	poor.coins_max = 2
	poor.health_potion_chance = 0.0
	poor.mana_potion_chance = 0.0
	room._drop_loot(Vector2(300, 200), poor, false)
	var normal_drops := 0
	for child in room.sorted.get_children():
		if child is Pickup:
			normal_drops += 1
	room._drop_loot(Vector2(300, 200), poor, true)
	var elite_coins := 0
	for child in room.sorted.get_children():
		if child is Pickup:
			elite_coins += (child as Pickup).amount
	_check("an elite always drops coins, twice as many", normal_drops == 0 and elite_coins == 4, "%d coins" % elite_coins)
	game.free()
