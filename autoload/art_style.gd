class_name ArtStyle
## The two looks of the game. Classic is the art the game was built with. New
## is the redrawn set, in the style of the hero: one pixel size, a black
## outline, three tones, a shadow under everything. Which one is shown is the
## player's choice in the settings (Save.art_style); nothing but pictures
## depends on it.
##
## Creatures: the new pictures are sprite sheets of three frames in a row,
## four per creature (front, back, left, right), in assets/enemies_new/, drawn
## by tools/style/make_enemies.py. This script turns a creature's four sheets
## into the SpriteFrames an AnimatedSprite2D plays, once, and keeps them.
##
## Props: each classic prop picture has a new one in assets/props_new/, drawn
## by tools/style/make_props.py and listed in PROP_PICTURES. A prop asks for
## the new picture of whatever its sprite shows (Prop._apply_look), so the
## scenes themselves did not change.
##
## Rooms: the three room pictures and the front walls have new ones in
## assets/rooms_new/, drawn by tools/style/make_rooms.py to the same layout, so
## walls, doors and furniture stay where they are (Room._apply_look).

enum { CLASSIC, NEW }

const FOLDER := "res://assets/enemies_new/%s_%s.png"
const SHEETS := {&"walk_down": "front", &"walk_up": "back", &"walk_left": "left", &"walk_right": "right"}
const FRAMES_PER_SHEET := 3
const FPS := 6.0
const SHADOW_COLOR := Color(0, 0, 0, 0.3)

const PROP_FOLDER := "res://assets/props_new/%s.png"
## The new picture of each classic prop picture.
const PROP_PICTURES := {
	"res://assets/props/barrel.png": &"barrel",
	"res://assets/props/crate.png": &"crate",
	"res://assets/props/chest.png": &"chest",
	"res://assets/props/knight.png": &"knight",
	"res://assets/props/column.png": &"column",
	"res://assets/props/chair1.png": &"chair_left",
	"res://assets/props/chair2.png": &"chair_right",
	"res://assets/props/weapon_rack.png": &"weapon_rack",
	"res://assets/props/table_portrait.png": &"table",
	"res://assets/props/table_nakatumba1.png": &"table_toppled_left",
	"res://assets/props/table_nakatumba2.png": &"table_toppled_right",
	"res://assets/decor/candle.png": &"candle",
	"res://assets/decor/candle1.png": &"candelabra",
	"res://assets/decor/flag1.png": &"flag_red",
	"res://assets/decor/flag2.png": &"flag_blue",
	"res://assets/decor/flag3.png": &"flag_green",
	"res://assets/decor/flag4.png": &"flag_purple",
	"res://assets/decor/plates.png": &"plates",
	"res://assets/decor/plates2.png": &"plates_two",
	"res://assets/decor/wine_glass.png": &"wine_glass",
	"res://assets/decor/wine_glass1.png": &"wine_glass_fallen",
	"res://assets/decor/wine_glass2.png": &"wine_glass_spilled",
	"res://assets/decor/painting_1.png": &"painting_cat",
	"res://assets/decor/paintin_2.png": &"painting_mountains",
	"res://assets/decor/paintin_3.png": &"painting_sea",
	"res://assets/decor/paintin_4.png": &"painting_forest",
	"res://assets/decor/paintin_5.png": &"painting_castle",
	"res://assets/decor/paintin_6.png": &"painting_king",
	"res://assets/decor/paintin_8.png": &"painting_still_life",
	"res://assets/decor/secret_door.png": &"hatch",
	"res://assets/decor/rug2.png": &"rug_red",
	"res://assets/decor/rug3.png": &"rug_green",
	"res://assets/decor/rug4.png": &"rug_blue",
	"res://assets/decor/rug2p.png": &"rug_red_tall",
	"res://assets/decor/rug3p.png": &"rug_green_tall",
	"res://assets/decor/rug4p.png": &"rug_blue_tall",
}

const ROOM_FOLDER := "res://assets/rooms_new/%s.png"
## The new picture of each classic room picture. A room keeps the pattern it
## picked: whichever classic picture it got, it gets that one's new one.
const ROOM_PICTURES := {
	"res://assets/rooms/floor_1_closed_room.png": &"room_1",
	"res://assets/rooms/floor_1_closed_room_2.png": &"room_2",
	"res://assets/rooms/floor_1_closed_room_3.png": &"room_3",
	"res://assets/rooms/floor_1_left_right_bot.png": &"front_walls",
}

static var _frames := {}               # creature name -> SpriteFrames
static var _painted := {}              # texture path -> the rectangle of it that is painted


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


static func prop_texture(name: StringName) -> Texture2D:
	return load(PROP_FOLDER % name)


## The new picture for a classic one, or null if it has none (it is already
## in the style, or is not a prop).
static func new_picture_for(classic: Texture2D) -> Texture2D:
	if classic == null or not PROP_PICTURES.has(classic.resource_path):
		return null
	return prop_texture(PROP_PICTURES[classic.resource_path])


## The part of a picture that is painted, in its own pixels. Read once per picture.
static func painted(texture: Texture2D) -> Rect2:
	var key := texture.resource_path
	if not _painted.has(key):
		_painted[key] = Rect2(texture.get_image().get_used_rect())
	return _painted[key]


## Shows `picture` on a (centred) sprite at the size it was drawn, where the
## classic art stood: the bottom middle of the paint stays where it was, or,
## for something lying flat (`flat`), the middle of it.
static func place(sprite: Sprite2D, classic: Texture2D, classic_position: Vector2, classic_scale: Vector2,
		picture: Texture2D, flat: bool) -> void:
	var old_rect := painted(classic)
	var old_anchor := Vector2(old_rect.get_center().x, old_rect.get_center().y if flat else old_rect.end.y)
	var at := classic_position + (old_anchor - classic.get_size() / 2.0) * classic_scale
	var new_rect := painted(picture)
	var new_anchor := Vector2(new_rect.get_center().x, new_rect.get_center().y if flat else new_rect.end.y)
	sprite.texture = picture
	sprite.scale = Vector2(signf(classic_scale.x), signf(classic_scale.y))
	# the top left corner on a whole pixel, so nothing is drawn half a pixel off
	var corner := (at - new_anchor * sprite.scale).round()
	sprite.position = corner + picture.get_size() / 2.0 * sprite.scale


## The picture a room shows for one of its classic pictures, in the chosen style.
static func room_picture(classic: Texture2D) -> Texture2D:
	if not is_new() or classic == null or not ROOM_PICTURES.has(classic.resource_path):
		return classic
	return load(ROOM_FOLDER % ROOM_PICTURES[classic.resource_path])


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
