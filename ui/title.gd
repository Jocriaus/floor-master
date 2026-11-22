extends Control
## The first screen: start a run (optionally with a chosen seed), settings, quit.

const GAME := "res://game.tscn"
const LOGO := preload("res://ui/logo.gdshader")
const FOG := preload("res://ui/fog.gdshader")

@onready var menu: Control = %Menu
@onready var logo: Label = $Menu/Name

var fog: ColorRect
@onready var seed_edit: LineEdit = %SeedEdit
@onready var continue_button: Button = %ContinueButton
@onready var new_run_button: Button = %NewRunButton
@onready var daily_button: Button = %DailyButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var records_label: Label = %RecordsLabel
@onready var settings: SettingsScreen = $Settings
@onready var hero_button: Button = %HeroButton
@onready var home: HomeScreen = $Home
@onready var history_button: Button = %HistoryButton

var history := HistoryScreen.new()


func _ready() -> void:
	get_tree().paused = false                   # in case we arrived from the pause menu
	_dress_up()
	new_run_button.pressed.connect(_on_new_run_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	var saved := Save.load_run()
	continue_button.visible = not saved.is_empty()
	if continue_button.visible:
		var run: Dictionary = saved["run"]
		continue_button.text = "Continue  (floor %d, level %d)" % [int(run.get("floor", 1)), int(run.get("level", 1))]
		continue_button.tooltip_text = "Back to the start of the floor you reached"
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
	add_child(history)
	history.hide()
	history_button.pressed.connect(func() -> void:
		menu.hide()
		history.open())
	history.closed.connect(func() -> void:
		menu.show()
		history_button.grab_focus())
	history.seed_chosen.connect(func(seed_value: int) -> void:
		seed_edit.text = str(seed_value)
		_on_new_run_pressed())
	records_label.text = _records_text()
	%VersionLabel.text = "v" + str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	Music.play(&"title")
	(continue_button if continue_button.visible else new_run_button).grab_focus()


## The two shaders of this screen: fog over the moving dungeon behind the menu
## (ui/title_backdrop.gd), and gold on the logo.
func _dress_up() -> void:
	fog = ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fog_material := ShaderMaterial.new()
	fog_material.shader = FOG
	fog.material = fog_material
	add_child(fog)
	move_child(fog, $Background.get_index() + 1)        # over the background, under the menu

	var gold := ShaderMaterial.new()
	gold.shader = LOGO
	logo.material = gold
	# the gradient needs to know where the letters are on the screen; that is
	# only known once the menu has been laid out, one frame from now
	await get_tree().process_frame
	var area := logo.get_global_rect()
	var screen_height := get_viewport_rect().size.y
	gold.set_shader_parameter(&"top_y", (area.position.y + area.size.y * 0.2) / screen_height)
	gold.set_shader_parameter(&"bottom_y", (area.position.y + area.size.y * 0.85) / screen_height)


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
	Run.continuing = false
	Run.daily = true
	get_tree().change_scene_to_file(GAME)


func _on_continue_pressed() -> void:
	Run.continuing = true
	get_tree().change_scene_to_file(GAME)


func _on_new_run_pressed() -> void:
	Run.next_seed = seed_from_text(seed_edit.text)
	Run.continuing = false
	Run.daily = false
	get_tree().change_scene_to_file(GAME)


func _on_settings_pressed() -> void:
	menu.hide()
	settings.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()
