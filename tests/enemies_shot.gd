extends Node
## Saves one screenshot with every enemy standing in a row, then an elite.
## SHOT_OUT is the file prefix. Writes <prefix>_lineup.png.

const ROW := [
	"bat", "bat_swarmling", "ember_bat", "wisp", "skull_fire", "skeleton",
	"bone_thrower", "golemling", "mimic", "haunted_armour",
]


func _ready() -> void:
	var prefix := OS.get_environment("SHOT_OUT")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _wait(5)
	game.player.global_position = Vector2(320, 300)
	var room: Room = game.dungeon.rooms[Vector2i.ZERO]
	for child in room.sorted.get_children() + room.floor_layer.get_children():
		child.queue_free()                      # an empty floor to stand them on
	for i in ROW.size():
		var enemy: Enemy = load("res://actors/enemies/%s.tscn" % ROW[i]).instantiate()
		enemy.position = Vector2(60 + i * 54, 150)
		room.sorted.add_child(enemy)            # no target: they stand still
	var elite: Enemy = load("res://actors/enemies/skeleton.tscn").instantiate()
	elite.elite = true
	elite.position = Vector2(200, 250)
	room.sorted.add_child(elite)
	var bone: Projectile = load("res://actors/enemies/projectile.tscn").instantiate()
	bone.position = Vector2(440, 240)
	room.sorted.add_child(bone)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(prefix + "_lineup.png")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
