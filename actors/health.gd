class_name Health
extends Node
## Hit points for anything that can be damaged: player, enemies, later barrels.

signal changed(hp: float, max_hp: float)
signal died

@export var max_hp := 100.0

var hp := 0.0


func _ready() -> void:
	hp = max_hp


func is_dead() -> bool:
	return hp <= 0.0


func damage(amount: float) -> void:
	if is_dead():
		return
	hp = maxf(hp - amount, 0.0)
	changed.emit(hp, max_hp)
	if is_dead():
		died.emit()


func heal(amount: float) -> void:
	if is_dead():
		return
	hp = minf(hp + amount, max_hp)
	changed.emit(hp, max_hp)


## Changes the maximum. With refill, also restores to full.
func set_max(value: float, refill := false) -> void:
	max_hp = value
	hp = max_hp if refill else minf(hp, max_hp)
	changed.emit(hp, max_hp)
