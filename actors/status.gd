class_name Status
extends Node
## Lasting effects on an actor: burning (damage over time) and slowed.
## Both the player and enemies carry one of these nodes.

signal changed

enum Kind { NONE, BURN, SLOW }

const BURN_TICK := 0.5             # seconds between burn damage
const SLOW_FACTOR := 0.5           # speed multiplier while slowed
const BURN_TINT := Color(1.0, 0.62, 0.35)
const SLOW_TINT := Color(0.6, 0.8, 1.0)

## Burn takes its damage from here.
@export var health: Health

var _time := {Kind.BURN: 0.0, Kind.SLOW: 0.0}      # seconds left of each effect
var _burn_dps := 0.0
var _burn_tick := 0.0


func _ready() -> void:
	set_physics_process(false)     # nothing to do until something is applied


## Starts an effect or refreshes it; the longer time and the stronger burn win.
func apply(kind: Kind, seconds: float, strength := 0.0) -> void:
	if kind == Kind.NONE or seconds <= 0.0 or (health and health.is_dead()):
		return
	var was_active := has(kind)
	_time[kind] = maxf(_time[kind], seconds)
	if kind == Kind.BURN:
		_burn_dps = maxf(_burn_dps, strength)
		if not was_active:
			_burn_tick = BURN_TICK
	set_physics_process(true)
	if not was_active:
		changed.emit()


func has(kind: Kind) -> bool:
	return _time.get(kind, 0.0) > 0.0


func clear() -> void:
	_time[Kind.BURN] = 0.0
	_time[Kind.SLOW] = 0.0
	_burn_dps = 0.0
	set_physics_process(false)
	changed.emit()


func speed_multiplier() -> float:
	return SLOW_FACTOR if has(Kind.SLOW) else 1.0


## The colour to multiply the sprite with, so effects can be seen.
func tint() -> Color:
	if has(Kind.BURN):
		return BURN_TINT
	if has(Kind.SLOW):
		return SLOW_TINT
	return Color.WHITE


func _physics_process(delta: float) -> void:
	# the burn ticks before the clocks run down, or a burn would lose the tick
	# that falls on its very last moment
	if has(Kind.BURN) and health:
		_burn_tick -= delta
		if _burn_tick <= 0.0001:
			_burn_tick += BURN_TICK
			health.damage(_burn_dps * BURN_TICK)   # straight to health: mercy time does not stop fire
	var ended := false
	for kind: Kind in _time:
		if _time[kind] > 0.0:
			_time[kind] = maxf(_time[kind] - delta, 0.0)
			if _time[kind] <= 0.0001:
				_time[kind] = 0.0
				ended = true
	if not has(Kind.BURN):
		_burn_dps = 0.0
	if ended:
		changed.emit()
	if not has(Kind.BURN) and not has(Kind.SLOW):
		set_physics_process(false)
