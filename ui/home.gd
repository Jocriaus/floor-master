class_name HomeScreen
extends Control
## The player's own page: what their hero looks like and is called, and what
## they have achieved. Opened from the title screen; emits closed on leaving.

signal closed


var _look_buttons: Array[Button] = []
var _outfit_buttons := {}              # slot -> the button that changes the look of that slot
var _collection: ItemList              # every piece of gear, locked or not
var _collection_ids: Array[StringName] = []
var _detail: Label                     # what the selected piece does, and how it is unlocked
var _gear_count: Label

@onready var preview: HeroSprite = %Preview
@onready var name_edit: LineEdit = %NameEdit
@onready var look_grid: GridContainer = %LookGrid
@onready var records_label: Label = %RecordsLabel
@onready var gear_box: VBoxContainer = %GearBox
@onready var back_button: Button = %BackButton


func _ready() -> void:
	preview.play(&"walk_down")
	for i in Save.LOOKS.size():
		var button := Button.new()
		button.text = Save.LOOKS[i]["title"]
		button.toggle_mode = true
		button.pressed.connect(_choose_look.bind(i))
		look_grid.add_child(button)
		_look_buttons.append(button)
	preview.show_outfit = true
	_build_gear_rows()
	back_button.pressed.connect(close)
	name_edit.text_submitted.connect(func(_text: String) -> void: back_button.grab_focus())


func open() -> void:
	name_edit.text = Save.hero_name
	records_label.text = _records_text()
	_show_look()
	_show_gear()
	show()
	back_button.grab_focus()


func close() -> void:
	Save.hero_name = name_edit.text.strip_edges()
	Save.save_settings()
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _choose_look(index: int) -> void:
	Save.hero_look = index
	_show_look()


## Recolours the preview the same way the game recolours the player.
func _show_look() -> void:
	preview.dress()
	for i in _look_buttons.size():
		_look_buttons[i].set_pressed_no_signal(i == Save.hero_look)


## The gear column: a look per slot, then the collection.
##
## A look is an outfit: a piece with no effect, worn from the start of a run.
## Its button steps through the unlocked outfits of that slot and "Nothing".
## The collection lists every piece of real gear; selecting one shows what it
## does and what unlocks it.
func _build_gear_rows() -> void:
	for slot in Gear.SLOTS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_next_outfit.bind(slot))
		gear_box.add_child(button)
		_outfit_buttons[slot] = button
	_gear_count = Label.new()
	_gear_count.modulate = Color(0.95, 0.78, 0.3)
	gear_box.add_child(_gear_count)
	_collection = ItemList.new()
	_collection.custom_minimum_size = Vector2(190, 84)
	_collection.fixed_icon_size = Vector2i(12, 12)
	_collection.item_selected.connect(_show_piece)
	gear_box.add_child(_collection)
	_detail = Label.new()
	_detail.custom_minimum_size = Vector2(190, 30)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.modulate = Color(0.7, 0.72, 0.8)
	gear_box.add_child(_detail)


func _next_outfit(slot: StringName) -> void:
	var choices: Array[StringName] = [&""]
	for id in Gear.in_slot(slot, true):
		if Gear.is_unlocked(id):
			choices.append(id)
	Save.set_outfit(slot, choices[(choices.find(Save.outfit_of(slot)) + 1) % choices.size()])
	_show_gear()


func _show_gear() -> void:
	var outfits_unlocked := 0
	var outfits := 0
	for slot in Gear.SLOTS:
		var id := Save.outfit_of(slot)
		var button: Button = _outfit_buttons[slot]
		button.text = "%s look: %s" % [Gear.SLOT_TITLES[slot], Gear.title(id) if id != &"" else "Nothing"]
		button.icon = Gear.icon(id) if id != &"" else null
		for outfit_id in Gear.in_slot(slot, true):
			outfits += 1
			if Gear.is_unlocked(outfit_id):
				outfits_unlocked += 1
	preview.dress()
	_collection.clear()
	_collection_ids.clear()
	var unlocked := 0
	for slot in Gear.SLOTS:
		for id in Gear.in_slot(slot):
			var open := Gear.is_unlocked(id)
			if open:
				unlocked += 1
			var row := _collection.add_item(Gear.title(id), Gear.icon(id))
			if not open:
				_collection.set_item_custom_fg_color(row, Color(0.45, 0.46, 0.52))
				_collection.set_item_icon_modulate(row, Color(0.2, 0.2, 0.25))
			_collection_ids.append(id)
	_gear_count.text = "Gear %d of %d   Looks %d of %d" % [unlocked, _collection_ids.size(), outfits_unlocked, outfits]
	_detail.text = "Gear is found in chests and shops during a run. Select a piece."


func _show_piece(row: int) -> void:
	var id := _collection_ids[row]
	var state := "Unlocked" if Gear.is_unlocked(id) else "Locked"
	_detail.text = "%s: %s\n%s: %s" % [Gear.SLOT_TITLES[Gear.ALL[id]["slot"]], Gear.text(id), state, Gear.unlock_text(id)]


func _records_text() -> String:
	var r: Dictionary = Save.records
	var lines := PackedStringArray([
		"Runs   %d" % r["runs"],
		"Wins   %d" % r["wins"],
		"Best score   %d" % r["best_score"],
		"Best floor   %d" % r["best_floor"],
		"Best level   %d" % r["best_level"],
		"Enemies beaten   %d" % r["kills"],
		"Fastest win   %s" % (Save.time_text(r["fastest_win"]) if r["fastest_win"] > 0.0 else "-"),
		"Today's daily   %s" % Save.daily_text(),
	])
	return "\n".join(lines)
