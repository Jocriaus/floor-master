class_name HeroSprite
extends AnimatedSprite2D
## The hero's picture, built from three layers: feet, body and head, each its
## own sprite sheet (assets/player/parts/, cut by tools/split_player_parts.py).
## The layers play the same animation in step, so to the rest of the game this
## is one AnimatedSprite2D: call play() on it as usual.
##
## Layers are what lets gear show. A body piece dyes the body layer, boots dye
## the feet layer, and a head piece is a hat drawn on top of the head layer.
## The game's hero and the preview on the hero page are both this node.

const SHADER := preload("res://actors/hit_flash.gdshader")
const PARTS: Array[StringName] = [&"feet", &"body", &"head"]      # drawn in this order
const FRAMES := {
	&"feet": preload("res://actors/player/player_frames_feet.tres"),
	&"body": preload("res://actors/player/player_frames_body.tres"),
	&"head": preload("res://actors/player/player_frames_head.tres"),
}

var layers := {}                       # part -> the AnimatedSprite2D showing it (feet: this node)
var materials := {}                    # part -> its ShaderMaterial
var hat := Sprite2D.new()
## The hero page sets this: show the chosen outfit, not what a run is wearing.
var show_outfit := false

var _flash_tween: Tween
var _shadow: Polygon2D


func _ready() -> void:
	sprite_frames = FRAMES[&"feet"]    # in the editor the scene shows the whole hero; in the game this node is the feet
	for part in PARTS:
		var layer: AnimatedSprite2D = self
		if part != &"feet":
			layer = AnimatedSprite2D.new()
			layer.sprite_frames = FRAMES[part]
			add_child(layer)
		var material_of_part := ShaderMaterial.new()
		material_of_part.shader = SHADER
		layer.material = material_of_part
		layers[part] = layer
		materials[part] = material_of_part
	hat.position = Gear.HAT_OFFSET
	add_child(hat)
	animation_changed.connect(_keep_in_step)
	frame_changed.connect(_keep_in_step)
	Events.gear_changed.connect(dress)
	Events.art_style_changed.connect(_show_shadow)
	_show_shadow()
	set_shader_value(&"amount", 0.0)
	dress()
	_keep_in_step()


## The new art style puts a soft oval under everything that stands.
func _show_shadow() -> void:
	if _shadow:
		_shadow.queue_free()
		_shadow = null
	if ArtStyle.is_new():
		_shadow = ArtStyle.shadow(22.0)
		_shadow.show_behind_parent = true
		_shadow.position.y = 26.0           # at the feet: the sprite's middle is that far above them
		add_child(_shadow)
		move_child(_shadow, 0)


## The body and head show whatever frame the feet are on.
func _keep_in_step() -> void:
	for part: StringName in [&"body", &"head"]:
		var layer: AnimatedSprite2D = layers[part]
		layer.animation = animation
		layer.frame = frame
	# the side views do not have the head in the middle of the frame
	var facing := String(animation)
	hat.position.x = -3.0 if facing.contains("left") else 3.0 if facing.contains("right") else 0.0


## Applies the chosen colour scheme and everything worn.
func dress() -> void:
	var look: Dictionary = Save.look()
	set_shader_value(&"hue_shift", look["hue"])
	set_shader_value(&"saturation", look["saturation"])
	for part: StringName in [&"body", &"feet"]:
		var id := _worn(part)
		(materials[part] as ShaderMaterial).set_shader_parameter(&"dye", 1.0 if id != &"" else 0.0)
		if id != &"":
			(materials[part] as ShaderMaterial).set_shader_parameter(&"dye_color", Gear.dye(id))
	var head := _worn(&"head")
	hat.texture = Gear.icon(head) if head != &"" else null


func _worn(slot: StringName) -> StringName:
	return Save.outfit_of(slot) if show_outfit else Run.worn(slot)


## Sets one shader value on all three layers.
func set_shader_value(parameter: StringName, value: Variant) -> void:
	for part in PARTS:
		(materials[part] as ShaderMaterial).set_shader_parameter(parameter, value)


## The whole hero blinks towards a colour and back.
func flash(color: Color, amount: float, time: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	set_shader_value(&"flash_color", color)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(value: float) -> void: set_shader_value(&"amount", value), amount, 0.0, time)


## A tint over every layer (burning, slowed).
func tint(color: Color) -> void:
	for part in PARTS:
		(layers[part] as AnimatedSprite2D).self_modulate = color
