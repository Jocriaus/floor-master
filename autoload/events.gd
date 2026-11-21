extends Node
## Global signal bus. Systems that do not know each other talk through these.
## Gameplay code emits; HUD, audio and run logic listen.

signal player_hp_changed(hp: float, max_hp: float)
signal player_hit(damage: float)
signal player_died
signal xp_changed(xp: int, needed: int, level: int)
signal levelled_up(level: int)
