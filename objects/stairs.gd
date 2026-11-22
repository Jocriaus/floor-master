class_name Stairs
extends Area2D
## A hatch in the floor. The one a dead boss leaves leads to the next floor;
## a hatch with travel_to set leads to that spot instead (the secret basement
## and the way back up).

const ARM_TIME := 0.8              # seconds before the hatch reacts at all
const NEXT_FLOOR := Vector2.INF

## Where stepping on it takes the player, as a global position.
## Left at NEXT_FLOOR it ends the floor.
var travel_to := NEXT_FLOOR
## A sealed hatch is hidden and does nothing until reveal() is called.
var sealed := false

var _ready_to_use := false
var _classic_texture: Texture2D
var _classic_scale := Vector2.ONE
var _armed := false


func _ready() -> void:
	var sprite: Sprite2D = $Sprite2D
	_classic_texture = sprite.texture
	_classic_scale = sprite.scale
	_apply_look()
	Events.art_style_changed.connect(_apply_look)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if sealed:
		hide()
	else:
		reveal()


## The classic hatch is the big trapdoor picture at half size. The new style
## has one drawn at the size it is shown.
func _apply_look() -> void:
	var sprite: Sprite2D = $Sprite2D
	sprite.texture = ArtStyle.prop_texture(&"hatch_small") if ArtStyle.is_new() else _classic_texture
	sprite.scale = Vector2.ONE if ArtStyle.is_new() else _classic_scale


func reveal() -> void:
	sealed = false
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ARM_TIME)
	await get_tree().create_timer(ARM_TIME, false, true).timeout
	_ready_to_use = true
	# if the player already stands on it, they must step off first: no surprise trips
	_armed = not has_overlapping_bodies()


func _on_body_entered(body: Node2D) -> void:
	if not _armed or not body is Player:
		return
	_armed = false
	if travel_to == NEXT_FLOOR:
		Events.stairs_taken.emit()
	else:
		Events.hatch_taken.emit(travel_to)


func _on_body_exited(_body: Node2D) -> void:
	if _ready_to_use:
		_armed = true
