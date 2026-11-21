class_name PlayerStats
extends Resource
## Every number that tunes the player, in one file (player_stats.tres).

@export var max_hp := 100.0
## Each level adds this times the new level to max HP (Unity: level * 50).
@export var hp_per_level := 50.0
@export var speed := 125.0                 # Unity moveSpeed 5 x 25 px per unit

@export_group("Slash")
## Damage per player level (Unity: 10 * level).
@export var slash_damage := 10.0
@export var slash_cooldown := 0.5          # Unity attackRate: 2 per second
## How far in front of the player the hit circle sits.
@export var slash_offset := 20.0
## Seconds the hit circle exists.
@export var slash_active_time := 0.12
@export var slash_knockback := 120.0

@export_group("Dash")
@export var dash_speed := 380.0
## Seconds a dash lasts. Nothing can hit the player during it.
@export var dash_time := 0.18
@export var dash_cooldown := 0.8

@export_group("Power slash")
## A spin that hits everything around the player and costs mana.
@export var power_damage_multiplier := 2.5
@export var power_radius := 42.0
@export var power_mana_cost := 20.0
@export var power_cooldown := 0.9
@export var power_knockback := 260.0

@export_group("Mana")
@export var max_mana := 50.0
@export var mana_per_level := 10.0
## Mana regained per second.
@export var mana_regen := 2.0

@export_group("Potions")
@export var health_potion_heal := 50.0
@export var mana_potion_restore := 40.0

@export_group("Effects")
## Damage per second, per player level, of the fire a burning slash starts.
@export var burn_dps := 4.0
