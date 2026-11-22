class_name Prop
extends Node2D
## A piece of furniture or decoration. The node's origin is at the base of the
## object, which is the point the room's Y-sort compares against actors.

## Pixels from the centre of the art down to its base. Spawn points mark the
## centre (as Unity did), so the room adds this when placing the prop.
@export var base_offset := 0.0
## Rugs lie on the floor: drawn under everything instead of being Y-sorted.
@export var on_floor := false
## Glasses, plates and candles: when a table is under one it stands on the
## table and is drawn as part of it; otherwise it is on the floor like any prop.
@export var tabletop := false
## Solid props block movement and enemy pathfinding.
@export var solid := false


var _classic: Array[Dictionary] = []   # how each sprite looked in the classic art


func _ready() -> void:
	if solid:
		add_to_group("blocks_path")
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite:
			_classic.append({"sprite": sprite, "texture": sprite.texture, "position": sprite.position,
				"scale": sprite.scale, "visible": sprite.visible})
	if not _classic.is_empty() and ArtStyle.new_picture_for(_classic[0]["texture"]) != null:
		_apply_look()
		Events.art_style_changed.connect(_apply_look)


## The new art style shows one new picture in place of the classic sprites
## (some classic props are two pictures, a column and its top for instance).
## The collider is not touched: a prop is as solid in either style.
func _apply_look() -> void:
	var picture := ArtStyle.new_picture_for(_classic[0]["texture"]) if ArtStyle.is_new() else null
	for i in _classic.size():
		var was: Dictionary = _classic[i]
		var sprite: Sprite2D = was["sprite"]
		if not is_instance_valid(sprite):
			continue
		sprite.texture = was["texture"]
		sprite.position = was["position"]
		sprite.scale = was["scale"]
		sprite.visible = was["visible"]
		if picture:
			if i == 0:
				ArtStyle.place(sprite, was["texture"], was["position"], was["scale"], picture, on_floor)
			else:
				sprite.visible = false
