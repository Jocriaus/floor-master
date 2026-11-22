extends CanvasLayer
## Shown when a run ends, by death or by victory: what happened, the numbers,
## and what to do next.

const TITLE := "res://ui/title.tscn"
const GAME := "res://game.tscn"
const WON_COLOR := Color(0.95, 0.78, 0.3)
const LOST_COLOR := Color(0.9, 0.33, 0.29)

@onready var heading: Label = %Heading
@onready var stats_label: Label = %StatsLabel
@onready var new_run_button: Button = %NewRunButton
@onready var same_seed_button: Button = %SameSeedButton
@onready var title_button: Button = %TitleButton


func _ready() -> void:
	hide()
	new_run_button.pressed.connect(func() -> void:
		Run.daily = false
		_start(-1))
	same_seed_button.pressed.connect(func() -> void: _start(Run.run_seed))
	title_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE))


func open(won: bool, new_best: bool) -> void:
	var who := Save.hero_name if Save.hero_name != "" else "You"
	if won:
		heading.text = "Victory!" if Save.hero_name == "" else "%s wins!" % who
	else:
		heading.text = "%s fell on floor %d" % [who, Run.floor_num]
	heading.add_theme_color_override("font_color", WON_COLOR if won else LOST_COLOR)
	var lines := PackedStringArray([
		"Floor reached   %d of %d%s" % [Run.floor_num, Run.FINAL_FLOOR, "   (new best)" if new_best else ""],
		"Level   %d" % Run.level,
		"Enemies beaten   %d" % Run.kills,
		"Coins   %d" % Run.coins,
		"Time   %s" % Save.time_text(Run.time),
		"Seed   %d%s" % [Run.run_seed, "   (daily run)" if Run.daily else ""],
	])
	if Run.daily:
		lines.append("Best daily today   %s" % Save.daily_text())
	if not Save.newly_unlocked.is_empty():
		var names := PackedStringArray()
		for id in Save.newly_unlocked:
			names.append(Gear.title(id))
		lines.append("")
		lines.append("Unlocked   %s" % ", ".join(names))
	stats_label.text = "\n".join(lines)
	show()
	new_run_button.grab_focus()


func _start(seed_value: int) -> void:
	Run.next_seed = seed_value
	get_tree().change_scene_to_file(GAME)
