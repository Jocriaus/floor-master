extends Node
## Automated check of gear: the table, unlocking by the lifetime records, a run
## that starts with nothing, finding and buying, what gear changes on the
## hero, outfits, the hero page, the result screen.
## Run: godot --headless --fixed-fps 60 --path . res://tests/gear_check.tscn

const PLAYER := preload("res://actors/player/player.tscn")

var _failures := 0
var _gained: Array[StringName] = []
var _clean_records := {}


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Records as they are before anyone has played.
func _reset_records() -> void:
	Save.records = _clean_records.duplicate(true)
	Save.outfit.clear()
	Save.newly_unlocked.clear()


func _run() -> void:
	Save.settings_path = "user://check_gear.cfg"
	Save.records_path = "user://check_gear_records.cfg"
	Save.run_path = "user://check_gear_run.cfg"
	for key: String in Save.records:
		var value: Variant = Save.records[key]
		_clean_records[key] = "" if value is String else false if value is bool else 0.0 if value is float else 0
	_reset_records()
	Events.gear_gained.connect(func(id: StringName) -> void: _gained.append(id))
	_table()
	_unlocking()
	await _on_the_hero()
	await _in_the_dungeon()
	await _outfits_and_page()
	for path: String in [Save.settings_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _table() -> void:
	var rows_ok := true
	var conditions := {}
	var doubled := 0
	for id: StringName in Gear.ALL:
		var piece: Dictionary = Gear.ALL[id]
		var unlock: Array = piece["unlock"]
		var has_effect: bool = piece.has("mul") or piece.has("add")
		if not Gear.SLOTS.has(piece["slot"]) or Gear.icon(id) == null or not Gear.UNLOCK_TEXTS.has(unlock[0]) \
				or (piece["colors"] as Array).size() != 2 or has_effect == Gear.is_outfit(id) \
				or (not Gear.is_outfit(id) and piece["price"] <= 0) or Gear.icon(id).get_size() != Vector2(24, 24):
			rows_ok = false
			print("      bad row: %s" % id)
		var key := "%s %s" % [unlock[0], unlock[1]]
		if unlock[0] != "start" and conditions.has(key):
			doubled += 1
		conditions[key] = true
	_check("every piece has a slot, a picture, colours and a known unlock condition; gear has an effect and a price, outfits have neither", rows_ok)
	_check("no two pieces are unlocked by the same deed", doubled == 0, "%d doubled" % doubled)
	for slot in Gear.SLOTS:
		var gear := Gear.in_slot(slot)
		var locked := gear.filter(func(id: StringName) -> bool: return Gear.ALL[id]["unlock"][0] != "start")
		_check("%s: 15 unlockable pieces, one to start with, and 5 looks" % slot,
			locked.size() == 15 and gear.size() == 16 and Gear.in_slot(slot, true).size() == 5,
			"%d + %d, %d looks" % [locked.size(), gear.size() - locked.size(), Gear.in_slot(slot, true).size()])
	var keys_ok := true
	for id: StringName in Gear.ALL:
		for kind: String in ["mul", "add"]:
			for key: String in Gear.ALL[id].get(kind, {}):
				if not ["max_hp", "max_mana", "damage_taken", "mana_regen", "coins", "speed", "slash_damage", "dash_cooldown",
						"heal_on_kill", "slash_burn_time", "power_slow_time", "xp"].has(key):
					keys_ok = false
					print("      %s uses an effect the game does not read: %s" % [id, key])
	_check("every effect is one the game reads", keys_ok)
	_check("an unlock condition reads as a sentence", Gear.unlock_text(&"iron_helm") == "Reach floor 2"
		and Gear.unlock_text(&"leather_cap") == "Always available" and Gear.unlock_text(&"swift_sandals") == "Win a run in under 15 minutes")


func _unlocking() -> void:
	_reset_records()
	var at_first := Gear.unlocked()
	_check("a new player has the three starting pieces and nothing else", at_first == [&"leather_cap", &"padded_vest", &"worn_shoes"], str(at_first))
	Save.records["best_floor"] = 2
	_check("reaching floor 2 unlocks the Iron Helm", Gear.is_unlocked(&"iron_helm") and not Gear.is_unlocked(&"chainmail"))
	Save.records["best_floor"] = 5
	_check("a higher number unlocks everything below it too", Gear.is_unlocked(&"iron_helm") and Gear.is_unlocked(&"chainmail")
		and Gear.is_unlocked(&"ember_circlet") and Gear.is_unlocked(&"ember_cloak"))
	_check("a fast win needs a win", not Gear.is_unlocked(&"swift_sandals"))
	Save.records["fastest_win"] = 16.0 * 60.0
	_check("and one that is fast enough", not Gear.is_unlocked(&"swift_sandals"))
	Save.records["fastest_win"] = 14.0 * 60.0
	_check("under 15 minutes unlocks the sandals, not the 10 minute look", Gear.is_unlocked(&"swift_sandals") and not Gear.is_unlocked(&"beach_sandals"))
	var everything := _clean_records.duplicate(true)
	for key: String in ["runs", "wins", "best_floor", "best_level", "kills", "bosses", "elites", "coins", "relics", "secrets", "chests", "gear"]:
		everything[key] = 100000
	everything["fastest_win"] = 60.0
	_check("every piece can be unlocked", Gear.unlocked(everything).size() == Gear.ALL.size(),
		"%d of %d" % [Gear.unlocked(everything).size(), Gear.ALL.size()])

	# a run feeds the records, and the records unlock
	_reset_records()
	Run.start_new(1)
	Run.floor_num = 2
	Run.kills = 30
	Run.bosses = 1
	Run.chests = 3
	Run.coins_collected = 120
	Run.add_relic(&"whetstone")
	Run.wear_gear(&"leather_cap")
	Save.record_run(false)
	_check("the end of a run adds what it did to the lifetime records", Save.records["runs"] == 1 and Save.records["kills"] == 30
		and Save.records["bosses"] == 1 and Save.records["chests"] == 3 and Save.records["coins"] == 120
		and Save.records["relics"] == 1 and Save.records["gear"] == 1 and Save.records["best_floor"] == 2)
	var wanted: Array[StringName] = [&"iron_helm", &"bandana", &"miner_cap", &"cloak", &"thief_jacket", &"brawler_wrap"]
	var got := Save.newly_unlocked.duplicate()
	got.sort()
	wanted.sort()
	_check("and names exactly the pieces that run unlocked", got == wanted, str(Save.newly_unlocked))
	Run.start_new(1)
	Save.record_run(false)
	_check("a second run with nothing new names only what two runs unlock", Save.records["runs"] == 2
		and Save.newly_unlocked == [&"party_hat"], str(Save.newly_unlocked))
	var file := ConfigFile.new()
	file.load(Save.records_path)
	_check("the new records are in the records file", int(file.get_value("records", "bosses", 0)) == 1 and int(file.get_value("records", "coins", 0)) == 120)
	Save.records = _clean_records.duplicate(true)
	Save._load_records()
	_check("and come back from it, unlocks included", Save.records["chests"] == 3 and Gear.is_unlocked(&"thief_jacket"))


func _dye(material_of_part: ShaderMaterial) -> float:
	var value: Variant = material_of_part.get_shader_parameter(&"dye")
	return float(value) if value != null else 0.0


func _on_the_hero() -> void:
	_reset_records()
	Run.start_new(1)
	_check("a run starts with nothing on", Run.gear_worn.is_empty() and Run.gear_found == 0)
	var hero: Player = PLAYER.instantiate()
	add_child(hero)
	await _frames(2)
	var base_hp := hero.health.max_hp
	var base_mana := hero.max_mana
	_check("a bare hero has no hat and no dye", hero.sprite.hat.texture == null and _dye(hero.sprite.materials[&"body"]) == 0.0)
	_gained.clear()
	Run.wear_gear(&"padded_vest")
	await _frames(1)
	_check("putting on the vest raises maximum health by 10 and heals that much", is_equal_approx(hero.health.max_hp, base_hp + 10.0)
		and is_equal_approx(hero.health.hp, base_hp + 10.0) and _gained == [&"padded_vest"])
	_check("and dyes the body layer in the vest's colour", _dye(hero.sprite.materials[&"body"]) == 1.0
		and hero.sprite.materials[&"body"].get_shader_parameter(&"dye_color") == Gear.dye(&"padded_vest"))
	hero.health.hp = 50.0
	Run.wear_gear(&"plate_armor")
	await _frames(1)
	_check("a better body piece replaces it: +45 in place of +10, not on top", is_equal_approx(hero.health.max_hp, base_hp + 45.0)
		and Run.worn(&"body") == &"plate_armor" and Run.gear_worn.size() == 1 and is_equal_approx(hero.health.hp, 85.0),
		"%.0f of %.0f" % [hero.health.hp, hero.health.max_hp])
	Run.wear_gear(&"cloak")
	await _frames(1)
	_check("swapping to a piece without health takes the bonus away and never kills", is_equal_approx(hero.health.max_hp, base_hp)
		and hero.health.hp <= hero.health.max_hp and hero.health.hp > 0.0 and is_equal_approx(hero._speed_mod, 1.06))
	Run.wear_gear(&"sage_hat")
	await _frames(1)
	_check("a head piece is the hat on the hero, and the Sage Hat adds 20 mana", hero.sprite.hat.texture == Gear.icon(&"sage_hat")
		and is_equal_approx(hero.max_mana, base_mana + 20.0))
	Run.wear_gear(&"mage_slippers")
	await _frames(1)
	_check("mana from two pieces adds up", is_equal_approx(hero.max_mana, base_mana + 35.0))
	Run.wear_gear(&"iron_helm")
	await _frames(1)
	_check("changing the hat takes its mana away again", is_equal_approx(hero.max_mana, base_mana + 15.0) and hero.mana <= hero.max_mana
		and is_equal_approx(hero.hurtbox.damage_scale, 0.92))
	Run.wear_gear(&"champion_mail")
	Run.wear_gear(&"duelist_boots")
	Run.add_relic(&"whetstone")
	_check("gear from different slots and relics multiply", is_equal_approx(Run.mod(&"slash_damage"), 1.15 * 1.1 * 1.25),
		"%.3f" % Run.mod(&"slash_damage"))
	Run.wear_gear(&"scholar_cap")
	Run.xp = 0
	Run.level = 1
	Run.add_xp(40)
	_check("the Scholar Cap gives 15% more experience", Run.xp == 46, "%d" % Run.xp)
	_check("pieces worn are counted, three are on", Run.gear_found >= 6 and Run.gear_worn.size() == 3)
	hero.sprite.play(&"walk_left")
	var left_x := hero.sprite.hat.position.x
	hero.sprite.play(&"walk_down")
	_check("the hat follows the head in the side views", left_x < 0.0 and hero.sprite.hat.position.x == 0.0)

	Run.start_new(2)
	await _frames(1)
	_check("the next run starts bare again: no gear, no bonus, no hat", Run.gear_worn.is_empty() and is_equal_approx(hero.health.max_hp, base_hp)
		and is_equal_approx(hero.max_mana, base_mana) and hero.sprite.hat.texture == null and Run.mod(&"slash_damage") == 1.0)
	hero.queue_free()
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


func _new_game() -> Node2D:
	Run.next_seed = 12
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	game.player.hurtbox.set_deferred("monitorable", false)      # nothing may kill the tester
	return game


func _in_the_dungeon() -> void:
	_reset_records()
	_gained.clear()
	var game := await _new_game()
	var player: Player = game.player

	# the shop of a new player
	var shop := _room_of_type(game, "shop")
	var offers := _gear_items(shop)
	_check("the shop offers one piece of gear, with its price", offers.size() == 1 and not offers[0].free
		and offers[0].price == Gear.ALL[offers[0].gear_id]["price"] and offers[0].price_label.visible)
	var offer := offers[0]
	var offered := offer.gear_id
	_check("a new player is only offered a starting piece", Gear.ALL[offered]["unlock"][0] == "start", offered)
	var goods_before := _goods(shop)
	Run.coins = 0
	player.global_position = offer.global_position
	await _frames(6)
	_check("too few coins: the gear stays in the shop", is_instance_valid(offer) and Run.gear_worn.is_empty())
	player.global_position = shop.global_position + Vector2(320, 300)
	await _frames(6)
	Run.coins = 100
	player.global_position = offer.global_position
	await _frames(6)
	_check("with the coins it is bought and worn", not is_instance_valid(offer) and Run.gear_worn.values() == [offered]
		and Run.coins == 100 - Gear.ALL[offered]["price"] and _gained == [offered])
	var hud: Control = game.get_node("HUD/Hud")
	_check("the HUD names the piece and what it does", hud.toast.text.contains(Gear.title(offered)) and hud.toast.text.contains(Gear.text(offered)))
	game.pause_menu.pause()
	_check("the pause menu lists what is worn and what it does", game.pause_menu.info_label.text.contains(Gear.title(offered))
		and game.pause_menu.info_label.text.contains(Gear.text(offered)))
	game.pause_menu.resume()

	# the treasure chest
	var treasure := _room_of_type(game, "treasure")
	var chest: TreasureChest = null
	for child in treasure.sorted.get_children():
		if child is TreasureChest:
			chest = child
	chest.gear_chance = 1.0
	chest.hurtbox.take_hit(5.0, chest.global_position + Vector2(0, 20))
	await _frames(4)
	var finds := _gear_items(treasure)
	_check("a treasure chest can hold a piece of gear, free to take, and not the one already found",
		finds.size() == 1 and finds[0].free and not finds[0].price_label.visible and finds[0].gear_id != offered)
	_check("opening it counts as a treasure chest for the records", Run.chests == 1)
	if finds.size() == 1:
		var found := finds[0].gear_id
		Run.coins = 0
		player.global_position = finds[0].global_position
		await _frames(6)
		_check("walking into it puts it on without paying", Run.gear_worn.values().has(found) and Run.coins == 0)
	var small_with_gear := 0
	for cell: Vector2i in game.dungeon.rooms:
		for child in (game.dungeon.rooms[cell] as Room).sorted.get_children():
			if child is TreasureChest and child.coins_max <= 3 and child.gear_chance > 0.0:
				small_with_gear += 1
	_check("the small chests of ordinary rooms hold no gear", small_with_gear == 0)
	_check("nothing is offered twice in one run", Run.gear_seen.size() == 2)
	game.queue_free()
	await _frames(3)

	# the same seed for players who have unlocked different things
	Save.records["best_floor"] = 5
	Save.records["kills"] = 1000
	Save.records["wins"] = 5
	game = await _new_game()
	shop = _room_of_type(game, "shop")
	_check("what is unlocked changes the gear on offer and nothing else in the shop", _gear_items(shop).size() == 1
		and _goods(shop) == goods_before)
	var seen := {}
	for seed_value in 30:
		Run.gear_seen.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		seen[Gear.next_find(rng)] = true
	var only_unlocked := true
	for id: StringName in seen:
		if id == &"" or not Gear.is_unlocked(id) or Gear.is_outfit(id):
			only_unlocked = false
	_check("only unlocked gear is ever offered, never a look, and more than the starting three", only_unlocked and seen.size() > 3,
		"%d different pieces" % seen.size())
	game.queue_free()
	await _frames(3)

	# continue keeps the gear
	_reset_records()
	Save.records["best_floor"] = 3
	game = await _new_game()
	Run.wear_gear(&"chainmail")
	Run.wear_gear(&"leather_cap")
	await _frames(2)
	var max_hp: float = game.player.health.max_hp
	Run.floor_num = 2
	game.start_floor()
	await _frames(3)
	game.queue_free()
	await _frames(3)
	Run.start_new(999)
	Run.continuing = true
	game = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	_check("a continued run wears what it wore, with the same health, counted once", Run.worn(&"body") == &"chainmail"
		and Run.worn(&"head") == &"leather_cap" and is_equal_approx(game.player.health.max_hp, max_hp)
		and game.player.sprite.hat.texture == Gear.icon(&"leather_cap"), "%.0f, was %.0f" % [game.player.health.max_hp, max_hp])
	Run.wear_gear(&"padded_vest")
	await _frames(1)
	_check("and swapping after continuing still takes the old bonus off", is_equal_approx(game.player.health.max_hp, max_hp - 15.0))
	var data := Run.to_data()
	data["gear"] = {"head": "master_crown", "body": "leather_cap", "hands": "crown", "feet": "golden_socks"}
	Run.restore(data)
	_check("a run file cannot hand out locked gear, gear in the wrong slot, or gear that does not exist", Run.gear_worn.is_empty(), str(Run.gear_worn))

	# the result screen
	Save.records["kills"] = 20
	Run.kills = 10
	game._end_run(false)
	await _frames(2)
	_check("the result screen names what the run unlocked", game.result_screen.stats_label.text.contains("Unlocked")
		and game.result_screen.stats_label.text.contains("Red Bandana"), str(Save.newly_unlocked))
	game.queue_free()
	await _frames(3)


func _outfits_and_page() -> void:
	_reset_records()
	Save.set_outfit(&"head", &"party_hat")
	_check("a locked look cannot be chosen", Save.outfit.is_empty())
	Save.records["runs"] = 2
	Save.set_outfit(&"head", &"party_hat")
	Save.set_outfit(&"body", &"party_hat")
	Save.set_outfit(&"head", &"iron_helm")
	_check("an unlocked look can, in its own slot; real gear cannot be a look", Save.outfit == {&"head": &"party_hat"}, str(Save.outfit))
	Run.start_new(1)
	var hero: Player = PLAYER.instantiate()
	add_child(hero)
	await _frames(2)
	_check("the run starts in the chosen look, which changes no number", Run.worn(&"head") == &"party_hat"
		and hero.sprite.hat.texture == Gear.icon(&"party_hat") and Run.gear_found == 0
		and Run.mod(&"slash_damage") == 1.0 and Run.mod(&"speed") == 1.0 and Run.bonus(&"max_hp") == 0.0)
	Run.wear_gear(&"leather_cap")
	_check("real gear found in the run replaces the look", Run.worn(&"head") == &"leather_cap" and Run.gear_found == 1)
	hero.queue_free()
	Save.save_settings()
	Save.outfit.clear()
	Save._load_settings()
	_check("the look is kept in the settings file", Save.outfit == {&"head": &"party_hat"})
	var file := ConfigFile.new()
	file.load(Save.settings_path)
	file.set_value("hero", "outfit", {"head": "halo", "body": "crown", "feet": "golden_socks", "hands": "party_hat"})
	file.save(Save.settings_path)
	Save._load_settings()
	_check("a tampered file cannot choose a locked look, real gear, or a piece that does not exist", Save.outfit.is_empty(), str(Save.outfit))
	file.set_value("hero", "outfit", "everything")
	file.save(Save.settings_path)
	Save._load_settings()
	_check("an outfit entry of the wrong type is ignored", Save.outfit.is_empty())

	# the hero page
	_reset_records()
	Save.records["runs"] = 7
	Save.records["best_floor"] = 2
	var page: HomeScreen = load("res://ui/home.tscn").instantiate()
	add_child(page)
	page.open()
	await _frames(2)
	var head: Button = page._outfit_buttons[&"head"]
	var body: Button = page._outfit_buttons[&"body"]
	_check("the page lists all 48 pieces of gear and counts what is unlocked", page._collection.item_count == 48
		and page._gear_count.text == "Gear 6 of 48   Looks 2 of 15", page._gear_count.text)
	_check("with no look chosen the slots say Nothing", head.text == "Head look: Nothing")
	head.pressed.emit()
	_check("pressing a slot puts on the next unlocked look, on the preview too", Save.outfit_of(&"head") == &"party_hat"
		and head.text == "Head look: Party Hat" and page.preview.hat.texture == Gear.icon(&"party_hat"))
	head.pressed.emit()
	_check("then nothing again, since no other head look is unlocked", Save.outfit_of(&"head") == &"" and page.preview.hat.texture == null)
	body.pressed.emit()
	_check("a body look dyes the preview's body", Save.outfit_of(&"body") == &"hero_tunic" and _dye(page.preview.materials[&"body"]) == 1.0)
	Run.gear_worn = {&"head": &"crown"}
	page.preview.dress()
	_check("the preview shows the chosen look, not what the last run wore", page.preview.hat.texture == null)
	Run.gear_worn.clear()
	var helm_row := page._collection_ids.find(&"iron_helm")
	var crown_row := page._collection_ids.find(&"crown")
	page._show_piece(helm_row)
	_check("selecting an unlocked piece says what it does and how it was unlocked",
		page._detail.text.contains("Take 8% less damage") and page._detail.text.contains("Unlocked: Reach floor 2"), page._detail.text)
	page._show_piece(crown_row)
	_check("selecting a locked piece says what to do for it", page._detail.text.contains("Locked: Win 1 runs"), page._detail.text)
	page.close()
	Save.outfit.clear()
	Save._load_settings()
	_check("leaving the page saves the look", Save.outfit == {&"body": &"hero_tunic"})
	page.queue_free()
	await _frames(2)
