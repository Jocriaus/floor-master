extends Control
## A small gem in the HUD for one held relic.

var relic_id: StringName = &""


func _ready() -> void:
	custom_minimum_size = Vector2(9, 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not Relics.ALL.has(relic_id):
		return
	var c := size / 2.0
	var gem := PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(3.5, 0), c + Vector2(0, 4.5), c + Vector2(-3.5, 0)])
	draw_colored_polygon(gem, Relics.color(relic_id))
	draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]), Color(0, 0, 0, 0.8), 1.0)
