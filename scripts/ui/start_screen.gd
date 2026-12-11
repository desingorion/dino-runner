extends UIScreen
signal credits_requested
## Pantalla de inicio: nickname del jugador (se guarda) y mejores puntajes.
## V20.6: logo 3D hecho en Blender (tools/blender/logo.py) con destello, entrada animada,
## botón dorado que late y brillitos flotando sobre la escena.

@onready var _play_button: Button = %PlayButton
@onready var _quit_button: Button = %QuitButton
@onready var _credits_button: Button = %CreditsButton
@onready var _controls_hint: Label = $Hero/Box/Controls
@onready var _sound_button: Button = %SoundButton
@onready var _nick_edit: LineEdit = %NicknameEdit
@onready var _ranking_rows: VBoxContainer = %RankingRows
@onready var _profile_initial: Label = %ProfileInitial
@onready var _world_selector: OptionButton = %WorldSelector
@onready var _version_label: Label = %Version
@onready var _dance_tag: Label = %DanceTag
@onready var _logo: TextureRect = %Logo
@onready var _hero: PanelContainer = %Hero
@onready var _press_hint: Label = %PressHint
@onready var _sparkle_layer: Control = %Sparkles
var _logo_base_y := 0.0
var _hero_base_x := 0.0
var _intro: Tween
# FIX: Referencia al dino para activar el baile
var _player: Player
var _tag_time := 0.0


func _ready() -> void:
	super()
	_nick_edit.max_length = GameManager.MAX_NICKNAME
	_nick_edit.placeholder_text = GameManager.DEFAULT_NICKNAME
	_nick_edit.text = GameManager.nickname
	_nick_edit.text_submitted.connect(_on_nick_submitted)
	_nick_edit.text_changed.connect(func(_t: String) -> void: _refresh_dance_tag())
	# V20.5: la versión sale del nombre del proyecto (ya no se queda escrita "V20.4").
	var project_name := String(ProjectSettings.get_setting("application/config/name", ""))
	var version := project_name.get_slice(" V", 1) if project_name.contains(" V") else ""
	_version_label.text = "V" + version if version != "" else "NUEVA EDICIÓN"
	_logo_base_y = _logo.position.y
	_build_world_selector()
	_build_sparkles()
	_refresh_dance_tag()
	_nick_edit.focus_exited.connect(_commit_nickname)
	_play_button.pressed.connect(_on_play_pressed)
	_sound_button.pressed.connect(GameManager.toggle_audio)
	_quit_button.pressed.connect(GameManager.quit)
	_credits_button.pressed.connect(func() -> void: credits_requested.emit())
	if DisplayServer.is_touchscreen_available():
		_press_hint.text = "TOCA COMENZAR CARRERA"
		_controls_hint.text = "BOTONES EN PANTALLA: MOVER  ·  SALTAR  ·  FUEGO  ·  PAUSA"
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	GameManager.audio_changed.connect(_refresh_sound_button)
	GameManager.scores_changed.connect(_refresh_ranking)
	GameManager.highscore_changed.connect(func(_v: int) -> void: _refresh_ranking())
	_refresh_ranking()
	_refresh_sound_button(GameManager.audio_enabled)
	# FIX: Buscar el dino y activar modo bailarín
	_call_later(_setup_dance)


## Corre logo y tarjeta a la derecha si hay notch en el lado izquierdo.
func _fit_safe_area() -> void:
	var m := SafeArea.margins()
	_logo.offset_left = 46.0 + m.position.x
	_logo.offset_right = 480.0 + m.position.x
	_hero.offset_left = 40.0 + m.position.x
	_hero.offset_right = 500.0 + m.position.x
	_hero_base_x = _hero.offset_left


## FIX: Esperar un frame para que el dino exista en la escena
func _call_later(callable: Callable) -> void:
	await get_tree().process_frame
	callable.call()


func _setup_dance() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player:
		_player.set_dancing(true)


## V20.5: el saludo bajo el dino que baila rebota al ritmo del baile.
func _process(delta: float) -> void:
	if not visible:
		return
	_tag_time += delta
	# V20.6: el logo flota suave, el botón late y el aviso parpadea.
	_logo.position.y = _logo_base_y + sin(_tag_time * 1.6) * 4.0
	_logo.pivot_offset = _logo.size * 0.5
	_logo.rotation = sin(_tag_time * 0.9) * 0.012
	_play_button.scale = Vector2.ONE
	_press_hint.modulate.a = 0.9
	_dance_tag.pivot_offset = _dance_tag.size * 0.5
	var beat := absf(sin(_tag_time * 5.2))
	_dance_tag.scale = Vector2.ONE * (1.0 + beat * 0.015)
	_dance_tag.rotation = sin(_tag_time * 2.6) * 0.008


func _refresh_dance_tag() -> void:
	var nick := _nick_edit.text.strip_edges().to_upper()
	if nick == "":
		nick = GameManager.DEFAULT_NICKNAME
	_dance_tag.text = "¡HOLA, %s!" % nick
	_profile_initial.text = nick.left(1)


func open() -> void:
	super()
	_nick_edit.text = GameManager.nickname
	_refresh_dance_tag()
	_refresh_ranking()
	_refresh_sound_button(GameManager.audio_enabled)
	_play_button.grab_focus()
	_play_intro()
	# FIX: Reactivar baile al volver al menú
	if _player:
		_player.set_dancing(true)


func _commit_nickname() -> void:
	GameManager.set_nickname(_nick_edit.text)
	_nick_edit.text = GameManager.nickname


func _on_nick_submitted(_text: String) -> void:
	_commit_nickname()
	_play_button.grab_focus()


func _on_play_pressed() -> void:
	_commit_nickname()
	# FIX: Desactivar baile al empezar a jugar
	if _player:
		_player.set_dancing(false)
	GameManager.start_run()


# V20.5: tabla de 5 récords con nombre y puntos en columnas (sin emojis: la fuente no los tiene).
func _refresh_ranking() -> void:
	for i in 5:
		var columns := _ranking_rows.get_node("Rank%d/Columns" % (i + 1))
		var runner := columns.get_node("Runner") as Label
		var score := columns.get_node("Score") as Label
		if i < GameManager.scores.size():
			var entry: Dictionary = GameManager.scores[i]
			runner.text = str(entry["name"]).substr(0, 12)
			runner.modulate = Color.WHITE
			score.text = str(int(entry["score"]))
		else:
			runner.text = "TU PRIMER RÉCORD" if i == GameManager.scores.size() else "—"
			runner.modulate = Color(0.70, 0.80, 0.75)
			score.text = "—"


func _refresh_sound_button(enabled: bool) -> void:
	_sound_button.text = "SONIDO ACTIVADO" if enabled else "SONIDO DESACTIVADO"
	_sound_button.tooltip_text = "Silenciar toda la música y efectos" if enabled else "Activar música y efectos"


## V20.6: entrada animada. El logo cae con rebote y el panel se desliza desde la izquierda.
func _play_intro() -> void:
	if _intro:
		_intro.kill()
	_logo.scale = Vector2.ONE * 0.6
	_logo.modulate.a = 0.0
	_hero.position.x = _hero_base_x - 60.0
	_hero.modulate.a = 0.0
	_intro = create_tween().set_parallel(true)
	_intro.tween_property(_logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_intro.tween_property(_logo, "modulate:a", 1.0, 0.3)
	_intro.tween_property(_hero, "position:x", _hero_base_x, 0.5).set_delay(0.15) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro.tween_property(_hero, "modulate:a", 1.0, 0.4).set_delay(0.15)


## V20.6: brillitos dorados y blancos que suben despacio por toda la pantalla.
func _build_sparkles() -> void:
	var texture := Fx.sparkle_texture()
	var colors := Gradient.new()
	colors.set_color(0, Color(1, 0.85, 0.4, 0.0))
	colors.set_color(1, Color(1, 1, 1, 0.0))
	colors.add_point(0.3, Color(1, 0.9, 0.5, 0.9))
	colors.add_point(0.7, Color(1, 1, 1, 0.8))
	for big in [false, true]:
		var p := CPUParticles2D.new()
		p.texture = texture
		p.amount = 12 if big else 44
		p.lifetime = 5.0 if big else 6.0
		p.preprocess = 6.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(680, 380)
		p.position = Vector2(640, 380)
		p.direction = Vector2.UP
		p.spread = 25.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 22.0
		p.angular_velocity_min = -30.0
		p.angular_velocity_max = 30.0
		p.scale_amount_min = 0.7 if big else 0.25
		p.scale_amount_max = 1.3 if big else 0.6
		p.color_ramp = colors
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = add
		_sparkle_layer.add_child(p)
		p.emitting = true


func _build_world_selector() -> void:
	_world_selector.clear()
	for w in range(1, GameConfig.WORLD_COUNT + 1):
		_world_selector.add_item("%02d · %s" % [w, GameConfig.world_data(w)["name"]], w)
	_world_selector.select(GameManager.selected_world - 1)
	_world_selector.item_selected.connect(func(index: int) -> void: GameManager.selected_world = index + 1)
	var popup := _world_selector.get_popup()
	popup.add_theme_stylebox_override("panel", _hero.get_theme_stylebox("panel").duplicate())
	popup.add_theme_stylebox_override("hover", _world_selector.get_theme_stylebox("hover"))
	popup.add_theme_font_size_override("font_size", 14)
	popup.add_theme_color_override("font_color", Color(0.91, 0.95, 0.88))
