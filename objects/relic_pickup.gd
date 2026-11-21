class_name RelicPickup
extends Area2D
## A relic lying in the world: a floating gem in the relic's colour.

const SIZE := 7.0

## Which relic this is: a key of Relics.ALL. Set before it enters the tree.
var relic_id: StringName = &""

var _bob := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_bob += delta * 3.0
	queue_redraw()


func _draw() -> void:
	if not Relics.ALL.has(relic_id):
		return
	var centre := Vector2(0.0, -12.0 + sin(_bob) * 2.5)
	var gem := PackedVector2Array([
		centre + Vector2(0, -SIZE), centre + Vector2(SIZE * 0.75, 0),
		centre + Vector2(0, SIZE), centre + Vector2(-SIZE * 0.75, 0)])
	draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(0, -2), Vector2(5, 0), Vector2(0, 2)]), Color(0, 0, 0, 0.35))
	draw_colored_polygon(gem, Relics.color(relic_id))
	draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]), Color.WHITE, 1.0)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and Relics.ALL.has(relic_id):
		Run.add_relic(relic_id)
		Sfx.play(&"relic")
		queue_free()
