class_name ArtStyle
## The two looks of the game. Classic is the art the game was built with. New
## is the redrawn set, in the style of the hero: one pixel size, a black
## outline, three tones, a shadow under everything. Which one is shown is the
## player's choice in the settings (Save.art_style); nothing but pictures
## depends on it.
##
## The new pictures are sprite sheets of three frames in a row, four per
## creature (front, back, left, right), in assets/enemies_new/. They are drawn
## by tools/style/make_enemies.py. This script turns a creature's four sheets
## into the SpriteFrames an AnimatedSprite2D plays, once, and keeps them.

enum { CLASSIC, NEW }

const FOLDER := "res://assets/enemies_new/%s_%s.png"
const SHEETS := {&"walk_down": "front", &"walk_up": "back", &"walk_left": "left", &"walk_right": "right"}
const FRAMES_PER_SHEET := 3
const FPS := 6.0
const SHADOW_COLOR := Color(0, 0, 0, 0.3)

static var _frames := {}               # creature name -> SpriteFrames


static func is_new() -> bool:
	return Save.art_style == NEW


## Whether a creature has pictures in the new style.
static func has(creature: StringName) -> bool:
	return creature != &"" and ResourceLoader.exists(FOLDER % [creature, "front"])


## The walking animations of a creature in the new style.
static func frames(creature: StringName) -> SpriteFrames:
	if _frames.has(creature):
		return _frames[creature]
	var built := SpriteFrames.new()
	built.remove_animation(&"default")
	for animation: StringName in SHEETS:
		var sheet: Texture2D = load(FOLDER % [creature, SHEETS[animation]])
		var width := sheet.get_width() / FRAMES_PER_SHEET
		built.add_animation(animation)
		built.set_animation_loop(animation, true)
		built.set_animation_speed(animation, FPS)
		for i in FRAMES_PER_SHEET:
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(i * width, 0, width, sheet.get_height())
			built.add_frame(animation, frame)
	_frames[creature] = built
	return built


## The soft oval the new style puts under everything that stands.
static func shadow(width: float) -> Polygon2D:
	var oval := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 16:
		points.append(Vector2(cos(TAU * i / 16.0) * width / 2.0, sin(TAU * i / 16.0) * width / 6.0))
	oval.polygon = points
	oval.color = SHADOW_COLOR
	oval.name = "Shadow"
	return oval
