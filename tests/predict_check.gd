extends Node
## Automated check of the Demon King reading a player who repeats themselves:
## the same dodge three times in a row, or three hits from the same side.
## Run: godot --headless --fixed-fps 60 --path . res://tests/predict_check.tscn

const PROJECTILE := preload("res://actors/enemies/projectile.gd")
const FIRE := preload("res://objects/fire_patch.gd")

var _failures := 0
var _game: Node2D
var _king: DemonKing
var _room: Room


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _nodes(under: Node, kind: Script, found: Array = []) -> Array:
	if under.get_script() == kind and not under.is_queued_for_deletion():
		found.append(under)
	for child in under.get_children():
		_nodes(child, kind, found)
	return found


func _clear_shots() -> void:
	for node: Node in _nodes(_game, PROJECTILE) + _nodes(_game, FIRE):
		node.queue_free()
	await _frames(2)


## Puts the two in their corners and makes the king start the given move now.
func _start(move_index: int) -> void:
	_king.global_position = _room.global_position + Vector2(480, 150)
	_game.player.global_position = _room.global_position + Vector2(160, 290)
	_king.state = Enemy.State.CHASING
	_king._step = Boss.Step.NONE
	_king._next_move = move_index
	_king._choose_move(300.0)


func _wait_for_chasing() -> void:
	for i in 400:
		await _frames(1)
		if _king.state == Enemy.State.CHASING:
			return


func _run() -> void:
	Save.run_path = "user://check_predict_run.cfg"
	Save.history_path = "user://check_predict_history.cfg"
	Save.records_path = "user://check_predict_records.cfg"
	Run.next_seed = 21
	Run.continuing = false
	_game = load("res://game.tscn").instantiate()
	add_child(_game)
	await _frames(5)
	_game.player.hurtbox.invulnerable = true
	Run.floor_num = Run.FINAL_FLOOR
	_game.start_floor()
	await _frames(3)
	for cell: Vector2i in _game.dungeon.rooms:
		if _game.layout[cell]["type"] == "boss":
			_room = _game.dungeon.rooms[cell]
	_game.player.global_position = _room.global_position + Vector2(160, 290)
	await _frames(6)
	_king = _room._boss as DemonKing
	await _wait_for_chasing()
	_king._move_in = 99.0

	_habits()
	await _reading_a_dodge()
	await _reading_hits()
	await _watching()
	_game.queue_free()
	await _frames(3)
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _forget() -> void:
	_king._reactions.clear()
	_king._steps.clear()
	_king._hit_sides.clear()


func _habits() -> void:
	var aim := Vector2.RIGHT
	_forget()
	_check("he starts the fight knowing nothing", _king.habit() == Vector2.ZERO and not _king.hit_habit())
	_king.note_reaction(Vector2(0, -40), aim)
	_king.note_reaction(Vector2(0, -44), aim)
	_check("the same dodge twice is not yet a habit", _king.habit() == Vector2.ZERO)
	_king.note_reaction(Vector2(0, -36), aim)
	_check("three times is: he expects the average of the three steps", _king.habit().is_equal_approx(Vector2(0, -40)), str(_king.habit()))
	_king.note_reaction(Vector2(0, 40), aim)
	_check("one different dodge breaks the habit", _king.habit() == Vector2.ZERO)
	_king.note_reaction(Vector2(0, 40), aim)
	_king.note_reaction(Vector2(0, 40), aim)
	_check("and three of the new kind make a new one", _king.habit().is_equal_approx(Vector2(0, 40)))
	_forget()
	for i in 3:
		_king.note_reaction(Vector2(4, 3), aim)
	_check("standing still three times is nothing to predict", _king.habit() == Vector2.ZERO)
	_forget()
	_king.note_reaction(Vector2(0, -40), aim)
	_king.note_reaction(Vector2(50, 0), aim)
	_king.note_reaction(Vector2(-50, 0), aim)
	_check("left, away and closer in turn are no habit", _king.habit() == Vector2.ZERO)
	_forget()
	_king.note_reaction(Vector2(0, 40), Vector2.RIGHT)
	_king.note_reaction(Vector2(-40, 0), Vector2.DOWN)
	_king.note_reaction(Vector2(0, -40), Vector2.LEFT)
	_check("a dodge is judged against where he aimed: always to his right is a habit, wherever that is on the screen",
		_king._reactions == [DemonKing.React.RIGHT, DemonKing.React.RIGHT, DemonKing.React.RIGHT])

	_forget()
	var below := _king.global_position + Vector2(0, 30)
	_king.note_hit_from(below)
	_king.note_hit_from(below + Vector2(6, 0))
	_check("two hits from below are not a habit", not _king.hit_habit())
	_king.note_hit_from(below + Vector2(-8, 2))
	_check("three are", _king.hit_habit())
	_king.note_hit_from(_king.global_position + Vector2(-30, 0))
	_check("a hit from another side breaks it", not _king.hit_habit())
	_forget()


func _reading_a_dodge() -> void:
	# with no habit he aims at the player
	_forget()
	await _clear_shots()
	_start(3)                               # the fan
	var straight := _king.global_position.direction_to(_game.player.global_position)
	_check("with no habit he aims straight at the player", _king._aim.is_equal_approx(straight) and _king.dodges_read == 0)
	await _wait_for_chasing()

	# three dodges the same way
	_forget()
	var step := Vector2(-60, -50)
	for i in 3:
		_king.note_reaction(step + Vector2(i, -i), straight)
	await _clear_shots()
	_start(3)
	var expected: Vector2 = _game.player.global_position + _king.habit()
	var read_aim: Vector2 = _king.global_position.direction_to(expected)
	_check("with a habit he aims where the dodge leads", _king._aim.is_equal_approx(read_aim) and not _king._aim.is_equal_approx(straight)
		and _king.dodges_read == 1, "%.0f degrees off the player" % rad_to_deg(absf(straight.angle_to(_king._aim))))
	_check("and still shows a warning first", _king.state == Enemy.State.SPECIAL and _king._step == Boss.Step.WINDUP)
	await _frames(40)
	var shots := _nodes(_game, PROJECTILE)
	var closest := 180.0
	for shot: Projectile in shots:
		closest = minf(closest, rad_to_deg(absf(read_aim.angle_to(shot.velocity))))
	_check("the middle of his fan flies at the expected spot", shots.size() >= _king.fan_count and closest < 3.0, "%.1f degrees" % closest)
	_check("having acted on the habit he starts counting again", _king._reactions.size() <= 1 and _king.habit() == Vector2.ZERO)
	await _wait_for_chasing()
	_forget()
	_start(3)
	_check("so the next move is aimed at the player again", _king._aim.is_equal_approx(_king.global_position.direction_to(_game.player.global_position))
		and _king.dodges_read == 1)
	await _wait_for_chasing()

	# the rain falls on the expected spot, the charge runs at it
	_forget()
	for i in 3:
		_king.note_reaction(Vector2(70, 0), straight)
	await _clear_shots()
	_start(2)                               # the rain
	expected = _game.player.global_position + _king.habit()
	await _frames(40)
	var nearest := 9999.0
	for patch: Node2D in _nodes(_game, FIRE):
		nearest = minf(nearest, patch.global_position.distance_to(_room.keep_inside(expected)))
	_check("a read rain of fire falls where the habit leads", nearest < 2.0 and _king.dodges_read == 2, "%.0f px away" % nearest)
	await _wait_for_chasing()
	_forget()
	for i in 3:
		_king.note_reaction(Vector2(0, -80), straight)
	_start(1)                               # the charge
	_check("a read charge is aimed at the expected spot, and its lane is shown there", _king._telegraph == Boss.Telegraph.LANE
		and _king._aim.is_equal_approx(_king.global_position.direction_to(_game.player.global_position + Vector2(0, -80))))
	await _wait_for_chasing()
	_forget()


func _reading_hits() -> void:
	await _clear_shots()
	_king.global_position = _room.global_position + Vector2(320, 180)
	_game.player.global_position = _king.global_position + Vector2(0, 30)
	_king.state = Enemy.State.CHASING
	_king._step = Boss.Step.NONE
	var read_before := _king.hits_read
	for i in 3:
		_king.hurtbox.take_hit(1.0, _game.player.global_position)
	_check("three real hits from below are noticed", _king.hit_habit())
	var near_before := _king.global_position.distance_to(_game.player.global_position)
	_king._choose_move(30.0)
	_check("his next move is the answer to them, with a short warning", _king._move == &"answer" and _king.hits_read == read_before + 1
		and _king._step == Boss.Step.WINDUP)
	await _frames(30)
	var far := _king.global_position.distance_to(_game.player.global_position)
	_check("he is gone from where he was being hit, to the far side, inside the room", far > near_before + 60.0
		and _room.keep_inside(_king.global_position) == _king.global_position, "%.0f px away, was %.0f" % [far, near_before])
	_check("and fires a fan back", _nodes(_game, PROJECTILE).size() >= _king.fan_count, "%d shots" % _nodes(_game, PROJECTILE).size())
	_check("then he counts hits afresh", not _king.hit_habit())
	await _wait_for_chasing()

	_king.global_position = _room.global_position + Vector2(320, 180)
	_king.state = Enemy.State.CHASING
	_king._step = Boss.Step.NONE
	_forget()
	_king.hurtbox.take_hit(1.0, _king.global_position + Vector2(0, 30))
	_king.hurtbox.take_hit(1.0, _king.global_position + Vector2(-30, 0))
	_king.hurtbox.take_hit(1.0, _king.global_position + Vector2(30, 0))
	read_before = _king.hits_read
	_king._choose_move(30.0)
	_check("hits from different sides get no answer: he goes on with his own moves", _king._move != &"answer" and _king.hits_read == read_before)
	await _wait_for_chasing()
	_forget()


func _watching() -> void:
	# he really reads the dodge from what the player does after a move
	for i in 3:
		await _clear_shots()
		_start(3)
		for frame in 200:
			await _frames(1)
			if _king._step != Boss.Step.WINDUP:
				break
		# the player steps the same way each time, across his aim
		_game.player.global_position += _king._aim.orthogonal() * 50.0
		await _frames(40)
		await _wait_for_chasing()
	_check("three moves dodged the same way are seen as a habit", _king._reactions.size() == 3 and _king.habit() != Vector2.ZERO,
		"%s, expects %s" % [_king._reactions, _king.habit()])
	var read_before := _king.dodges_read
	_start(3)
	_check("and the fourth is aimed by it", _king.dodges_read == read_before + 1)
	await _wait_for_chasing()
	for i in 3:
		_start(3)
		for frame in 200:
			await _frames(1)
			if _king._step != Boss.Step.WINDUP:
				break
		_game.player.global_position += _king._aim.orthogonal() * 50.0 * (1.0 if i % 2 == 0 else -1.0)
		await _frames(40)
		await _wait_for_chasing()
	_check("a player who varies the dodge is not read", _king.habit() == Vector2.ZERO)
