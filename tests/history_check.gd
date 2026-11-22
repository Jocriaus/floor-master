extends Node
## Automated check of the score and the run history: what a run scores, what
## is written when it ends, the file, the history screen, playing a seed again.
## Run: godot --headless --fixed-fps 60 --path . res://tests/history_check.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("  " + detail if detail else ""))
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Save.history_path = "user://check_history_own.cfg"
	Save.records_path = "user://check_history_records.cfg"
	Save.run_path = "user://check_history_run.cfg"
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Save.history.clear()
	Save.records["best_score"] = 0
	_score()
	await _a_run_is_written()
	_the_file()
	await _the_screen()
	for path: String in [Save.history_path, Save.records_path, Save.run_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("\n%d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _score() -> void:
	Run.start_new(5)
	_check("a run that has done nothing scores nothing", Run.score(false) == 0)
	Run.floor_num = 3
	Run.level = 4
	Run.kills = 20
	Run.elites = 2
	Run.bosses = 2
	Run.secrets = 1
	Run.coins_collected = 55
	Run.time = 600.0
	var lost := 2 * 1000 + 3 * 100 + 20 * 10 + 2 * 50 + 2 * 300 + 200 + 55
	_check("floors, levels, enemies, elites, bosses, secrets and coins add up", Run.score(false) == lost, "%d" % Run.score(false))
	_check("a win adds its bonus and two points for every second under two hours",
		Run.score(true) == lost + 3000 + 1000 + 6600 * 2, "%d" % Run.score(true))
	Run.time = 8000.0
	_check("a slow win gets the bonus but no time points, never fewer", Run.score(true) == lost + 4000)
	Run.floor_num = 4
	_check("going deeper always scores more", Run.score(false) == lost + 1000)


func _a_run_is_written() -> void:
	Run.next_seed = 777
	Run.continuing = false
	var game: Node2D = load("res://game.tscn").instantiate()
	add_child(game)
	await _frames(5)
	_check("nothing is in the history while a run is going on", Save.history.is_empty())
	Run.floor_num = 2
	Run.level = 3
	Run.kills = 14
	Run.elites = 1
	Run.bosses = 1
	Run.coins_collected = 40
	Run.time = 215.0
	Run.add_relic(&"whetstone")
	Run.set_weapon(&"spear")
	Run.wear_gear(&"leather_cap")
	var expected := Run.score(false)
	game._end_run(false)
	await _frames(2)
	_check("the end of a run writes one entry", Save.history.size() == 1)
	var run: Dictionary = Save.history[0]
	_check("with the seed, the score and how it ended", run["seed"] == 777 and run["score"] == expected and run["won"] == false
		and run["daily"] == false, str(run))
	_check("with the stats of the run", run["floor"] == 2 and run["level"] == 3 and run["kills"] == 14 and run["elites"] == 1
		and run["bosses"] == 1 and run["coins"] == 40 and is_equal_approx(run["time"], 215.0))
	_check("with the weapon, the gear and the relics it ended with", run["weapon"] == "spear" and run["gear"] == ["leather_cap"]
		and run["relics"] == ["whetstone"])
	_check("and when it happened", str(run["date"]).length() == 16 and str(run["date"])[4] == "-" and str(run["date"])[13] == ":", run["date"])
	_check("the result screen shows the score, as the best yet", game.result_screen.stats_label.text.contains("Score   %d   (best yet)" % expected),
		game.result_screen.stats_label.text.split("\n")[0])
	_check("the best score is a record", Save.records["best_score"] == expected)
	game._end_run(false)
	_check("a run is written once, however often it ends", Save.history.size() == 1)
	game.queue_free()
	await _frames(3)

	# a second, better run goes on top; a worse one does not lower the best
	Run.start_new(888)
	Run.daily = true
	Run.floor_num = 5
	Run.time = 500.0
	Save.record_run(true)
	_check("a newer run is first in the list", Save.history.size() == 2 and Save.history[0]["seed"] == 888 and Save.history[1]["seed"] == 777
		and Save.history[0]["won"] == true and Save.history[0]["daily"] == true)
	var best: int = Save.records["best_score"]
	Run.start_new(999)
	Save.record_run(false)
	_check("a worse run is kept in the history and leaves the best score alone", Save.history.size() == 3 and Save.records["best_score"] == best
		and best == Save.history[1]["score"])
	Run.daily = false


func _the_file() -> void:
	var kept := Save.history.duplicate(true)
	Save.history.clear()
	Save._load_history()
	_check("the history comes back from its file exactly", Save.history == kept and kept.size() == 3)
	for i in 120:
		Run.start_new(i)
		Save.add_to_history(false)
	_check("only the newest %d runs are kept" % Save.HISTORY_LENGTH, Save.history.size() == Save.HISTORY_LENGTH and Save.history[0]["seed"] == 119)
	Save.history.clear()
	Save._load_history()
	_check("and no more than that are read back", Save.history.size() == Save.HISTORY_LENGTH)

	var file := ConfigFile.new()
	file.set_value("history", "runs", [
		{"date": "2026-01-02 03:04", "seed": 42, "won": true, "score": 1234, "floor": 5, "level": 6, "time": 99.5,
			"kills": 3, "elites": 0, "bosses": 5, "coins": 10, "secrets": 0, "daily": false,
			"weapon": "sword", "gear": ["crown"], "relics": ["whetstone"]},
		"not a run", 17,
		{"seed": "abc", "won": "yes", "score": -50, "floor": 99, "level": "high", "time": "long", "gear": "all", "relics": [1, 2]},
		{},
	])
	file.save(Save.history_path)
	Save._load_history()
	_check("entries that are not runs are left out", Save.history.size() == 3, "%d kept" % Save.history.size())
	_check("a good entry is read as written", Save.history[0]["seed"] == 42 and Save.history[0]["score"] == 1234 and Save.history[0]["won"]
		and Save.history[0]["gear"] == ["crown"])
	var odd: Dictionary = Save.history[1]
	_check("odd values are brought to what the screen expects", odd["seed"] == 0 and odd["won"] == false and odd["score"] == 0
		and odd["floor"] == 99 and odd["level"] == 1 and odd["time"] == 0.0 and odd["gear"].is_empty()
		and odd["relics"] == ["1", "2"], str(odd))
	file.set_value("history", "runs", "everything")
	file.save(Save.history_path)
	Save._load_history()
	_check("a history of the wrong type is no history", Save.history.is_empty())
	var garbage := FileAccess.open(Save.history_path, FileAccess.WRITE)
	garbage.store_string("[[[ not a config file")
	garbage.close()
	Save._load_history()
	_check("a file that cannot be read is no history", Save.history.is_empty())


func _the_screen() -> void:
	Save.history.clear()
	var title: Control = load("res://ui/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	title.history_button.pressed.emit()
	await _frames(2)
	var screen: HistoryScreen = title.history
	_check("the title menu opens the history, which says so when it is empty", screen.visible and not title.menu.visible
		and screen._list.item_count == 0 and screen._play_button.disabled and screen._detail.text.contains("No finished runs"))
	screen.close()
	_check("closing it brings the menu back", not screen.visible and title.menu.visible)

	Run.start_new(4242)
	Run.floor_num = 3
	Run.kills = 12
	Run.wear_gear(&"leather_cap")
	Run.add_relic(&"iron_heart")
	Save.record_run(false)
	Run.start_new(5151)
	Run.floor_num = 5
	Save.record_run(true)
	Save.history[1]["gear"].append("golden_socks")      # a piece a later version no longer has
	title.history_button.pressed.emit()
	await _frames(2)
	_check("it lists the runs, newest first, the newest selected", screen._list.item_count == 2 and screen._list.is_selected(0)
		and screen._list.get_item_text(0).contains("Won floor 5") and screen._list.get_item_text(1).contains("Fell floor 3"),
		screen._list.get_item_text(0))
	_check("each line carries the date and the score", screen._list.get_item_text(0).begins_with(str(Save.history[0]["date"]).left(10))
		and screen._list.get_item_text(0).ends_with(str(Save.history[0]["score"])))
	_check("the details show the seed and the score of the selected run", screen._detail.text.contains("Seed   5151")
		and screen._detail.text.contains("Score   %d" % Save.history[0]["score"]))
	screen._list.select(1)
	screen._show_run(1)
	_check("selecting another run shows its stats, gear and relics", screen._detail.text.contains("Seed   4242")
		and screen._detail.text.contains("Enemies   12") and screen._detail.text.contains("Gear   Leather Cap")
		and screen._detail.text.contains("Relics   Iron Heart") and not screen._detail.text.contains("golden"), screen._detail.text.replace("\n", " | "))
	_check("the summary counts the runs and names the best score", screen._summary.text.contains("2 runs kept")
		and screen._summary.text.contains("Best score %d" % Save.records["best_score"]))
	var chosen: Array[int] = []
	screen.seed_chosen.connect(func(seed_value: int) -> void: chosen.append(seed_value))
	# the title would change scene on this signal; the check only wants to know what was asked for
	for connection in screen.seed_chosen.get_connections():
		if connection["callable"].get_object() == title:
			screen.seed_chosen.disconnect(connection["callable"])
	screen._on_play_pressed()
	_check("Play this seed asks for the selected run's seed", chosen == [4242])
	_check("a seed from the history is one the seed box accepts unchanged", title.seed_from_text(str(4242)) == 4242)
	title.queue_free()
	await _frames(2)
