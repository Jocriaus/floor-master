class_name FloorMaster
extends Boss
## Floor 5, the last boss: a dark copy of the player. Fast, and it uses
## everything in turn: a dash-strike down a lane, a fan of blades, a ring of
## blades. At two thirds and at one third of its health it calls elite guards.
## Raging (below half), its dash comes three times in a row and its ring twice.

const MOVES: Array[StringName] = [&"dash_strike", &"volley", &"blade_ring"]

@export var dash_speed := 430.0
@export var dash_time := 0.4
@export var dash_rest := 0.5
@export var dashes_raging := 3
@export var volley_count := 5
@export var volley_speed := 210.0
@export var ring_count := 12
@export var ring_speed := 135.0
## The guards, and the shares of health at which they are called (each once).
@export var guards: PackedScene
@export var guard_calls: Array[float] = [0.66, 0.33]

var _next_move := 0
var _dashes_left := 0
var _calls_made := 0


func _ready() -> void:
	super()
	health.changed.connect(_on_health_for_guards)


func _choose_move(distance: float) -> bool:
	if distance < 45.0 and not raging:
		return false                        # in sword range: fight like the player does
	var move := MOVES[_next_move]
	_next_move = (_next_move + 1) % MOVES.size()
	match move:
		&"dash_strike":
			_dashes_left = (dashes_raging if raging else 1) - 1
			_begin(move, 0.45, Telegraph.LANE, dash_speed * dash_time)
		&"volley":
			_begin(move, 0.5)
		&"blade_ring":
			_begin(move, 0.65, Telegraph.RING)
	return true


func _perform(move_name: StringName) -> void:
	match move_name:
		&"dash_strike":
			_charge(dash_speed, dash_time, dash_rest if _dashes_left == 0 else 0.15)
		&"volley":
			_shoot_spread(volley_count, 60.0, volley_speed, Projectile.Look.BLADE)
		&"blade_ring":
			_shoot_ring(ring_count, ring_speed, Projectile.Look.BLADE)
			if raging:
				await get_tree().create_timer(0.4, false, true).timeout
				if state != State.DEAD:
					_shoot_ring(ring_count, ring_speed, Projectile.Look.BLADE, 0.5)


func _after_move(move_name: StringName) -> bool:
	if move_name == &"dash_strike" and _dashes_left > 0:
		_dashes_left -= 1
		_begin(move_name, 0.3, Telegraph.LANE, dash_speed * dash_time)
		return true
	return false


## The rage of this boss brings no helpers; the guards come at their own marks.
func _on_rage() -> void:
	pass


func _on_health_for_guards(hp: float, max_hp: float) -> void:
	while hp > 0.0 and _calls_made < guard_calls.size() and hp <= max_hp * guard_calls[_calls_made]:
		_calls_made += 1
		_summon(guards, 2, true)
