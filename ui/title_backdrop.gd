extends SubViewportContainer
## The picture behind the main menu: a freshly generated dungeon floor, seen
## from a little above, with the camera drifting from room to room. It is the
## real generator and the real rooms, in a small world of their own, so every
## visit to the title screen shows a different dungeon.
##
## A SubViewport is a second screen inside the screen. Its children are drawn
## into it and nowhere else, with their own camera, which is how a moving game
## world can sit behind menu controls that stay still.

const TEMPLATES := "res://dungeon/templates/room_template_%s.tscn"
const FLOOR_TO_SHOW := 3            # a middle floor: big enough to wander, 13 to 15 rooms
const ZOOM := 0.8                   # below 1: a room no longer fills the screen, its neighbours peek in
const SECONDS_PER_ROOM := 5.0       # how long the camera takes from one room to the next
const DIM := Color(0.42, 0.44, 0.55)   # the menu text must stay easy to read

var layout := {}
var route: Array[Vector2i] = []     # the rooms the camera visits, in order

var _camera: Camera2D
var _step := 0


func _ready() -> void:
	stretch = true                           # the inner screen is always as large as this control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = DIM

	var screen := SubViewport.new()
	screen.transparent_bg = true
	screen.disable_3d = true
	screen.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(screen)

	var world := Node2D.new()
	world.y_sort_enabled = true
	screen.add_child(world)

	var dungeon := DungeonBuilder.new()
	dungeon.y_sort_enabled = true
	dungeon.start_template = load(TEMPLATES % "start")
	dungeon.boss_template = load(TEMPLATES % "boss")
	for n: String in ["1", "2", "3", "4", "5"]:
		dungeon.combat_templates.append(load(TEMPLATES % n))
	world.add_child(dungeon)
	# its own seed each time; the run's seed and state are not touched
	var backdrop_seed := randi()
	layout = DungeonGenerator.generate(backdrop_seed, FLOOR_TO_SHOW)
	dungeon.build(layout, backdrop_seed, FLOOR_TO_SHOW)

	_camera = Camera2D.new()
	_camera.zoom = Vector2(ZOOM, ZOOM)
	world.add_child(_camera)
	route = _plan_route()
	_camera.position = _centre(route[0])
	_drift()


## A walk through every room that only ever steps to a neighbour: go as deep
## as possible, and step back the same way when a branch ends.
func _plan_route() -> Array[Vector2i]:
	var walk: Array[Vector2i] = []
	var seen := {}
	_visit(Vector2i.ZERO, seen, walk)
	# the walk ends back in the start room, where the next lap begins: drop the
	# repeat, or the camera would stand still for one step of every lap
	if walk.size() > 1 and walk[-1] == walk[0]:
		walk.pop_back()
	return walk


func _visit(cell: Vector2i, seen: Dictionary, walk: Array[Vector2i]) -> void:
	seen[cell] = true
	walk.append(cell)
	for bit: int in DungeonGenerator.DIRS:
		var next: Vector2i = cell + DungeonGenerator.DIRS[bit]
		if layout.has(next) and not seen.has(next):
			_visit(next, seen, walk)
			walk.append(cell)                # back through this room on the way out of the branch


func _centre(cell: Vector2i) -> Vector2:
	return Vector2(cell) * Room.SIZE + Room.SIZE / 2.0


## Glides to the next room of the route, then calls itself again, for ever.
func _drift() -> void:
	_step = (_step + 1) % route.size()
	var glide := create_tween()
	glide.tween_property(_camera, "position", _centre(route[_step]), SECONDS_PER_ROOM) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glide.tween_callback(_drift)
