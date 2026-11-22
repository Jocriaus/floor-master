extends Node
## Automated check of Phase 6 (mana, power slash, potions, HUD, treasure and shop rooms).
## Run: godot --headless --path . res://tests/phase6_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


func _run() -> void:
	await _player_checks()
	await _game_checks()
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _dummy(arena: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = SKELETON.instantiate()     # no target: stands still
	enemy.level = 5                               # 120 HP, enough to survive the test
	enemy.position = at
	arena.add_child(enemy)
	return enemy


func _player_checks() -> void:
	Run.start_new(1)
	var arena := Node2D.new()
	add_child(arena)
	var player: Player = PLAYER.instantiate()
	player.position = Vector2(300, 200)
	arena.add_child(player)
	var left := _dummy(arena, Vector2(270, 200))
	var right := _dummy(arena, Vector2(330, 200))
	var behind := _dummy(arena, Vector2(300, 180))
	var far := _dummy(arena, Vector2(300, 290))
	await _frames(40)
	_check("mana starts full at 50", player.mana == 50.0 and player.max_mana == 50.0)

	await _tap("power_slash")
	await _frames(12)
	_check("power slash hits everything around the player for 2.5x damage",
		left.health.hp == 95.0 and right.health.hp == 95.0 and behind.health.hp == 95.0,
		"hp %.0f %.0f %.0f" % [left.health.hp, right.health.hp, behind.health.hp])
	_check("it does not reach across the room", far.health.hp == 120.0)
	_check("it costs 20 mana", player.mana >= 30.0 and player.mana < 31.0, "mana %.2f" % player.mana)
	left.position = Vector2(270, 200)             # undo the knockback
	right.position = Vector2(330, 200)
	behind.position = Vector2(300, 180)

	var mana_before := player.mana
	await _frames(60)
	_check("mana comes back at 2 per second", absf(player.mana - mana_before - 2.0) < 0.1, "+%.2f in 1 s" % (player.mana - mana_before))

	await _frames(30)
	mana_before = player.mana
	var hp_before := right.health.hp
	Input.action_press("move_right")
	await _frames(1)
	Input.action_release("move_right")
	player.position = Vector2(300, 200)
	await _tap("slash")
	await _frames(40)
	_check("the normal slash still works and costs no mana",
		right.health.hp == hp_before - 10.0 and player.mana >= mana_before, "hp %.0f" % right.health.hp)

	player.mana = 10.0
	hp_before = left.health.hp
	await _tap("power_slash")
	await _frames(20)
	_check("no power slash without 20 mana", left.health.hp == hp_before and player.mana < 12.0, "mana %.1f" % player.mana)

	# potions
	Run.collect(Pickup.Kind.HEALTH_POTION, 1)
	Run.collect(Pickup.Kind.MANA_POTION, 1)
	await _tap("use_health_potion")
	await _frames(2)
	_check("a health potion is not wasted at full health", Run.health_potions == 1 and player.health.hp == 100.0)
	player.hurtbox.take_hit(70.0, Vector2.ZERO)
	await _tap("use_health_potion")
	await _frames(2)
	_check("a health potion heals 50", player.health.hp == 80.0 and Run.health_potions == 0, "hp %.0f" % player.health.hp)
	await _tap("use_health_potion")
	await _frames(2)
	_check("no potion, no healing", player.health.hp == 80.0 and Run.health_potions == 0)
	player.mana = 5.0
	await _tap("use_mana_potion")
	await _frames(2)
	_check("a mana potion restores 40", player.mana >= 45.0 and player.mana < 46.0 and Run.mana_potions == 0, "mana %.1f" % player.mana)

	# growth
	Run.add_xp(100)
	_check("level 2 adds 10 max mana and refills it", player.max_mana == 60.0 and player.mana == 60.0)
	player.raise_max_hp(25.0)
	player.raise_max_mana(15.0)
	_check("upgrades raise the maximum and give the same amount",
		player.health.max_hp == 225.0 and player.health.hp == 225.0 and player.max_mana == 75.0 and player.mana == 75.0,
		"hp %.0f/%.0f mana %.0f/%.0f" % [player.health.hp, player.health.max_hp, player.mana, player.max_mana])
	arena.queue_free()
	await _frames(2)


func _room_of_type(game: Node2D, type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == type:
			return game.dungeon.rooms[cell]
	return null


func _count(room: Room, script_type: Variant) -> int:
	var n := 0
	for child in room.sorted.get_children():
		if is_instance_of(child, script_type) and not child.is_queued_for_deletion():
			n += 1
	return n


func _game_checks() -> void:
	OS.set_environment("RUN_SEED", "12")
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(15)
	var player: Player = game.player
	var hud: Control = game.get_node("HUD/Hud")
	_check("HUD shows full health, mana, level 1, floor 1",
		hud.health_label.text == "100/100" and hud.mana_label.text == "50/50"
		and hud.level_label.text == "Lv 1" and hud.floor_label.text == "Floor 1",
		"%s | %s | %s | %s" % [hud.health_label.text, hud.mana_label.text, hud.level_label.text, hud.floor_label.text])
	_check("bars start full", hud.health_bar.value == 100.0 and hud.mana_bar.value == 50.0 and hud.xp_bar.value == 0.0)

	player.hurtbox.take_hit(30.0, Vector2.ZERO)
	Run.add_xp(40)
	Run.collect(Pickup.Kind.COIN, 7)
	Run.collect(Pickup.Kind.HEALTH_POTION, 2)
	await _frames(20)
	_check("HUD follows damage", hud.health_label.text == "70/100" and absf(hud.health_bar.value - 70.0) < 0.5,
		"%s, bar %.1f" % [hud.health_label.text, hud.health_bar.value])
	_check("HUD follows XP", absf(hud.xp_bar.value - 40.0) < 0.5 and hud.xp_bar.max_value == 100.0)
	_check("HUD follows coins and potions",
		hud.coin_label.text == "7" and hud.health_potion_label.text == "x2" and hud.mana_potion_label.text == "x0",
		"%s %s %s" % [hud.coin_label.text, hud.health_potion_label.text, hud.mana_potion_label.text])
	await _tap("power_slash")
	await _frames(20)
	_check("HUD follows mana", hud.mana_label.text == "30/50" or hud.mana_label.text == "31/50", hud.mana_label.text)
	Run.add_xp(60)
	await _frames(20)
	_check("HUD follows a level up", hud.level_label.text == "Lv 2" and hud.health_label.text == "200/200" and hud.xp_bar.max_value == 200.0,
		"%s %s" % [hud.level_label.text, hud.health_label.text])

	# treasure room
	var treasure := _room_of_type(game, "treasure")
	var chest: TreasureChest = null
	for child in treasure.sorted.get_children():
		if child is TreasureChest:
			chest = child
	_check("the treasure room holds a chest", chest != null and _count(treasure, TreasureChest) == 1)
	player.global_position = treasure.global_position + Vector2(60, 100)
	await _frames(4)
	_check("a treasure room has no fight", treasure.state == Room.State.CLEARED and treasure.enemies.is_empty())
	Run.coins = 0
	Run.health_potions = 0
	Run.mana_potions = 0
	# walk up to the chest from below and slash it
	player.global_position = treasure.global_position + chest.position + Vector2(0, 22)
	Input.action_press("move_up")
	await _frames(2)
	Input.action_release("move_up")
	await _frames(40)                             # let the earlier power slash cool down
	await _tap("slash")
	await _frames(10)
	_check("slashing the chest opens it", chest.is_open)
	var piles := 0
	var coins := 0
	var potions := 0
	for child in treasure.sorted.get_children():
		var pickup := child as Pickup
		if pickup == null:
			continue
		if pickup.kind == Pickup.Kind.COIN:
			piles += 1
			coins += pickup.amount
		else:
			potions += 1
	_check("the chest gives 8 to 14 coins in 4 piles and at least a health potion",
		piles == 4 and coins >= 8 and coins <= 14 and potions >= 1, "%d coins in %d piles, %d potions" % [coins, piles, potions])
	chest.hurtbox.take_hit(10.0, player.global_position)
	await _frames(4)
	_check("a chest opens only once", _count(treasure, Pickup) == piles + potions)
	for child in treasure.sorted.get_children():
		if is_instance_valid(child) and child is Pickup:
			player.global_position = child.global_position
			await _frames(30)
	_check("the loot can be collected", Run.coins == coins and Run.health_potions == 1, "%d coins" % Run.coins)

	# shop
	var shop := _room_of_type(game, "shop")
	var items: Array[ShopItem] = []
	for child in shop.sorted.get_children():
		if child is ShopItem:
			items.append(child)
	var kinds := items.map(func(i: ShopItem) -> int: return i.kind)
	_check("the shop sells both potions, one upgrade, a weapon, a spell scroll and a piece of gear",
		items.size() == 6 and kinds.has(ShopItem.Kind.GEAR) and kinds.has(ShopItem.Kind.SPELL) and kinds.has(ShopItem.Kind.HEALTH_POTION) and kinds.has(ShopItem.Kind.MANA_POTION)
		and (kinds.has(ShopItem.Kind.MAX_HP) or kinds.has(ShopItem.Kind.MAX_MANA)) and kinds.has(ShopItem.Kind.WEAPON), str(kinds))
	var free_ok := true
	for item in items:
		if shop.astar.is_point_solid(shop.to_grid(item.global_position)):
			free_ok = false
	_check("goods stand on free floor", free_ok)

	Run.coins = 3
	Run.health_potions = 0
	player.global_position = items[0].global_position
	await _frames(6)
	_check("too few coins buys nothing", Run.coins == 3 and is_instance_valid(items[0]) and Run.health_potions == 0)
	player.global_position = shop.global_position + Vector2(60, 100)
	await _frames(4)
	Run.coins = 50
	player.global_position = items[0].global_position
	await _frames(6)
	_check("walking into goods with enough coins buys them (health potion: 8)",
		Run.coins == 42 and Run.health_potions == 1 and not is_instance_valid(items[0]),
		"%d coins, %d potions" % [Run.coins, Run.health_potions])
	var max_hp := player.health.max_hp
	var max_mana := player.max_mana
	player.global_position = items[2].global_position
	await _frames(6)
	var is_heart: bool = kinds[2] == ShopItem.Kind.MAX_HP
	_check("the upgrade raises max health by 25 or max mana by 15",
		(is_heart and player.health.max_hp == max_hp + 25.0 and Run.coins == 22)
		or (not is_heart and player.max_mana == max_mana + 15.0 and Run.coins == 27),
		"%s, %d coins left" % ["heart" if is_heart else "crystal", Run.coins])
	await _frames(10)
	_check("HUD shows the coins left", hud.coin_label.text == str(Run.coins))
	game.free()
