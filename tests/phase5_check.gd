extends Node
## Automated check of Phase 5 (enemies, combat, locked rooms, loot).
## Run: godot --headless --path . res://tests/phase5_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")
const BAT := preload("res://actors/enemies/bat.tscn")

var _failures := 0
var _cleared: Array[Vector2i] = []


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
	await _stats_checks()
	await _duel_checks()
	await _room_checks()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _stats_checks() -> void:
	var bat: EnemyStats = load("res://actors/enemies/bat.tres")
	var skeleton: EnemyStats = load("res://actors/enemies/skeleton.tres")
	var skull: EnemyStats = load("res://actors/enemies/skull_fire.tres")
	_check("Unity stats at level 1: 40 HP each, bat and skeleton hit for 20, skull fire for 30",
		bat.max_hp(1) == 40.0 and skeleton.max_hp(1) == 40.0 and skull.max_hp(1) == 40.0
		and bat.damage(1) == 20.0 and skeleton.damage(1) == 20.0 and skull.damage(1) == 30.0)
	_check("stats grow per level: +20 HP, +10 damage", bat.max_hp(3) == 80.0 and skull.damage(3) == 50.0)
	_check("only the bat flies", bat.flies and not skeleton.flies and not skull.flies)
	await _frames(1)


## One player against one enemy on an empty floor.
func _duel_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(276, 200)
	arena.add_child(player)
	var enemy: Enemy = SKELETON.instantiate()
	enemy.position = Vector2(300, 200)
	arena.add_child(enemy)                       # no target: it stands still
	await _frames(40)
	_check("an enemy with no target stands still", enemy.position == Vector2(300, 200), str(enemy.position))
	_check("spawned enemy has its level's HP", enemy.health.hp == 40.0, str(enemy.health.hp))

	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")
	enemy.position = player.position + Vector2(24, 0)
	await _frames(2)
	var before := enemy.position
	Input.action_press("slash")
	await _frames(3)
	Input.action_release("slash")
	await _frames(3)
	_check("a slash takes 10 HP off the enemy", enemy.health.hp == 30.0, "hp %.0f" % enemy.health.hp)
	_check("the enemy flashes white when hit", float(enemy._flash.get_shader_parameter("amount")) > 0.3,
		str(enemy._flash.get_shader_parameter("amount")))
	await _frames(20)
	_check("the hit knocks the enemy away from the player", enemy.position.x > before.x + 4.0,
		"moved %.1f px" % (enemy.position.x - before.x))
	_check("the flash fades out again", float(enemy._flash.get_shader_parameter("amount")) < 0.01)

	# the enemy attacks: wind-up first, then damage, then a 2 s pause
	await _frames(40)                            # let the player's slash finish
	enemy.position = player.position + Vector2(20, 0)
	enemy.target = player
	await _frames(4)
	_check("an enemy in reach winds up instead of hitting at once",
		enemy.state == Enemy.State.WINDING_UP and player.health.hp == 100.0, "state %d" % enemy.state)
	await _frames(30)
	_check("the attack lands for 20 after the wind-up", player.health.hp == 80.0, "hp %.0f" % player.health.hp)
	await _frames(90)
	_check("no second hit inside the 2 s cooldown", player.health.hp == 80.0, "hp %.0f" % player.health.hp)
	await _frames(60)
	_check("the next attack comes after the cooldown", player.health.hp == 60.0, "hp %.0f" % player.health.hp)

	# stepping away during the wind-up avoids the hit
	var bat: Enemy = BAT.instantiate()
	bat.position = Vector2(100, 100)
	arena.add_child(bat)
	enemy.target = null
	enemy.position = Vector2(500, 300)
	player.position = Vector2(100, 120)
	await _frames(40)
	bat.target = player
	for i in 120:
		await _frames(1)
		if bat.state == Enemy.State.WINDING_UP:
			break
	var was_winding := bat.state == Enemy.State.WINDING_UP
	player.position = Vector2(300, 120)
	await _frames(40)
	_check("stepping away during the wind-up avoids the hit", was_winding and player.health.hp == 60.0,
		"winding %s, hp %.0f" % [was_winding, player.health.hp])
	var gap := bat.position.distance_to(player.position)
	await _frames(60)
	_check("a bat flies straight at the player", bat.position.distance_to(player.position) < gap - 40.0 or gap < 30.0,
		"%.0f -> %.0f px" % [gap, bat.position.distance_to(player.position)])

	# death: XP, signal, fade, freed
	var deaths: Array[Enemy] = []
	Events.enemy_died.connect(func(e: Enemy) -> void: deaths.append(e))
	enemy.hurtbox.take_hit(999.0, player.global_position, 100.0)
	await _frames(2)
	_check("a kill gives the enemy's XP (skeleton: 20)", Run.xp == 20, "xp %d" % Run.xp)
	_check("death is announced once", deaths == [enemy])
	enemy.hurtbox.take_hit(999.0, player.global_position, 100.0)
	_check("a dead enemy cannot die twice", Run.xp == 20 and deaths.size() == 1)
	await _frames(40)
	_check("the dead enemy fades out and is removed", not is_instance_valid(enemy))
	arena.queue_free()
	await _frames(2)


func _combat_room(game: Node2D) -> Room:
	# the combat room with the most spawn points: the hardest case
	var best: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		var room: Room = game.dungeon.rooms[cell]
		if room.data["type"] == "combat" and (best == null or room._enemy_points.size() > best._enemy_points.size()):
			best = room
	return best


## What the enemies in a room cost: a group shares one cost, an elite costs double.
func _spent(room: Room) -> float:
	var total := 0.0
	for e: Enemy in room.enemies:
		total += e.stats.threat / e.stats.group_size * (Room.ELITE_COST if e.elite else 1.0)
	return total


func _describe(room: Room) -> Array:
	var out := []
	for e: Enemy in room.enemies:
		out.append([e.stats.display_name, e.position])
	return out


func _room_checks() -> void:
	OS.set_environment("RUN_SEED", "12")
	Events.room_cleared.connect(func(room: Room) -> void: _cleared.append(room.cell))
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(3)
	var player: Player = game.player
	player.hurtbox.invulnerable = true
	var start: Room = game.dungeon.rooms[Vector2i.ZERO]
	_check("the start room has no enemies and is clear at once",
		start.enemies.is_empty() and start.state == Room.State.CLEARED and _cleared == [Vector2i.ZERO])

	var room := _combat_room(game)
	var entry := room.global_position + room._free_spot(Vector2(320, 200))
	player.global_position = entry
	await _frames(4)
	var count := room.enemies.size()
	_check("a floor 1 fight spends its threat budget of 4 to 5.5",
		count >= 2 and count <= 8 and room.threat_budget >= 4.0 and room.threat_budget <= 5.5
		and _spent(room) <= room.threat_budget + 0.01 and _spent(room) >= room.threat_budget - 1.0,
		"%d enemies for %.1f of %.1f threat" % [count, _spent(room), room.threat_budget])
	var locked := true
	for d: Door in room.doors.get_children():
		if room.data["mask"] & d.bit and d.mode != Door.Mode.LOCKED:
			locked = false
	_check("the doors lock while enemies live", locked and room.state == Room.State.ACTIVE)

	var placed_ok := true
	var far_ok := true
	for e: Enemy in room.enemies:
		if not Room.FLOOR_RECT.grow(1.0).has_point(e.position):
			placed_ok = false
		if not e.stats.flies and room.astar.is_point_solid(room.to_grid(e.global_position)):
			placed_ok = false
		if e.global_position.distance_to(entry) < 60.0:
			far_ok = false
	_check("enemies appear on free floor", placed_ok)
	_check("no enemy appears on top of the player", far_ok)
	var spawned := _describe(room)

	# everyone reaches the player, walkers included, without getting stuck on furniture
	var worst := 0.0
	var slowest := ""
	for i in 16:
		await _frames(30)
		worst = 0.0
		for e: Enemy in room.enemies:
			var dist := e.global_position.distance_to(player.global_position)
			if dist > worst:
				worst = dist
				slowest = e.stats.display_name
		if worst < 45.0 and i >= 3:
			break
	_check("every enemy reaches the player around the furniture", worst < 45.0, "farthest: %s at %.0f px" % [slowest, worst])
	var stacked := false
	for a: Enemy in room.enemies:
		for b: Enemy in room.enemies:
			if a != b and a.global_position.distance_to(b.global_position) < 3.0:
				stacked = true
	_check("enemies do not stack on one spot", not stacked)

	# kill all but one: doors stay shut. Kill the last: they open.
	var level_before := Run.level
	var xp_before := Run.xp
	var all: Array[Enemy] = room.enemies.duplicate()
	for i in all.size() - 1:
		all[i].hurtbox.take_hit(999.0, player.global_position, 0.0)
	await _frames(2)
	_check("doors stay locked while one enemy is left", room.state == Room.State.ACTIVE and room.enemies.size() == 1)
	all[-1].hurtbox.take_hit(999.0, player.global_position, 0.0)
	await _frames(2)
	var open := true
	for d: Door in room.doors.get_children():
		if room.data["mask"] & d.bit and not d.is_passable():
			open = false
	_check("killing the last enemy clears the room and opens the doors",
		open and room.state == Room.State.CLEARED and _cleared.has(room.cell))
	_check("the kills paid XP", Run.level > level_before or Run.xp > xp_before, "level %d, xp %d" % [Run.level, Run.xp])
	await _frames(40)
	var leftover := 0
	for child in room.sorted.get_children():
		if child is Enemy:
			leftover += 1
	_check("dead enemies are removed from the room", leftover == 0)

	# loot: force a drop, then walk onto it
	var rich: EnemyStats = (load("res://actors/enemies/bat.tres") as EnemyStats).duplicate()
	rich.coin_chance = 1.0
	rich.health_potion_chance = 1.0
	for child in room.sorted.get_children():
		if child is Pickup:
			child.free()                          # whatever the real kills dropped
	Run.coins = 0
	Run.health_potions = 0
	player.global_position = room.global_position + Vector2(40, 80)
	var spot := room._free_spot(Vector2(320, 200))
	room._drop_loot(spot, rich)
	var pickups := 0
	for child in room.sorted.get_children():
		if child is Pickup:
			pickups += 1
	_check("loot appears where the enemy died", pickups == 2, "%d pickups" % pickups)
	await _frames(30)
	_check("loot waits until the player touches it", Run.coins == 0)
	player.global_position = room.global_position + spot
	await _frames(4)
	player.global_position = room.global_position + spot + Vector2(-10, 4)
	await _frames(4)
	_check("walking over loot collects it", Run.coins >= 1 and Run.coins <= 3 and Run.health_potions == 1,
		"%d coins, %d health potions" % [Run.coins, Run.health_potions])

	# coming back later: no new fight
	player.global_position = start.global_position + Vector2(320, 200)
	await _frames(4)
	player.global_position = entry
	await _frames(4)
	_check("a cleared room stays cleared", room.enemies.is_empty() and room.state == Room.State.CLEARED)

	# the same seed gives the same fight
	game.free()
	await _frames(2)
	var again: Node2D = load("res://game.tscn").instantiate()
	add_child(again)
	await _frames(3)
	again.player.hurtbox.invulnerable = true
	var same_room: Room = again.dungeon.rooms[room.cell] if is_instance_valid(room) else _combat_room(again)
	again.player.global_position = entry
	await _frames(4)
	_check("the same seed spawns the same enemies in the same places", _describe(same_room) == spawned,
		"%s" % [_describe(same_room).size()])

	# deeper floors bring more
	Run.floor_num = 5
	again.start_floor()
	await _frames(3)
	var deep := _combat_room(again)
	again.player.global_position = deep.global_position + deep._free_spot(Vector2(320, 200))
	await _frames(4)
	var deep_spent := _spent(deep)
	var hp_ok := true
	for e: Enemy in deep.enemies:
		if e.health.max_hp != e.stats.max_hp(5) * (Enemy.ELITE_HP if e.elite else 1.0):
			hp_ok = false
	_check("floor 5 fights spend a bigger threat budget on level 5 enemies",
		deep.threat_budget >= 10.0 and deep_spent <= deep.threat_budget + 0.01 and deep_spent >= deep.threat_budget - 2.0 and hp_ok,
		"%d enemies for %.1f of %.1f threat" % [deep.enemies.size(), deep_spent, deep.threat_budget])
	await _frames(60)
	# cost of the whole group thinking and moving, measured by running their frame 200 extra times
	var began := Time.get_ticks_usec()
	for i in 200:
		for e: Enemy in deep.enemies:
			e._physics_process(1.0 / 60.0)
	var per_frame_ms := (Time.get_ticks_usec() - began) / 200.0 / 1000.0
	_check("a floor 5 fight costs a small part of a 16.7 ms frame", per_frame_ms < 2.0,
		"%.3f ms per frame for %d enemies" % [per_frame_ms, deep.enemies.size()])
	again.free()
