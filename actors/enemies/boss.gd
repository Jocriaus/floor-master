class_name Boss
extends Enemy
## What the bosses share. A boss is an Enemy (it chases and has a melee attack
## with a wind-up) that also uses special moves on a timer. Every move goes
##     warning on the floor  ->  the move itself  ->  a short rest
## and each boss script only says which move to use and what it does:
##     _choose_move(distance)  starts a move with _begin(...) and returns true
##     _perform(move)          does it, using the helpers below
## Below a share of its health a boss rages: faster, shorter rests, and help arrives.

enum Step { NONE, WINDUP, CHARGING, RECOVERING }
enum Telegraph { NONE, LANE, RING }

const TELEGRAPH_COLOR := Color(1.0, 0.25, 0.2, 0.3)
const RAGE_TINT := Color(1.0, 0.72, 0.68)
const GROUND_Y := -8.0             # height of the melee circle above the feet

@export var projectile: PackedScene
## Seconds between special moves.
@export var move_cooldown := 2.8
## Seconds of rest after a move that is not a charge.
@export var rest_time := 0.5
## Thrown things deal this share of the melee damage.
@export var projectile_damage := 0.5

@export_group("Rage")
## Share of health below which the rage starts.
@export_range(0.0, 1.0) var rage_at := 0.5
@export var rage_speed := 1.3
## Cooldowns are multiplied by this while raging.
@export var rage_cooldown := 0.7
## Who comes to help when the rage starts, and how many.
@export var summons: PackedScene
@export var summon_count := 2

var raging := false

var _step := Step.NONE
var _step_time := 0.0
var _move: StringName = &""
var _move_in := 0.0                # seconds until the next special move
var _aim := Vector2.RIGHT          # fixed when a move starts, so the player can sidestep
var _telegraph := Telegraph.NONE
var _lane_length := 0.0
var _charge_speed := 0.0
var _charge_rest := 0.0
var _charge_hit := false
var _flip := false


func _ready() -> void:
	super()
	attack_shape.position.y = GROUND_Y          # melee is measured on the floor, not at chest height
	_move_in = move_cooldown * 0.6
	health.changed.connect(_on_boss_health_changed)


# ---------------------------------------------------------------- for boss scripts to fill in

## Called when a special move is due. Start one with _begin() and return true,
## or return false to keep chasing (for instance when the player is close
## enough for the melee attack).
func _choose_move(_distance: float) -> bool:
	return false


## Called when the warning time of a move is over.
func _perform(_move_name: StringName) -> void:
	pass


## Called when a move has finished. Return true if another was started right away.
func _after_move(_move_name: StringName) -> bool:
	return false


## Called once when the rage starts. By default the helpers arrive.
func _on_rage() -> void:
	_summon(summons, summon_count)


# ---------------------------------------------------------------- helpers

## Starts a move: the boss stops, glows, and shows the given warning for `windup` seconds.
func _begin(move_name: StringName, windup: float, telegraph := Telegraph.NONE, lane_length := 0.0) -> void:
	state = State.SPECIAL
	_step = Step.WINDUP
	_step_time = windup
	_move = move_name
	_telegraph = telegraph
	_lane_length = lane_length
	if is_instance_valid(target):
		_aim = global_position.direction_to(target.global_position)
		_face(_aim)
	_set_flash(WINDUP_COLOR, 0.6, windup + 0.1)
	if telegraph == Telegraph.LANE:
		Sfx.play(&"boss_charge")
	queue_redraw()


## Runs along the aim line. Whoever is touched on the way is hit once.
func _charge(speed: float, seconds: float, rest_after: float) -> void:
	_step = Step.CHARGING
	_step_time = seconds
	_charge_speed = speed
	_charge_rest = rest_after
	_charge_hit = false


func _shoot(direction: Vector2, speed: float, look := Projectile.Look.BONE) -> void:
	if projectile == null:
		return
	var shot: Projectile = projectile.instantiate()
	shot.velocity = direction * speed
	shot.damage = attack_damage() * projectile_damage
	shot.look = look
	shot.inflicts = stats.inflicts
	shot.inflict_time = stats.inflict_time
	shot.inflict_strength = stats.inflict_strength + level
	get_parent().add_child(shot)
	shot.global_position = global_position + Vector2(0.0, -14.0)    # at the height of the player's body


## `count` shots fanned over `arc_degrees`, centred on the aim line.
func _shoot_spread(count: int, arc_degrees: float, speed: float, look := Projectile.Look.BONE) -> void:
	for i in count:
		var share := 0.0 if count == 1 else float(i) / (count - 1) - 0.5
		_shoot(_aim.rotated(deg_to_rad(arc_degrees) * share), speed, look)
	Sfx.play(&"throw")


## `count` shots in every direction. `turn` rotates the whole ring (0 to 1 of a gap).
func _shoot_ring(count: int, speed: float, look := Projectile.Look.BONE, turn := 0.0) -> void:
	for i in count:
		_shoot(Vector2.from_angle(TAU * (i + turn) / count), speed, look)
	Sfx.play(&"throw")


## Calls helpers into the room, to the left and right of the boss.
func _summon(scene: PackedScene, count: int, as_elite := false) -> void:
	if scene == null or room == null:
		return
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spot := room.keep_inside(global_position + Vector2((50.0 + 18.0 * (i / 2)) * side, 10.0)) - room.global_position
		room.spawn_enemy.call_deferred(scene, spot, as_elite)


## True, false, true, false: for bosses that take turns between two moves.
func _alternate() -> bool:
	_flip = not _flip
	return _flip


# ---------------------------------------------------------------- how it runs

func move_speed() -> float:
	return super() * (rage_speed if raging else 1.0)


func _chase(delta: float) -> Vector2:
	_move_in = maxf(_move_in - delta, 0.0)
	if _move_in == 0.0 and is_instance_valid(target) \
			and _choose_move(global_position.distance_to(target.global_position)):
		return Vector2.ZERO
	return super(delta)


func _special(delta: float) -> Vector2:
	_step_time -= delta
	match _step:
		Step.WINDUP:
			if _step_time <= 0.0:
				_telegraph = Telegraph.NONE
				queue_redraw()
				_step = Step.RECOVERING
				_step_time = rest_time
				_perform(_move)                 # may turn the rest into a charge
		Step.CHARGING:
			if _in_reach and not _charge_hit:
				_charge_hit = true
				_in_reach.take_hit(attack_damage(), global_position, HIT_KNOCKBACK,
					stats.inflicts, stats.inflict_time, stats.inflict_strength + level)
			if _step_time <= 0.0 or _charge_blocked():
				_step = Step.RECOVERING
				_step_time = _charge_rest
			else:
				return _aim * _charge_speed
		Step.RECOVERING:
			if _step_time <= 0.0 and not _after_move(_move):
				_step = Step.NONE
				_move_in = move_cooldown * (rage_cooldown if raging else 1.0)
				state = State.CHASING
	return Vector2.ZERO


## A wall ends a charge early. Walkers bump into it; flyers are held by the room's edge.
func _charge_blocked() -> bool:
	if stats.flies:
		var ahead := global_position + _aim * 6.0
		# compared with a little slack: the same point can differ by a rounding error
		return room != null and room.keep_inside(ahead).distance_squared_to(ahead) > 0.01
	return get_slide_collision_count() > 0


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


## Warnings painted on the floor under the boss: where the next attack will land.
func _draw() -> void:
	if state == State.WINDING_UP:
		draw_circle(Vector2(0.0, GROUND_Y), stats.attack_reach, TELEGRAPH_COLOR)
	elif state == State.SPECIAL and _step == Step.WINDUP:
		match _telegraph:
			Telegraph.LANE:
				draw_set_transform(Vector2(0.0, GROUND_Y), _aim.angle())
				var width := stats.attack_reach * 1.2
				draw_rect(Rect2(0.0, -width / 2.0, _lane_length, width), TELEGRAPH_COLOR)
				draw_set_transform(Vector2.ZERO)
			Telegraph.RING:
				draw_arc(Vector2(0.0, GROUND_Y), stats.attack_reach + 10.0, 0.0, TAU, 40, TELEGRAPH_COLOR, 4.0)


func _on_boss_health_changed(hp: float, max_hp: float) -> void:
	if raging or hp <= 0.0 or hp > max_hp * rage_at:
		return
	raging = true
	sprite.modulate = RAGE_TINT
	_on_rage()


func _on_died() -> void:
	super()
	queue_redraw()
