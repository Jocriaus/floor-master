class_name ShopItem
extends Area2D
## Something for sale in a shop room. Walk into it with enough coins to buy it.
## A piece of gear that jumped out of a treasure chest is the same thing with
## no price.

signal bought(item: ShopItem)

enum Kind { HEALTH_POTION, MANA_POTION, MAX_HP, MAX_MANA, WEAPON, GEAR, SPELL }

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
const SHINE := preload("res://objects/shine_material.tres")

## Set before the item enters the tree.
@export var kind := Kind.HEALTH_POTION

## For Kind.WEAPON: which one, a key of Weapons.ALL.
var weapon_id: StringName = &""
## For Kind.SPELL: which one, a key of Spells.ALL.
var spell_id: StringName = &""

## For Kind.GEAR: which piece, a key of Gear.ALL, and whether it is a find
## (free) or for sale.
var gear_id: StringName = &""
var free := false

var price := 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var price_label: Label = $PriceLabel


func _ready() -> void:
	if kind == Kind.WEAPON:
		price = Weapons.ALL[weapon_id]["price"]
		sprite.texture = Weapons.ALL[weapon_id]["icon"]
	elif kind == Kind.SPELL:
		price = Spells.ALL[spell_id]["price"]
		sprite.texture = Spells.icon(spell_id)
	elif kind == Kind.GEAR:
		price = 0 if free else Gear.ALL[gear_id]["price"]
		sprite.texture = Gear.icon(gear_id)
		price_label.visible = not free
		$PriceCoin.visible = not free
	else:
		var offer: Dictionary = OFFERS[kind]
		price = offer["price"]
		sprite.texture = offer["art"]
	price_label.text = str(price)
	sprite.material = SHINE
	body_entered.connect(_on_body_entered)
	# a slow bob so the goods read as something to take
	var bob := create_tween().set_loops()
	bob.tween_property(sprite, "position:y", sprite.position.y - 3.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", sprite.position.y, 0.6).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	# the weapon already in hand, or the spell already known, is refused before any coins change hands
	if (kind == Kind.WEAPON and Run.weapon == weapon_id) or (kind == Kind.SPELL and Run.spell == spell_id) \
			or not Run.spend_coins(price):
		Sfx.play(&"deny")
		price_label.modulate = CANNOT_AFFORD
		create_tween().tween_property(price_label, "modulate", Color.WHITE, 0.6)
		return
	var amount: int = OFFERS[kind]["amount"] if OFFERS.has(kind) else 0
	match kind:
		Kind.SPELL:
			Run.set_spell(spell_id)             # replaces the one known
		Kind.GEAR:
			Run.wear_gear(gear_id)              # worn at once, in place of what was in that slot
		Kind.WEAPON:
			Run.set_weapon(weapon_id)           # replaces the one in hand
		Kind.HEALTH_POTION:
			Run.collect(Pickup.Kind.HEALTH_POTION, amount)
		Kind.MANA_POTION:
			Run.collect(Pickup.Kind.MANA_POTION, amount)
		Kind.MAX_HP:
			player.raise_max_hp(amount)
		Kind.MAX_MANA:
			player.raise_max_mana(amount)
	Sfx.play(&"relic" if free else &"buy")
	bought.emit(self)
	queue_free()
