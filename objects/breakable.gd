class_name Breakable
extends Prop
## Furniture that one hit smashes: barrels and crates. It may hold a little loot,
## and once it is gone enemies can walk where it stood.

signal broken(prop: Breakable)

const DEBRIS_COLOR := Color(0.55, 0.38, 0.22)

@export_range(0.0, 1.0) var coin_chance := 0.35
@export_range(0.0, 1.0) var potion_chance := 0.05

var is_broken := false

var _hurtbox: Hurtbox


func _ready() -> void:
	super()
	# the area a slash must touch is the same rectangle that blocks movement, a little larger
	var body_shape: CollisionShape2D = $Body/CollisionShape2D
	var area_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = (body_shape.shape as RectangleShape2D).size + Vector2(4, 8)
	area_shape.shape = rect
	area_shape.position = body_shape.position + Vector2(0, -4)
	_hurtbox = Hurtbox.new()
	_hurtbox.collision_layer = 16        # enemy_hurtbox: whatever hurts enemies breaks this
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.add_child(area_shape)
	add_child(_hurtbox)
	_hurtbox.hit.connect(_on_hit)


func _on_hit(_damage: float, _from: Vector2, _knockback: float) -> void:
	if is_broken:
		return
	is_broken = true
	solid = false
	remove_from_group("blocks_path")
	_hurtbox.set_deferred("monitorable", false)
	($Body/CollisionShape2D as CollisionShape2D).set_deferred("disabled", true)
	Sfx.play(&"prop_break")
	Events.shake.emit(1.5)
	_throw_debris()
	broken.emit(self)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.25, 0.6), 0.08)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	tween.tween_interval(0.6)            # let the debris finish before the node goes
	tween.tween_callback(queue_free)


func _throw_debris() -> void:
	var bits := CPUParticles2D.new()
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = 10
	bits.lifetime = 0.5
	bits.direction = Vector2.UP
	bits.spread = 70.0
	bits.initial_velocity_min = 50.0
	bits.initial_velocity_max = 110.0
	bits.gravity = Vector2(0, 320)
	bits.scale_amount_min = 2.0
	bits.scale_amount_max = 4.0
	bits.color = DEBRIS_COLOR
	bits.position = Vector2(0, -10)
	bits.top_level = false
	add_child(bits)
	bits.emitting = true


## The area a hit must reach. The automated checks strike it directly.
func hurtbox_for_checks() -> Hurtbox:
	return _hurtbox
