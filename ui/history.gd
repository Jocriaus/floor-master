class_name HistoryScreen
extends Control
## The run history: every finished run, newest first, with its score, seed and
## numbers. Opened from the title screen. "Play this seed" asks the title
## screen to start that dungeon again.
##
## The whole screen is built in code: a dimmed backdrop, a panel, a list on
## the left and the details of the selected run on the right.

signal closed
signal seed_chosen(seed_value: int)

var _list := ItemList.new()
var _detail := Label.new()
var _summary := Label.new()
var _play_button := Button.new()
var _back_button := Button.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)

	var title := Label.new()
	title.text = "Run history"
	title.add_theme_font_size_override("font_size", 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_summary.modulate = Color(0.95, 0.78, 0.3)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	rows.add_child(columns)
	_list.custom_minimum_size = Vector2(290, 190)
	_list.item_selected.connect(_show_run)
	columns.add_child(_list)
	_detail.custom_minimum_size = Vector2(230, 190)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_constant_override("line_spacing", 4)
	columns.add_child(_detail)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 6)
	rows.add_child(buttons)
	_play_button.text = "Play this seed"
	_play_button.pressed.connect(_on_play_pressed)
	buttons.add_child(_play_button)
	_back_button.text = "Back"
	_back_button.pressed.connect(close)
	buttons.add_child(_back_button)


func open() -> void:
	_list.clear()
	for run: Dictionary in Save.history:
		_list.add_item(row_text(run))
		if run["won"]:
			_list.set_item_custom_fg_color(_list.item_count - 1, Color(0.95, 0.78, 0.3))
	_summary.text = "%d runs kept    Best score %d" % [Save.history.size(), int(Save.records["best_score"])]
	_play_button.disabled = Save.history.is_empty()
	if Save.history.is_empty():
		_detail.text = "No finished runs yet. Every run you finish, won or lost, is written here."
		_back_button.grab_focus()
	else:
		_list.select(0)
		_show_run(0)
		_list.grab_focus()
	show()


func close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## One line of the list: when, how it ended, the score.
static func row_text(run: Dictionary) -> String:
	return "%s   %s floor %d   %d" % [str(run["date"]).left(10), "Won" if run["won"] else "Fell", run["floor"], run["score"]]


func _show_run(row: int) -> void:
	var run: Dictionary = Save.history[row]
	var lines := PackedStringArray([
		"%s%s" % [run["date"], "   (daily run)" if run["daily"] else ""],
		"Won, then fell on floor %d (endless)" % run["floor"] if run["endless"] else
			"%s on floor %d of %d" % ["Won" if run["won"] else "Fell", run["floor"], Run.FINAL_FLOOR],
		"Score   %d" % run["score"],
		"Seed   %d" % run["seed"],
		"Time   %s      Level   %d" % [Save.time_text(run["time"]), run["level"]],
		"Enemies   %d   Elites   %d   Bosses   %d" % [run["kills"], run["elites"], run["bosses"]],
		"Coins   %d      Secrets   %d" % [run["coins"], run["secrets"]],
		"Weapon   %s" % (Weapons.title(StringName(run["weapon"])) if Weapons.ALL.has(StringName(run["weapon"])) else "-"),
		"Gear   %s" % _names(run["gear"], Gear.ALL),
		"Relics   %s" % _names(run["relics"], Relics.ALL),
	])
	_detail.text = "\n".join(lines)


## The titles of the pieces or relics a run ended with; names the tables no
## longer know are left out.
func _names(ids: Array, table: Dictionary) -> String:
	var names := PackedStringArray()
	for id: Variant in ids:
		if table.has(StringName(str(id))):
			names.append(table[StringName(str(id))]["title"])
	return ", ".join(names) if not names.is_empty() else "-"


func _on_play_pressed() -> void:
	var picked := _list.get_selected_items()
	if picked.is_empty():
		return
	seed_chosen.emit(int(Save.history[picked[0]]["seed"]))
