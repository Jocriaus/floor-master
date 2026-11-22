class_name DungeonGenerator
extends RefCounted
## Builds the layout of one floor as plain data. No nodes, so it can be tested alone.
##
## A layout is a Dictionary: Vector2i cell -> { "type", "mask", "dist" }
##   type: "start", "combat", "treasure", "shop" or "boss"
##   mask: which sides have a door, as bits (N=1, E=2, S=4, W=8)
##   dist: number of rooms between this one and the start

const NORTH := 1
const EAST := 2
const SOUTH := 4
const WEST := 8
## Direction for each door bit. Y grows downward, so north is (0, -1).
const DIRS := {NORTH: Vector2i.UP, EAST: Vector2i.RIGHT, SOUTH: Vector2i.DOWN, WEST: Vector2i.LEFT}
const OPPOSITE := {NORTH: SOUTH, EAST: WEST, SOUTH: NORTH, WEST: EAST}

const MAX_ATTEMPTS := 50
const MIN_BOSS_DISTANCE := 3


## Same seed and floor always give the same layout.
static func generate(run_seed: int, floor_num: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, floor_num])
	var target := room_count_for(floor_num, rng)
	for attempt in MAX_ATTEMPTS:
		var rooms := _grow(rng, target)
		if rooms.size() == target and _assign_special_rooms(rooms, rng):
			_set_door_masks(rooms)
			return rooms
	push_error("DungeonGenerator: no valid layout for seed %d floor %d" % [run_seed, floor_num])
	return {}


## 9-11 rooms on floor 1, two more per floor after that.
static func room_count_for(floor_num: int, rng: RandomNumberGenerator) -> int:
	# floors grow up to the size of floor 5 and then stay that size
	return 7 + mini(floor_num, 5) * 2 + rng.randi_range(0, 2)


## Grows rooms outward from the start. A cell is only added if it would touch
## at most one existing room, which keeps the map branching instead of blobby.
static func _grow(rng: RandomNumberGenerator, target: int) -> Dictionary:
	var rooms := {Vector2i.ZERO: _new_room("start")}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var steps := 0
	while rooms.size() < target and steps < 500:
		steps += 1
		if queue.is_empty():
			queue.append(rooms.keys()[rng.randi() % rooms.size()])
		var cell: Vector2i = queue.pop_front()
		for bit: int in DIRS:
			if rooms.size() >= target:
				break
			var next: Vector2i = cell + DIRS[bit]
			if rooms.has(next) or _neighbour_count(rooms, next) > 1 or rng.randf() < 0.5:
				continue
			rooms[next] = _new_room("combat")
			queue.append(next)
	return rooms


static func _new_room(type: String) -> Dictionary:
	return {"type": type, "mask": 0, "dist": 0}


static func _neighbour_count(rooms: Dictionary, cell: Vector2i) -> int:
	var count := 0
	for bit: int in DIRS:
		if rooms.has(cell + DIRS[bit]):
			count += 1
	return count


## Measures every room's distance from the start, then turns three dead ends
## into the boss room (the farthest), the treasure room and the shop.
## Returns false if this layout can't host them, so generate() tries again.
static func _assign_special_rooms(rooms: Dictionary, rng: RandomNumberGenerator) -> bool:
	var frontier: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		for bit: int in DIRS:
			var next: Vector2i = cell + DIRS[bit]
			if rooms.has(next) and not seen.has(next):
				seen[next] = true
				rooms[next]["dist"] = rooms[cell]["dist"] + 1
				frontier.append(next)

	var dead_ends: Array[Vector2i] = []
	for cell: Vector2i in rooms:
		if cell != Vector2i.ZERO and _neighbour_count(rooms, cell) == 1:
			dead_ends.append(cell)
	if dead_ends.size() < 3:
		return false
	# farthest first; ties broken by position so the order never depends on chance
	dead_ends.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = rooms[a]["dist"]
		var db: int = rooms[b]["dist"]
		return da > db if da != db else a < b)

	var boss: Vector2i = dead_ends.pop_front()
	if rooms[boss]["dist"] < MIN_BOSS_DISTANCE:
		return false
	rooms[boss]["type"] = "boss"
	var treasure: Vector2i = dead_ends.pop_at(rng.randi() % dead_ends.size())
	rooms[treasure]["type"] = "treasure"
	var shop: Vector2i = dead_ends.pop_at(rng.randi() % dead_ends.size())
	rooms[shop]["type"] = "shop"
	return true


static func _set_door_masks(rooms: Dictionary) -> void:
	for cell: Vector2i in rooms:
		var mask := 0
		for bit: int in DIRS:
			if rooms.has(cell + DIRS[bit]):
				mask |= bit
		rooms[cell]["mask"] = mask
