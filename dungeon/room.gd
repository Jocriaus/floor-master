class_name Room
extends Node2D
## One screen of the dungeon: background, walls, four doorways, the contents
## of a template, and the grid enemies use to find their way around furniture.

signal cleared

enum State { UNVISITED, ACTIVE, CLEARED }

const SIZE := Vector2(640, 360)
const CELL := 20                       # path grid cell size in pixels: 32 x 18 cells
const GRID := Vector2i(32, 18)
const FLOOR_RECT := Rect2(22, 66, 596, 268)   # the walkable floor inside the walls, in room pixels
## A fight's threat budget: this much, plus some per floor, plus a random
## extra. The room spends it on enemies from the floor's pool (EnemyPools).
const BASE_THREAT := 2.5
const THREAT_PER_FLOOR := 1.5
const THREAT_SPREAD := 1.5
## Chance per floor number that a single enemy comes as an elite, at twice the cost.
const ELITE_CHANCE_PER_FLOOR := 0.04
const ELITE_CHANCE_MOST := 0.6         # however deep, some enemies stay ordinary
const ELITE_COST := 2.0
## From this floor on a boss has more health with every floor: the same five
## come round again and again on the way down, and must keep up with the hero.
const BOSSES_TOUGHEN_FROM := 5
const BOSS_TOUGHNESS_PER_FLOOR := 0.1
const SAFE_SPAWN_DISTANCE := 110.0    # enemies prefer spawn points at least this far from the player
const COIN := preload("res://objects/pickups/coin.tscn")
const HEALTH_POTION := preload("res://objects/pickups/health_potion.tscn")
const MANA_POTION := preload("res://objects/pickups/mana_potion.tscn")
const TREASURE_CHEST := preload("res://objects/treasure_chest.tscn")
const SHOP_ITEM := preload("res://objects/shop_item.tscn")
const STAIRS := preload("res://objects/stairs.tscn")
const RELIC := preload("res://objects/relic_pickup.tscn")
const CRATE := preload("res://objects/props/crate.tscn")
## What a fight room may get on top of its template: things in the way, a
## shelf against the back wall, bones on the floor, and spike traps.
const OBSTACLES: Array[PackedScene] = [preload("res://objects/props/vase.tscn"), preload("res://objects/props/vase.tscn"),
	preload("res://objects/props/rubble.tscn"), preload("res://objects/props/brazier.tscn"),
	preload("res://objects/props/broken_table.tscn")]
## The props a section of the dungeon adds (FloorThemes "props").
const SECTION_PROP := "res://objects/props/%s.tscn"
const BOOKSHELF := preload("res://objects/props/bookshelf.tscn")
const BONES := preload("res://objects/decor/bones.tscn")
const SPIKES := preload("res://objects/spike_trap.tscn")
const SPIKES_FROM_FLOOR := 2            # the first floor has no traps
const BASEMENT_TINT := Color(0.55, 0.55, 0.72)
const SHOP_SPOTS: Array[Vector2] = [Vector2(170, 200), Vector2(230, 200), Vector2(290, 200), Vector2(350, 200), Vector2(410, 200), Vector2(470, 200)]

## Background variants (the three Closed Room images). One is picked per room.
@export var backgrounds: Array[Texture2D] = []
## The image holding the wall pieces that draw in front of actors.
@export var front_walls_texture: Texture2D
## The layout to fill this room with. Set before the room enters the tree.
@export var template: PackedScene

## Where this room sits on the floor grid, and its generator data
## ("type", "mask", "dist"). Set before the room enters the tree.
var cell := Vector2i.ZERO
var data := {"type": "combat", "mask": 0, "dist": 0}
## Per-room random source, so the same seed always furnishes the room the same way.
var rng := RandomNumberGenerator.new()
var state := State.UNVISITED
var astar := AStarGrid2D.new()
## The enemies still alive in this room. Enemies read it to keep apart.
var enemies: Array[Enemy] = []
## What the last fight in this room was allowed to cost. The checks read it.
var threat_budget := 0.0
## The boss of a boss room. Set by the builder before the room enters the tree.
var boss_scene: PackedScene
## A room with a secret hides a hatch to the basement under a crate.
## Both are set by the builder before the room enters the tree.
## The floor this room belongs to, for its look. Set by the builder; 0 means
## the floor of the current run.
var floor_num := 0
var has_secret := false
var basement_arrival := Vector2.ZERO
## The hidden hatch of a secret room, and the way back up in a basement.
var hatch: Stairs

var _player: Player
var _classic_background: Texture2D      # the classic picture this room picked; the new style shows its new one
var _boss: Enemy

var _enemy_points: Array[SpawnPoint] = []
var _front_gap_pieces := {}            # door bit -> the front wall sprite covering that gap

@onready var background: Sprite2D = $Background
@onready var floor_layer: Node2D = $Floor
@onready var sorted: Node2D = $Sorted
@onready var doors: Node2D = $Doors
@onready var front_walls: Node2D = $FrontWalls
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	_classic_background = background.texture
	if not backgrounds.is_empty():
		_classic_background = backgrounds[rng.randi() % backgrounds.size()]
	background.texture = ArtStyle.room_picture(_classic_background)
	_build_front_walls()
	# the look of this floor: one shared material repaints all the stone
	var look := FloorThemes.material_of(floor_num if floor_num > 0 else Run.floor_num)
	background.material = look
	for piece: Sprite2D in front_walls.get_children():
		piece.material = look
	for door: Door in doors.get_children():
		door.set_texture(background.texture)
		door.set_look(look)
		_set_door(door, Door.Mode.OPEN if data["mask"] & door.bit else Door.Mode.WALL)
	Events.art_style_changed.connect(_apply_look)
	if template:
		_fill_from_template()
	_build_path_grid()
	_add_extras()
	_build_path_grid()                     # with every extra in it, at its full size
	_add_special_contents()
	trigger.body_entered.connect(_on_trigger_body_entered)


func door(bit: int) -> Door:
	for d: Door in doors.get_children():
		if d.bit == bit:
			return d
	return null


## Closes every doorway that leads somewhere. Used while enemies are alive.
func lock_doors() -> void:
	for d: Door in doors.get_children():
		if d.mode == Door.Mode.OPEN:
			_set_door(d, Door.Mode.LOCKED)


func unlock_doors() -> void:
	for d: Door in doors.get_children():
		if d.mode == Door.Mode.LOCKED:
			_set_door(d, Door.Mode.OPEN)


func mark_cleared() -> void:
	if state == State.CLEARED:
		return
	state = State.CLEARED
	unlock_doors()
	cleared.emit()
	Events.room_cleared.emit(self)
	if data["type"] == "boss":
		_add_stairs.call_deferred()


func _add_stairs() -> void:
	var stairs: Stairs = STAIRS.instantiate()
	stairs.position = _free_spot(SIZE / 2.0 + Vector2(0, 20))
	floor_layer.add_child(stairs)


## The route from one point to another around walls and solid props, as global
## positions. Empty if there is none; callers then head straight for the target.
func find_path(from_global: Vector2, to_global: Vector2) -> PackedVector2Array:
	# someone brushing against a table stands in a cell the grid calls solid, and
	# a search from or to a solid cell finds nothing: use the nearest free cells
	var points := astar.get_point_path(_free_cell(to_grid(from_global)), _free_cell(to_grid(to_global)))
	for i in points.size():
		points[i] += global_position
	return points


func to_grid(global_pos: Vector2) -> Vector2i:
	var local := global_pos - global_position
	return Vector2i(clampi(int(local.x / CELL), 0, GRID.x - 1), clampi(int(local.y / CELL), 0, GRID.y - 1))


## What makes a treasure room or a shop more than a quiet room.
func _add_special_contents() -> void:
	if has_secret:
		_hide_a_hatch()
	match data["type"]:
		"basement":
			background.modulate = BASEMENT_TINT
			front_walls.modulate = BASEMENT_TINT
			var relic_id := Run.next_relic(rng)
			if relic_id != &"":
				_add_relic(relic_id, Vector2(320, 170))
			hatch = STAIRS.instantiate()
			hatch.position = Vector2(320, 270)
			floor_layer.add_child(hatch)
		"treasure":
			var chest: TreasureChest = TREASURE_CHEST.instantiate()
			chest.position = _free_spot(Vector2(320, 190))
			chest.opened.connect(_on_chest_opened)
			sorted.add_child(chest)
		"shop":
			# both potions, and one of the two upgrades
			var kinds: Array[ShopItem.Kind] = [ShopItem.Kind.HEALTH_POTION, ShopItem.Kind.MANA_POTION,
				ShopItem.Kind.MAX_HP if rng.randf() < 0.5 else ShopItem.Kind.MAX_MANA]
			for i in kinds.size():
				var item: ShopItem = SHOP_ITEM.instantiate()
				item.kind = kinds[i]
				item.position = _free_spot(SHOP_SPOTS[i])
				sorted.add_child(item)
			var weapon: ShopItem = SHOP_ITEM.instantiate()
			weapon.kind = ShopItem.Kind.WEAPON
			weapon.weapon_id = Weapons.FOR_SALE[rng.randi() % Weapons.FOR_SALE.size()]
			weapon.position = _free_spot(SHOP_SPOTS[3])
			sorted.add_child(weapon)
			# a spell scroll, from a random source of its own: adding it must
			# not shift what the seed decided before spells existed
			var scrolls := RandomNumberGenerator.new()
			scrolls.seed = hash([rng.seed, "spell"])
			var scroll: ShopItem = SHOP_ITEM.instantiate()
			scroll.kind = ShopItem.Kind.SPELL
			scroll.spell_id = Spells.for_sale()[scrolls.randi() % Spells.for_sale().size()]
			scroll.position = _free_spot(SHOP_SPOTS[5])
			sorted.add_child(scroll)
			# and one piece of gear the player has unlocked, if any is left.
			# Rolled last: what is unlocked differs between players, and must
			# not change anything else a seed decides
			var gear_id := Gear.next_find(rng)
			if gear_id != &"":
				_add_gear(gear_id, _free_spot(SHOP_SPOTS[4]), false)


## The hatch lies somewhere in the middle of the room with a crate on top.
## Breaking the crate uncovers it.
func _hide_a_hatch() -> void:
	var spot := _free_spot(Vector2(rng.randf_range(140, 500), rng.randf_range(130, 280)))
	hatch = STAIRS.instantiate()
	hatch.sealed = true
	hatch.travel_to = basement_arrival
	hatch.position = spot
	floor_layer.add_child(hatch)
	var crate := add_breakable(CRATE, spot + Vector2(0, 12))
	crate.coin_chance = 0.0                 # what it hides is reward enough
	crate.potion_chance = 0.0
	crate.broken.connect(func(_prop: Breakable) -> void: hatch.reveal())


## Puts something flat on the floor (drawn under actors), at a position in room pixels.
func add_to_floor(node: Node2D, local_pos: Vector2) -> void:
	node.position = local_pos
	floor_layer.add_child(node)


## Puts a barrel or crate into the room after it was built, at a position in
## room pixels, and tells the path grid about it.
func add_breakable(scene: PackedScene, local_pos: Vector2) -> Breakable:
	var prop: Breakable = scene.instantiate()
	prop.position = local_pos
	prop.broken.connect(_on_prop_broken)
	sorted.add_child(prop)
	_build_path_grid()
	return prop


## A piece of gear standing in the room: for sale, or free when it was found.
func _add_gear(id: StringName, at: Vector2, free: bool) -> void:
	var item: ShopItem = SHOP_ITEM.instantiate()
	item.kind = ShopItem.Kind.GEAR
	item.gear_id = id
	item.free = free
	item.position = at.clamp(FLOOR_RECT.position, FLOOR_RECT.end)
	sorted.add_child(item)


func _add_relic(id: StringName, at: Vector2) -> void:
	var relic: RelicPickup = RELIC.instantiate()
	relic.relic_id = id
	relic.position = at
	sorted.add_child(relic)


## A smashed barrel or crate may drop something, and enemies can now walk there.
func _on_prop_broken(prop: Breakable) -> void:
	if rng.randf() < prop.coin_chance:
		_add_pickup.call_deferred(COIN, prop.position, 1)
	elif rng.randf() < prop.potion_chance:
		_add_pickup.call_deferred(HEALTH_POTION, prop.position, 1)
	_build_path_grid()


func _on_chest_opened(chest: TreasureChest) -> void:
	var coins := rng.randi_range(chest.coins_min, chest.coins_max)
	for i in chest.coin_piles:
		# spread the coins in a fan below the chest; the last pile takes the remainder
		var share := coins / chest.coin_piles if i < chest.coin_piles - 1 else coins - (coins / chest.coin_piles) * (chest.coin_piles - 1)
		var angle := lerpf(0.15 * PI, 0.85 * PI, float(i) / maxf(chest.coin_piles - 1, 1))
		_add_pickup.call_deferred(COIN, chest.position + Vector2.from_angle(angle) * 26.0, share)
	if rng.randf() < chest.health_potion_chance:
		_add_pickup.call_deferred(HEALTH_POTION, chest.position + Vector2(-34, 4), 1)
	if rng.randf() < chest.mana_potion_chance:
		_add_pickup.call_deferred(MANA_POTION, chest.position + Vector2(34, 4), 1)
	if chest.gear_chance > 0.0:
		Run.chests += 1                     # the treasure chests, not the small ones, count for the records
	if chest.gear_chance > 0.0 and rng.randf() < chest.gear_chance:
		var gear_id := Gear.next_find(rng)
		if gear_id != &"":
			_add_gear.call_deferred(gear_id, chest.position + Vector2(0, 44), true)


## The nearest point on the floor. Flying enemies pass over furniture, so
## nothing but this keeps them from drifting through a wall.
func keep_inside(global_pos: Vector2) -> Vector2:
	var local := global_pos - global_position
	return global_position + local.clamp(FLOOR_RECT.position, FLOOR_RECT.end)


## Called when the player first steps in: brings the enemies and bars the doors.
func start_fight(player: Player) -> void:
	_player = player
	if data["type"] == "boss" and boss_scene:
		_boss = spawn_enemy(boss_scene, _free_spot(Vector2(320, 170)))
		Events.boss_appeared.emit(_boss)
	_spawn_enemies(player)
	if enemies.is_empty():
		mark_cleared()
	else:
		lock_doors()
		Sfx.play(&"door_lock")


func _spawn_enemies(player: Player) -> void:
	if _enemy_points.is_empty():
		return
	threat_budget = BASE_THREAT + Run.floor_num * THREAT_PER_FLOOR + rng.randf() * THREAT_SPREAD
	var left := threat_budget
	var pool := EnemyPools.for_floor(Run.floor_num)
	for point in _pick_spawn_points(_enemy_points.size(), player.global_position):
		var scene := EnemyPools.pick(pool, left, rng)
		if scene == null:
			break                           # nothing affordable is left
		var stats := EnemyPools.stats_of(scene)
		var as_elite := stats.group_size == 1 and stats.threat * ELITE_COST <= left \
			and rng.randf() < minf(ELITE_CHANCE_PER_FLOOR * Run.floor_num, ELITE_CHANCE_MOST)
		left -= stats.threat * (ELITE_COST if as_elite else 1.0)
		for i in stats.group_size:
			# a group stands in a small ring around its spawn point
			var offset := Vector2.ZERO if stats.group_size == 1 else Vector2.from_angle(TAU * i / stats.group_size) * 14.0
			spawn_enemy(scene, _free_spot(point.position + offset), as_elite)


## Adds one enemy to the fight, at a position in room pixels. Bosses use this
## to call for help; the room stays locked until those are dead too.
func spawn_enemy(scene: PackedScene, local_pos: Vector2, as_elite := false) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.elite = as_elite
	if scene == boss_scene:
		enemy.toughness = 1.0 + BOSS_TOUGHNESS_PER_FLOOR * maxi(Run.floor_num - BOSSES_TOUGHEN_FROM, 0)
		enemy.rank = Run.section_of(Run.floor_num)      # the five come round once per section
	enemy.room = self
	enemy.target = _player
	enemy.level = Run.floor_num
	enemy.position = local_pos
	enemy.died.connect(_on_enemy_died)
	enemies.append(enemy)
	sorted.add_child(enemy)
	return enemy


## Shuffles the spawn points with the room's own random source, then takes the
## ones far from the player first, so nothing appears on top of them.
func _pick_spawn_points(count: int, player_pos: Vector2) -> Array[SpawnPoint]:
	var shuffled := _enemy_points.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: SpawnPoint = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap
	var far: Array[SpawnPoint] = []
	var near: Array[SpawnPoint] = []
	for point: SpawnPoint in shuffled:
		if (global_position + point.position).distance_to(player_pos) >= SAFE_SPAWN_DISTANCE:
			far.append(point)
		else:
			near.append(point)
	far.append_array(near)
	return far.slice(0, count)


## The middle of the nearest path-grid cell that is not wall or furniture.
func _free_spot(local_pos: Vector2) -> Vector2:
	var start := Vector2i((local_pos / CELL).floor()).clamp(Vector2i.ZERO, GRID - Vector2i.ONE)
	var free := _free_cell(start)
	if free == start:
		return local_pos
	return (Vector2(free) + Vector2(0.5, 0.5)) * CELL


## The given path-grid cell, or the closest one that is not wall or furniture.
func _free_cell(start: Vector2i) -> Vector2i:
	if not astar.is_point_solid(start):
		return start
	for radius in range(1, 6):
		var best := start
		var best_distance := INF
		for x in range(start.x - radius, start.x + radius + 1):
			for y in range(start.y - radius, start.y + radius + 1):
				var cell_pos := Vector2i(x, y)
				if astar.is_in_boundsv(cell_pos) and not astar.is_point_solid(cell_pos) 						and Vector2(cell_pos - start).length_squared() < best_distance:
					best = cell_pos
					best_distance = Vector2(cell_pos - start).length_squared()
		if best != start:
			return best
	return start


func _on_enemy_died(enemy: Enemy) -> void:
	enemies.erase(enemy)
	_drop_loot.call_deferred(enemy.position, enemy.stats, enemy.elite)
	_wake_the_last_ones()
	if enemy == _boss:
		Run.bosses += 1
		var relic_id := Run.next_relic(rng)     # every boss leaves a relic
		if relic_id != &"":
			_add_relic.call_deferred(relic_id, enemy.position.clamp(FLOOR_RECT.position, FLOOR_RECT.end) + Vector2(0, 24))
	if enemies.is_empty():
		mark_cleared()


## If only disguised enemies are left, they give up the disguise: the player
## must never be locked in with something they cannot find.
func _wake_the_last_ones() -> void:
	for enemy in enemies:
		if not enemy.is_dormant():
			return
	for enemy in enemies:
		enemy.wake()


## An elite always drops coins, twice as many, and potions three times as often.
func _drop_loot(at: Vector2, stats: EnemyStats, from_elite := false) -> void:
	var rich := 3.0 if from_elite else 1.0
	if from_elite or rng.randf() < stats.coin_chance:
		var coins := rng.randi_range(stats.coins_min, stats.coins_max) * (2 if from_elite else 1)
		_add_pickup(COIN, at, roundi(coins * Run.mod(&"coins")))
	if rng.randf() < stats.health_potion_chance * rich:
		_add_pickup(HEALTH_POTION, at + Vector2(-10, 4), 1)
	elif rng.randf() < stats.mana_potion_chance * rich:
		_add_pickup(MANA_POTION, at + Vector2(10, 4), 1)


func _add_pickup(scene: PackedScene, at: Vector2, amount: int) -> void:
	var pickup: Pickup = scene.instantiate()
	pickup.amount = amount
	pickup.position = at.clamp(FLOOR_RECT.position, FLOOR_RECT.end)
	sorted.add_child(pickup)


func _set_door(d: Door, mode: Door.Mode) -> void:
	d.mode = mode
	if _front_gap_pieces.has(d.bit):
		(_front_gap_pieces[d.bit] as Sprite2D).visible = mode == Door.Mode.WALL


## The bottom wall is the one wall between the camera and the room: whoever
## walks down to it goes behind it. So it is drawn again in front of everyone,
## in strips, so the strip over the south doorway can be hidden when that door
## exists (otherwise the player would vanish into it).
## The side walls are not: they stand beside the room, not in front of it. A
## player in an east or west doorway is drawn over the wall above the gap,
## which is further back than they are. The background shows the side walls.
func _build_front_walls() -> void:
	if front_walls_texture == null:
		return
	for d: Door in doors.get_children():
		if d.bit != DungeonGenerator.SOUTH:
			continue
		# the bottom wall left of the doorway, right of it, and over it
		_add_front_piece(Rect2(0, d.gap.position.y, d.gap.position.x, d.gap.size.y))
		_add_front_piece(Rect2(d.gap.end.x, d.gap.position.y, SIZE.x - d.gap.end.x, d.gap.size.y))
		_front_gap_pieces[d.bit] = _add_front_piece(d.gap)


## The floor, the walls in front and the door patches, in the chosen art
## style. Called again when the player changes the style.
func _apply_look() -> void:
	background.texture = ArtStyle.room_picture(_classic_background)
	for piece: Sprite2D in front_walls.get_children():
		piece.texture = ArtStyle.room_picture(front_walls_texture)
	for d: Door in doors.get_children():
		d.set_texture(background.texture)


func _add_front_piece(region: Rect2) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = ArtStyle.room_picture(front_walls_texture)
	piece.centered = false
	piece.region_enabled = true
	piece.region_rect = region
	piece.position = region.position
	front_walls.add_child(piece)
	return piece


## More to walk around, added to fight rooms after the template is in.
## These use a random source of their own, so adding or changing extras never
## changes what the room's main source decides (furniture, enemies, loot).
func _add_extras() -> void:
	if data["type"] != "combat":
		return
	var extra := RandomNumberGenerator.new()
	extra.seed = hash([rng.seed, "extras"])
	if extra.randf() < 0.7:
		_add_bookshelf(extra)
	for i in extra.randi_range(1, 3):
		_add_obstacle(OBSTACLES[extra.randi() % OBSTACLES.size()], extra)
	for i in extra.randi_range(0, 2):
		var bones: Prop = BONES.instantiate()
		bones.position = Vector2(extra.randf_range(60, 580), extra.randf_range(100, 310))
		bones.rotation = extra.randf_range(-0.6, 0.6)
		floor_layer.add_child(bones)
	if Run.floor_num >= SPIKES_FROM_FLOOR:
		for i in extra.randi_range(0, 2) + (1 if Run.floor_num >= 4 else 0):
			_add_spikes(extra)
	# the furniture of this section of the dungeon: one or two of each of its props
	for prop_name: String in FloorThemes.of(floor_num if floor_num > 0 else Run.floor_num).get("props", []):
		var scene: PackedScene = load(SECTION_PROP % prop_name)
		for i in extra.randi_range(1, 2):
			_add_section_prop(scene, extra)


## A solid section prop goes where an obstacle may go. Anything else (a
## puddle, mushrooms) on a free spot of the floor away from the doors.
func _add_section_prop(scene: PackedScene, extra: RandomNumberGenerator) -> void:
	var probe: Prop = scene.instantiate()
	var flat := probe.on_floor
	var solid_one := probe.solid
	probe.free()
	if solid_one:
		_add_obstacle(scene, extra)
		return
	for attempt in 12:
		var cell_pos := Vector2i(extra.randi_range(3, GRID.x - 4), extra.randi_range(5, GRID.y - 4))
		if astar.is_point_solid(cell_pos):
			continue
		var at := (Vector2(cell_pos) + Vector2(0.5, 0.8)) * CELL
		var by_a_door := false
		for d: Door in doors.get_children():
			if d.clearance().grow(30.0).has_point(at):
				by_a_door = true
		if by_a_door:
			continue
		var prop: Prop = scene.instantiate()
		prop.position = at
		(floor_layer if flat else sorted).add_child(prop)
		return


## A solid thing where every cell it covers, and a ring of cells round it, is
## free: with open floor all round it, it can never close a passage or seal a door.
func _add_obstacle(scene: PackedScene, extra: RandomNumberGenerator) -> void:
	for attempt in 12:
		var cell_pos := Vector2i(extra.randi_range(2, GRID.x - 3), extra.randi_range(4, GRID.y - 3))
		if not _open_around(cell_pos):
			continue
		var prop: Prop = scene.instantiate()
		prop.position = (Vector2(cell_pos) + Vector2(0.5, 0.8)) * CELL
		var rect := _solid_rect(prop)
		if _blocks_a_doorway(prop) or not _open_around_rect(rect):
			prop.free()
			continue
		if prop is Breakable:
			(prop as Breakable).broken.connect(_on_prop_broken)
		sorted.add_child(prop)
		# the next extra must keep clear of this one
		astar.set_point_solid(cell_pos)
		for x in range(int(rect.position.x / CELL), int(rect.end.x / CELL) + 1):
			for y in range(int(rect.position.y / CELL), int(rect.end.y / CELL) + 1):
				if astar.is_in_boundsv(Vector2i(x, y)):
					astar.set_point_solid(Vector2i(x, y))
		return


## Every cell a rectangle (in room pixels) touches, and one more all round, is free floor.
func _open_around_rect(rect: Rect2) -> bool:
	var from := Vector2i((rect.position / CELL).floor()) - Vector2i.ONE
	var to := Vector2i((rect.end / CELL).floor()) + Vector2i.ONE
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			if not astar.is_in_boundsv(Vector2i(x, y)) or astar.is_point_solid(Vector2i(x, y)):
				return false
	return true


func _open_around(cell_pos: Vector2i) -> bool:
	for x in range(cell_pos.x - 1, cell_pos.x + 2):
		for y in range(cell_pos.y - 1, cell_pos.y + 2):
			if not astar.is_in_boundsv(Vector2i(x, y)) or astar.is_point_solid(Vector2i(x, y)):
				return false
	return true


## A bookshelf stands against the back wall, where nothing else is and no
## door is near.
func _add_bookshelf(extra: RandomNumberGenerator) -> void:
	for attempt in 8:
		var shelf: Prop = BOOKSHELF.instantiate()
		shelf.position = Vector2(extra.randf_range(50, 590), 80)
		var taken := _blocks_a_doorway(shelf)
		for d: Door in doors.get_children():
			if d.bit == DungeonGenerator.NORTH and absf(d.gap.get_center().x - shelf.position.x) < 60.0:
				taken = true                       # also clear of a walled-up north door: its arch is drawn there
		for child in sorted.get_children():
			var other := child as Node2D
			if other and other.position.y < 105.0 and absf(other.position.x - shelf.position.x) < 44.0:
				taken = true
		if taken:
			shelf.free()
			continue
		sorted.add_child(shelf)
		_build_path_grid()
		return


## A spike trap on open floor, well away from the doors: nobody should walk
## into a room and onto spikes.
func _add_spikes(extra: RandomNumberGenerator) -> void:
	for attempt in 12:
		var cell_pos := Vector2i(extra.randi_range(3, GRID.x - 4), extra.randi_range(5, GRID.y - 4))
		if astar.is_point_solid(cell_pos):
			continue
		var at := (Vector2(cell_pos) + Vector2(0.5, 0.5)) * CELL
		var near_a_door := false
		for d: Door in doors.get_children():
			if d.clearance().grow(50.0).has_point(at):
				near_a_door = true
		if near_a_door or at.distance_to(SIZE / 2.0) < 40.0:
			continue
		var trap: SpikeTrap = SPIKES.instantiate()
		trap.position = at
		trap.damage = 6.0 + 2.0 * Run.floor_num
		trap.start_at = extra.randf_range(0.0, 3.0)
		floor_layer.add_child(trap)
		return


## Instantiates the template, replaces each prop spawn point with one of its
## options, and keeps the enemy spawn points for when the player walks in.
func _fill_from_template() -> void:
	var layout := template.instantiate()
	var small_things: Array[Prop] = []   # placed last, once every table is in
	for point: SpawnPoint in layout.get_children():
		if point.kind == SpawnPoint.Kind.ENEMY:
			layout.remove_child(point)
			_enemy_points.append(point)
			continue
		var scene := point.pick(rng)
		if scene == null:
			continue
		# a plain chest as furniture beside the real one (or the goods) only confuses
		if (data["type"] == "treasure" or data["type"] == "shop") and scene.resource_path.ends_with("props/chest.tscn"):
			continue
		# a chest as furniture is a small treasure chest
		var is_chest := scene.resource_path.ends_with("props/chest.tscn")
		var prop: Prop = (TREASURE_CHEST if is_chest else scene).instantiate()
		if is_chest:
			_make_small(prop as TreasureChest)
		prop.position = point.position + Vector2(0.0, prop.base_offset)
		# furniture must never seal a door, and a boss needs an open arena:
		# it is too wide for the gaps the path grid finds between columns
		if prop.solid and (data["type"] == "boss" or _blocks_a_doorway(prop)):
			prop.free()
			continue
		if not prop.solid and not prop.on_floor and _covers_a_doorway(prop):
			prop.free()                # nor may a painting hang across one
			continue
		if prop is Breakable:
			(prop as Breakable).broken.connect(_on_prop_broken)
		if prop.tabletop:
			small_things.append(prop)
		elif prop.on_floor:
			_keep_off_the_wall(prop)
			floor_layer.add_child(prop)
		else:
			sorted.add_child(prop)
	for thing in small_things:
		_put_down(thing)
	layout.queue_free()


## A glass, plate or candle. On a table it becomes the table's child, so it is
## drawn right after the table and the two sort against actors as one object.
## With no table under it, it lies on the floor (a candle stands there).
func _put_down(thing: Prop) -> void:
	var centre := thing.position - Vector2(0.0, thing.base_offset)
	for child in sorted.get_children():
		var table := child as Prop
		if table and table.solid and _solid_rect(table).grow(6.0).has_point(centre):
			thing.position -= table.position
			table.add_child(thing)
			return
	if thing.on_floor:
		floor_layer.add_child(thing)       # after the rugs, so on top of them
	else:
		sorted.add_child(thing)


## The chests that furnish ordinary rooms hold pocket money, not a treasure.
func _make_small(chest: TreasureChest) -> void:
	chest.coins_min = 1
	chest.coins_max = 3
	chest.coin_piles = 1
	chest.health_potion_chance = 0.1
	chest.gear_chance = 0.0
	chest.mana_potion_chance = 0.1
	chest.opened.connect(_on_chest_opened)


## One Unity layout places a tall rug so that it runs up over the top wall.
## Slide such rugs down until they lie on the floor.
func _keep_off_the_wall(rug: Prop) -> void:
	var sprite := rug.get_child(0) as Sprite2D
	if sprite == null:
		return
	var top := rug.position.y + sprite.position.y - sprite.texture.get_height() * sprite.scale.y / 2.0
	var floor_top := 64.0
	if top < floor_top:
		rug.position.y += floor_top - top


func _exit_tree() -> void:
	for point in _enemy_points:
		point.queue_free()             # they were taken out of the template, so free them by hand


func _blocks_a_doorway(prop: Prop) -> bool:
	var rect := _solid_rect(prop)
	for d: Door in doors.get_children():
		if d.mode != Door.Mode.WALL and d.clearance().intersects(rect):
			return true
	return false


func _covers_a_doorway(prop: Prop) -> bool:
	for child in prop.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var size := sprite.texture.get_size() * sprite.scale
		var rect := Rect2(prop.position + sprite.position - size / 2.0, size)
		for d: Door in doors.get_children():
			if d.mode != Door.Mode.WALL and d.gap.intersects(rect):
				return true
	return false


## The area a solid prop blocks, in room pixels.
func _solid_rect(prop: Prop) -> Rect2:
	var shape_node: CollisionShape2D = prop.get_node_or_null("Body/CollisionShape2D")
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return Rect2(prop.position, Vector2.ZERO)
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(prop.position + shape_node.position - size / 2.0, size)


## Marks walls and solid props on a 32 x 18 grid. Done once, when the room is built.
func _build_path_grid() -> void:
	astar.region = Rect2i(Vector2i.ZERO, GRID)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) / 2.0          # paths run through cell centres
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	astar.fill_solid_region(astar.region, false)   # start clean: this runs again when a prop breaks
	for x in GRID.x:
		for y in GRID.y:
			if x == 0 or x == GRID.x - 1 or y < 3 or y == GRID.y - 1:
				astar.set_point_solid(Vector2i(x, y))
	for child in sorted.get_children():
		var prop := child as Prop
		if prop == null or not prop.solid:
			continue
		var rect := _solid_rect(prop)
		var from := Vector2i((rect.position / CELL).floor())
		var to := Vector2i((rect.end / CELL).floor())
		for x in range(maxi(from.x, 0), mini(to.x, GRID.x - 1) + 1):
			for y in range(maxi(from.y, 0), mini(to.y, GRID.y - 1) + 1):
				astar.set_point_solid(Vector2i(x, y))


func _on_trigger_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	# Only a player who is really in the room counts. When a new floor is
	# built, a room may be put where the player stood on the old floor, and
	# be told the player came in at the moment they are taken to the start.
	if not Rect2(global_position, SIZE).has_point(body.global_position):
		return
	Events.room_entered.emit(self)
	if state == State.UNVISITED:
		state = State.ACTIVE
		# deferred: a physics callback may not add bodies or switch door colliders on
		start_fight.call_deferred(body)
