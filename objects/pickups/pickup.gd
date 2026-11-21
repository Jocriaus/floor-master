class_name Pickup
extends Area2D
## Something an enemy drops: walk over it to collect it.

enum Kind { COIN, HEALTH_POTION, MANA_POTION }

const POP_HEIGHT := 14.0
const POP_TIME := 0.3
## One material shared by every pickup: the shader staggers the shine by position.
const SHINE := preload("res://objects/shine_material.tres")

@export var kind := Kind.COIN
@export var amount := 1

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.material = SHINE
	# hop out of the enemy, and only become collectable once landed
	monitoring = false
	var rest_y := sprite.position.y
	var pop := create_tween()
	pop.tween_property(sprite, "position:y", rest_y - POP_HEIGHT, POP_TIME / 2.0).set_ease(Tween.EASE_OUT)
	pop.tween_property(sprite, "position:y", rest_y, POP_TIME / 2.0).set_ease(Tween.EASE_IN)
	pop.tween_callback(set_monitoring.bind(true))


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	Run.collect(kind, amount)
	Sfx.play(&"pickup_coin" if kind == Kind.COIN else &"pickup_potion")
	queue_free()
