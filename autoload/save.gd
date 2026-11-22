extends Node
## Everything that outlives a run: settings, key and controller bindings, and
## records. Two small text files in the user folder (user://).

enum Device { KEYBOARD, CONTROLLER }

## The automated checks run headless; they get their own files so they never
## touch the player's real settings and records.
static var settings_path := "user://settings.cfg"
static var records_path := "user://records.cfg"
static var run_path := "user://run.cfg"
static var history_path := "user://history.cfg"
## How many finished runs the history keeps. The oldest are dropped.
const HISTORY_LENGTH := 100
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
## Which art is shown: ArtStyle.NEW (the redrawn pictures, the default) or
## ArtStyle.CLASSIC (the pictures the game was built with).
var art_style := ArtStyle.NEW
## The player's hero: a name, and an index into LOOKS.
var hero_name := ""
var hero_look := 0
## The look chosen on the hero page: slot -> an unlocked outfit (a piece of
## Gear.ALL with no effect), worn from the start of every run.
var outfit := {}
## Every finished run, newest first: its score, seed and numbers
## (see add_to_history for the fields).
var history: Array[Dictionary] = []
## The pieces the last finished run unlocked. The result screen names them.
var newly_unlocked: Array[StringName] = []
var master_volume := 1.0
var music_volume := 0.7
var sfx_volume := 1.0
## Which kind of device the player touched last. The HUD shows hints for it.
var last_device := Device.KEYBOARD
var records := {"runs": 0, "wins": 0, "best_floor": 0, "best_level": 0, "kills": 0, "fastest_win": 0.0, "best_score": 0,
	"bosses": 0, "elites": 0, "coins": 0, "relics": 0, "secrets": 0, "chests": 0, "gear": 0,
	"daily_date": "", "daily_floor": 0, "daily_won": false, "daily_time": 0.0}

var _defaults := {}                # action -> the events from project.godot


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		settings_path = "user://check_settings.cfg"
		records_path = "user://check_records.cfg"
		run_path = "user://check_run.cfg"
		history_path = "user://check_history.cfg"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path))    # the checks start with no history
		clear_run()                         # no check may find a run an earlier check left behind
	for action in REMAPPABLE:
		_defaults[action] = InputMap.action_get_events(action)
	_load_settings()
	_load_records()
	_load_history()
	if DisplayServer.get_name() == "headless":
		art_style = ArtStyle.CLASSIC        # the checks were written against the classic art; art_check tests both
		outfit.clear()                      # the checks start bare, whatever an earlier check left in the file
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


# ---------------------------------------------------------------- outfit

## Chooses the look of a slot: an unlocked outfit, or an empty name for none.
func set_outfit(slot: StringName, id: StringName) -> void:
	if id == &"":
		outfit.erase(slot)
	elif Gear.ALL.has(id) and Gear.is_outfit(id) and Gear.ALL[id]["slot"] == slot and Gear.is_unlocked(id):
		outfit[slot] = id


func outfit_of(slot: StringName) -> StringName:
	return outfit.get(slot, &"")


func set_art_style(style: int) -> void:
	art_style = ArtStyle.NEW if style == ArtStyle.NEW else ArtStyle.CLASSIC
	Events.art_style_changed.emit()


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
	file.set_value("display", "art_style", art_style)
	file.set_value("hero", "name", hero_name)
	file.set_value("hero", "look", hero_look)
	var outfit_names := {}
	for slot: StringName in outfit:
		outfit_names[String(slot)] = String(outfit[slot])
	file.set_value("hero", "outfit", outfit_names)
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
	var style: Variant = file.get_value("display", "art_style", ArtStyle.NEW)
	art_style = ArtStyle.CLASSIC if (style is int and style == ArtStyle.CLASSIC) else ArtStyle.NEW
	hero_name = str(file.get_value("hero", "name", "")).left(14)
	hero_look = clampi(int(file.get_value("hero", "look", 0)), 0, LOOKS.size() - 1)
	_load_outfit(file.get_value("hero", "outfit", {}))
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


## Only outfits the table knows, in their own slot, and unlocked by the
## records, are taken from the file.
func _load_outfit(stored: Variant) -> void:
	outfit.clear()
	if not stored is Dictionary:
		return
	for key: Variant in stored:
		set_outfit(StringName(str(key)), StringName(str(stored[key])))


# ---------------------------------------------------------------- records

## Adds a finished run to the records. Returns true if it set a new best floor.
func record_run(won: bool) -> bool:
	var best := Run.floor_num > int(records["best_floor"])
	var unlocked_before := Gear.unlocked()
	records["best_score"] = maxi(int(records["best_score"]), Run.score(won))
	# A run is normally recorded once. A run that beat the Demon King and went
	# on is recorded twice: at the victory, and when the endless floors end it.
	# The second time only what was gained since is added, and the history
	# entry is replaced, so the run counts as one run and one win.
	var first := Run.banked.is_empty()
	var counters := {"kills": Run.kills, "bosses": Run.bosses, "elites": Run.elites, "coins": Run.coins_collected,
		"relics": Run.relics.size(), "secrets": Run.secrets, "chests": Run.chests, "gear": Run.gear_found}
	for key: String in counters:
		records[key] += maxi(int(counters[key]) - int(Run.banked.get(key, 0)), 0)
	Run.banked = counters
	records["best_floor"] = maxi(records["best_floor"], Run.floor_num)
	records["best_level"] = maxi(records["best_level"], Run.level)
	if first:
		records["runs"] += 1
		if won:
			records["wins"] += 1
			if records["fastest_win"] <= 0.0 or Run.time < records["fastest_win"]:
				records["fastest_win"] = Run.time
		if Run.daily:
			_record_daily(won)
	add_to_history(won, not first)
	# gear is unlocked by the records, so what this run unlocked is whatever
	# the records allow now and did not before
	newly_unlocked.clear()
	for id in Gear.unlocked():
		if not unlocked_before.has(id):
			newly_unlocked.append(id)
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


# ---------------------------------------------------------------- run history

## Writes the run that just ended at the top of the history and saves the file.
## With `replace` the newest entry is this same run, recorded at its victory:
## it is overwritten, keeping its date.
func add_to_history(won: bool, replace := false) -> void:
	var relic_names: Array[String] = []
	for id in Run.relics:
		relic_names.append(String(id))
	var gear_names: Array[String] = []
	for slot in Gear.SLOTS:
		if Run.worn(slot) != &"":
			gear_names.append(String(Run.worn(slot)))
	var date := Time.get_datetime_string_from_system(false, true).left(16)        # 2026-11-22 14:05, local time
	if replace and not history.is_empty():
		date = history[0]["date"]
		history.pop_front()
	history.push_front({
		"date": date, "endless": Run.endless,
		"seed": Run.run_seed, "daily": Run.daily, "won": won, "score": Run.score(won),
		"floor": Run.floor_num, "level": Run.level, "time": Run.time,
		"kills": Run.kills, "elites": Run.elites, "bosses": Run.bosses,
		"coins": Run.coins_collected, "secrets": Run.secrets,
		"weapon": String(Run.weapon), "gear": gear_names, "relics": relic_names,
	})
	if history.size() > HISTORY_LENGTH:
		history.resize(HISTORY_LENGTH)
	var file := ConfigFile.new()
	file.set_value("history", "runs", history)
	file.save(history_path)


## Reads the history file. An entry is kept only if it is a dictionary, and
## every field is brought to the type the screens expect, so a hand-edited or
## older file can leave a run out but cannot break the history screen.
func _load_history() -> void:
	history.clear()
	var file := ConfigFile.new()
	if file.load(history_path) != OK:
		return
	var stored: Variant = file.get_value("history", "runs", [])
	if not stored is Array:
		return
	for entry: Variant in stored:
		if not entry is Dictionary or history.size() >= HISTORY_LENGTH:
			continue
		history.append({
			"date": str(entry.get("date", "")).left(16),
			"seed": _as_int(entry.get("seed")), "daily": _as_bool(entry.get("daily")), "won": _as_bool(entry.get("won")),
			"score": maxi(_as_int(entry.get("score")), 0),
			"endless": _as_bool(entry.get("endless")),
			"floor": clampi(_as_int(entry.get("floor")), 1, 9999), "level": maxi(_as_int(entry.get("level")), 1),
			"time": maxf(_as_float(entry.get("time")), 0.0),
			"kills": maxi(_as_int(entry.get("kills")), 0), "elites": maxi(_as_int(entry.get("elites")), 0),
			"bosses": maxi(_as_int(entry.get("bosses")), 0), "coins": maxi(_as_int(entry.get("coins")), 0),
			"secrets": maxi(_as_int(entry.get("secrets")), 0),
			"weapon": str(entry.get("weapon", "")), "gear": _as_names(entry.get("gear")), "relics": _as_names(entry.get("relics")),
		})


static func _as_bool(value: Variant) -> bool:
	return value is bool and value


static func _as_int(value: Variant) -> int:
	return int(value) if value is int or value is float else 0


static func _as_float(value: Variant) -> float:
	return float(value) if value is int or value is float else 0.0


static func _as_names(value: Variant) -> Array[String]:
	var names: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			names.append(str(entry).left(40))
	return names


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
