extends Node
## Automated check of gear: owning and wearing, what it changes, the save file,
## the shop offer, the find in a treasure chest, the hero page.
## Run: godot --headless --fixed-fps 60 --path . res://tests/gear_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")

var _failures := 0
var _gained: Array[StringName] = []


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Save.settings_path = "user://check_gear.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	Events.gear_gained.connect(func(id: StringName) -> void: _gained.append(id))
	await _table_and_ownership()
	await _on_the_hero()
	await _in_the_dungeon()
	await _hero_page()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.settings_path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _table_and_ownership() -> void:
	var table_ok := true
	for id: StringName in Gear.ALL:
		var piece: Dictionary = Gear.ALL[id]
		if not Gear.SLOTS.has(piece["slot"]) or piece["price"] <= 0 or Gear.icon(id) == null \
				or not (piece.has("mul") or piece.has("add")):
			table_ok = false
	_check("every piece has a slot, a price, a picture and an effect", table_ok and Gear.ALL.size() == 8)
	for slot in Gear.SLOTS:
		_check("the %s slot has at least two pieces to choose from" % slot, Gear.in_slot(slot).size() >= 2)

	_check("the checks start with no gear", Save.gear_owned.is_empty() and Save.gear_worn.is_empty())
	_check("with no gear nothing is changed", Run.mod(&"slash_damage") == 1.0 and Run.bonus(&"max_hp") == 0.0)
	_check("a new piece is owned and goes straight on", Save.own_gear(&"leather_cap")
		and Save.gear_owned == [&"leather_cap"] and Save.worn(&"head") == &"leather_cap" and _gained == [&"leather_cap"])
	_check("the same piece cannot be gained twice", not Save.own_gear(&"leather_cap") and Save.gear_owned.size() == 1 and _gained.size() == 1)
	_check("a name that is not in the table is refused", not Save.own_gear(&"golden_socks") and Save.gear_owned.size() == 1)
	Save.own_gear(&"crown")
	_check("a second piece for a slot is owned but the first stays on", Save.gear_owned.has(&"crown") and Save.worn(&"head") == &"leather_cap")
	Save.wear(&"head", &"iron_helm")
	_check("a piece that is not owned cannot be worn", Save.worn(&"head") == &"leather_cap")
	Save.wear(&"body", &"crown")
	_check("a piece cannot be worn in the wrong slot", Save.worn(&"body") == &"")
	Save.wear(&"head", &"crown")
	_check("wearing the crown raises the coins enemies drop", Save.worn(&"head") == &"crown" and is_equal_approx(Run.mod(&"coins"), 1.25)
		and Run.bonus(&"max_hp") == 0.0)
	Save.own_gear(&"duelist_boots")
	Run.start_new(1)
	Run.add_relic(&"whetstone")
	_check("gear and relics multiply together", is_equal_approx(Run.mod(&"slash_damage"), 1.1 * 1.25), "%.3f" % Run.mod(&"slash_damage"))
	Run.start_new(1)
	_check("a new run keeps the gear and loses the relics", is_equal_approx(Run.mod(&"slash_damage"), 1.1) and Save.gear_owned.size() == 3)

	# the file
	Save.save_settings()
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	Save._load_settings()
	_check("gear comes back from the save file", Save.gear_owned == [&"leather_cap", &"crown", &"duelist_boots"]
		and Save.worn(&"head") == &"crown" and Save.worn(&"feet") == &"duelist_boots" and Save.worn(&"body") == &"")
	var file := ConfigFile.new()
	file.load(Save.settings_path)
	file.set_value("gear", "owned", ["crown", "golden_socks", 7, "crown"])
	file.set_value("gear", "worn", {"head": "iron_helm", "body": "crown", "hands": "crown", "feet": "golden_socks"})
	file.save(Save.settings_path)
	Save._load_settings()
	_check("a tampered file gives only what the table knows, and nothing is worn that is not owned or does not fit",
		Save.gear_owned == [&"crown"] and Save.gear_worn.is_empty(), "%s / %s" % [Save.gear_owned, Save.gear_worn])
	file.set_value("gear", "owned", "everything")
	file.set_value("gear", "worn", 3)
	file.save(Save.settings_path)
	Save._load_settings()
	_check("gear entries of the wrong type are ignored", Save.gear_owned.is_empty() and Save.gear_worn.is_empty())
	await _frames(1)


func _on_the_hero() -> void:
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	Run.start_new(1)
	var bare: Player = PLAYER.instantiate()
	add_child(bare)
	await _frames(2)
	var base_hp := bare.health.max_hp
	_check("a bare hero wears no hat", bare.sprite.hat.texture == null)
	Save.own_gear(&"chainmail")
	await _frames(1)
	_check("chainmail gained during a run raises maximum health at once", is_equal_approx(bare.health.max_hp, base_hp + 25.0))
	Save.own_gear(&"wizard_hat")
	await _frames(1)
	_check("a hat gained during a run is on the hero's head", bare.sprite.hat.texture == Gear.icon(&"wizard_hat")
		and bare.sprite.hat.get_parent() == bare.sprite and bare.sprite.hat.get_index() == bare.sprite.get_child_count() - 1)
	Save.own_gear(&"leather_cap")           # head is taken: owned, not worn
	await _frames(1)
	_check("a piece that is not put on changes nothing", is_equal_approx(bare.health.max_hp, base_hp + 25.0)
		and bare.sprite.hat.texture == Gear.icon(&"wizard_hat"))
	bare.sprite.play(&"walk_left")
	var left_x := bare.sprite.hat.position.x
	bare.sprite.play(&"walk_down")
	_check("the hat follows the head in the side views", left_x < 0.0 and bare.sprite.hat.position.x == 0.0)
	bare.queue_free()
	await _frames(2)

	Save.wear(&"head", &"leather_cap")
	var dressed: Player = PLAYER.instantiate()
	add_child(dressed)
	await _frames(2)
	_check("a hero who starts a run dressed has the health of everything worn", is_equal_approx(dressed.health.max_hp, base_hp + 35.0)
		and is_equal_approx(dressed.health.hp, dressed.health.max_hp), "%.0f" % dressed.health.max_hp)
	Save.own_gear(&"cloak")                 # body is taken
	Save.wear(&"body", &"cloak")
	await _frames(1)
	_check("the cloak makes the hero faster", is_equal_approx(dressed._speed_mod, 1.06))
	dressed.queue_free()
	await _frames(2)


func _room_of_type(game: Node2D, type: String) -> Room:
	for cell: Vector2i in game.dungeon.rooms:
		if game.layout[cell]["type"] == type:
			return game.dungeon.rooms[cell]
	return null


func _gear_items(room: Room) -> Array[ShopItem]:
	var items: Array[ShopItem] = []
	for child in room.sorted.get_children():
		if child is ShopItem and child.kind == ShopItem.Kind.GEAR and not child.is_queued_for_deletion():
			items.append(child)
	return items


func _goods(room: Room) -> Array:
	var goods := []
	for child in room.sorted.get_children():
		if child is ShopItem and child.kind != ShopItem.Kind.GEAR:
			goods.append([child.kind, child.weapon_id, child.position])
	return goods


func _in_the_dungeon() -> void:
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	_gained.clear()
	Run.next_seed = 12
	Run.start_new(12)
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	var player: Player = game.player
	player.hurtbox.set_deferred("monitorable", false)      # nothing may kill the tester

	# the shop
	var shop := _room_of_type(game, "shop")
	var offers := _gear_items(shop)
	_check("the shop offers one piece of gear, with its price", offers.size() == 1 and not offers[0].free
		and offers[0].price == Gear.ALL[offers[0].gear_id]["price"] and offers[0].price_label.visible)
	var offer := offers[0]
	var offered := offer.gear_id
	var goods_before := _goods(shop)
	Run.coins = 0
	player.global_position = offer.global_position
	await _frames(6)
	_check("too few coins: the gear stays in the shop", is_instance_valid(offer) and Save.gear_owned.is_empty())
	player.global_position = shop.global_position + Vector2(320, 300)
	await _frames(6)
	Run.coins = 100
	player.global_position = offer.global_position
	await _frames(6)
	_check("with the coins it is bought, owned, worn and saved", not is_instance_valid(offer) and Save.gear_owned == [offered]
		and Save.gear_worn.values() == [offered] and Run.coins == 100 - Gear.ALL[offered]["price"] and _gained == [offered])
	var on_disk := ConfigFile.new()
	on_disk.load(Save.settings_path)
	_check("the purchase is on disk before the run is over", (on_disk.get_value("gear", "owned", []) as Array).has(String(offered)))
	_check("the HUD names the piece and says it is kept", game.get_node("HUD/Hud").toast.text.contains(Gear.title(offered))
		and game.get_node("HUD/Hud").toast.text.contains("Yours to keep"))

	# the same seed for a player who owns other things: the rest of the shop is the same
	Run.coins = 0                           # the tester stands where the next shop puts its shelf
	Run.floor_num = 1
	game.start_floor()
	await _frames(4)
	shop = _room_of_type(game, "shop")
	var again := _gear_items(shop)
	_check("the same floor again offers a piece not owned yet", again.size() == 1 and again[0].gear_id != offered,
		"%d offered" % again.size())
	_check("what is owned changes nothing else in the shop", _goods(shop) == goods_before)
	for id: StringName in Gear.ALL:
		Save.own_gear(id)
	game.start_floor()
	await _frames(4)
	shop = _room_of_type(game, "shop")
	_check("a player who owns everything is offered no gear, and the shop is otherwise the same",
		_gear_items(shop).is_empty() and _goods(shop) == goods_before)

	# the treasure chest
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	_gained.clear()
	game.start_floor()
	await _frames(4)
	player = game.player
	var treasure := _room_of_type(game, "treasure")
	var chest: TreasureChest = null
	for child in treasure.sorted.get_children():
		if child is TreasureChest:
			chest = child
	chest.gear_chance = 1.0
	chest.hurtbox.take_hit(5.0, chest.global_position + Vector2(0, 20))
	await _frames(4)
	var finds := _gear_items(treasure)
	_check("a treasure chest can hold a piece of gear, free to take", finds.size() == 1 and finds[0].free and not finds[0].price_label.visible)
	if finds.size() == 1:
		var found := finds[0].gear_id
		Run.coins = 0
		player.global_position = finds[0].global_position
		await _frames(6)
		_check("walking into it takes it without paying", Save.gear_owned == [found] and Run.coins == 0 and _gained == [found])
	var small_with_gear := 0
	for cell: Vector2i in game.dungeon.rooms:
		for child in (game.dungeon.rooms[cell] as Room).sorted.get_children():
			if child is TreasureChest and child.coins_max <= 3 and child.gear_chance > 0.0:
				small_with_gear += 1
	_check("the small chests of ordinary rooms hold no gear", small_with_gear == 0)
	game.queue_free()
	await _frames(3)


func _hero_page() -> void:
	Save.gear_owned.clear()
	Save.gear_worn.clear()
	var page: HomeScreen = load("res://ui/home.tscn").instantiate()
	add_child(page)
	page.open()
	await _frames(2)
	var head: Button = page._gear_buttons[&"head"]
	_check("with no gear every slot says Nothing", head.text == "Head: Nothing" and page._gear_count.text.begins_with("Owned 0 of 8"))
	head.pressed.emit()
	_check("pressing an empty slot with nothing owned changes nothing", Save.worn(&"head") == &"")
	Save.own_gear(&"leather_cap")
	Save.own_gear(&"crown")
	page.open()
	_check("the page shows what is worn, what it does, and the hat on the hero", head.text == "Head: Leather Cap"
		and (page._gear_texts[&"head"] as Label).text == "+10 maximum health" and page.preview.hat.texture == Gear.icon(&"leather_cap")
		and page._gear_count.text.begins_with("Owned 2 of 8"))
	head.pressed.emit()
	_check("pressing the slot puts on the next owned piece", Save.worn(&"head") == &"crown" and head.text == "Head: Crown")
	head.pressed.emit()
	_check("then nothing", Save.worn(&"head") == &"" and page.preview.hat.texture == null)
	head.pressed.emit()
	_check("then the first piece again", Save.worn(&"head") == &"leather_cap")
	page.close()
	Save.gear_worn.clear()
	Save._load_settings()
	_check("leaving the page saves what is worn", Save.worn(&"head") == &"leather_cap")
	page.queue_free()
	await _frames(2)
