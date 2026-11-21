class_name Player
extends CharacterBody2D

const SPEED := 125.0            # Unity moveSpeed 5 x 25 px per unit
const SLASH_COOLDOWN := 0.5     # Unity attackRate: 2 per second
const SLASH_OFFSET := 20.0      # how far in front of the player the hit circle sits
const SLASH_ACTIVE_TIME := 0.12 # how long the hit circle exists
const BASE_DAMAGE := 10.0
const FLASH_SHADER := preload("res://actors/hit_flash.gdshader")
const DIR_NAMES := {
	Vector2.DOWN: "down", Vector2.UP: "up",
	Vector2.LEFT: "left", Vector2.RIGHT: "right",
}

var facing := Vector2.DOWN

var _cooldown := 0.0
var _slashing := false
var _dead := false
var _flash := ShaderMaterial.new()

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var slash_hitbox: Hitbox = $SlashHitbox
@onready var slash_shape: CollisionShape2D = $SlashHitbox/CollisionShape2D


func _ready() -> void:
	add_to_group("player")
	slash_shape.disabled = true
	health.changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	hurtbox.hit.connect(_on_hit)
	sprite.animation_finished.connect(_on_animation_finished)
	Events.levelled_up.connect(_on_levelled_up)
	_flash.shader = FLASH_SHADER
	sprite.material = _flash
	sprite.play("idle")


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO and not _slashing:
		facing = _snap_to_4(input)
	velocity = input * SPEED
	move_and_slide()

	_cooldown = maxf(_cooldown - delta, 0.0)
	if Input.is_action_pressed("slash") and _cooldown == 0.0:
		_slash()
	_update_animation(input)


func _slash() -> void:
	_cooldown = SLASH_COOLDOWN
	_slashing = true
	slash_hitbox.damage = BASE_DAMAGE * Run.level     # from the base every time, never from itself
	slash_hitbox.position = Vector2(0, -12) + facing * SLASH_OFFSET
	sprite.play("slash_" + DIR_NAMES[facing])
	sprite.frame = 0                                   # restart if the same slash was still playing
	slash_shape.set_deferred("disabled", false)
	await get_tree().create_timer(SLASH_ACTIVE_TIME, false, true).timeout
	slash_shape.set_deferred("disabled", true)


func _update_animation(input: Vector2) -> void:
	if _slashing:
		return
	if input == Vector2.ZERO:
		sprite.play("idle")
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


func _on_hit(damage: float, _from: Vector2, _knockback: float) -> void:
	Events.player_hit.emit(damage)
	# white flash, then a blink for as long as the mercy time protects the player
	_flash.set_shader_parameter(&"amount", 1.0)
	var flash := create_tween()
	flash.tween_property(_flash, "shader_parameter/amount", 0.0, 0.15)
	var blink := create_tween().set_loops(3)
	blink.tween_property(sprite, "modulate:a", 0.35, hurtbox.mercy_time / 6.0)
	blink.tween_property(sprite, "modulate:a", 1.0, hurtbox.mercy_time / 6.0)


func _on_levelled_up(level: int) -> void:
	health.set_max(health.max_hp + level * 50.0, true)   # Unity: maxHealth += level * 50


func _on_died() -> void:
	_dead = true
	velocity = Vector2.ZERO
	hurtbox.invulnerable = true
	Events.player_died.emit()
