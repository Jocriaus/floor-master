extends Node
## Plays sound effects. Game code calls Sfx.play(&"slash"); sounds that belong
## to an event on the Events bus (a death, a level up) are played from here,
## so the code that causes them does not need to know about sound at all.
##
## A sound is a file audio/sfx/<name>.wav (or .ogg). A missing file is skipped
## silently, so sounds can be added and replaced one at a time.

const FOLDER := "res://audio/sfx/"
const NAMES: Array[StringName] = [
	&"slash", &"power_slash", &"enemy_hit", &"enemy_die", &"player_hurt", &"player_die",
	&"pickup_coin", &"pickup_potion", &"drink", &"level_up", &"door_lock", &"door_unlock",
	&"chest_open", &"buy", &"deny", &"boss_roar", &"boss_slam", &"boss_charge", &"stairs",
	&"ui_move", &"ui_click", &"victory", &"game_over", &"dash", &"prop_break", &"spikes", &"relic", &"throw",
]
const VOICES := 12                 # how many sounds can overlap
const MIN_GAP_MS := 40             # the same sound again sooner than this is dropped
const PITCH_SPREAD := 0.07         # each play is pitched a little up or down, so repeats do not grate

## How often each sound has been played. The automated checks read this.
var play_counts := {}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_ms := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # menu clicks must sound while the game is paused
	for sound in NAMES:
		for extension: String in [".ogg", ".wav"]:
			if ResourceLoader.exists(FOLDER + sound + extension):
				_streams[sound] = load(FOLDER + sound + extension)
				break
	# a small fixed pool of players, reused in turn: nothing is created while playing
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)

	Events.player_hit.connect(func(_damage: float) -> void: play(&"player_hurt"))
	Events.player_died.connect(play.bind(&"player_die"))
	Events.enemy_died.connect(func(_enemy: Enemy) -> void: play(&"enemy_die"))
	Events.levelled_up.connect(func(_level: int) -> void: play(&"level_up"))
	Events.boss_appeared.connect(func(_boss: Enemy) -> void: play(&"boss_roar"))
	Events.stairs_taken.connect(play.bind(&"stairs"))
	Events.room_cleared.connect(_on_room_cleared)
	Events.run_ended.connect(func(won: bool) -> void: play(&"victory" if won else &"game_over"))
	get_tree().node_added.connect(_on_node_added)


func play(sound: StringName, volume_db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(sound, -1000)) < MIN_GAP_MS:
		return
	_last_ms[sound] = now
	play_counts[sound] = int(play_counts.get(sound, 0)) + 1
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 if sound.begins_with("ui_") else randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	player.play()


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func _on_room_cleared(room: Room) -> void:
	if room.data["type"] == "combat" or room.data["type"] == "boss":
		play(&"door_unlock")


## Every button in the game gets its click and focus sounds here, in one place.
func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button:
		button.pressed.connect(play.bind(&"ui_click"))
		button.focus_entered.connect(play.bind(&"ui_move", -6.0))
