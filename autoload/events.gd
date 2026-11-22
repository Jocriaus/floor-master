extends Node
## Global signal bus. Systems that do not know each other talk through these.
## Gameplay code emits; HUD, audio and run logic listen.

signal floor_started(floor_num: int, layout: Dictionary)
signal room_entered(room: Room)
signal room_cleared(room: Room)
signal player_hp_changed(hp: float, max_hp: float)
signal player_mana_changed(mana: float, max_mana: float)
signal player_hit(damage: float)
signal player_died
signal xp_changed(xp: int, needed: int, level: int)
signal levelled_up(level: int)
signal enemy_died(enemy: Enemy)
signal boss_appeared(boss: Enemy)
signal stairs_taken
signal run_won
signal run_ended(won: bool)
signal bindings_changed
signal player_status_changed(status: Status)
signal relic_gained(id: StringName)
signal relics_changed
signal hatch_taken(target: Vector2)
signal damage_dealt(at: Vector2, amount: float, to_player: bool)
signal shake(strength: float)
signal weapon_changed(id: StringName)
signal spell_changed(id: StringName)
signal art_style_changed
signal gear_gained(id: StringName)
signal gear_changed
signal inventory_changed(coins: int, health_potions: int, mana_potions: int)
