extends Node
## Saves a picture of the history screen with a few made-up runs in it.
## SHOT_OUT is the file to write. Nothing here touches the player's files.

func _ready() -> void:
	Save.settings_path = "user://shot_settings.cfg"
	Save.run_path = "user://shot_run.cfg"
	Save.history_path = "user://shot_history.cfg"
	Save.records_path = "user://shot_records.cfg"
	Save.clear_run()
	Save.history.clear()
	var runs := [[4411, 3, 4, 31, false, 412.0], [90210, 7, 6, 74, false, 1130.0], [12, 2, 2, 12, false, 150.0],
		[777, 12, 9, 151, false, 2260.0], [31337, 50, 21, 640, true, 6900.0]]
	for run: Array in runs:
		Run.start_new(run[0])
		Run.floor_num = run[1]
		Run.level = run[2]
		Run.kills = run[3]
		Run.bosses = run[1] - (0 if run[4] else 1)
		Run.elites = run[3] / 9
		Run.coins_collected = run[3] * 3
		Run.time = run[5]
		Run.wear_gear(&"leather_cap")
		Run.wear_gear(&"cloak")
		Run.add_relic(&"whetstone")
		Run.add_relic(&"swift_boots")
		Run.set_weapon(&"spear")
		Save.record_run(run[4])
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	for i in 10:
		await get_tree().process_frame
	title.history_button.pressed.emit()
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
