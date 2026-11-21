class_name Room
extends Node2D
## One screen of the dungeon: background, walls, and the contents of a template.

const SIZE := Vector2(640, 360)

## Background variants (the three Closed Room images). One is picked per room.
@export var backgrounds: Array[Texture2D] = []
## The layout to fill this room with. Set before the room enters the tree.
@export var template: PackedScene

## Per-room random source, so the same seed always furnishes the room the same way.
var rng := RandomNumberGenerator.new()

@onready var background: Sprite2D = $Background
@onready var floor_layer: Node2D = $Floor
@onready var sorted: Node2D = $Sorted


func _ready() -> void:
	if not backgrounds.is_empty():
		background.texture = backgrounds[rng.randi() % backgrounds.size()]
	if template:
		_fill_from_template()


## Instantiates the template, replaces each prop spawn point with one of its
## options, and keeps the enemy spawn points for when the player walks in.
func _fill_from_template() -> void:
	var layout := template.instantiate()
	for point: SpawnPoint in layout.get_children():
		if point.kind != SpawnPoint.Kind.PROP:
			continue
		var scene := point.pick(rng)
		if scene == null:
			continue
		var prop: Prop = scene.instantiate()
		prop.position = point.position + Vector2(0.0, prop.base_offset)
		if prop.on_floor:
			floor_layer.add_child(prop)
		else:
			sorted.add_child(prop)
	layout.queue_free()
