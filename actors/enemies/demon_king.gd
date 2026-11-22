class_name DemonKing
extends Boss
## Floor 50, the last boss: the Demon King. He uses fire in every way the
## other bosses do and one more of his own. In turn: three rings of hellfire
## that leave gaps to stand in, a charge down a lane (twice, three times when
## raging), a rain of burning patches around the player, and a wide fan of
## fireballs. At three quarters, half and a quarter of his health he calls
## elite guards, and below half he rages: faster, and every move comes doubled.

const FIRE_PATCH := preload("res://objects/fire_patch.tscn")
const MOVES: Array[StringName] = [&"hellfire", &"charge", &"rain", &"fan"]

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


func _ready() -> void:
	super()
	health.changed.connect(_on_health_for_guards)


func _choose_move(_distance: float) -> bool:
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
	return true


func _perform(move_name: StringName) -> void:
	match move_name:
		&"hellfire":
			# each ring is turned half a step against the one before: where
			# there was a gap there is now a fireball
			for i in (3 if raging else 2):
				if i > 0:
					await get_tree().create_timer(ring_gap, false, true).timeout
				if state == State.DEAD:
					return
				_shoot_ring(ring_count, ring_speed, Projectile.Look.FIRE, 0.5 * (i % 2))
		&"charge":
			_charge(charge_speed, charge_time, 0.5 if _charges_left == 0 else 0.15)
		&"rain":
			_rain()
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
func _rain() -> void:
	if room == null or not is_instance_valid(target):
		return
	for i in (patches_raging if raging else patches):
		var patch: FirePatch = FIRE_PATCH.instantiate()
		patch.damage = attack_damage() * 0.3
		patch.burn_time = stats.inflict_time
		patch.burn_strength = stats.inflict_strength + level
		var where := target.global_position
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
