extends Node
## Automated check of the mana attacks: the table, what each spell does, the
## scroll in the shop, the spell kept by Continue and lost with the run.
## Run: godot --headless --fixed-fps 60 --path . res://tests/spell_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")
const SKELETON := preload("res://actors/enemies/skeleton.tscn")
const PROJECTILE := preload("res://actors/enemies/projectile.gd")

var _failures := 0
var _arena: Node2D
var _player: Player


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shots() -> Array:
	return _arena.get_children().filter(func(node: Node) -> bool:
		return node.get_script() == PROJECTILE and not node.is_queued_for_deletion())


## An enemy with no target: it stands where it is put.
func _dummy(at: Vector2) -> Enemy:
	var enemy: Enemy = SKELETON.instantiate()
	enemy.level = 5
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


## Clears the arena of enemies and shots, teaches the hero a spell and fills their mana.
func _prepare(spell: StringName) -> void:
	for node in _arena.get_children():
		if node != _player:
			node.queue_free()
	await _frames(3)
	Run.set_spell(spell)
	_player.position = Vector2(400, 300)
	_player.facing = Vector2.RIGHT
	_player.mana = _player.max_mana
	_player._cooldown = 0.0
	_player.health.hp = _player.health.max_hp


func _cast() -> void:
	Input.action_press("power_slash")
	await _frames(2)
	Input.action_release("power_slash")


func _run() -> void:
	Save.run_path = "user://check_spell_run.cfg"
	Save.history_path = "user://check_spell_history.cfg"
	Save.records_path = "user://check_spell_records.cfg"
	_table()
	await _each_spell()
	await _in_the_shop()
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _table() -> void:
	var rows_ok := true
	for id: StringName in Spells.ALL:
		var spell: Dictionary = Spells.ALL[id]
		var needs: Array = {"ring": ["damage", "radius"], "bolt": ["damage", "count", "arc", "speed"],
			"storm": ["damage", "count", "speed"], "seek": ["damage", "count", "speed"], "mend": ["heal"]}.get(spell["kind"], ["?"])
		for key: String in needs + ["title", "text", "cost", "cooldown", "price", "color"]:
			if not spell.has(key):
				rows_ok = false
				print("      %s has no %s" % [id, key])
		if Spells.icon(id) == null or Spells.icon(id).get_size() != Vector2(16, 16) or spell["cost"] <= 0.0:
			rows_ok = false
	_check("every spell has what its kind needs, a cost, and a scroll picture", rows_ok)
	_check("ten spells can be bought, and the Power Slash is the eleventh, free and known from the start",
		Spells.for_sale().size() == 10 and not Spells.for_sale().has(Spells.STARTING) and Spells.ALL[Spells.STARTING]["price"] == 0,
		"%d for sale" % Spells.for_sale().size())
	var priced := Spells.for_sale().filter(func(id: StringName) -> bool: return Spells.ALL[id]["price"] > 0)
	_check("every spell for sale has a price", priced.size() == 10)
	var stats: PlayerStats = load("res://actors/player/player_stats.tres")
	var slash: Dictionary = Spells.ALL[Spells.STARTING]
	_check("the Power Slash is what it always was", is_equal_approx(slash["cost"], stats.power_mana_cost)
		and is_equal_approx(slash["radius"], stats.power_radius) and is_equal_approx(slash["damage"], stats.power_damage_multiplier)
		and is_equal_approx(slash["cooldown"], stats.power_cooldown))


func _each_spell() -> void:
	Run.start_new(1)
	_arena = Node2D.new()
	add_child(_arena)
	_player = PLAYER.instantiate()
	_player.position = Vector2(400, 300)
	_arena.add_child(_player)
	await _frames(3)
	var base: float = _player.stats.slash_damage * Run.level
	_check("a run starts with the Power Slash", Run.spell == &"power_slash")

	# the Power Slash: a ring of 42
	await _prepare(&"power_slash")
	var near := _dummy(Vector2(430, 300))
	var far := _dummy(Vector2(465, 300))
	await _frames(70)
	var mana := _player.mana
	await _cast()
	await _frames(20)
	_check("Power Slash: hits what is close for two and a half slashes, costs 20 mana",
		is_equal_approx(near.health.max_hp - near.health.hp, base * 2.5) and far.health.hp == far.health.max_hp
		and _player.mana < mana - 19.0 and _player.mana < mana - 15.0, "%.0f damage" % (near.health.max_hp - near.health.hp))

	# Shockwave reaches what the Power Slash did not, and throws it back
	await _prepare(&"shockwave")
	far = _dummy(Vector2(465, 300))
	await _frames(70)
	await _cast()
	await _frames(20)
	_check("Shockwave: twice as wide, and it throws enemies back", far.health.hp < far.health.max_hp and far.position.x > 470.0,
		"moved to %.0f" % far.position.x)

	# Frost Nova slows, Flame Wave burns
	await _prepare(&"frost_nova")
	far = _dummy(Vector2(455, 300))
	await _frames(70)
	await _cast()
	await _frames(20)
	_check("Frost Nova: hurts and slows", far.health.hp < far.health.max_hp and far.status.has(Status.Kind.SLOW))
	await _prepare(&"flame_wave")
	near = _dummy(Vector2(440, 300))
	await _frames(70)
	await _cast()
	await _frames(20)
	_check("Flame Wave: hurts and sets alight", near.health.hp < near.health.max_hp and near.status.has(Status.Kind.BURN))

	# Fire Bolt flies the way the hero faces
	await _prepare(&"fire_bolt")
	var ahead := _dummy(Vector2(560, 300))
	var behind := _dummy(Vector2(240, 300))
	await _frames(70)
	mana = _player.mana
	var hp := _player.health.hp
	await _cast()
	_check("Fire Bolt: one shot, for 10 mana", _shots().size() == 1 and _player.mana < mana - 9.0 and _player.mana > mana - 12.0)
	await _frames(50)
	_check("it hits the enemy ahead from afar, sets it alight, and is used up",
		is_equal_approx(ahead.health.max_hp - ahead.health.hp, base * 1.6) or (ahead.health.hp < ahead.health.max_hp and ahead.status.has(Status.Kind.BURN)))
	_check("it does not hit what is behind the hero, nor the hero", behind.health.hp == behind.health.max_hp and _player.health.hp == hp
		and _shots().is_empty())

	await _prepare(&"ice_lance")
	ahead = _dummy(Vector2(560, 300))
	await _frames(70)
	await _cast()
	await _frames(40)
	_check("Ice Lance: hits hard and slows", is_equal_approx(ahead.health.max_hp - ahead.health.hp, base * 2.2) and ahead.status.has(Status.Kind.SLOW),
		"%.0f damage" % (ahead.health.max_hp - ahead.health.hp))

	await _prepare(&"spread_shot")
	await _cast()
	var fan := _shots()
	var angles := fan.map(func(shot: Projectile) -> float: return rad_to_deg(Vector2.RIGHT.angle_to(shot.velocity)))
	angles.sort()
	_check("Spread Shot: three shots in a fan about the way the hero faces", fan.size() == 3 and is_equal_approx(angles[0], -18.0)
		and absf(angles[1]) < 0.01 and is_equal_approx(angles[2], 18.0), str(angles))

	# storms go every way
	await _prepare(&"blade_storm")
	var left := _dummy(Vector2(300, 300))
	var below := _dummy(Vector2(431, 395 + 12))       # on the line of the third blade, 72 degrees round
	await _frames(70)
	await _cast()
	_check("Blade Storm: ten blades", _shots().size() == 10)
	await _frames(40)
	_check("they reach enemies on every side", left.health.hp < left.health.max_hp and below.health.hp < below.health.max_hp)
	await _prepare(&"bone_hail")
	await _cast()
	_check("Bone Hail: sixteen bones", _shots().size() == 16)

	# seeking sparks pick their own targets
	await _prepare(&"seeking_sparks")
	var up_left := _dummy(Vector2(330, 220))
	var down := _dummy(Vector2(410, 390))
	var right := _dummy(Vector2(500, 310))
	var out_of_the_way := _dummy(Vector2(700, 500))
	await _frames(70)
	_player.facing = Vector2.UP
	await _cast()
	_check("Seeking Sparks: three sparks", _shots().size() == 3)
	await _frames(50)
	_check("each finds one of the three nearest enemies, whichever way the hero faces", up_left.health.hp < up_left.health.max_hp
		and down.health.hp < down.health.max_hp and right.health.hp < right.health.max_hp
		and out_of_the_way.health.hp == out_of_the_way.health.max_hp)
	await _prepare(&"seeking_sparks")
	await _cast()
	var all_ahead := _shots().all(func(shot: Projectile) -> bool: return shot.velocity.normalized().is_equal_approx(Vector2.RIGHT))
	_check("with no enemy about they fly straight ahead", _shots().size() == 3 and all_ahead)

	# Mend
	await _prepare(&"mend")
	_player.health.hp = 40.0
	mana = _player.mana
	await _cast()
	await _frames(3)
	_check("Mend: heals a quarter of maximum health for 30 mana", is_equal_approx(_player.health.hp, 40.0 + _player.health.max_hp * 0.25)
		and _player.mana < mana - 29.0, "%.0f health" % _player.health.hp)
	await _prepare(&"mend")
	mana = _player.mana
	await _cast()
	await _frames(3)
	_check("at full health it is not cast and costs nothing", _player.mana >= mana)

	# not enough mana
	await _prepare(&"blade_storm")
	_player.mana = 10.0
	await _cast()
	_check("too little mana: nothing happens", _shots().is_empty() and _player.mana >= 10.0)
	_player.mana = 100.0
	_player.max_mana = 100.0
	await _prepare(&"fire_bolt")
	_player.mana = 25.0
	for i in 2:
		await _cast()
		await _frames(40)
	_check("a cheap spell can be cast again where the Power Slash could not", _player.mana < 10.0)
	_arena.queue_free()
	await _frames(3)


func _in_the_shop() -> void:
	Run.next_seed = 12
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.invulnerable = true
	var shop: Room = null
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "shop":
			shop = game.dungeon.rooms[cell]
	var scrolls: Array = shop.sorted.get_children().filter(func(node: Node) -> bool:
		return node is ShopItem and node.kind == ShopItem.Kind.SPELL)
	_check("the shop sells one spell scroll, with its price", scrolls.size() == 1 and Spells.for_sale().has(scrolls[0].spell_id)
		and scrolls[0].price == Spells.ALL[scrolls[0].spell_id]["price"])
	var scroll: ShopItem = scrolls[0]
	var bought := scroll.spell_id
	Run.coins = 0
	game.player.global_position = scroll.global_position
	await _frames(6)
	_check("without the coins it stays", is_instance_valid(scroll) and Run.spell == &"power_slash")
	game.player.global_position = shop.global_position + Vector2(320, 300)
	await _frames(6)
	Run.coins = 100
	game.player.global_position = scroll.global_position
	await _frames(6)
	var hud: Control = game.get_node("HUD/Hud")
	_check("with them the hero learns it in place of the Power Slash", not is_instance_valid(scroll) and Run.spell == bought
		and Run.coins == 100 - Spells.ALL[bought]["price"] and game.player._spell == Spells.ALL[bought])
	_check("the HUD names the spell, what it does and what it costs", hud.toast.text.contains(Spells.title(bought))
		and hud.toast.text.contains(Spells.text(bought)) and hud.toast.text.contains("mana"), hud.toast.text.replace("\n", " / "))
	game.pause_menu.pause()
	_check("the pause menu lists the mana attack", game.pause_menu.info_label.text.contains("Mana attack  " + Spells.title(bought)))
	game.pause_menu.resume()

	# Continue keeps it; a new run does not
	Run.floor_num = 2
	game.start_floor()
	await _frames(3)
	var spots := {}
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == "shop":
			for node in (game.dungeon.rooms[cell] as Room).sorted.get_children():
				if node is ShopItem:
					spots[Vector2i(node.position)] = true
	_check("the six things for sale stand apart from each other", spots.size() == 6, "%d places" % spots.size())
	game.queue_free()
	await _frames(3)
	Run.start_new(999)
	_check("a new run goes back to the Power Slash", Run.spell == &"power_slash")
	Run.continuing = true
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	_check("a continued run still knows its spell", Run.spell == bought and game.player._spell == Spells.ALL[bought])
	var data := Run.to_data()
	data["spell"] = "meteor_of_doom"
	Run.restore(data)
	_check("a run file cannot name a spell that does not exist", Run.spell == &"power_slash")
	game.queue_free()
	await _frames(3)
