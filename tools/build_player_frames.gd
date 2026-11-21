extends SceneTree
## One-off tool: builds actors/player/player_frames.tres from the sprite sheets.
## Run: godot --headless --path . --script tools/build_player_frames.gd

const FRAME := 64
# animation name: [sheet, frame count, fps, loop]
const ANIMS := {
	"idle": ["character_sprite_idle", 5, 10.0, true],
	# standing still while facing the other three ways (made by tools/aseprite/make_idles.lua)
	"idle_left": ["character_sprite_idle_left", 4, 4.5, true],
	"idle_right": ["character_sprite_idle_right", 4, 4.5, true],
	"idle_up": ["character_sprite_idle_up", 4, 4.5, true],
	"walk_down": ["character_sprite_front", 4, 10.0, true],
	"walk_up": ["character_sprite_back", 4, 10.0, true],
	"walk_left": ["character_sprite_left", 4, 10.0, true],
	"walk_right": ["character_sprite_right", 4, 10.0, true],
	"slash_idle": ["character_sprite_slash_idle", 5, 12.0, false],
	"slash_down": ["character_sprite_slash_front", 6, 12.0, false],
	"slash_up": ["character_sprite_slash_back", 6, 12.0, false],
	"slash_left": ["character_sprite_slash_left", 6, 12.0, false],
	"slash_right": ["character_sprite_slash_right", 6, 12.0, false],
}


func _init() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim: String in ANIMS:
		var spec: Array = ANIMS[anim]
		var sheet: Texture2D = load("res://assets/player/%s.png" % spec[0])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, spec[2])
		frames.set_animation_loop(anim, spec[3])
		for i: int in spec[1]:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * FRAME, 0, FRAME, FRAME)
			frames.add_frame(anim, atlas)
	var err := ResourceSaver.save(frames, "res://actors/player/player_frames.tres")
	print("player_frames.tres: ", error_string(err))
	quit()
