class_name HomeScreen
extends Control
## The player's own page: what their hero looks like and is called, and what
## they have achieved. Opened from the title screen; emits closed on leaving.

signal closed


var _look_buttons: Array[Button] = []
var _gear_buttons := {}                # slot -> the button that changes what is worn there
var _gear_texts := {}                  # slot -> the label saying what the worn piece does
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


## One row per slot: a button that steps through the owned pieces of that slot
## (and "Nothing"), and under it what the worn piece does.
func _build_gear_rows() -> void:
	for slot in Gear.SLOTS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.expand_icon = false
		button.pressed.connect(_next_piece.bind(slot))
		gear_box.add_child(button)
		var effect := Label.new()
		effect.modulate = Color(0.7, 0.72, 0.8)
		gear_box.add_child(effect)
		_gear_buttons[slot] = button
		_gear_texts[slot] = effect
	_gear_count = Label.new()
	_gear_count.custom_minimum_size = Vector2(150, 0)
	_gear_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gear_count.modulate = Color(0.95, 0.78, 0.3)
	gear_box.add_child(_gear_count)


func _next_piece(slot: StringName) -> void:
	var choices: Array[StringName] = [&""]
	for id in Gear.in_slot(slot):
		if Save.gear_owned.has(id):
			choices.append(id)
	Save.wear(slot, choices[(choices.find(Save.worn(slot)) + 1) % choices.size()])
	_show_gear()


func _show_gear() -> void:
	for slot in Gear.SLOTS:
		var id := Save.worn(slot)
		var button: Button = _gear_buttons[slot]
		button.text = "%s: %s" % [Gear.SLOT_TITLES[slot], Gear.title(id) if id != &"" else "Nothing"]
		button.icon = Gear.icon(id) if id != &"" else null
		(_gear_texts[slot] as Label).text = Gear.text(id) if id != &"" else "-"
	_gear_count.text = "Owned %d of %d. Sold in shops, hidden in treasure chests." % [Save.gear_owned.size(), Gear.ALL.size()]


func _records_text() -> String:
	var r: Dictionary = Save.records
	var lines := PackedStringArray([
		"Runs   %d" % r["runs"],
		"Wins   %d" % r["wins"],
		"Best floor   %d" % r["best_floor"],
		"Best level   %d" % r["best_level"],
		"Enemies beaten   %d" % r["kills"],
		"Fastest win   %s" % (Save.time_text(r["fastest_win"]) if r["fastest_win"] > 0.0 else "-"),
		"Today's daily   %s" % Save.daily_text(),
	])
	return "\n".join(lines)
