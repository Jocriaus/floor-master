class_name EnemyPools
## Which enemies each floor can bring, and how often. A room spends a "threat
## budget" on enemies from its floor's list: every enemy has a threat cost in
## its stats file, and the room keeps picking until it cannot afford another.
##
## Each entry is [scene, weight]. A weight of 4 is picked four times as often
## as a weight of 1.

const BAT := preload("res://actors/enemies/bat.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")
const SKULL_FIRE := preload("res://actors/enemies/skull_fire.tscn")
const BAT_SWARM := preload("res://actors/enemies/bat_swarmling.tscn")
const BONE_THROWER := preload("res://actors/enemies/bone_thrower.tscn")
const EMBER_BAT := preload("res://actors/enemies/ember_bat.tscn")
const WISP := preload("res://actors/enemies/wisp.tscn")
const GOLEMLING := preload("res://actors/enemies/golemling.tscn")
const HAUNTED_ARMOUR := preload("res://actors/enemies/haunted_armour.tscn")
const MIMIC := preload("res://actors/enemies/mimic.tscn")

const FLOORS := {
	1: [[BAT, 4], [SKELETON, 4], [SKULL_FIRE, 1], [BAT_SWARM, 1]],
	2: [[BAT, 2], [SKELETON, 3], [SKULL_FIRE, 2], [BAT_SWARM, 2], [BONE_THROWER, 2], [EMBER_BAT, 1]],
	3: [[SKELETON, 2], [SKULL_FIRE, 2], [BONE_THROWER, 3], [EMBER_BAT, 2], [WISP, 2], [GOLEMLING, 1], [MIMIC, 1]],
	4: [[SKULL_FIRE, 1], [BAT_SWARM, 2], [BONE_THROWER, 2], [EMBER_BAT, 3], [WISP, 3], [GOLEMLING, 2], [HAUNTED_ARMOUR, 2], [MIMIC, 1]],
	5: [[BAT_SWARM, 2], [BONE_THROWER, 3], [EMBER_BAT, 2], [WISP, 3], [GOLEMLING, 3], [HAUNTED_ARMOUR, 3], [MIMIC, 1]],
}

static var _stats_cache := {}      # scene -> EnemyStats


static func for_floor(floor_num: int) -> Array:
	return FLOORS[clampi(floor_num, 1, FLOORS.size())]


## The stats file a scene uses, read from the scene's data without creating the enemy.
static func stats_of(scene: PackedScene) -> EnemyStats:
	if not _stats_cache.has(scene):
		var state := scene.get_state()
		for i in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"stats":
				_stats_cache[scene] = state.get_node_property_value(0, i)
	return _stats_cache.get(scene)


## A weighted random pick among the entries that cost no more than the budget.
## Returns null when nothing is affordable.
static func pick(pool: Array, budget: float, rng: RandomNumberGenerator) -> PackedScene:
	var total := 0.0
	for entry: Array in pool:
		if stats_of(entry[0]).threat <= budget:
			total += entry[1]
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for entry: Array in pool:
		if stats_of(entry[0]).threat <= budget:
			roll -= entry[1]
			if roll <= 0.0:
				return entry[0]
	return null
