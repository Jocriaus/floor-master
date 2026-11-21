class_name ShopItem
extends Area2D
## Something for sale in a shop room. Walk into it with enough coins to buy it.

signal bought(item: ShopItem)

enum Kind { HEALTH_POTION, MANA_POTION, MAX_HP, MAX_MANA }

const HEALTH_POTION_ART := preload("res://assets/items/health_potion.png")
const MANA_POTION_ART := preload("res://assets/items/mana_potion.png")
const HEART_ART := preload("res://assets/ui/health.png")
const CRYSTAL_ART := preload("res://assets/ui/mana.png")
## What each kind looks like, costs and gives. "amount" only matters for upgrades.
const OFFERS := {
	Kind.HEALTH_POTION: {"art": HEALTH_POTION_ART, "price": 8, "amount": 1},
	Kind.MANA_POTION: {"art": MANA_POTION_ART, "price": 6, "amount": 1},
	Kind.MAX_HP: {"art": HEART_ART, "price": 20, "amount": 25},
	Kind.MAX_MANA: {"art": CRYSTAL_ART, "price": 15, "amount": 15},
}
const CANNOT_AFFORD := Color(1.0, 0.4, 0.35)

## Set before the item enters the tree.
@export var kind := Kind.HEALTH_POTION

var price := 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var price_label: Label = $PriceLabel


func _ready() -> void:
	var offer: Dictionary = OFFERS[kind]
	price = offer["price"]
	sprite.texture = offer["art"]
	price_label.text = str(price)
	body_entered.connect(_on_body_entered)
	# a slow bob so the goods read as something to take
	var bob := create_tween().set_loops()
	bob.tween_property(sprite, "position:y", sprite.position.y - 3.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", sprite.position.y, 0.6).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	if not Run.spend_coins(price):
		Sfx.play(&"deny")
		price_label.modulate = CANNOT_AFFORD
		create_tween().tween_property(price_label, "modulate", Color.WHITE, 0.6)
		return
	var amount: int = OFFERS[kind]["amount"]
	match kind:
		Kind.HEALTH_POTION:
			Run.collect(Pickup.Kind.HEALTH_POTION, amount)
		Kind.MANA_POTION:
			Run.collect(Pickup.Kind.MANA_POTION, amount)
		Kind.MAX_HP:
			player.raise_max_hp(amount)
		Kind.MAX_MANA:
			player.raise_max_mana(amount)
	Sfx.play(&"buy")
	bought.emit(self)
	queue_free()
