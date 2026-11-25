extends Node
## Seis loops PCM con repetición por muestras y transición suave entre familias.
const MUSIC_DB := -15.0
const MUSIC_PAUSED_DB := -30.0
const SETTINGS_PATH := "user://dino_audio.cfg"
const THEMES := ["01_pradera", "02_desierto", "03_agua", "04_hielo", "05_volcan", "06_fantasia"]
const WORLD_THEMES := [0, 1, 2, 3, 0, 4, 2, 1, 5, 1, 4, 5, 5, 3, 5, 5, 5]
signal volume_changed(percent: int, muted: bool)
var _music: AudioStreamPlayer
var _previous: AudioStreamPlayer
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next_player := 0
var _theme := -1
var _fade: Tween
var volume_percent := 70
var muted := false
var _settings_path := SETTINGS_PATH

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with("-test"):
			_settings_path = "user://dino_audio_test.cfg"
	_load_audio_settings()
	_apply_master_volume()
	_music = AudioStreamPlayer.new()
	_previous = AudioStreamPlayer.new()
	add_child(_music)
	add_child(_previous)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		_players.append(player)
		player.finished.connect(func() -> void:
			if player.get_meta("event", "") == "mission" and GameManager.state == GameManager.State.MISSION_COMPLETE and bool(GameManager.last_result.get("new_unlock", false)):
				play_sfx("unlock"))
	for event in ["coin", "coin_purple", "coin_gold", "jump", "boost", "crash", "success", "world", "start"]:
		_streams[event] = load("res://assets/audio/%s.wav" % event)
	_streams["mission"] = load("res://assets/audio/jingle_mision.wav")
	_streams["unlock"] = load("res://assets/audio/jingle_desbloqueo.wav")
	_streams["failure"] = load("res://assets/audio/jingle_fracaso.wav")
	GameManager.sfx_requested.connect(play_sfx)
	GameManager.mission_started.connect(func(_m: int) -> void: _select_world(GameManager.world))
	GameManager.world_changed.connect(_select_world)
	GameManager.state_changed.connect(_on_state_changed)
	_select_world(GameManager.world)

func adjust_volume(delta: int) -> void:
	set_volume(volume_percent + delta)

func set_volume(value: int) -> void:
	volume_percent = clampi(value, 0, 100)
	if volume_percent > 0:
		muted = false
	_apply_master_volume()
	_save_audio_settings()
	volume_changed.emit(volume_percent, muted)

func toggle_mute() -> void:
	muted = not muted
	_apply_master_volume()
	_save_audio_settings()
	volume_changed.emit(volume_percent, muted)

func volume_text() -> String:
	return "SILENCIO" if muted else "%d%%" % volume_percent

func _apply_master_volume() -> void:
	AudioServer.set_bus_mute(0, muted or volume_percent == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(volume_percent) / 100.0, 0.001)))

func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_settings_path) == OK:
		volume_percent = clampi(int(cfg.get_value("audio", "volume", 70)), 0, 100)
		muted = bool(cfg.get_value("audio", "muted", false))

func _save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume_percent)
	cfg.set_value("audio", "muted", muted)
	cfg.save(_settings_path)

func _select_world(world: int) -> void:
	var selected: int = WORLD_THEMES[clampi(world - 1, 0, 16)]
	if selected == _theme: return
	_theme = selected
	if _fade: _fade.kill()
	_previous.stop()
	var swap := _previous
	_previous = _music
	_music = swap
	var stream := load("res://assets/audio/music_%s.wav" % THEMES[selected]) as AudioStreamWAV
	if stream == null: return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size() / 2
	_music.stream = stream
	_music.volume_db = -60.0
	_music.play()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(_music, "volume_db", MUSIC_PAUSED_DB if GameManager.state == GameManager.State.PAUSED else MUSIC_DB, 0.6)
	_fade.tween_property(_previous, "volume_db", -60.0, 0.6)
	_fade.chain().tween_callback(_previous.stop)

func play_sfx(event: String) -> void:
	if not _streams.has(event): return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stop()
	player.set_meta("event", event)
	player.stream = _streams[event]
	player.stream_paused = false
	player.pitch_scale = 1.0
	player.play()

func _on_state_changed(state: int) -> void:
	var paused := state == GameManager.State.PAUSED
	if _fade: _fade.kill()
	_previous.stop()
	_music.volume_db = MUSIC_PAUSED_DB if paused else MUSIC_DB
	for player in _players:
		player.stream_paused = paused and player.playing
	if state == GameManager.State.MENU:
		for player in _players: player.stop()
		_select_world(GameManager.world)
