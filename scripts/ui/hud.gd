extends UIScreen
## HUD compacto de la carrera. Los cambios de juego se comunican mediante color,
## iconos y barras; no se muestran textos descriptivos sobre la acción.

@onready var _score_label: Label = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _coins_label: Label = %CoinsLabel
@onready var _world_label: Label = %WorldLabel
@onready var _world_timer: Label = %WorldTimerLabel
@onready var _world_bar: ProgressBar = %WorldBar
@onready var _flight_panel: Control = %FlightPanel
@onready var _flight_label: Label = %FlightLabel
@onready var _flight_bar: ProgressBar = %FlightBar
@onready var _immunity_panel: Control = %ImmunityPanel
@onready var _immunity_label: Label = %ImmunityLabel
@onready var _immunity_bar: ProgressBar = %ImmunityBar
@onready var _size_panel: Control = %SizePanel
@onready var _size_label: Label = %SizeLabel
@onready var _size_bar: ProgressBar = %SizeBar
@onready var _bills_label: Label = %BillsLabel
@onready var _sound_button: Button = %SoundButton
@onready var _pause_button: Button = %PauseButton
@onready var _status_label: Label = %StatusLabel
@onready var _banner: Label = %WorldBanner
@onready var _notice: Label = %Notice

var _banner_tween: Tween
var _immunity_tween: Tween
var _last_size := 1.0
var _touch := DisplayServer.is_touchscreen_available()


func _ready() -> void:
	super()
	# V20: no se muestran textos superpuestos en el centro de la pantalla.
	_status_label.visible = false
	_banner.visible = false
	_notice.visible = false
	_flight_panel.visible = false
	_immunity_panel.visible = false
	_size_panel.visible = false
	GameManager.score_changed.connect(func(value: int) -> void: _score_label.text = str(value))
	GameManager.highscore_changed.connect(func(_v: int) -> void: _refresh_best())
	GameManager.scores_changed.connect(_refresh_best)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.world_changed.connect(_on_world_changed)
	GameManager.invincibility_changed.connect(_set_immunity_visible)
	GameManager.flight_changed.connect(func(active: bool) -> void: _flight_panel.visible = active)
	GameManager.countdown_tick.connect(func(n: int) -> void: _show_banner(str(n) if n > 0 else "¡YA!"))
	GameManager.pickup_collected.connect(func(_type: int) -> void: _refresh_bills())
	_sound_button.pressed.connect(GameManager.toggle_audio)
	_pause_button.pressed.connect(GameManager.pause)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	GameManager.audio_changed.connect(_refresh_sound_button)
	_on_world_changed(GameManager.world)
	_refresh_best()
	_refresh_sound_button(GameManager.audio_enabled)


func _process(_delta: float) -> void:
	var gm := GameManager
	if gm.is_invincible:
		_immunity_bar.value = gm.invincibility_left / maxf(gm.invincibility_total, 0.001)
		_immunity_label.text = "INMUNE %d s" % ceili(gm.invincibility_left)
		# Aviso claro durante los últimos cinco segundos.
		if gm.invincibility_left <= 5.0 and (_immunity_tween == null or not _immunity_tween.is_running()):
			_immunity_panel.modulate.a = 0.8
		elif _immunity_tween == null or not _immunity_tween.is_running():
			_immunity_panel.modulate.a = 1.0
	if gm.is_flying:
		_flight_bar.value = gm.flight_left / maxf(gm.flight_total, 0.001)
		var fire_hint := "FUEGO" if _touch else "ESPACIO: FUEGO"
		_flight_label.text = ("VUELO LIBRE · " if _touch else "FLECHAS · ") + fire_hint if GameConfig.is_flight_world(gm.world) else "%d s · %s" % [ceili(gm.flight_left), fire_hint]
		if GameConfig.is_flight_world(gm.world):
			_flight_bar.value = 1.0
	var growing := gm.size_target > _last_size + 0.001
	var arrow := "↑" if growing else "↓"
	_size_label.text = "TAMAÑO %s %.2f×" % [arrow, gm.size_multiplier]
	_size_bar.value = gm.size_multiplier - 1.0
	_size_panel.visible = gm.size_multiplier > GameConfig.SIZE_MIN + 0.001 or gm.size_target > GameConfig.SIZE_MIN + 0.001
	_last_size = gm.size_multiplier
	if gm.world >= GameConfig.WORLD_COUNT:
		_world_timer.text = "ULTIMO MUNDO"
		_world_bar.value = 1.0
	else:
		var left := gm.world_time_left()
		_world_timer.text = "SIGUIENTE MUNDO EN %d s" % ceili(left)
		_world_bar.value = 1.0 - left / GameConfig.SECONDS_PER_WORLD
	_status_label.text = _status_text()


## El HUD entero se encoge para no quedar bajo el notch o las esquinas redondeadas.
func _fit_safe_area() -> void:
	var m := SafeArea.margins()
	offset_left = m.position.x
	offset_top = m.position.y
	offset_right = -m.size.x
	offset_bottom = -m.size.y


func _status_text() -> String:
	var gm := GameManager
	if gm.rescue_active:
		return "SUBIENDO"
	var text := "CORRIENDO"
	if Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"):
		text = "TURBO"
	elif Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
		text = "FRENANDO"
	if gm.is_flying:
		text = "VOLANDO %d s" % ceili(gm.flight_left)
	if gm.is_invincible:
		text = "INMUNE DORADO %d s" % ceili(gm.invincibility_left)
	return text


func _refresh_best() -> void:
	_best_label.text = "RECORD %s  %d" % [GameManager.best_name(), GameManager.highscore]


func _on_coins_changed(value: int) -> void:
	_coins_label.text = str(value)
	if value > 0:
		_bump(_coins_label)


func _refresh_bills() -> void:
	_bills_label.text = "BILLETES %d/%d  ·  COPAS %d" % [GameManager.green_bills, GameManager.purple_bills, GameManager.cups]


func _refresh_sound_button(enabled: bool) -> void:
	_sound_button.text = "AUDIO" if enabled else "MUDO"
	_sound_button.tooltip_text = "Silenciar todos los sonidos" if enabled else "Activar todos los sonidos"


func _on_world_changed(world: int) -> void:
	var data := GameConfig.world_data(world)
	_world_label.text = "MUNDO %02d/%d  %s" % [world, GameConfig.WORLD_COUNT, String(data["name"]).to_upper()]
	_refresh_bills()


func _bump(label: Label) -> void:
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_banner(text: String) -> void:
	# Solo la cuenta inicial puede ocupar el centro de la pantalla.
	if text != "¡YA!" and not text.is_valid_int():
		return
	_banner.visible = true
	_banner.text = text
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(0.7, 0.7)
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(1.1)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.5)
	_banner_tween.chain().tween_callback(func() -> void: _banner.visible = false)


func _set_immunity_visible(active: bool) -> void:
	if _immunity_tween:
		_immunity_tween.kill()
	_immunity_tween = create_tween()
	if active:
		_immunity_panel.visible = true
		_immunity_panel.modulate.a = 0.0
		_immunity_tween.tween_property(_immunity_panel, "modulate:a", 1.0, 0.18)
	else:
		_immunity_tween.tween_property(_immunity_panel, "modulate:a", 0.0, 0.25)
		_immunity_tween.tween_callback(func() -> void: _immunity_panel.visible = false)
