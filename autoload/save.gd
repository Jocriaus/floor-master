extends Node
## Everything that outlives a run: settings, key and controller bindings, and
## records. Two small text files in the user folder (user://).

enum Device { KEYBOARD, CONTROLLER }

## The automated checks run headless; they get their own files so they never
## touch the player's real settings and records.
static var settings_path := "user://settings.cfg"
static var records_path := "user://records.cfg"
static var run_path := "user://run.cfg"
## The actions the player may rebind, in the order the settings screen lists them.
const REMAPPABLE: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"slash", &"power_slash", &"dash", &"use_health_potion", &"use_mana_potion", &"pause",
]
const ACTION_NAMES := {
	&"move_up": "Move up", &"move_down": "Move down", &"move_left": "Move left", &"move_right": "Move right",
	&"slash": "Slash", &"power_slash": "Power slash", &"dash": "Dash",
	&"use_health_potion": "Health potion", &"use_mana_potion": "Mana potion", &"pause": "Pause",
}
const JOY_BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
const JOY_AXIS_NAMES := {
	JOY_AXIS_LEFT_X: ["L-stick left", "L-stick right"], JOY_AXIS_LEFT_Y: ["L-stick up", "L-stick down"],
	JOY_AXIS_RIGHT_X: ["R-stick left", "R-stick right"], JOY_AXIS_RIGHT_Y: ["R-stick up", "R-stick down"],
	JOY_AXIS_TRIGGER_LEFT: ["LT", "LT"], JOY_AXIS_TRIGGER_RIGHT: ["RT", "RT"],
}
const MOUSE_NAMES := {MOUSE_BUTTON_LEFT: "Mouse left", MOUSE_BUTTON_RIGHT: "Mouse right", MOUSE_BUTTON_MIDDLE: "Mouse middle"}

## The colour schemes of the hero screen. hue is a turn of the colour wheel
## (0 to 1); saturation below 1 washes the colours out.
const LOOKS: Array[Dictionary] = [
	{"title": "Classic", "hue": 0.0, "saturation": 1.0},
	{"title": "Moss", "hue": 0.22, "saturation": 1.0},
	{"title": "Frost", "hue": 0.5, "saturation": 1.0},
	{"title": "Violet", "hue": 0.7, "saturation": 1.0},
	{"title": "Rose", "hue": 0.9, "saturation": 1.0},
	{"title": "Ghost", "hue": 0.0, "saturation": 0.15},
]

var fullscreen := false
## Camera shake, and the split-second pause when a blow lands.
var screen_shake := true
var hit_pause := true
## The torchlight darkness in the dungeon. Some players see better without it.
var lighting := true
## The player's hero: a name, and an index into LOOKS.
var hero_name := ""
var hero_look := 0
## The gear the player owns for good (keys of Gear.ALL, in the order it was
## found) and the piece worn in each slot (slot -> key).
var gear_owned: Array[StringName] = []
var gear_worn := {}
var master_volume := 1.0
var music_volume := 0.7
var sfx_volume := 1.0
## Which kind of device the player touched last. The HUD shows hints for it.
var last_device := Device.KEYBOARD
var records := {"runs": 0, "wins": 0, "best_floor": 0, "best_level": 0, "kills": 0, "fastest_win": 0.0,
	"daily_date": "", "daily_floor": 0, "daily_won": false, "daily_time": 0.0}

var _defaults := {}                # action -> the events from project.godot


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		settings_path = "user://check_settings.cfg"
		records_path = "user://check_records.cfg"
		run_path = "user://check_run.cfg"
		clear_run()                         # no check may find a run an earlier check left behind
	for action in REMAPPABLE:
		_defaults[action] = InputMap.action_get_events(action)
	_load_settings()
	_load_records()
	if DisplayServer.get_name() == "headless":
		gear_owned.clear()                  # the checks start bare, whatever an earlier check left in the file
		gear_worn.clear()
		hit_pause = false                   # the checks count frames; they switch it on when they test it
	apply_display_and_sound()


func _input(event: InputEvent) -> void:
	var device := last_device
	if event is InputEventKey or event is InputEventMouseButton:
		device = Device.KEYBOARD
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		device = Device.CONTROLLER
	if device != last_device:
		last_device = device
		Events.bindings_changed.emit()


# ---------------------------------------------------------------- bindings

static func device_of(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return Device.KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return Device.CONTROLLER
	return -1


## The first event of an action that belongs to the given device, or null.
func binding(action: StringName, device: Device) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if device_of(event) == device:
			return event
	return null


## Replaces every event of that device on the action with the new one.
## An action can have one keyboard/mouse input and one controller input.
func set_binding(action: StringName, event: InputEvent) -> void:
	var device := device_of(event)
	for old in InputMap.action_get_events(action):
		if device_of(old) == device:
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, event)
	Events.bindings_changed.emit()


func reset_bindings() -> void:
	for action in REMAPPABLE:
		InputMap.action_erase_events(action)
		for event: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, event)
	Events.bindings_changed.emit()


## A short name for what is bound, such as "Q", "Mouse left" or "LB".
func binding_text(action: StringName, device: Device) -> String:
	return event_text(binding(action, device))


static func event_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get(event.button_index, "Mouse %d" % event.button_index)
	if event is InputEventJoypadButton:
		return JOY_BUTTON_NAMES.get(event.button_index, "Button %d" % event.button_index)
	if event is InputEventJoypadMotion:
		var names: Array = JOY_AXIS_NAMES.get(event.axis, ["Axis %d -" % event.axis, "Axis %d +" % event.axis])
		return names[0] if event.axis_value < 0.0 else names[1]
	return "-"


## Events are stored as small dictionaries, not as objects, so the file stays
## readable and nothing but plain data is ever loaded from it.
static func event_to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"type": "key", "code": event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button": event.button_index}
	if event is InputEventJoypadButton:
		return {"type": "joy_button", "button": event.button_index}
	if event is InputEventJoypadMotion:
		return {"type": "joy_axis", "axis": event.axis, "value": signf(event.axis_value)}
	return {}


static func event_from_data(data: Dictionary) -> InputEvent:
	match data.get("type", ""):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(data.get("code", 0)) as Key
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(data.get("button", 1)) as MouseButton
			return mouse
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = int(data.get("button", 0)) as JoyButton
			return button
		"joy_axis":
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(data.get("axis", 0)) as JoyAxis
			motion.axis_value = float(data.get("value", 1.0))
			return motion
	return null


# ---------------------------------------------------------------- the run in progress

## Writes the run as it stands. The game calls this when a floor begins, so
## Continue brings the player back to the start of the floor they had reached.
func save_run(player: Player) -> void:
	var file := ConfigFile.new()
	var data := Run.to_data()
	for key: String in data:
		file.set_value("run", key, data[key])
	file.set_value("hero", "hp", player.health.hp)
	file.set_value("hero", "max_hp", player.health.max_hp)
	file.set_value("hero", "mana", player.mana)
	file.set_value("hero", "max_mana", player.max_mana)
	file.save(run_path)


func has_run() -> bool:
	return not load_run().is_empty()


## The saved run as {"run": ..., "hero": ...}, or an empty dictionary when
## there is none or the file is not usable.
func load_run() -> Dictionary:
	var file := ConfigFile.new()
	if file.load(run_path) != OK or not file.has_section_key("run", "seed") or not file.has_section_key("hero", "max_hp"):
		return {}
	var result := {"run": {}, "hero": {}}
	for section: String in result:
		for key in file.get_section_keys(section):
			result[section][key] = file.get_value(section, key)
	for key: String in ["hp", "max_hp", "mana", "max_mana"]:
		var value: Variant = result["hero"].get(key)
		if not (value is float or value is int) or float(value) < 0.0:
			return {}
	if float(result["hero"]["hp"]) <= 0.0 or float(result["hero"]["max_hp"]) <= 0.0:
		return {}
	return result


## Called when a run ends, won or lost: a finished run cannot be continued.
func clear_run() -> void:
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run_path))


# ---------------------------------------------------------------- gear

## Adds a piece to what the player owns, puts it on if that slot is empty, and
## writes the file at once: gear must survive even a run that is never finished.
## Returns false for a piece already owned.
func own_gear(id: StringName) -> bool:
	if not Gear.ALL.has(id) or gear_owned.has(id):
		return false
	gear_owned.append(id)
	var slot: StringName = Gear.ALL[id]["slot"]
	if not gear_worn.has(slot):
		gear_worn[slot] = id
	save_settings()
	Events.gear_gained.emit(id)
	Events.gear_changed.emit()
	return true


## Puts an owned piece on, or with an empty name leaves the slot bare.
func wear(slot: StringName, id: StringName) -> void:
	if id == &"":
		gear_worn.erase(slot)
	elif gear_owned.has(id) and Gear.ALL[id]["slot"] == slot:
		gear_worn[slot] = id
	Events.gear_changed.emit()


## The piece worn in a slot, or an empty name.
func worn(slot: StringName) -> StringName:
	return gear_worn.get(slot, &"")


func look() -> Dictionary:
	return LOOKS[clampi(hero_look, 0, LOOKS.size() - 1)]


## Today's best daily run in words, for the menus.
func daily_text() -> String:
	if records["daily_date"] != Time.get_date_string_from_system(true):
		return "not played"
	if records["daily_won"]:
		return "won in %s" % time_text(records["daily_time"])
	return "floor %d" % records["daily_floor"]


# ---------------------------------------------------------------- settings

func apply_display_and_sound() -> void:
	_set_bus(&"Master", master_volume)
	_set_bus(&"Music", music_volume)
	_set_bus(&"SFX", sfx_volume)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


## Sliders give 0 to 1; buses want decibels. 0 mutes the bus outright.
func _set_bus(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume <= 0.0)


func save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "screen_shake", screen_shake)
	file.set_value("display", "hit_pause", hit_pause)
	file.set_value("display", "lighting", lighting)
	file.set_value("hero", "name", hero_name)
	file.set_value("hero", "look", hero_look)
	var owned_names: Array[String] = []
	for id in gear_owned:
		owned_names.append(String(id))
	file.set_value("gear", "owned", owned_names)
	var worn_names := {}
	for slot: StringName in gear_worn:
		worn_names[String(slot)] = String(gear_worn[slot])
	file.set_value("gear", "worn", worn_names)
	file.set_value("sound", "master_volume", master_volume)
	file.set_value("sound", "music_volume", music_volume)
	file.set_value("sound", "sfx_volume", sfx_volume)
	for action in REMAPPABLE:
		var events := []
		for event in InputMap.action_get_events(action):
			events.append(event_to_data(event))
		file.set_value("bindings", action, events)
	file.save(settings_path)


func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return
	fullscreen = bool(file.get_value("display", "fullscreen", false))
	screen_shake = bool(file.get_value("display", "screen_shake", true))
	hit_pause = bool(file.get_value("display", "hit_pause", true))
	lighting = bool(file.get_value("display", "lighting", true))
	hero_name = str(file.get_value("hero", "name", "")).left(14)
	hero_look = clampi(int(file.get_value("hero", "look", 0)), 0, LOOKS.size() - 1)
	_load_gear(file)
	master_volume = clampf(float(file.get_value("sound", "master_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(file.get_value("sound", "music_volume", 0.7)), 0.0, 1.0)
	sfx_volume = clampf(float(file.get_value("sound", "sfx_volume", 1.0)), 0.0, 1.0)
	for action in REMAPPABLE:
		if not file.has_section_key("bindings", action):
			continue                        # an action added after this file was written
		var stored: Variant = file.get_value("bindings", action)
		if not stored is Array:
			continue
		var events: Array[InputEvent] = []
		for data: Variant in stored:
			if data is Dictionary:
				var event := event_from_data(data)
				if event:
					events.append(event)
		if events.is_empty():
			continue                        # a broken entry keeps the default
		InputMap.action_erase_events(action)
		for event in events:
			InputMap.action_add_event(action, event)


## Only names the gear table knows are taken from the file, and only owned
## pieces can be worn, so an edited or outdated file cannot break a run.
func _load_gear(file: ConfigFile) -> void:
	gear_owned.clear()
	gear_worn.clear()
	var owned: Variant = file.get_value("gear", "owned", [])
	if owned is Array:
		for entry: Variant in owned:
			var id := StringName(str(entry))
			if Gear.ALL.has(id) and not gear_owned.has(id):
				gear_owned.append(id)
	var worn_names: Variant = file.get_value("gear", "worn", {})
	if worn_names is Dictionary:
		for key: Variant in worn_names:
			var slot := StringName(str(key))
			var id := StringName(str(worn_names[key]))
			if Gear.SLOTS.has(slot) and gear_owned.has(id) and Gear.ALL[id]["slot"] == slot:
				gear_worn[slot] = id


# ---------------------------------------------------------------- records

## Adds a finished run to the records. Returns true if it set a new best floor.
func record_run(won: bool) -> bool:
	var best := Run.floor_num > int(records["best_floor"])
	records["runs"] += 1
	records["kills"] += Run.kills
	records["best_floor"] = maxi(records["best_floor"], Run.floor_num)
	records["best_level"] = maxi(records["best_level"], Run.level)
	if won:
		records["wins"] += 1
		if records["fastest_win"] <= 0.0 or Run.time < records["fastest_win"]:
			records["fastest_win"] = Run.time
	if Run.daily:
		_record_daily(won)
	var file := ConfigFile.new()
	for key: String in records:
		file.set_value("records", key, records[key])
	file.save(records_path)
	return best


## Keeps the best attempt at today's daily dungeon: a win beats any loss, a
## faster win beats a slower one, and among losses the deeper floor counts.
func _record_daily(won: bool) -> void:
	var today := Time.get_date_string_from_system(true)
	if records["daily_date"] != today:
		records["daily_date"] = today
		records["daily_floor"] = 0
		records["daily_won"] = false
		records["daily_time"] = 0.0
	var better := false
	if won:
		better = not records["daily_won"] or Run.time < records["daily_time"]
	else:
		better = not records["daily_won"] and Run.floor_num > int(records["daily_floor"])
	if better:
		records["daily_floor"] = Run.floor_num
		records["daily_won"] = won
		records["daily_time"] = Run.time


func _load_records() -> void:
	var file := ConfigFile.new()
	if file.load(records_path) != OK:
		return
	for key: String in records:
		var value: Variant = file.get_value("records", key, records[key])
		if typeof(value) == typeof(records[key]):
			records[key] = value


static func time_text(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
