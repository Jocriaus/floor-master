extends Node
## Automated check of Phase 11: five bosses, one per floor.
## Run: godot --headless --fixed-fps 60 --path . res://tests/phase11_check.tscn
## (--fixed-fps lets it run faster than real time; the fights add up to minutes)

const EXPECTED := {
	1: ["Bone Warden", 180.0, "res://actors/enemies/bone_warden.gd"],
	2: ["Night Mother", 240.0, "res://actors/enemies/night_mother.gd"],
	3: ["Golem", 340.0, "res://actors/enemies/golem.gd"],
	4: ["Ember Skull", 380.0, "res://actors/enemies/ember_skull.gd"],
	5: ["The Floor Master", 520.0, "res://actors/enemies/floor_master.gd"],
}

var _failures := 0
var game: Node2D
var player: Player
var room: Room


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


func _shots(look := -1) -> int:
	var n := 0
	for child in room.sorted.get_children():
		if child is Projectile and not child.is_queued_for_deletion() and (look < 0 or child.look == look):
			n += 1
	return n


func _clear_shots() -> void:
	for child in room.sorted.get_children():
		if child is Projectile:
			child.free()


func _helpers(boss: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = room.enemies.duplicate()
	out.erase(boss)
	return out


func _patches() -> Array[FirePatch]:
	var out: Array[FirePatch] = []
	for child in room.floor_layer.get_children():
		if child is FirePatch and not child.is_queued_for_deletion():
			out.append(child)
	return out


## Starts the given floor and walks into its boss room. Returns the boss.
func _enter_boss_room(floor_num: int) -> Boss:
	Run.floor_num = floor_num
	Run._offered.clear()                     # this check visits more floors than a run has relics for
	game.start_floor()
	await _frames(4)
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "boss":
			room = game.dungeon.rooms[cell]
	player.health.set_max(100000.0, true)
	player.status.clear()
	player.global_position = room.global_position + Vector2(80, 300)
	await _frames(5)
	return room._boss as Boss


## Kills the boss and whoever it called; checks the room opens with stairs and a relic.
func _finish(boss: Enemy, name: String) -> void:
	boss.hurtbox.take_hit(999999.0, player.global_position)
	await _frames(3)
	for e: Enemy in room.enemies.duplicate():
		e.hurtbox.take_hit(999999.0, player.global_position)
	await _frames(5)
	var relic := false
	var stairs := false
	for child in room.sorted.get_children():
		if child is RelicPickup:
			relic = true
	for child in room.floor_layer.get_children():
		if child is Stairs:
			stairs = true
	_check("%s: beating it clears the room and leaves stairs and a relic" % name,
		room.state == Room.State.CLEARED and relic and stairs and not game.get_node("HUD/Hud").boss_bar.visible)


func _run() -> void:
	OS.set_environment("RUN_SEED", "12")
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	_check("the game has five bosses that come round in turn, and one more for the last floor", game.dungeon.bosses.size() == 5 and game.dungeon.final_boss != null)

	# who waits where
	for floor_num: int in EXPECTED:
		var boss := await _enter_boss_room(floor_num) if floor_num != 3 else null
		if floor_num == 3:                               # the Golem is not a Boss-script boss
			await _enter_boss_room(3)
		var found: Enemy = room._boss
		var want: Array = EXPECTED[floor_num]
		_check("floor %d: %s with %d HP" % [floor_num, want[0], want[1]],
			found != null and found.stats.display_name == want[0] and found.health.max_hp == want[1]
			and found.get_script().resource_path == want[2] and hud.boss_name.text == want[0] and room.enemies.size() == 1,
			"%s, %.0f HP" % [found.stats.display_name, found.health.max_hp] if found else "no boss")
		if boss:
			_check("floor %d: it cannot be shoved or interrupted" % floor_num,
				found.stats.knockback_taken == 0.0 and not found.stats.stun_on_hit)

	await _bone_warden()
	await _night_mother()
	await _ember_skull()
	await _floor_master()
	game.free()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _bone_warden() -> void:
	var boss: BoneWarden = await _enter_boss_room(1)
	await _frames(80)
	boss._move_in = 0.0
	var waited := await _until(func() -> bool: return _shots() > 0, 200)
	_check("Bone Warden: from afar it throws a fan of three bones", waited >= 0 and _shots(Projectile.Look.BONE) == 3, "%d bones" % _shots())
	var hp := player.health.hp
	await _until(func() -> bool: return player.health.hp < hp, 200)
	_check("Bone Warden: a bone hits for half its melee damage", is_equal_approx(hp - player.health.hp, 12.5), "%.1f" % (hp - player.health.hp))
	_clear_shots()

	# up close it swings instead
	boss._move_in = 99.0
	await _frames(45)                                # let the mercy time from the bone run out
	player.global_position = boss.global_position + Vector2(30, 0)
	hp = player.health.hp
	await _until(func() -> bool: return boss.state == Enemy.State.WINDING_UP, 200)
	_check("Bone Warden: up close it winds up a swing", boss.state == Enemy.State.WINDING_UP and _shots() == 0)
	await _until(func() -> bool: return player.health.hp < hp, 120)
	_check("Bone Warden: the swing hits for 25", is_equal_approx(hp - player.health.hp, 25.0), "%.1f" % (hp - player.health.hp))

	# rage
	player.global_position = room.global_position + Vector2(80, 300)
	boss.hurtbox.take_hit(100.0, Vector2.ZERO)
	await _frames(3)
	_check("Bone Warden: at half health it rages and two skeletons join", boss.raging and _helpers(boss).size() == 2
		and _helpers(boss)[0].stats.display_name == "Skeleton")
	_clear_shots()
	var biggest := 0
	boss._move_in = 0.0
	for i in 900:
		await _frames(1)
		biggest = maxi(biggest, _shots())
		if biggest >= 10:
			break
	_check("Bone Warden: raging, it adds a ring of ten bones", biggest >= 10, "most bones at once: %d" % biggest)
	# it comes for a player in the far corner on foot
	_clear_shots()
	player.global_position = room.global_position + Vector2(590, 100)
	var reached := await _until(func() -> bool: return boss._in_reach != null, 1800)
	_check("Bone Warden: it walks down a player hiding in a corner", reached >= 0)
	await _finish(boss, "Bone Warden")


func _night_mother() -> void:
	var boss: NightMother = await _enter_boss_room(2)
	await _frames(80)
	_check("Night Mother: she flies", boss.stats.flies and boss.collision_mask == 0)
	# first special: brood (she alternates, brood first while the room is empty of bats)
	boss._move_in = 0.0
	var waited := await _until(func() -> bool: return _helpers(boss).size() >= 3, 300)
	_check("Night Mother: she calls three small bats", waited >= 0 and _helpers(boss).size() == 3
		and _helpers(boss)[0].stats.display_name == "Bat Swarm", "%d helpers" % _helpers(boss).size())
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 200)

	player.global_position = room.global_position + Vector2(80, 300)
	boss.global_position = room.global_position + Vector2(540, 120)
	boss._move_in = 0.0
	await _until(func() -> bool: return boss._step == Boss.Step.WINDUP and boss._telegraph == Boss.Telegraph.LANE, 200)
	var from := boss.global_position
	_check("Night Mother: she marks a lane before a swoop", boss._step == Boss.Step.WINDUP and boss._lane_length > 200.0)
	await _frames(20)
	_check("Night Mother: she holds still while the lane shows", boss.global_position == from)
	await _until(func() -> bool: return boss._step == Boss.Step.CHARGING, 100)
	await _until(func() -> bool: return boss._step != Boss.Step.CHARGING, 100)
	var swooped := boss.global_position.distance_to(from)
	_check("Night Mother: the swoop crosses the room fast", swooped > 180.0, "%.0f px" % swooped)
	_check("Night Mother: she stays inside the walls", Room.FLOOR_RECT.grow(1.0).has_point(boss.position))

	# brood limit
	for i in 3:
		room.spawn_enemy(EnemyPools.BAT_SWARM, Vector2(300 + i * 20, 200))
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 300)
	var before := room.enemies.size()
	boss._flip = false                                   # the next alternate would be the brood
	boss._move_in = 0.0
	await _until(func() -> bool: return boss._step == Boss.Step.WINDUP, 100)
	_check("Night Mother: with the room full of bats she swoops instead of calling more",
		boss._move == &"swoop" and room.enemies.size() == before, "%d enemies, move %s" % [room.enemies.size(), boss._move])
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 300)

	# rage: two swoops back to back
	boss.hurtbox.take_hit(130.0, Vector2.ZERO)
	await _frames(3)
	_check("Night Mother: she rages at half health", boss.raging)
	var swoops := 0
	var was_charging := false
	boss._move_in = 0.0
	boss._flip = true
	for i in 400:
		await _frames(1)
		var charging := boss._step == Boss.Step.CHARGING
		if charging and not was_charging:
			swoops += 1
		was_charging = charging
		if boss.state == Enemy.State.CHASING and swoops > 0:
			break
	_check("Night Mother: raging, a swoop is followed at once by a second", swoops == 2, "%d swoops in one move" % swoops)
	await _finish(boss, "Night Mother")


func _ember_skull() -> void:
	var boss: EmberSkull = await _enter_boss_room(4)
	await _frames(80)
	boss._move_in = 0.0                                  # alternates: ring first
	var waited := await _until(func() -> bool: return _shots() > 0, 200)
	_check("Ember Skull: a ring of ten fireballs", waited >= 0 and _shots(Projectile.Look.FIRE) == 10, "%d fireballs" % _shots())
	player.global_position = room.global_position + Vector2(80, 300)
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 200)
	_clear_shots()

	boss._move_in = 0.0                                  # then: ignite
	await _until(func() -> bool: return _patches().size() > 0, 200)
	var patches := _patches()
	var under: FirePatch = null
	for patch in patches:
		if patch.global_position.distance_to(player.global_position) < 2.0:
			under = patch
	_check("Ember Skull: it lights three patches of floor, one under the player", patches.size() == 3 and under != null, "%d patches" % patches.size())
	var hp := player.health.hp
	await _frames(20)
	_check("Ember Skull: a patch only warns at first", player.health.hp == hp and not under.is_burning())
	boss._move_in = 99.0
	boss.global_position = room.global_position + Vector2(560, 100)      # keep its own attacks out of this
	await _frames(40)
	_check("Ember Skull: then it burns whoever stands in it", player.health.hp < hp and player.status.has(Status.Kind.BURN),
		"lost %.1f" % (hp - player.health.hp))
	player.global_position = room.global_position + Vector2(300, 320)
	player.status.clear()
	await _frames(300)
	_check("Ember Skull: the fire dies down after a few seconds", _patches().is_empty())

	# its touch burns too
	hp = player.health.hp
	player.status.clear()
	player.global_position = boss.global_position + Vector2(20, 0)
	boss._cooldown = 0.0
	await _until(func() -> bool: return player.health.hp < hp, 200)
	_check("Ember Skull: its touch burns", player.status.has(Status.Kind.BURN) and hp - player.health.hp >= 55.0, "lost %.1f" % (hp - player.health.hp))

	player.global_position = room.global_position + Vector2(80, 300)
	boss.hurtbox.take_hit(200.0, Vector2.ZERO)
	await _frames(3)
	_check("Ember Skull: raging, two ember bats join", boss.raging and _helpers(boss).size() == 2 and _helpers(boss)[0].stats.display_name == "Ember Bat")
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 300)
	_clear_shots()
	boss._flip = false
	boss._move_in = 0.0
	var most := 0
	for i in 200:
		await _frames(1)
		most = maxi(most, _shots(Projectile.Look.FIRE))
	_check("Ember Skull: raging, each ring is followed by a second through its gaps", most >= 18, "most fireballs at once: %d" % most)
	_clear_shots()
	boss._move_in = 0.0
	await _until(func() -> bool: return _patches().size() > 0, 300)
	_check("Ember Skull: raging, five patches burn", _patches().size() == 5, "%d" % _patches().size())
	await _finish(boss, "Ember Skull")


func _floor_master() -> void:
	var boss: FloorMaster = await _enter_boss_room(5)
	await _frames(80)
	_check("The Floor Master: quick on its feet", boss.stats.speed >= 90.0 and not boss.stats.flies)
	# first: dash-strike
	boss.global_position = room.global_position + Vector2(540, 120)
	boss._move_in = 0.0
	await _until(func() -> bool: return boss._step == Boss.Step.WINDUP, 100)
	_check("The Floor Master: opens with a dash down a marked lane", boss._move == &"dash_strike" and boss._telegraph == Boss.Telegraph.LANE)
	var from := boss.global_position
	await _until(func() -> bool: return boss._step == Boss.Step.CHARGING, 100)
	await _until(func() -> bool: return boss._step != Boss.Step.CHARGING, 100)
	_check("The Floor Master: the dash is long and fast", boss.global_position.distance_to(from) > 140.0,
		"%.0f px" % boss.global_position.distance_to(from))
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 200)

	# second: a fan of five blades
	player.global_position = room.global_position + Vector2(80, 300)
	boss.global_position = room.global_position + Vector2(540, 120)
	_clear_shots()
	boss._move_in = 0.0
	await _until(func() -> bool: return _shots() > 0, 200)
	_check("The Floor Master: then a fan of five blades", _shots(Projectile.Look.BLADE) == 5, "%d blades" % _shots())
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 200)
	_clear_shots()

	# third: a ring of twelve
	boss.global_position = room.global_position + Vector2(540, 120)
	boss._move_in = 0.0
	await _until(func() -> bool: return _shots() > 0, 200)
	_check("The Floor Master: then a ring of twelve", _shots(Projectile.Look.BLADE) == 12, "%d blades" % _shots())
	await _until(func() -> bool: return boss.state == Enemy.State.CHASING, 200)
	_clear_shots()

	# guards
	boss._move_in = 99.0
	boss.hurtbox.take_hit(boss.health.max_hp * 0.3, Vector2.ZERO)
	_check("The Floor Master: no guards above two thirds of its health", _helpers(boss).is_empty())
	boss.hurtbox.take_hit(boss.health.max_hp * 0.05, Vector2.ZERO)
	await _frames(3)
	var guards := _helpers(boss)
	_check("The Floor Master: at two thirds, two elite guards arrive", guards.size() == 2 and guards[0].elite and guards[1].elite and not boss.raging)
	boss.hurtbox.take_hit(boss.health.max_hp * 0.2, Vector2.ZERO)
	await _frames(3)
	_check("The Floor Master: at half it rages, without more helpers", boss.raging and _helpers(boss).size() == 2)
	boss.hurtbox.take_hit(boss.health.max_hp * 0.15, Vector2.ZERO)
	await _frames(3)
	_check("The Floor Master: at one third, two more guards", _helpers(boss).size() == 4)
	boss.hurtbox.take_hit(1.0, Vector2.ZERO)
	await _frames(3)
	_check("The Floor Master: each call happens only once", _helpers(boss).size() == 4)
	for e in _helpers(boss):
		e.hurtbox.take_hit(999999.0, Vector2.ZERO)
	await _frames(3)

	# rage: three dashes in a row
	player.global_position = room.global_position + Vector2(80, 300)
	boss.global_position = room.global_position + Vector2(540, 120)
	boss._next_move = 0
	boss._move_in = 0.0
	var dashes := 0
	var was_charging := false
	for i in 500:
		await _frames(1)
		var charging := boss._step == Boss.Step.CHARGING
		if charging and not was_charging:
			dashes += 1
		was_charging = charging
		if boss.state == Enemy.State.CHASING and dashes > 0:
			break
	_check("The Floor Master: raging, it dashes three times in a row", dashes == 3, "%d dashes" % dashes)

	# it never loses the player
	player.global_position = room.global_position + Vector2(590, 310)
	boss._move_in = 99.0
	var reached := await _until(func() -> bool: return boss._in_reach != null, 900)
	_check("The Floor Master: it runs the player down", reached >= 0)

	# the last boss ends the game
	var won := [false]
	Events.run_won.connect(func() -> void: won[0] = true)
	await _finish(boss, "The Floor Master")
	await _frames(70)
	for child in room.floor_layer.get_children():
		if child is Stairs:
			player.global_position = child.global_position + Vector2(40, 0)
			await _frames(4)
			player.global_position = child.global_position
	await _frames(120)
	_check("beating The Floor Master is no longer the end: the stairs lead to floor 6", not won[0] and not game.result_screen.visible
		and Run.floor_num == 6, "floor %d" % Run.floor_num)
