extends SceneTree
## One-off tool: builds the SpriteFrames for each enemy from its four sheets.
## Run: godot --headless --path . --script tools/build_enemy_frames.gd

# enemy name: frame size in pixels. Every sheet holds 3 frames in a row.
const ENEMIES := {
	"bat": Vector2i(16, 16),
	"skeleton": Vector2i(16, 32),
	"skull_fire": Vector2i(16, 32),
	"golem": Vector2i(32, 32),
}
const SHEETS := {"walk_down": "front", "walk_up": "back", "walk_left": "left", "walk_right": "right"}
const FRAME_COUNT := 3
const FPS := 10.0          # Unity sample rate


# enemies that pose as furniture use one still image for every direction
const STILL := {
	"haunted_armour": "res://assets/props/knight.png",
	"mimic": "res://assets/props/chest.png",
}


func _init() -> void:
	for enemy: String in STILL:
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for anim: String in SHEETS:
			frames.add_animation(anim)
			frames.set_animation_loop(anim, true)
			frames.add_frame(anim, load(STILL[enemy]))
		var still_path := "res://actors/enemies/%s_frames.tres" % enemy
		print(still_path, "  ", error_string(ResourceSaver.save(frames, still_path)))
	for enemy: String in ENEMIES:
		var size: Vector2i = ENEMIES[enemy]
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for anim: String in SHEETS:
			var sheet: Texture2D = load("res://assets/enemies/%s_%s.png" % [enemy, SHEETS[anim]])
			frames.add_animation(anim)
			frames.set_animation_speed(anim, FPS)
			frames.set_animation_loop(anim, true)
			for i: int in FRAME_COUNT:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(i * size.x, 0, size.x, size.y)
				frames.add_frame(anim, atlas)
		var path := "res://actors/enemies/%s_frames.tres" % enemy
		print(path, "  ", error_string(ResourceSaver.save(frames, path)))
	quit()
