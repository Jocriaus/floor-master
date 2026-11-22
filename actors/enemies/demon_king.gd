class_name DemonKing
extends Boss
## Floor 50, the last boss: the Demon King. He uses fire in every way the
## other bosses do and one more of his own. In turn: three rings of hellfire
## that leave gaps to stand in, a charge down a lane (twice, three times when
## raging), a rain of burning patches around the player, and a wide fan of
## fireballs. At three quarters, half and a quarter of his health he calls
## elite guards, and below half he rages: faster, and every move comes doubled.
##
## He also reads a player who repeats themselves. He watches what the player
## does right after each of his moves (steps left, steps right, backs off,
## closes in) and from which side they hit him. Nothing happens while the
## player varies. But the same answer three times in a row is a habit:
##  - the same dodge three times: his next move is aimed where that dodge
##    leads, not where the player stands;
##  - three hits in a row from the same side: he vanishes from there and
##    answers with a fan of fire from across the room.
## Either way he flashes violet as he does it, and then starts counting again,
## so one changed habit is enough to throw him off.

const MOVES: Array[StringName] = [&"hellfire", &"charge", &"rain", &"fan"]
const HABIT := 3                    # the same thing this many times in a row is a habit
const REACTION_TIME := 0.45         # seconds after a move at which the answer is read
const STEP_THAT_COUNTS := 14.0      # pixels: less than this is standing still
const READ_COLOR := Color(0.7, 0.3, 1.0)

enum React { STAY, LEFT, RIGHT, AWAY, CLOSER }

@export var ring_count := 14
@export var ring_speed := 125.0
@export var ring_gap := 0.4            # seconds between the rings of one hellfire
@export var charge_speed := 400.0
@export var charge_time := 0.45
@export var charges := 2
@export var charges_raging := 3
@export var patches := 5
@export var patches_raging := 8
@export var patch_spread := 90.0
@export var fan_count := 7
@export var fan_speed := 200.0
## The guards, and the shares of health at which they are called (each once).
@export var guards: PackedScene
@export var guard_calls: Array[float] = [0.75, 0.5, 0.25]

var _next_move := 0
var _charges_left := 0
var _calls_made := 0
## What the player did after each of his last moves (newest last), and how far they went.
var _reactions: Array[int] = []
var _steps: Array[Vector2] = []
## The side (0 right, 1 below, 2 left, 3 above) each of the last hits came from.
var _hit_sides: Array[int] = []
var _reading := false               # the move now being made is aimed by a habit
## How many times he has acted on a habit. The checks read these.
var dodges_read := 0
var hits_read := 0


func _ready() -> void:
	super()
	health.changed.connect(_on_health_for_guards)
	hurtbox.hit.connect(func(_damage: float, from: Vector2, _knockback: float) -> void: note_hit_from(from))


# ---------------------------------------------------------------- reading the player

## Files one answer of the player: where they went in the moment after a move
## that was aimed along `aim`.
func note_reaction(step: Vector2, aim: Vector2) -> void:
	var kind := React.STAY
	if step.length() >= STEP_THAT_COUNTS:
		var turn := rad_to_deg(aim.angle_to(step))
		if absf(turn) < 45.0:
			kind = React.AWAY
		elif absf(turn) > 135.0:
			kind = React.CLOSER
		else:
			kind = React.RIGHT if turn > 0.0 else React.LEFT
	_reactions.append(kind)
	_steps.append(step)
	if _reactions.size() > HABIT:
		_reactions.pop_front()
		_steps.pop_front()


## The dodge the player has made a habit of: the average step of the last
## HABIT answers, if they were all the same kind. Zero when there is no habit
## (or the habit is to stand still, which needs no prediction).
func habit() -> Vector2:
	if _reactions.size() < HABIT or _reactions[0] == React.STAY:
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for i in HABIT:
		if _reactions[i] != _reactions[0]:
			return Vector2.ZERO
		sum += _steps[i]
	return sum / HABIT


func note_hit_from(from: Vector2) -> void:
	_hit_sides.append(posmod(roundi((from - global_position).angle() / (PI / 2.0)), 4))
	if _hit_sides.size() > HABIT:
		_hit_sides.pop_front()


## True when the last HABIT hits all came from the same side.
func hit_habit() -> bool:
	return _hit_sides.size() == HABIT and _hit_sides.count(_hit_sides[0]) == HABIT


## Reads what the player does in answer to the move that was just made.
func _watch_the_answer() -> void:
	if not is_instance_valid(target):
		return
	var from := target.global_position
	var aim := _aim
	await get_tree().create_timer(REACTION_TIME, false, true).timeout
	if is_inside_tree() and state != State.DEAD and is_instance_valid(target):
		note_reaction(target.global_position - from, aim)


## Where he expects the player to be: where they stand, or where their habit takes them.
func _expected_spot() -> Vector2:
	return target.global_position + habit()


func _choose_move(_distance: float) -> bool:
	if hit_habit():
		# hit from the same side again and again: he will not stand there
		_hit_sides.clear()
		hits_read += 1
		_begin(&"answer", 0.3)
		_set_flash(READ_COLOR, 0.9, 0.4)
		return true
	var move := MOVES[_next_move]
	_next_move = (_next_move + 1) % MOVES.size()
	match move:
		&"hellfire":
			_begin(move, 0.7, Telegraph.RING)
		&"charge":
			_charges_left = (charges_raging if raging else charges) - 1
			_begin(move, 0.5, Telegraph.LANE, charge_speed * charge_time)
		&"rain":
			_begin(move, 0.5)
		&"fan":
			_begin(move, 0.45)
	if habit() != Vector2.ZERO:
		# the same dodge three times: aim where it leads. The warning on the
		# floor shows the new aim, so it can still be seen and avoided.
		_aim = global_position.direction_to(_expected_spot())
		_face(_aim)
		_set_flash(READ_COLOR, 0.9, 0.5)
		dodges_read += 1
		_reading = true
	return true


func _perform(move_name: StringName) -> void:
	var read_spot := _expected_spot() if _reading and is_instance_valid(target) else Vector2.INF
	if _reading:
		_reading = false
		_reactions.clear()                  # he acted on the habit; now he counts again
		_steps.clear()
	_watch_the_answer()
	match move_name:
		&"answer":
			# to the far side of the room from where he was being hit, then fire back
			if room and is_instance_valid(target):
				var away := target.global_position.direction_to(global_position)
				global_position = room.keep_inside(target.global_position + away * 190.0)
				# a step in from the wall, or his shots would start inside it
				global_position = global_position.move_toward(room.global_position + Room.SIZE / 2.0, 36.0)
				_aim = global_position.direction_to(target.global_position)
				Sfx.play(&"dash")
			_shoot_spread(fan_count, 70.0, fan_speed, Projectile.Look.FIRE)
		&"hellfire":
			# each ring is turned half a step against the one before: where
			# there was a gap there is now a fireball
			for i in (3 if raging else 2):
				if i > 0:
					await get_tree().create_timer(ring_gap, false, true).timeout
				if state == State.DEAD:
					return
				# a read ring is turned so that one fireball flies straight at the expected spot
				var turn := 0.5 * (i % 2)
				if read_spot != Vector2.INF and i == 0:
					turn = global_position.direction_to(read_spot).angle() / TAU * ring_count
				_shoot_ring(ring_count, ring_speed, Projectile.Look.FIRE, turn)
		&"charge":
			_charge(charge_speed, charge_time, 0.5 if _charges_left == 0 else 0.15)
		&"rain":
			_rain(read_spot)
		&"fan":
			_shoot_spread(fan_count, 80.0, fan_speed, Projectile.Look.FIRE)
			if raging:
				await get_tree().create_timer(0.35, false, true).timeout
				if state != State.DEAD:
					_shoot_spread(fan_count - 1, 70.0, fan_speed, Projectile.Look.FIRE)


func _after_move(move_name: StringName) -> bool:
	if move_name == &"charge" and _charges_left > 0:
		_charges_left -= 1
		_begin(move_name, 0.3, Telegraph.LANE, charge_speed * charge_time)
		return true
	return false


## One patch under the player, the rest scattered round them. Each shows a
## ring first, so there is always time to step out.
func _rain(read_spot := Vector2.INF) -> void:
	if room == null or not is_instance_valid(target):
		return
	# a read rain falls where the habit takes the player
	var centre := read_spot if read_spot != Vector2.INF else target.global_position
	for i in (patches_raging if raging else patches):
		var patch: FirePatch = FIRE_PATCH.instantiate()
		patch.damage = attack_damage() * 0.3
		patch.burn_time = stats.inflict_time
		patch.burn_strength = stats.inflict_strength + level
		var where := centre
		if i > 0:
			where += Vector2.from_angle(randf() * TAU) * randf_range(30.0, patch_spread)
		room.add_to_floor(patch, room.keep_inside(where) - room.global_position)


## His rage brings no helpers of its own; the guards come at their marks.
func _on_rage() -> void:
	pass


func _on_health_for_guards(hp: float, max_hp: float) -> void:
	while hp > 0.0 and _calls_made < guard_calls.size() and hp <= max_hp * guard_calls[_calls_made]:
		_calls_made += 1
		_summon(guards, 2, true)
