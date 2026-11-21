extends Node2D
## The numbers that float up from whatever was just hit. A fixed pool of
## labels is reused, so a big fight creates nothing new.

const THEME := preload("res://ui/theme.tres")
const POOL := 24
const RISE := 16.0                 # pixels a number floats up
const TIME := 0.6
const ENEMY_COLOR := Color(1.0, 1.0, 0.95)
const BIG_COLOR := Color(1.0, 0.85, 0.3)
const PLAYER_COLOR := Color(1.0, 0.4, 0.35)
## Hits of at least this much on an enemy are shown in gold.
const BIG_HIT := 25.0

var _labels: Array[Label] = []
var _tweens: Array[Tween] = []
var _next := 0


func _ready() -> void:
	z_index = 50                           # above everything in the room
	for i in POOL:
		var label := Label.new()
		label.theme = THEME
		label.hide()
		add_child(label)
		_labels.append(label)
		_tweens.append(null)
	Events.damage_dealt.connect(_on_damage_dealt)


func shown() -> int:
	var count := 0
	for label in _labels:
		if label.visible:
			count += 1
	return count


func _on_damage_dealt(at: Vector2, amount: float, to_player: bool) -> void:
	if amount < 0.5:
		return
	var label := _labels[_next]
	if _tweens[_next]:
		_tweens[_next].kill()
	label.text = str(roundi(amount))
	label.modulate = PLAYER_COLOR if to_player else (BIG_COLOR if amount >= BIG_HIT else ENEMY_COLOR)
	label.global_position = at + Vector2(randf_range(-10.0, 2.0), -14.0)
	label.show()
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - RISE, TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.hide)
	_tweens[_next] = tween
	_next = (_next + 1) % POOL
