class_name SpawnPoint
extends Marker2D
## A spot in a room template where one of several scenes appears at random.
## Rebuilt from Unity's RoomGenerator (props) and EnemySpawn (enemies) scripts.

enum Kind { PROP, ENEMY }

@export var kind := Kind.PROP
## The scenes to choose from. Listing a scene twice doubles its chance.
@export var options: Array[PackedScene] = []


func pick(rng: RandomNumberGenerator) -> PackedScene:
	if options.is_empty():
		return null
	return options[rng.randi() % options.size()]
