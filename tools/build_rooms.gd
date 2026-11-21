extends Node
## One-off tool: builds the prop, decoration and room template scenes from the
## JSON files that the two unity_*_to_json.js tools wrote.
## Run: godot --headless --path . res://tools/build_rooms.tscn
## (as a scene, not with --script: the prop scripts use autoloads, which only exist in a running game)
## The generated .tscn files are ordinary scenes; edit them in the editor afterwards.

const ROOM_PPU := 25.0
const TEMPLATE_NAMES := {
	"Room Templates": "room_template_start",
	"Room Templates 1": "room_template_1",
	"Room Templates 2": "room_template_2",
	"Room Templates 3": "room_template_3",
	"Room Templates 4": "room_template_4",
	"Room Templates 5": "room_template_5",
	"Room Templates Boss": "room_template_boss",
}

var _object_paths := {}   # snake name -> scene path


func _ready() -> void:
	var objects: Dictionary = _read_json("res://docs/unity-reference/objects.json")
	var templates: Dictionary = _read_json("res://docs/unity-reference/templates.json")
	for dir: String in ["res://objects/props", "res://objects/decor", "res://dungeon/templates"]:
		DirAccess.make_dir_recursive_absolute(dir)
	for name: String in objects:
		_build_object(name, objects[name])
	for unity_name: String in TEMPLATE_NAMES:
		_build_template(TEMPLATE_NAMES[unity_name], templates[unity_name]["objects"])
	get_tree().quit()


func _read_json(path: String) -> Dictionary:
	# docs/ has a .gdignore, so read it from disk instead of through res://
	var abs_path := ProjectSettings.globalize_path(path)
	return JSON.parse_string(FileAccess.get_file_as_string(abs_path))


func _snap(value: float) -> float:
	return maxf(roundf(value * 4.0) / 4.0, 0.25)    # nearest quarter keeps pixels fairly even


func _build_object(name: String, spec: Dictionary) -> void:
	var is_prop: bool = spec["kind"] == "prop"
	var folder := "props" if is_prop else "decor"
	var root := Node2D.new()
	root.name = name.to_pascal_case()
	# barrels and crates can be smashed; everything else is plain furniture
	var breaks: bool = name in ["barrel", "crate"]
	root.set_script(load("res://objects/breakable.gd" if breaks else "res://objects/prop.gd"))

	# work out each sprite's rectangle around the Unity pivot (the centre of the art)
	var bounds := Rect2()
	var parts: Array[Dictionary] = []
	var sprites: Array = spec["sprites"]
	sprites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	for s: Dictionary in sprites:
		var tex: Texture2D = load("res://assets/%s/%s.png" % [folder, s["png"]])
		var scale := Vector2(_snap(ROOM_PPU / s["ppu"] * s["sx"]), _snap(ROOM_PPU / s["ppu"] * s["sy"]))
		var centre := Vector2(s["x"], -s["y"]) * ROOM_PPU
		var size := tex.get_size() * scale
		var rect := Rect2(centre - size / 2.0, size)
		bounds = rect if parts.is_empty() else bounds.merge(rect)
		parts.append({"tex": tex, "scale": scale, "centre": centre, "png": s["png"]})

	var base := roundf(bounds.end.y)
	for p: Dictionary in parts:
		var sprite := Sprite2D.new()
		sprite.name = String(p["png"]).to_pascal_case()
		sprite.texture = p["tex"]
		sprite.scale = p["scale"]
		sprite.position = (p["centre"] as Vector2) - Vector2(0.0, base)
		root.add_child(sprite)
		sprite.owner = root

	root.set("base_offset", base)
	root.set("on_floor", name.begins_with("rug"))
	root.set("solid", spec["collider"])

	if spec["collider"]:
		# The bottom 60% of the art blocks movement; the top can overlap things
		# behind it, as with a statue or a barrel. Tables are the exception: they
		# are seen from above, so walking into any part of one would put the
		# player under the tabletop. They are solid over (nearly) their whole surface.
		var flat := name.begins_with("table")
		var body := StaticBody2D.new()
		body.name = "Body"
		var shape := CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(roundf(bounds.size.x * 0.85), roundf(bounds.size.y * (0.94 if flat else 0.6)))
		shape.shape = rect_shape
		shape.position = Vector2(roundf(bounds.get_center().x), -rect_shape.size.y / 2.0)
		root.add_child(body)
		body.owner = root
		body.add_child(shape)
		shape.owner = root

	var path := "res://objects/%s/%s.tscn" % [folder, name]
	_save(root, path)
	_object_paths[name] = path


func _build_template(file_name: String, objects: Array) -> void:
	var root := Node2D.new()
	root.name = file_name.to_pascal_case()
	var count := 0
	for o: Dictionary in objects:
		if o["kind"] != "prop" and o["kind"] != "enemy":
			continue
		var point := Marker2D.new()
		point.set_script(load("res://dungeon/spawn_point.gd"))
		count += 1
		point.name = "%s%02d" % ["Enemy" if o["kind"] == "enemy" else "Prop", count]
		point.position = Vector2(o["px"], o["py"])
		var names: Array = o.get("options", [])
		if o["kind"] == "enemy":
			point.set("kind", 1)
			var enemies: Array[PackedScene] = []
			for unity_name: String in names:
				enemies.append(load("res://actors/enemies/%s.tscn" % unity_name.to_lower().replace(" ", "_")))
			point.set("options", enemies)
		else:
			var scenes: Array[PackedScene] = []
			for unity_name: String in names:
				var key := unity_name.to_lower().replace(" ", "_").replace("-", "_")
				if key == "secret_door":
					continue              # the basement hatch is placed by the room, not as decoration
				if not _object_paths.has(key):
					key = "column_1"      # one template points at a prefab that was deleted in Unity
				scenes.append(load(_object_paths[key]))
			point.set("options", scenes)
		root.add_child(point)
		point.owner = root
	_save(root, "res://dungeon/templates/%s.tscn" % file_name)


func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, path)
	print("%s  %s" % [path, error_string(err)])
	root.free()
