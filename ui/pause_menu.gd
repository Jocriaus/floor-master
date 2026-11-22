extends CanvasLayer
## The pause menu. This node keeps running while the rest of the game is
## paused (its process mode is Always), which is how it can un-pause it.

const TITLE := "res://ui/title.tscn"

## Set to false while something else owns the screen (floor change, result screen).
var allowed := true

@onready var menu: Control = %Menu
@onready var info_label: Label = %InfoLabel
@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %SettingsButton
@onready var title_button: Button = %TitleButton
@onready var settings: SettingsScreen = $Settings


func _ready() -> void:
	hide()
	settings.hide()
	resume_button.pressed.connect(resume)
	settings_button.pressed.connect(_on_settings_pressed)
	title_button.pressed.connect(_on_title_pressed)
	settings.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") or settings.visible:
		return
	get_viewport().set_input_as_handled()
	if get_tree().paused:
		resume()
	elif allowed:
		pause()


func pause() -> void:
	get_tree().paused = true
	info_label.text = "Floor %d    Seed %d    Time %s" % [Run.floor_num, Run.run_seed, Save.time_text(Run.time)]
	info_label.text += "\nMana attack  %s: %s" % [Spells.title(Run.spell), Spells.text(Run.spell)]
	for slot in Gear.SLOTS:
		var worn := Run.worn(slot)
		if worn != &"":
			info_label.text += "\n%s  %s: %s" % [Gear.SLOT_TITLES[slot], Gear.title(worn), Gear.text(worn)]
	for id in Run.relics:
		info_label.text += "\n%s: %s" % [Relics.title(id), Relics.text(id)]
	menu.show()
	show()
	resume_button.grab_focus()


func resume() -> void:
	hide()
	get_tree().paused = false


func _on_settings_pressed() -> void:
	menu.hide()
	settings.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()


func _on_title_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)
