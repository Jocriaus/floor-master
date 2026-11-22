class_name Enemy
extends CharacterBody2D
## Every basic enemy: walks or flies at its target, winds up, strikes, gets
## knocked back when hit, and fades out when it dies. The numbers and art come
## from an EnemyStats resource, so a bat and a skeleton share this one script.

signal died(enemy: Enemy)

## SPECIAL belongs to scripts that extend this one (bosses): see _special().
enum State { SPAWNING, CHASING, WINDING_UP, STUNNED, SPECIAL, DORMANT, DEAD }

const FLASH_SHADER := preload("res://actors/hit_flash.gdshader")
const STUN_TIME := 0.18            # seconds an enemy cannot act after being hit
const REPATH_TIME := 0.4           # seconds between path searches
const KNOCKBACK_DECAY := 700.0     # px/s of shove lost per second
const HIT_KNOCKBACK := 150.0       # shove passed along with an attack (the player ignores it for now)
const PERSONAL_SPACE := 16.0       # enemies closer than this push each other apart
const WAYPOINT_REACHED := 6.0
const STUCK_AFTER := 0.3           # seconds of hardly moving before a walker tries another way
const SIDESTEP_TIME := 0.35        # how long it then walks around the obstacle
const WINDUP_COLOR := Color(1.0, 0.35, 0.3)
# an elite is a bigger, golden, much tougher copy of a normal enemy
const ELITE_TINT := Color(1.0, 0.86, 0.35)
const ELITE_SCALE := 1.25
const ELITE_HP := 2.5
const ELITE_DAMAGE := 1.3
const ELITE_XP := 3
const ELITE_SHIMMER := 0.75
const DISSOLVE_TIME := 0.45        # seconds a dead enemy takes to crumble away
const ANIMS: Array[StringName] = [&"walk_right", &"walk_down", &"walk_left", &"walk_up"]

@export var stats: EnemyStats

## Set by the room before the enemy enters the tree. Both may stay empty:
## an enemy with no target stands still, which the checks use.
var room: Room
var target: Node2D
var level := 1
var elite := false
## Multiplies maximum health. The room sets it for bosses deep in the dungeon.
var toughness := 1.0
## How many times this boss has come round before: 0 on its first floor, 1 on
## its second, and so on. The room sets it. Bosses learn a move per rank.
var rank := 0
var state := State.SPAWNING

var _state_time := 0.0             # seconds left in a timed state
var _cooldown := 0.0
var _repath_in := 0.0
var _path := PackedVector2Array()
var _path_index := 0
var _last_position := Vector2.ZERO
var _stuck_time := 0.0
var _sidestep_time := 0.0
var _sidestep_side := 1.0
var _knock := Vector2.ZERO
var _weave_time := 0.0
var _in_reach: Hurtbox             # the target hurtbox while it is inside the attack area
var _flash: ShaderMaterial
var _flash_tween: Tween
var _shadow: Polygon2D                 # under the enemy, in the new art style
var _plain_tint := Color.WHITE         # what the art is multiplied with when not elite

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var feet: CollisionShape2D = $CollisionShape2D
@onready var health: Health = $Health
@onready var status: Status = $Status
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D


func _ready() -> void:
	add_to_group("enemies")                 # seeking spells look their targets up here
	_apply_stats()
	Events.art_style_changed.connect(_apply_look)
	hurtbox.hit.connect(_on_hit)
	health.died.connect(_on_died)
	status.changed.connect(func() -> void: sprite.self_modulate = status.tint())
	attack_area.area_entered.connect(_on_attack_area_entered)
	attack_area.area_exited.connect(_on_attack_area_exited)
	if stats.wake_radius > 0.0:
		state = State.DORMANT               # stands there like furniture until woken
		_state_time = stats.wake_after
	else:
		# fade in; the hurtbox is live from the start so an eager player can strike first
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, stats.spawn_time)
		_state_time = stats.spawn_time
	_repath_in = randf() * REPATH_TIME      # spread the path searches of a group over several frames
	sprite.play(&"walk_down")


## Puts on the pictures of the art style chosen in the settings. Classic art
## is small and enlarged by the stats; new art is shown as drawn, on a shadow.
## Called again when the player changes the style in the middle of a fight.
func _apply_look() -> void:
	var redrawn := ArtStyle.is_new() and ArtStyle.has(stats.new_art)
	var playing := sprite.animation if sprite.sprite_frames else &"walk_down"
	sprite.sprite_frames = ArtStyle.frames(stats.new_art) if redrawn else stats.frames
	sprite.play(playing if sprite.sprite_frames.has_animation(playing) else &"walk_down")
	var size := (1.0 if redrawn else stats.sprite_scale) * (ELITE_SCALE if elite else 1.0)
	sprite.scale = Vector2(size * (1.0 if redrawn else stats.sprite_widen), size)
	_plain_tint = Color.WHITE if redrawn else stats.tint
	sprite.modulate = ELITE_TINT if elite else _plain_tint
	var frame_height := sprite.sprite_frames.get_frame_texture(&"walk_down", 0).get_height() * size
	# a negative hover only ever made up for empty rows in classic art; new art stands on its feet
	sprite.position.y = -frame_height / 2.0 - (maxf(stats.hover, 0.0) if redrawn else stats.hover)
	if _flash:
		# a glow coloured classic art that had the wrong colours; new art is drawn in the right ones
		_flash.set_shader_parameter(&"glow_color", Color(0, 0, 0, 0) if redrawn else stats.glow)
	if _shadow:
		_shadow.queue_free()
		_shadow = null
	if redrawn:
		_shadow = ArtStyle.shadow(stats.feet_radius * 2.6 * (ELITE_SCALE if elite else 1.0))
		_shadow.show_behind_parent = true
		add_child(_shadow)
		move_child(_shadow, 0)


func _apply_stats() -> void:
	_flash = ShaderMaterial.new()           # one material each, or every enemy would flash together
	_flash.shader = FLASH_SHADER
	_flash.set_shader_parameter(&"shimmer", ELITE_SHIMMER if elite else 0.0)
	_flash.set_shader_parameter(&"dissolve", 0.0)
	sprite.material = _flash
	_apply_look()

	health.max_hp = stats.max_hp(level) * (ELITE_HP if elite else 1.0) * toughness
	health.hp = health.max_hp

	var foot := CircleShape2D.new()
	foot.radius = stats.feet_radius
	feet.shape = foot
	feet.position.y = -stats.feet_radius + 1.0
	var hurt := CircleShape2D.new()
	hurt.radius = stats.hurt_radius
	hurt_shape.shape = hurt
	hurt_shape.position.y = -stats.body_height
	var reach := CircleShape2D.new()
	reach.radius = stats.attack_reach
	attack_shape.shape = reach
	attack_shape.position.y = -stats.body_height
	if stats.flies:
		collision_mask = 0                  # over furniture; the room keeps flyers inside its walls


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var walk := Vector2.ZERO
	match state:
		State.SPAWNING, State.STUNNED:
			_state_time -= delta
			if _state_time <= 0.0:
				state = State.CHASING
		State.CHASING:
			walk = _chase(delta)
		State.WINDING_UP:
			_state_time -= delta
			if _state_time <= 0.0:
				_strike()
		State.SPECIAL:
			walk = _special(delta)
		State.DORMANT:
			_state_time -= delta
			if _state_time <= 0.0 or (is_instance_valid(target)
					and global_position.distance_to(target.global_position) < stats.wake_radius):
				wake()

	velocity = walk + _knock
	if state == State.CHASING:
		velocity += _push_from_others()
	if walk != Vector2.ZERO:
		_face(walk)
	move_and_slide()
	if stats.flies and room:
		global_position = room.keep_inside(global_position)


func is_dormant() -> bool:
	return state == State.DORMANT


## Ends the disguise of an enemy that was standing still as furniture.
func wake() -> void:
	if state != State.DORMANT:
		return
	state = State.CHASING
	_cooldown = 0.4                         # a beat between the reveal and the first attack
	_set_flash(Color.WHITE, 0.9, 0.3)


func attack_damage() -> float:
	return stats.damage(level) * (ELITE_DAMAGE if elite else 1.0)


## What a chasing enemy does this frame; returns the velocity it wants.
## Scripts that extend Enemy override this to add their own attacks.
func _chase(delta: float) -> Vector2:
	if _in_reach:
		if _cooldown == 0.0:                # otherwise hold this spot until the next attack is ready
			_start_windup()
	elif is_instance_valid(target):
		return _chase_direction(delta) * move_speed()
	return Vector2.ZERO


## Only runs in State.SPECIAL, which only extending scripts enter.
func _special(_delta: float) -> Vector2:
	return Vector2.ZERO


func move_speed() -> float:
	return stats.speed * status.speed_multiplier()


## Unit vector towards the target: straight for flyers, along the path grid for walkers.
func _chase_direction(delta: float) -> Vector2:
	var goal := target.global_position
	if stats.flies or room == null:
		var straight := global_position.direction_to(goal)
		if stats.weave > 0.0:               # swing from side to side around the straight line
			_weave_time += delta
			return (straight + straight.orthogonal() * sin(_weave_time * 5.0) * stats.weave).normalized()
		return straight
	var wanted := _path_direction(delta, goal)
	# pressed against a corner or another enemy: turn aside for a moment,
	# the other way each time, then search for a route again
	if global_position.distance_to(_last_position) < move_speed() * delta * 0.3:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	_last_position = global_position
	if _stuck_time >= STUCK_AFTER:
		_stuck_time = 0.0
		_sidestep_time = SIDESTEP_TIME
		_sidestep_side = -_sidestep_side
		_repath_in = SIDESTEP_TIME
	if _sidestep_time > 0.0:
		_sidestep_time -= delta
		return wanted.rotated(_sidestep_side * PI * 0.45)
	return wanted


## Unit vector along the route around the furniture.
func _path_direction(delta: float, goal: Vector2) -> Vector2:
	_repath_in -= delta
	if _repath_in <= 0.0:
		_repath_in = REPATH_TIME
		_path = room.find_path(global_position, goal)
		_path_index = 1                     # point 0 is the middle of the cell we already stand in
	while _path_index < _path.size() - 1 and global_position.distance_to(_path[_path_index]) < WAYPOINT_REACHED:
		_path_index += 1
	# skip ahead while the waypoint after this one is nearer than this one: the
	# walker was knocked forward along its route and need not go back
	while _path_index < _path.size() - 2 and global_position.distance_squared_to(_path[_path_index + 1]) 			< _path[_path_index].distance_squared_to(_path[_path_index + 1]):
		_path_index += 1
	# no route, or the last stretch: the final waypoint is a cell centre, the target itself is better
	if _path_index >= _path.size() - 1:
		return global_position.direction_to(goal)
	return global_position.direction_to(_path[_path_index])


## A gentle push away from room-mates that stand too close, so a group surrounds
## the player instead of stacking into one sprite.
func _push_from_others() -> Vector2:
	if room == null:
		return Vector2.ZERO
	var push := Vector2.ZERO
	for other: Enemy in room.enemies:
		if other == self:
			continue
		var away := global_position - other.global_position
		var dist := away.length()
		if dist < PERSONAL_SPACE and dist > 0.01:
			push += away / dist * (PERSONAL_SPACE - dist) * 4.0
	return push


func _face(direction: Vector2) -> void:
	# angle to one of four animations: right, down, left, up
	var index := wrapi(roundi(direction.angle() / (PI / 2.0)), 0, 4)
	if sprite.animation != ANIMS[index]:
		sprite.play(ANIMS[index])


func _start_windup() -> void:
	state = State.WINDING_UP
	_state_time = stats.attack_windup
	_set_flash(WINDUP_COLOR, 0.6, stats.attack_windup + 0.1)


func _strike() -> void:
	state = State.CHASING
	_cooldown = stats.attack_cooldown
	if _in_reach:                           # the player may have stepped away during the wind-up
		_in_reach.take_hit(attack_damage(), global_position, HIT_KNOCKBACK,
			stats.inflicts, stats.inflict_time, stats.inflict_strength + level)


func _set_flash(color: Color, amount: float, fade_time: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.set_shader_parameter(&"flash_color", color)
	_flash.set_shader_parameter(&"amount", amount)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "shader_parameter/amount", 0.0, fade_time)


func _on_attack_area_entered(area: Area2D) -> void:
	if area is Hurtbox:
		_in_reach = area


func _on_attack_area_exited(area: Area2D) -> void:
	if area == _in_reach:
		_in_reach = null


func _on_hit(_damage: float, from: Vector2, knockback: float) -> void:
	_set_flash(Color.WHITE, 1.0, 0.15)
	Sfx.play(&"enemy_hit")
	var body_centre := global_position + Vector2(0.0, -stats.body_height)
	_knock = from.direction_to(body_centre) * knockback * stats.knockback_taken
	wake()                                  # hitting a disguised enemy gives it away
	if stats.stun_on_hit and (state == State.CHASING or state == State.WINDING_UP):
		state = State.STUNNED               # being hit interrupts a wind-up
		_state_time = STUN_TIME


func _on_died() -> void:
	state = State.DEAD
	status.clear()
	collision_layer = 0
	hurtbox.set_deferred("monitorable", false)
	attack_area.set_deferred("monitoring", false)
	Run.add_xp(stats.xp_for(level) * (ELITE_XP if elite else 1))
	died.emit(self)
	Events.enemy_died.emit(self)
	# crumble away: the shader removes the sprite's pixels one by one
	var crumble := create_tween()
	crumble.tween_property(_flash, "shader_parameter/dissolve", 1.0, DISSOLVE_TIME)
	crumble.tween_callback(queue_free)
