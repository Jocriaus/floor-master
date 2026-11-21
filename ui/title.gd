extends Control
## The first screen: start a run (optionally with a chosen seed), settings, quit.

const GAME := "res://game.tscn"

@onready var menu: Control = %Menu
@onready var seed_edit: LineEdit = %SeedEdit
@onready var new_run_button: Button = %NewRunButton
@onready var daily_button: Button = %DailyButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var records_label: Label = %RecordsLabel
@onready var settings: SettingsScreen = $Settings
@onready var hero_button: Button = %HeroButton
@onready var home: HomeScreen = $Home


func _ready() -> void:
	get_tree().paused = false                   # in case we arrived from the pause menu
	new_run_button.pressed.connect(_on_new_run_pressed)
	seed_edit.text_submitted.connect(func(_text: String) -> void: _on_new_run_pressed())
	daily_button.pressed.connect(_on_daily_pressed)
	daily_button.tooltip_text = "The same dungeon for everyone today"
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(get_tree().quit)
	settings.closed.connect(_on_settings_closed)
	settings.hide()
	hero_button.pressed.connect(func() -> void:
		menu.hide()
		home.open())
	home.closed.connect(func() -> void:
		menu.show()
		records_label.text = _records_text()
		hero_button.grab_focus())
	home.hide()
	records_label.text = _records_text()
	Music.play(&"title")
	new_run_button.grab_focus()


## A typed seed may be a number or any text; text is turned into a number,
## so friends can share a word as well as digits.
static func seed_from_text(text: String) -> int:
	var trimmed := text.strip_edges()
	if trimmed == "":
		return -1
	if trimmed.is_valid_int():
		return absi(trimmed.to_int())
	return absi(hash(trimmed))


func _records_text() -> String:
	var r: Dictionary = Save.records
	var who := Save.hero_name if Save.hero_name != "" else "Hero"
	if r["runs"] == 0:
		return "%s has no runs yet. Good luck." % who
	var text := "Runs %d    Wins %d    Best floor %d    Kills %d" % [r["runs"], r["wins"], r["best_floor"], r["kills"]]
	if r["fastest_win"] > 0.0:
		text += "    Fastest win %s" % Save.time_text(r["fastest_win"])
	text += "\nToday's daily: %s" % Save.daily_text()
	return text


func _on_daily_pressed() -> void:
	Run.next_seed = Run.daily_seed()
	Run.daily = true
	get_tree().change_scene_to_file(GAME)


func _on_new_run_pressed() -> void:
	Run.next_seed = seed_from_text(seed_edit.text)
	Run.daily = false
	get_tree().change_scene_to_file(GAME)


func _on_settings_pressed() -> void:
	menu.hide()
	settings.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()
