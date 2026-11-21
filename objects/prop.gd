class_name Prop
extends Node2D
## A piece of furniture or decoration. The node's origin is at the base of the
## object, which is the point the room's Y-sort compares against actors.

## Pixels from the centre of the art down to its base. Spawn points mark the
## centre (as Unity did), so the room adds this when placing the prop.
@export var base_offset := 0.0
## Rugs lie on the floor: drawn under everything instead of being Y-sorted.
@export var on_floor := false
## Solid props block movement and enemy pathfinding.
@export var solid := false


func _ready() -> void:
	if solid:
		add_to_group("blocks_path")
