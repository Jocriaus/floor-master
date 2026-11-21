class_name HomeScreen
extends Control
## The player's own page: what their hero looks like and is called, and what
## they have achieved. Opened from the title screen; emits closed on leaving.

signal closed

const FLASH_SHADER := preload("res://actors/hit_flash.gdshader")

var _look_buttons: Array[Button] = []
var _material := ShaderMaterial.new()

@onready var preview: AnimatedSprite2D = %Preview
@onready var name_edit: LineEdit = %NameEdit
@onready var look_grid: GridContainer = %LookGrid
@onready var records_label: Label = %RecordsLabel
@onready var back_button: Button = %BackButton


func _ready() -> void:
	_material.shader = FLASH_SHADER
	preview.material = _material
	preview.play(&"walk_down")
	for i in Save.LOOKS.size():
		var button := Button.new()
		button.text = Save.LOOKS[i]["title"]
		button.toggle_mode = true
		button.pressed.connect(_choose_look.bind(i))
		look_grid.add_child(button)
		_look_buttons.append(button)
	back_button.pressed.connect(close)
	name_edit.text_submitted.connect(func(_text: String) -> void: back_button.grab_focus())


func open() -> void:
	name_edit.text = Save.hero_name
	records_label.text = _records_text()
	_show_look()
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
	var look: Dictionary = Save.look()
	_material.set_shader_parameter(&"hue_shift", look["hue"])
	_material.set_shader_parameter(&"saturation", look["saturation"])
	for i in _look_buttons.size():
		_look_buttons[i].set_pressed_no_signal(i == Save.hero_look)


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
