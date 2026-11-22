extends Node
## Automated check of boss ranks: each time a boss comes round it knows one
## more move, every learned move does what it says, and the Golem learns too.
## Run: godot --headless --fixed-fps 60 --path . res://tests/rank_check.tscn

const PROJECTILE := preload("res://actors/enemies/projectile.gd")
const FIRE := preload("res://objects/fire_patch.gd")
const HUD_SCRIPT := preload("res://ui/hud.gd")
const BOSS_SCENES := ["bone_warden", "night_mother", "ember_skull", "floor_master", "demon_king"]

var _failures := 0
var _game: Node2D


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _count(under: Node, kind: Script) -> int:
	var total := 1 if under.get_script() == kind and not under.is_queued_for_deletion() else 0
	for child in under.get_children():
		total += _count(child, kind)
	return total


func _clear(under: Node, kind: Script) -> void:
	for child in under.get_children():
		_clear(child, kind)
	if under.get_script() == kind:
		under.queue_free()


## Builds the given floor, walks into its boss room and gives back the boss, awake.
func _boss_of(floor_num: int) -> Enemy:
	Run.floor_num = floor_num
	_game.start_floor()
	await _frames(3)
	for cell: Vector2i in _game.dungeon.rooms:
		if _game.layout[cell]["type"] == "boss":
			var room: Room = _game.dungeon.rooms[cell]
			_game.player.global_position = room.global_position + Vector2(140, 300)
			await _frames(6)
			var boss := room._boss
			for i in 200:
				if boss.state == Enemy.State.CHASING:
					break
				await _frames(1)
			return boss
	return null


func _run() -> void:
	Save.run_path = "user://check_rank_run.cfg"
	Save.history_path = "user://check_rank_history.cfg"
	Save.records_path = "user://check_rank_records.cfg"
	_tables()
	Run.next_seed = 21
	Run.continuing = false
	_game = load("res://game.tscn").instantiate()
	add_child(_game)
	await _frames(5)
	_game.player.hurtbox.invulnerable = true
	await _ranks_on_the_way_down()
	await _every_skill()
	await _taking_turns()
	await _the_golem()
	_game.queue_free()
	await _frames(3)
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _tables() -> void:
	var known_ok := true
	var no_repeats := true
	var enough := true
	for name: String in BOSS_SCENES:
		var boss: Boss = load("res://actors/enemies/%s.tscn" % name).instantiate()
		var seen := {}
		for skill in boss.learns:
			if not Boss.SKILLS.has(skill):
				known_ok = false
				print("      %s learns an unknown move: %s" % [name, skill])
			if seen.has(skill):
				no_repeats = false
			seen[skill] = true
		if boss.learns.size() < 4:
			enough = false
		if boss.learns.has(&"reinforce") and boss.summons == null and name != "floor_master":
			known_ok = false
			print("      %s is to call helpers but has none" % name)
		boss.free()
	_check("every move a boss learns is one of the shared skills", known_ok)
	_check("no boss learns the same move twice", no_repeats)
	_check("every boss has at least four moves to learn", enough)
	_check("ranks read as Roman numerals", HUD_SCRIPT.roman(2) == "II" and HUD_SCRIPT.roman(4) == "IV" and HUD_SCRIPT.roman(9) == "IX" and HUD_SCRIPT.roman(14) == "XIV")


func _ranks_on_the_way_down() -> void:
	var hud: Control = _game.get_node("HUD/Hud")
	var warden := await _boss_of(1) as Boss
	_check("on floor 1 the Bone Warden is as he always was: rank 0, nothing learned, plain name", warden.rank == 0
		and warden.known_skills().is_empty() and hud.boss_name.text == "Bone Warden", hud.boss_name.text)
	warden = await _boss_of(6) as Boss
	_check("on floor 6 he comes round again: rank 1, one move learned, and a number to his name", warden.rank == 1
		and warden.known_skills() == [&"aimed_burst"] and hud.boss_name.text == "Bone Warden  II", hud.boss_name.text)
	warden = await _boss_of(11) as Boss
	_check("on floor 11 he knows two, in the order of his list", warden.rank == 2 and warden.known_skills() == [&"aimed_burst", &"lunge"])
	var cooldown_at_2 := 1.0 - warden.cooldown_per_rank * warden.rank
	warden = await _boss_of(46) as Boss
	_check("on floor 46 he knows all seven", warden.rank == 9 and warden.known_skills().size() == 7 and hud.boss_name.text == "Bone Warden  X")
	_check("each rank shortens the wait between his moves", is_equal_approx(cooldown_at_2, 0.92)
		and is_equal_approx(maxf(1.0 - warden.cooldown_per_rank * warden.rank, 0.6), 0.64))
	var mother := await _boss_of(7) as Boss
	_check("the Night Mother of floor 7 has learned her first", mother.stats.display_name == "Night Mother" and mother.known_skills() == [&"nova"])
	var king := await _boss_of(50) as Boss
	_check("the Demon King of floor 50 has learned nothing yet", king is DemonKing and king.rank == 9 and king.known_skills().is_empty())
	king.rank = 10
	_check("below floor 50 he starts to", king.known_skills() == [&"blink"])


## Starts one learned move on a boss and reports what it did.
func _try(boss: Boss, skill: StringName) -> Dictionary:
	_clear(_game, PROJECTILE)
	_clear(_game, FIRE)
	await _frames(2)
	var room := boss.room
	_game.player.global_position = room.global_position + Vector2(140, 300)
	boss.global_position = room.global_position + Vector2(480, 150)
	boss.state = Enemy.State.CHASING
	boss._step = Boss.Step.NONE
	var how: Dictionary = Boss.SKILLS[skill]
	var enemies_before := room.enemies.size()
	var side_before := signf(boss.global_position.x - _game.player.global_position.x)
	boss._begin(skill, 0.05, how["telegraph"], Boss.LUNGE_SPEED * Boss.LUNGE_TIME)
	var result := {"shots": 0, "charged": false, "patches": 0}
	for i in 150:
		await _frames(1)
		result["shots"] = maxi(result["shots"], _count(_game, PROJECTILE))
		result["patches"] = maxi(result["patches"], _count(_game, FIRE))
		result["charged"] = result["charged"] or boss._step == Boss.Step.CHARGING
		if i > 100 and boss.state == Enemy.State.CHASING:
			break
	result["helpers"] = room.enemies.size() - enemies_before
	result["crossed"] = signf(boss.global_position.x - _game.player.global_position.x) != side_before
	boss._move_in = 99.0
	return result


func _every_skill() -> void:
	var warden := await _boss_of(46) as Boss
	warden._move_in = 99.0
	var did := await _try(warden, &"aimed_burst")
	_check("aimed burst: several shots at the player", did["shots"] >= 3, "%d shots" % did["shots"])
	did = await _try(warden, &"cross")
	_check("cross: a plus and an X of four shots each", did["shots"] >= 8, "%d shots" % did["shots"])
	did = await _try(warden, &"spiral")
	_check("spiral: a long turning string of shots", did["shots"] >= 12, "%d shots" % did["shots"])
	did = await _try(warden, &"nova")
	_check("nova: two rings at once", did["shots"] >= 14, "%d shots" % did["shots"])
	did = await _try(warden, &"lunge")
	_check("lunge: a run down the lane, no shots", did["charged"] and did["shots"] == 0)
	did = await _try(warden, &"blink")
	_check("blink: he is suddenly on the player's other side, inside the room", did["crossed"]
		and warden.room.keep_inside(warden.global_position) == warden.global_position)
	did = await _try(warden, &"reinforce")
	_check("reinforce: helpers arrive, elite at this rank", did["helpers"] >= 1 and warden.room.enemies[-1].elite, "%d" % did["helpers"])
	var master := await _boss_of(45) as Boss
	master._move_in = 99.0
	did = await _try(master, &"scorch")
	_check("scorch: patches of burning floor round the player", did["patches"] >= 3, "%d patches" % did["patches"])
	var low := await _boss_of(6) as Boss
	low._move_in = 99.0
	var few: int = (await _try(low, &"nova"))["shots"]
	var high := await _boss_of(46) as Boss
	high._move_in = 99.0
	var many: int = (await _try(high, &"nova"))["shots"]
	_check("a learned move has more shots at a higher rank", many > few, "%d against %d" % [many, few])


func _taking_turns() -> void:
	var warden := await _boss_of(6) as Boss
	var used := {}
	for i in 6:
		warden.global_position = warden.room.global_position + Vector2(480, 150)
		_game.player.global_position = warden.room.global_position + Vector2(140, 300)
		warden.state = Enemy.State.CHASING
		warden._step = Boss.Step.NONE
		warden._move_in = 0.0
		for frame in 30:
			await _frames(1)
			if warden.state == Enemy.State.SPECIAL:
				used[warden._move] = int(used.get(warden._move, 0)) + 1
				break
		for frame in 200:
			await _frames(1)
			if warden.state == Enemy.State.CHASING:
				break
	_check("a ranked boss takes turns between its own moves and what it has learned", used.has(&"aimed_burst") and used.has(&"volley")
		and absi(int(used[&"aimed_burst"]) - int(used[&"volley"])) <= 1, str(used))


func _the_golem() -> void:
	var golem := await _boss_of(3) as Golem
	golem._charge_in = 99.0
	_clear(_game, PROJECTILE)
	await _frames(2)
	golem._strike()
	await _frames(2)
	_check("on floor 3 the Golem's slam throws no rocks", golem.rank == 0 and _count(_game, PROJECTILE) == 0)

	golem = await _boss_of(8) as Golem
	golem._charge_in = 99.0
	_clear(_game, PROJECTILE)
	await _frames(2)
	golem._strike()
	await _frames(2)
	_check("on floor 8 it does: a ring of rocks", golem.rank == 1 and _count(_game, PROJECTILE) >= 9, "%d rocks" % _count(_game, PROJECTILE))

	golem = await _boss_of(13) as Golem
	var charges := await _charges_in_a_row(golem)
	_check("on floor 13 it charges twice in a row", golem.rank == 2 and charges == 2, "%d" % charges)

	golem = await _boss_of(18) as Golem
	golem._charge_in = 99.0
	_clear(_game, PROJECTILE)
	golem.global_position = golem.room.global_position + Vector2(480, 150)
	_game.player.global_position = golem.room.global_position + Vector2(140, 300)
	golem._throw_in = 0.05
	await _frames(12)
	_check("on floor 18 it throws rocks at a player who keeps away", golem.rank == 3 and _count(_game, PROJECTILE) >= 3,
		"%d rocks" % _count(_game, PROJECTILE))

	golem = await _boss_of(23) as Golem
	golem._charge_in = 99.0
	var before := golem.room.enemies.size()
	golem.hurtbox.take_hit(golem.health.max_hp * 0.6, _game.player.global_position)
	await _frames(4)
	var names := {}
	for enemy in golem.room.enemies:
		names[enemy.stats.display_name] = true
	_check("on floor 23 its rage brings golemlings as well as bats", golem.rank == 4 and golem.raging
		and golem.room.enemies.size() - before == 4 and names.size() >= 3, "%d helpers: %s" % [golem.room.enemies.size() - before, names.keys()])

	golem = await _boss_of(28) as Golem
	charges = await _charges_in_a_row(golem)
	_check("on floor 28 it charges three times in a row", golem.rank == 5 and charges == 3, "%d" % charges)


func _charges_in_a_row(golem: Golem) -> int:
	golem.global_position = golem.room.global_position + Vector2(500, 120)
	_game.player.global_position = golem.room.global_position + Vector2(120, 300)
	golem.state = Enemy.State.CHASING
	golem._charge_in = 0.0
	var charges := 0
	var was_charging := false
	for i in 900:
		await _frames(1)
		var charging: bool = golem._move == Golem.Move.CHARGING
		if charging and not was_charging:
			charges += 1
			# keep the player far off, so the next charge of the series has room
			_game.player.global_position = golem.room.global_position + (Vector2(120, 300) if charges % 2 == 0 else Vector2(520, 110))
		was_charging = charging
		if charges > 0 and golem.state == Enemy.State.CHASING:
			break
	golem._charge_in = 99.0
	return charges
