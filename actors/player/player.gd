class_name Player
extends CharacterBody2D

const SPELL_SHOT := preload("res://actors/enemies/projectile.tscn")
const HEAL_COLOR := Color(0.45, 1.0, 0.5)
const MANA_COLOR := Color(0.45, 0.65, 1.0)
const DASH_ALPHA := 0.55            # how see-through the player is while dashing
const KNOCKBACK_DECAY := 900.0      # px/s of shove lost per second
const GOLD := Color(1.0, 0.85, 0.35)
const DIR_NAMES := {
	Vector2.DOWN: "down", Vector2.UP: "up",
	Vector2.LEFT: "left", Vector2.RIGHT: "right",
}

@export var stats: PlayerStats

var facing := Vector2.DOWN
var mana := 0.0
var max_mana := 0.0

var _cooldown := 0.0
var _slashing := false
var _dead := false
var _dash_left := 0.0               # seconds of the current dash still to go
var _dash_cooldown := 0.0
var _dash_dir := Vector2.DOWN
var _mana_shown := -1               # the whole number of mana last announced
# relic effects, worked out once whenever the relics change instead of every frame
var _speed_mod := 1.0
var _damage_mod := 1.0
var _regen_mod := 1.0
var _dash_cooldown_mod := 1.0
var _heal_on_kill := 0.0
var _weapon: Dictionary = Weapons.ALL[Weapons.STARTING]
var _spell: Dictionary = Spells.ALL[Spells.STARTING]
var _knock := Vector2.ZERO
# how much of the maximum health and mana is from gear right now, so that
# changing a piece can take the old bonus off before adding the new one
var _gear_hp := 0.0
var _gear_mana := 0.0

@onready var sprite: HeroSprite = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var status: Status = $Status
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var slash_hitbox: Hitbox = $SlashHitbox
@onready var slash_shape: CollisionShape2D = $SlashHitbox/CollisionShape2D
@onready var power_hitbox: Hitbox = $PowerHitbox
@onready var power_shape: CollisionShape2D = $PowerHitbox/CollisionShape2D
@onready var power_ring: Node2D = $PowerRing
@onready var slash_fx: Node2D = $SlashFx
@onready var sparkles: Node2D = $Sparkles


func _ready() -> void:
	add_to_group("player")
	_gear_hp = Gear.add(&"max_hp")
	_gear_mana = Gear.add(&"max_mana")
	health.max_hp = stats.max_hp + _gear_hp
	health.hp = health.max_hp
	max_mana = stats.max_mana + _gear_mana
	mana = max_mana
	slash_hitbox.knockback = stats.slash_knockback
	power_hitbox.knockback = stats.power_knockback
	(power_shape.shape as CircleShape2D).radius = stats.power_radius
	slash_shape.disabled = true
	power_shape.disabled = true
	health.changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	hurtbox.hit.connect(_on_hit)
	status.changed.connect(_on_status_changed)
	sprite.animation_finished.connect(_on_animation_finished)
	Events.levelled_up.connect(_on_levelled_up)
	Events.relics_changed.connect(_apply_relics)
	Events.relic_gained.connect(_on_relic_gained)
	Events.enemy_died.connect(_on_enemy_died)
	Events.gear_gained.connect(_on_gear_gained)
	Events.gear_changed.connect(_on_gear_changed)
	Events.weapon_changed.connect(func(_id: StringName) -> void: _apply_relics())
	Events.spell_changed.connect(func(_id: StringName) -> void: _apply_relics())
	sprite.play("idle")
	_apply_relics()


## Puts back the health and mana of a continued run.
func restore(hp: float, new_max_hp: float, new_mana: float, new_max_mana: float) -> void:
	health.max_hp = new_max_hp
	health.hp = minf(hp, new_max_hp)
	max_mana = new_max_mana
	mana = minf(new_mana, new_max_mana)
	_gear_hp = Gear.add(&"max_hp")          # the saved maximums already include the gear worn
	_gear_mana = Gear.add(&"max_mana")
	announce()


## Tells listeners (the HUD) the current health and mana. Called when a floor starts.
func announce() -> void:
	Events.player_hp_changed.emit(health.hp, health.max_hp)
	_announce_mana()
	Events.player_status_changed.emit(status)


func is_dashing() -> bool:
	return _dash_left > 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	if mana < max_mana:
		mana = minf(mana + stats.mana_regen * _regen_mod * delta, max_mana)
		if int(mana) != _mana_shown:          # the HUD shows whole numbers; no need to tell it every frame
			_announce_mana()

	if is_dashing():
		_dash_left -= delta
		velocity = _dash_dir * stats.dash_speed
		move_and_slide()
		if _dash_left <= 0.0:
			_end_dash()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO and not _slashing:
		facing = _snap_to_4(input)
	if Input.is_action_just_pressed("dash") and _dash_cooldown == 0.0:
		_start_dash(input)
		return
	velocity = input * stats.speed * _speed_mod * status.speed_multiplier() + _knock
	move_and_slide()

	if _cooldown == 0.0:
		if Input.is_action_pressed("power_slash") and mana >= float(_spell["cost"]) and _worth_casting():
			_cast()
		elif Input.is_action_pressed("slash"):
			_slash()
	if Input.is_action_just_pressed("use_health_potion"):
		drink_health_potion()
	if Input.is_action_just_pressed("use_mana_potion"):
		drink_mana_potion()
	_update_animation(input)


## A short burst of speed during which nothing can hit the player.
## Goes where the stick points, or the way the player faces when it is at rest.
func _start_dash(input: Vector2) -> void:
	_dash_dir = input.normalized() if input != Vector2.ZERO else facing
	_dash_left = stats.dash_time
	_dash_cooldown = stats.dash_cooldown * _dash_cooldown_mod
	hurtbox.dodging = true
	sprite.modulate.a = DASH_ALPHA
	Sfx.play(&"dash")


func _end_dash() -> void:
	_dash_left = 0.0
	hurtbox.dodging = false
	sprite.modulate.a = 1.0


func _slash() -> void:
	_cooldown = stats.slash_cooldown * _weapon["cooldown"]
	_slashing = true
	# from the base every time, never from itself
	slash_hitbox.damage = stats.slash_damage * Run.level * _damage_mod * _weapon["damage"]
	slash_hitbox.inflict_strength = stats.burn_dps * Run.level
	slash_hitbox.position = Vector2(0, -12) + facing * _weapon["offset"]
	slash_fx.position = Vector2(0, -10) + facing * 8.0     # at the hand, not over the face
	slash_fx.play(facing, _weapon)
	sprite.play("slash_" + DIR_NAMES[facing])
	sprite.frame = 0                                   # restart if the same slash was still playing
	Sfx.play(&"slash")
	_swing(slash_shape, _weapon["delay"])


## Mend is not cast at full health: the mana would be wasted.
func _worth_casting() -> bool:
	return _spell["kind"] != "mend" or health.hp < health.max_hp


## Casts the spell the hero knows (Spells.ALL): the mana attack.
func _cast() -> void:
	_cooldown = _spell["cooldown"]
	_slashing = true
	mana -= float(_spell["cost"])
	_announce_mana()
	sprite.play("slash_idle")
	sprite.frame = 0
	Sfx.play(&"power_slash")
	var hit: float = stats.slash_damage * Run.level * _damage_mod * float(_spell.get("damage", 0.0))
	match _spell["kind"]:
		"ring":
			power_hitbox.damage = hit
			power_hitbox.knockback = stats.power_knockback * float(_spell.get("knockback", 1.0))
			(power_shape.shape as CircleShape2D).radius = _spell["radius"]
			power_ring.play(_spell["radius"])
			Events.shake.emit(2.0)
			_swing(power_shape)
		"bolt":
			var shots: int = _spell["count"]
			for i in shots:
				var share := 0.0 if shots == 1 else float(i) / (shots - 1) - 0.5
				_shoot(facing.rotated(deg_to_rad(_spell["arc"]) * share), hit)
		"storm":
			for i in int(_spell["count"]):
				_shoot(Vector2.from_angle(TAU * i / int(_spell["count"])), hit)
			Events.shake.emit(1.5)
		"seek":
			var targets := _nearest_enemies(int(_spell["count"]))
			for i in int(_spell["count"]):
				# with fewer enemies than shots the spare ones go to the nearest again; with none, ahead
				var aim := facing if targets.is_empty() else \
					global_position.direction_to((targets[i % targets.size()] as Node2D).global_position)
				_shoot(aim, hit)
		"mend":
			health.heal(health.max_hp * float(_spell["heal"]))
			sparkles.burst(HEAL_COLOR)
			_flash_once(HEAL_COLOR, 0.8, 0.3)


## The living enemies closest to the hero, nearest first.
func _nearest_enemies(most: int) -> Array:
	var living := get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node) -> bool:
		return (enemy as Enemy).state != Enemy.State.DEAD and not (enemy as Enemy).is_dormant())
	living.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	return living.slice(0, most)


## One shot of a spell. It is the enemies' projectile with its aim reversed:
## it hits what enemies are hit by, and passes through the hero.
func _shoot(direction: Vector2, damage: float) -> void:
	var shot: Projectile = SPELL_SHOT.instantiate()
	shot.collision_mask = 1 | 16            # walls, and enemy hurtboxes
	shot.velocity = direction * float(_spell["speed"])
	shot.damage = damage
	shot.look = int(_spell.get("look", Projectile.Look.BLADE)) as Projectile.Look
	if _spell.has("burn"):
		shot.inflicts = Status.Kind.BURN
		shot.inflict_time = _spell["burn"]
		shot.inflict_strength = 2.0 + Run.level
	elif _spell.has("slow"):
		shot.inflicts = Status.Kind.SLOW
		shot.inflict_time = _spell["slow"]
	get_parent().add_child(shot)
	shot.global_position = global_position + Vector2(0.0, -12.0)


## Switches a hit shape on for a moment. Everything inside it is hit once.
## A heavy weapon is raised first: with a delay the hit lands that much later.
func _swing(shape: CollisionShape2D, delay := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false, true).timeout
		if _dead:
			return
	shape.set_deferred("disabled", false)
	await get_tree().create_timer(stats.slash_active_time, false, true).timeout
	shape.set_deferred("disabled", true)


## Returns true if a potion was drunk. Nothing is wasted at full health.
func drink_health_potion() -> bool:
	if _dead or health.hp >= health.max_hp or not Run.take_potion(Pickup.Kind.HEALTH_POTION):
		return false
	health.heal(stats.health_potion_heal)
	Sfx.play(&"drink")
	sparkles.burst(HEAL_COLOR, 7)
	_flash_once(HEAL_COLOR, 0.8, 0.3)
	return true


func drink_mana_potion() -> bool:
	if _dead or mana >= max_mana or not Run.take_potion(Pickup.Kind.MANA_POTION):
		return false
	mana = minf(mana + stats.mana_potion_restore, max_mana)
	Sfx.play(&"drink")
	sparkles.burst(MANA_COLOR, 7)
	_announce_mana()
	_flash_once(MANA_COLOR, 0.8, 0.3)
	return true


## Permanent upgrades, from shops and relics.
func raise_max_hp(amount: float) -> void:
	health.set_max(health.max_hp + amount)
	health.heal(amount)


func raise_max_mana(amount: float) -> void:
	max_mana += amount
	mana = minf(mana + amount, max_mana)
	_announce_mana()


## Reads what the held relics and the weapon change, once, into plain variables.
func _apply_relics() -> void:
	_weapon = Weapons.ALL[Run.weapon]
	(slash_shape.shape as CircleShape2D).radius = _weapon["radius"]
	slash_hitbox.knockback = stats.slash_knockback * _weapon["knockback"]
	_speed_mod = Run.mod(&"speed")
	_damage_mod = Run.mod(&"slash_damage")
	_regen_mod = Run.mod(&"mana_regen")
	_dash_cooldown_mod = Run.mod(&"dash_cooldown")
	_heal_on_kill = Run.bonus(&"heal_on_kill")
	hurtbox.damage_scale = Run.mod(&"damage_taken")
	var burn_time := Run.bonus(&"slash_burn_time")
	slash_hitbox.inflicts = Status.Kind.BURN if burn_time > 0.0 else Status.Kind.NONE
	slash_hitbox.inflict_time = burn_time
	# a ring spell slows for as long as the spell or the relics say, whichever
	# is longer; a ring of fire burns instead
	_spell = Spells.ALL[Run.spell]
	var slow_time := maxf(Run.bonus(&"power_slow_time"), float(_spell.get("slow", 0.0)))
	power_hitbox.inflicts = Status.Kind.SLOW if slow_time > 0.0 else Status.Kind.NONE
	power_hitbox.inflict_time = slow_time
	if _spell.has("burn") and _spell["kind"] == "ring":
		power_hitbox.inflicts = Status.Kind.BURN
		power_hitbox.inflict_time = _spell["burn"]
		power_hitbox.inflict_strength = 2.0 + Run.level


func _on_gear_gained(_id: StringName) -> void:
	sparkles.burst(GOLD)


## The picture dresses itself (HeroSprite). Here the numbers change: the
## multipliers are read again, and maximum health and mana move by the
## difference between what the old gear gave and what the new gear gives.
func _on_gear_changed() -> void:
	_apply_relics()
	var hp_now := Gear.add(&"max_hp")
	if hp_now != _gear_hp:
		var gain := hp_now - _gear_hp
		_gear_hp = hp_now
		health.set_max(maxf(health.max_hp + gain, 1.0))
		if gain > 0.0:
			health.heal(gain)
	var mana_now := Gear.add(&"max_mana")
	if mana_now != _gear_mana:
		var gain := mana_now - _gear_mana
		_gear_mana = mana_now
		max_mana = maxf(max_mana + gain, 0.0)
		mana = clampf(mana + maxf(gain, 0.0), 0.0, max_mana)
		_announce_mana()


func _on_relic_gained(id: StringName) -> void:
	var extra_hp: float = Relics.ALL[id].get("add", {}).get("max_hp", 0.0)
	if extra_hp > 0.0:
		raise_max_hp(extra_hp)
	sparkles.burst(GOLD)


func _on_enemy_died(_enemy: Enemy) -> void:
	if _heal_on_kill > 0.0 and not _dead:
		health.heal(_heal_on_kill)


func _announce_mana() -> void:
	_mana_shown = int(mana)
	Events.player_mana_changed.emit(mana, max_mana)


func _flash_once(color: Color, amount: float, time: float) -> void:
	sprite.flash(color, amount, time)


func _update_animation(input: Vector2) -> void:
	if _slashing:
		return
	if input == Vector2.ZERO:
		# stand still facing the way last walked; "idle" on its own is the one facing down
		sprite.play("idle" if facing == Vector2.DOWN else "idle_" + DIR_NAMES[facing])
	else:
		sprite.play("walk_" + DIR_NAMES[facing])


func _snap_to_4(v: Vector2) -> Vector2:
	if absf(v.x) > absf(v.y):
		return Vector2(signf(v.x), 0.0)
	return Vector2(0.0, signf(v.y))


func _on_animation_finished() -> void:
	_slashing = false


func _on_health_changed(hp: float, max_hp: float) -> void:
	Events.player_hp_changed.emit(hp, max_hp)


func _on_status_changed() -> void:
	sprite.tint(status.tint())
	Events.player_status_changed.emit(status)


func _on_hit(damage: float, from: Vector2, knockback: float) -> void:
	Events.player_hit.emit(damage)
	if knockback > 0.0 and not from.is_equal_approx(global_position):
		_knock = from.direction_to(global_position) * knockback
	# white flash, then a blink for as long as the mercy time protects the player
	_flash_once(Color.WHITE, 1.0, 0.15)
	var blink := create_tween().set_loops(3)
	blink.tween_property(sprite, "modulate:a", 0.35, hurtbox.mercy_time / 6.0)
	blink.tween_property(sprite, "modulate:a", 1.0, hurtbox.mercy_time / 6.0)


func _on_levelled_up(level: int) -> void:
	health.set_max(health.max_hp + level * stats.hp_per_level, true)   # Unity: maxHealth += level * 50
	max_mana += stats.mana_per_level
	mana = max_mana
	_announce_mana()
	sparkles.burst(GOLD)


func _on_died() -> void:
	_dead = true
	velocity = Vector2.ZERO
	hurtbox.invulnerable = true
	status.clear()
	Events.player_died.emit()
