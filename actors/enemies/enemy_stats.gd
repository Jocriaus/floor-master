class_name EnemyStats
extends Resource
## The numbers and art for one kind of enemy. One .tres file per enemy type,
## so balancing never means editing code.

@export var display_name := "Enemy"
@export var frames: SpriteFrames
## The creature's name in the new art style (assets/enemies_new/<name>_front.png
## and so on). Empty for an enemy that has no new pictures. In the new style
## the art is shown as drawn: no scale, no widening, no tint.
@export var new_art: StringName = &""
## Size multiplier for the art (the Unity prefabs were scaled the same way).
@export var sprite_scale := 2.0
## Extra width on top of the scale, for art that was stretched as furniture.
@export var sprite_widen := 1.0
## Colour the art is multiplied with. Several enemies share art and differ by tint.
@export var tint := Color.WHITE
## A colour blended into the art; its alpha is how strongly. Shows even on black art.
@export var glow := Color(0, 0, 0, 0)
## How far above the ground the art floats. Bats hover; walkers use 0.
@export var hover := 0.0
## Seconds of fading in, harmless, before the chase starts.
@export var spawn_time := 0.5
## Above 0 the enemy starts out still, looking like furniture, and wakes when
## the player comes this close, when it is hit, or after wake_after seconds.
@export var wake_radius := 0.0
@export var wake_after := 6.0

@export_group("Combat")
## Hit points before the per-level bonus (Unity: level * 20 + maxHealth).
@export var base_hp := 20.0
## Damage before the per-level bonus (Unity: attackDamage + level * 10).
@export var base_damage := 10.0
## Radius around the body in which the attack lands, in pixels.
@export var attack_reach := 14.0
## Seconds between attacks (Unity: 2).
@export var attack_cooldown := 2.0
## Seconds the enemy stands still, glowing, before the attack lands.
@export var attack_windup := 0.35
## XP for the kill, multiplied by the enemy's level.
@export var xp := 10

## An effect the attack leaves on the player, and for how long.
@export var inflicts := Status.Kind.NONE
@export var inflict_time := 0.0
## For burn: damage per second, before +1 per level.
@export var inflict_strength := 0.0

@export_group("Movement")
@export var speed := 75.0
## Flyers go straight at the player over furniture. Walkers follow the room's path grid.
@export var flies := false
## Flyers only: how strongly it swings from side to side on its way (0 = straight).
@export var weave := 0.0
## 1 is a full shove when hit, 0 cannot be pushed at all.
@export_range(0.0, 1.0) var knockback_taken := 1.0
## Whether a hit interrupts what the enemy is doing. Off for bosses.
@export var stun_on_hit := true

@export_group("Body")
@export var hurt_radius := 9.0
## Radius of the circle that collides with walls and furniture.
@export var feet_radius := 5.0
## Height of the centre of the body above the feet, in pixels.
@export var body_height := 12.0

@export_group("Spawning")
## What it costs a room's threat budget. Stronger enemies cost more.
@export var threat := 1.0
## How many appear together for that one cost.
@export var group_size := 1

@export_group("Loot")
@export_range(0.0, 1.0) var coin_chance := 0.5
@export var coins_min := 1
@export var coins_max := 3
@export_range(0.0, 1.0) var health_potion_chance := 0.08
@export_range(0.0, 1.0) var mana_potion_chance := 0.05


func max_hp(level: int) -> float:
	return base_hp + level * 20.0


func damage(level: int) -> float:
	return base_damage + level * 10.0


func xp_for(level: int) -> int:
	return xp * level
