class_name Golem
extends Enemy
## The first boss. On top of what every enemy does it has:
##  - a slam: the normal attack, with a long wind-up and a circle on the floor;
##  - a charge: it marks a lane, runs down it, and is worn out for a moment after;
##  - a rage below half health: faster, attacks sooner, and bats come to help.

enum Move { NONE, CHARGE_WINDUP, CHARGING, RECOVERING }

const TELEGRAPH := Color(1.0, 0.25, 0.2, 0.3)
const RAGE_TINT := Color(1.0, 0.72, 0.68)
const GROUND_Y := -8.0             # height of the attack circle above the feet

@export_group("Charge")
## The charge is only used when the player is at least this far away.
@export var charge_min_distance := 110.0
## Seconds between charges.
@export var charge_cooldown := 5.0
@export var charge_windup := 0.7
@export var charge_speed := 320.0
@export var charge_time := 0.65
## Seconds the golem stands still after a charge: the moment to strike back.
@export var charge_recover := 1.1

@export_group("Rage")
## Fraction of health below which the rage starts.
@export_range(0.0, 1.0) var rage_at := 0.5
@export var rage_speed := 1.4
## Cooldowns are multiplied by this while raging.
@export var rage_cooldown := 0.7
@export var summons: PackedScene
@export var summon_count := 2

var raging := false

var _move := Move.NONE
var _move_time := 0.0
var _charge_in := 0.0
var _charge_dir := Vector2.RIGHT
var _charge_hit := false


func _ready() -> void:
	super()
	attack_shape.position.y = GROUND_Y          # the slam is measured on the floor, not at chest height
	_charge_in = charge_cooldown / 2.0
	health.changed.connect(_on_health_changed)


func move_speed() -> float:
	return super() * (rage_speed if raging else 1.0)


func _chase(delta: float) -> Vector2:
	_charge_in = maxf(_charge_in - delta, 0.0)
	if _charge_in == 0.0 and _in_reach == null and is_instance_valid(target) \
			and global_position.distance_to(target.global_position) >= charge_min_distance:
		_begin_charge()
		return Vector2.ZERO
	return super(delta)


func _begin_charge() -> void:
	state = State.SPECIAL
	_move = Move.CHARGE_WINDUP
	_move_time = charge_windup
	_charge_dir = global_position.direction_to(target.global_position)
	_face(_charge_dir)
	_set_flash(WINDUP_COLOR, 0.6, charge_windup + 0.1)
	Sfx.play(&"boss_charge")
	queue_redraw()


func _special(delta: float) -> Vector2:
	_move_time -= delta
	match _move:
		Move.CHARGE_WINDUP:
			if _move_time <= 0.0:
				_move = Move.CHARGING
				_move_time = charge_time
				_charge_hit = false
				queue_redraw()
		Move.CHARGING:
			if _in_reach and not _charge_hit:
				_charge_hit = true              # one hit per charge, however long they overlap
				_in_reach.take_hit(stats.damage(level), global_position, HIT_KNOCKBACK)
			# a wall or a column ends the charge early (ignore the very first frame)
			var blocked := get_slide_collision_count() > 0 and _move_time < charge_time - 0.05
			if _move_time <= 0.0 or blocked:
				_move = Move.RECOVERING
				_move_time = charge_recover
			else:
				return _charge_dir * charge_speed
		Move.RECOVERING:
			if _move_time <= 0.0:
				_move = Move.NONE
				_charge_in = charge_cooldown * (rage_cooldown if raging else 1.0)
				state = State.CHASING
	return Vector2.ZERO


func _start_windup() -> void:
	super()
	queue_redraw()


func _strike() -> void:
	super()
	Sfx.play(&"boss_slam")
	Events.shake.emit(5.0)
	if raging:
		_cooldown *= rage_cooldown
	queue_redraw()


## Warnings painted on the floor under the golem: where the next attack will land.
func _draw() -> void:
	if state == State.WINDING_UP:
		draw_circle(Vector2(0.0, GROUND_Y), stats.attack_reach, TELEGRAPH)
	elif state == State.SPECIAL and _move == Move.CHARGE_WINDUP:
		draw_set_transform(Vector2(0.0, GROUND_Y), _charge_dir.angle())
		var width := stats.attack_reach * 1.2
		draw_rect(Rect2(0.0, -width / 2.0, charge_speed * charge_time, width), TELEGRAPH)
		draw_set_transform(Vector2.ZERO)


func _on_health_changed(hp: float, max_hp: float) -> void:
	if raging or hp <= 0.0 or hp > max_hp * rage_at:
		return
	raging = true
	sprite.modulate = RAGE_TINT
	if summons and room:
		for i in summon_count:
			var side := -1.0 if i % 2 == 0 else 1.0
			room.spawn_enemy.call_deferred(summons, room.keep_inside(global_position + Vector2(60.0 * side, 0.0)) - room.global_position)


func _on_died() -> void:
	super()
	queue_redraw()
