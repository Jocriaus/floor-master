extends Node
## Plays one looping music track at a time and cross-fades between tracks.
## It follows the game by listening to the Events bus: a floor starts the
## dungeon theme, a boss brings the boss theme, the end of a run is silence.
##
## A track is a file audio/music/<name>.ogg or .wav. Missing files are skipped.

const FOLDER := "res://audio/music/"
const TRACKS: Array[StringName] = [&"title", &"dungeon", &"boss"]
const FADE_TIME := 0.8
const SILENT_DB := -60.0

## The track that is playing or fading in; empty when silent.
var current: StringName = &""

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _active := 0                   # which of the two players holds the current track
var _fades: Array[Tween] = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # music keeps playing in the pause menu
	for track in TRACKS:
		for extension: String in [".ogg", ".wav"]:
			if ResourceLoader.exists(FOLDER + track + extension):
				_streams[track] = _looping(load(FOLDER + track + extension))
				break
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	Events.floor_started.connect(func(_floor_num: int, _layout: Dictionary) -> void: play(&"dungeon"))
	Events.boss_appeared.connect(func(_boss: Enemy) -> void: play(&"boss"))
	Events.room_cleared.connect(_on_room_cleared)
	Events.run_ended.connect(func(_won: bool) -> void: stop())


func play(track: StringName) -> void:
	if track == current:
		return
	current = track
	_fade(_active, SILENT_DB, true)
	if not _streams.has(track):
		return
	_active = 1 - _active
	var player := _players[_active]
	player.stream = _streams[track]
	player.play()
	_fade(_active, 0.0, false)


func stop() -> void:
	current = &""
	_fade(_active, SILENT_DB, true)


func has_track(track: StringName) -> bool:
	return _streams.has(track)


func _fade(index: int, to_db: float, stop_after: bool) -> void:
	if _fades[index]:
		_fades[index].kill()
	var player := _players[index]
	if not player.playing:
		return
	var tween := create_tween()
	tween.tween_property(player, "volume_db", to_db, FADE_TIME)
	if stop_after:
		tween.tween_callback(player.stop)
	_fades[index] = tween


## Music files loop whatever their import settings say.
func _looping(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	return stream


func _on_room_cleared(room: Room) -> void:
	if room.data["type"] == "boss":
		play(&"dungeon")
