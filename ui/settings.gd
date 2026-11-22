class_name SettingsScreen
extends Control
## Fullscreen, volume, and the key and controller bindings. Shown on top of the
## title screen or the pause menu; emits closed when the player leaves it.

signal closed

const WAITING_TEXT := "press..."

var _waiting_action: StringName = &""       # the action being rebound, or empty
var _waiting_device := Save.Device.KEYBOARD
var _buttons := {}                          # [action, device] -> Button

@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var effects_check: CheckButton = %EffectsCheck
@onready var lighting_check: CheckButton = %LightingCheck
@onready var art_check: CheckButton = %ArtCheck
@onready var volume_slider: HSlider = %VolumeSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var grid: GridContainer = %BindingGrid
@onready var hint: Label = %Hint
@onready var reset_button: Button = %ResetButton
@onready var back_button: Button = %BackButton


func _ready() -> void:
	fullscreen_check.button_pressed = Save.fullscreen
	volume_slider.value = Save.master_volume
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	lighting_check.button_pressed = Save.lighting
	lighting_check.toggled.connect(func(on: bool) -> void: Save.lighting = on)
	art_check.button_pressed = Save.art_style == ArtStyle.NEW
	art_check.toggled.connect(func(on: bool) -> void: Save.set_art_style(ArtStyle.NEW if on else ArtStyle.CLASSIC))
	effects_check.button_pressed = Save.screen_shake
	effects_check.toggled.connect(func(on: bool) -> void:
		Save.screen_shake = on
		Save.hit_pause = on)
	music_slider.value = Save.music_volume
	sfx_slider.value = Save.sfx_volume
	volume_slider.value_changed.connect(_on_volume_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	reset_button.pressed.connect(_on_reset_pressed)
	back_button.pressed.connect(close)
	Events.bindings_changed.connect(_refresh)
	for action in Save.REMAPPABLE:
		var name_label := Label.new()
		name_label.text = Save.ACTION_NAMES[action]
		grid.add_child(name_label)
		for device: Save.Device in [Save.Device.KEYBOARD, Save.Device.CONTROLLER]:
			var button := Button.new()
			button.custom_minimum_size = Vector2(92, 0)
			button.pressed.connect(_start_waiting.bind(action, device))
			grid.add_child(button)
			_buttons[[action, device]] = button
	_refresh()


func open() -> void:
	show()
	back_button.grab_focus()


func close() -> void:
	_waiting_action = &""
	Save.save_settings()
	hide()
	closed.emit()


func _refresh() -> void:
	for key: Array in _buttons:
		var waiting: bool = key[0] == _waiting_action and key[1] == _waiting_device
		(_buttons[key] as Button).text = WAITING_TEXT if waiting else Save.binding_text(key[0], key[1])
	hint.text = "Press the new input. Esc cancels." if _waiting_action != &"" \
		else "Pick a control to change it."


func _start_waiting(action: StringName, device: Save.Device) -> void:
	_waiting_action = action
	_waiting_device = device
	_refresh()


## While waiting for a new binding, the next fitting input is taken here,
## before buttons or the game can react to it.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _waiting_action == &"":
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close()
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()       # nothing else may react while we listen
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		_waiting_action = &""
		_refresh()
		return
	var captured := _capture(event)
	if captured == null:
		return
	_swap_if_taken(captured)
	var action := _waiting_action
	_waiting_action = &""
	Save.set_binding(action, captured)          # emits bindings_changed, which refreshes


## A clean copy of the input if it fits the device being rebound, else null.
func _capture(event: InputEvent) -> InputEvent:
	if _waiting_device == Save.Device.KEYBOARD:
		if event is InputEventKey and event.pressed and not event.echo:
			var key := InputEventKey.new()
			key.physical_keycode = event.physical_keycode
			return key
		if event is InputEventMouseButton and event.pressed:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = event.button_index
			return mouse
	else:
		if event is InputEventJoypadButton and event.pressed:
			var button := InputEventJoypadButton.new()
			button.button_index = event.button_index
			return button
		if event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
			var motion := InputEventJoypadMotion.new()
			motion.axis = event.axis
			motion.axis_value = signf(event.axis_value)
			return motion
	return null


## If another action already uses this input, it loses it. Should that leave
## the other action with nothing on this device, it gets the input this action
## is giving up: the two swap, and no action is ever left without a binding.
func _swap_if_taken(new_event: InputEvent) -> void:
	var giving_up := Save.binding(_waiting_action, _waiting_device)
	var new_text := Save.event_text(new_event)
	for other in Save.REMAPPABLE:
		if other == _waiting_action:
			continue
		for event in InputMap.action_get_events(other):
			if Save.device_of(event) == _waiting_device and Save.event_text(event) == new_text:
				InputMap.action_erase_event(other, event)
		if Save.binding(other, _waiting_device) == null and giving_up:
			Save.set_binding(other, giving_up)


func _on_fullscreen_toggled(on: bool) -> void:
	Save.fullscreen = on
	Save.apply_display_and_sound()


func _on_volume_changed(value: float) -> void:
	Save.master_volume = value
	Save.apply_display_and_sound()


func _on_music_changed(value: float) -> void:
	Save.music_volume = value
	Save.apply_display_and_sound()


func _on_sfx_changed(value: float) -> void:
	Save.sfx_volume = value
	Save.apply_display_and_sound()
	Sfx.play(&"pickup_coin")                    # a sample, so the player hears the new level


func _on_reset_pressed() -> void:
	_waiting_action = &""
	Save.reset_bindings()
