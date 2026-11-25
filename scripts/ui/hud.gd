extends UIScreen
## HUD: puntuación, mundo, misión, turbo, inmunidad, retos y botón de pausa.
const INTRO_TIME := 1.1
const DONE_COLOR := Color(0.35, 1.0, 0.45)
const BONUS_COLOR := Color(1.0, 0.85, 0.3)
@onready var _score_label: Label = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _coins_label: Label = %CoinsLabel
@onready var _world_label: Label = %WorldLabel
@onready var _immunity_panel: Control = %ImmunityPanel
@onready var _immunity_bar: ProgressBar = %ImmunityBar
@onready var _banner: Label = %WorldBanner
var _banner_tween: Tween
var _boost_bar: ProgressBar
var _boost_label: Label
var _challenge: Label
var _pause_button: Button
var _mission_title: Label
var _mission_timer: Label
var _objective_rows: Array = []  # [{dot: Panel, label: Label}]
var _bonus_label: Label
var _intro: PanelContainer
var _intro_title: Label
var _intro_body: Label
var _intro_tween: Tween
var _refresh_left := 0.0
var _guide: Label
var _guide_shown := false

func _ready() -> void:
	super(); _banner.modulate.a = 0.0; _immunity_panel.visible = false
	_apply_compact_top_bar()
	_build_boost_hud()
	_build_pause_button()
	_build_mission_panel()
	_build_intro_card()
	_guide = Label.new()
	_guide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_guide.position = Vector2(-360, -132)
	_guide.size = Vector2(720, 32)
	_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide.add_theme_font_size_override("font_size", 18)
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.visible = false
	add_child(_guide)
	GameManager.score_changed.connect(func(value: int) -> void: _score_label.text = str(value))
	GameManager.highscore_changed.connect(func(value: int) -> void: _best_label.text = "RÉCORD  %d" % value)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.world_changed.connect(_on_world_changed)
	GameManager.invincibility_changed.connect(func(active: bool) -> void: _immunity_panel.visible = active)
	GameManager.boost_changed.connect(_on_boost_changed)
	GameManager.challenge_changed.connect(_on_challenge_changed)
	GameManager.mission_started.connect(_on_mission_started)
	GameManager.state_changed.connect(func(state: int) -> void:
		if state != GameManager.State.PLAYING:
			if _intro_tween: _intro_tween.kill()
			_intro.modulate.a = 0.0
			_guide.visible = false)

func _compact_panel_style(horizontal := 12.0, vertical := 7.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	style.bg_color = Color(0.08, 0.12, 0.28, 0.84)
	style.set_border_width_all(2)
	style.border_color = Color(1, 1, 1, 0.22)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.18)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	return style

func _apply_compact_top_bar() -> void:
	for path in [
		"Margin/TopBar/Left/ScorePanel",
		"Margin/TopBar/Center/WorldPanel",
		"Margin/TopBar/Center/ImmunityPanel",
		"Margin/TopBar/Right/CoinPanel",
	]:
		var panel := get_node(path) as PanelContainer
		panel.add_theme_stylebox_override("panel", _compact_panel_style())

func _process(delta: float) -> void:
	if GameManager.is_invincible: _immunity_bar.value = GameManager.invincibility_left / maxf(GameManager.invincibility_total, 0.001)
	_boost_bar.value = GameManager.boost_energy
	if GameManager.state == GameManager.State.PLAYING and not _guide_shown and GameManager.mission_time >= 9.0:
		_guide_shown = true
		_guide.text = "Luma: " + str(DinoStory.for_mission(GameManager.mission).dialogo_guia)
		_guide.visible = true
	if GameManager.mission_time >= 16.0:
		_guide.visible = false
	if GameManager.challenge_active:
		_challenge.text = "¡TURBO!  SHIFT  •  %d m" % ceili(GameManager.challenge_distance_left)
	_refresh_left -= delta
	if _refresh_left <= 0.0 and visible:
		_refresh_left = 0.1
		_refresh_mission()

func _build_boost_hud() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-150, -84); panel.size = Vector2(300, 62)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _compact_panel_style(10, 6))
	add_child(panel)
	var box := VBoxContainer.new(); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(box)
	_boost_label = Label.new(); _boost_label.text = "TURBO  [SHIFT]"; _boost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_boost_label)
	_boost_bar = ProgressBar.new(); _boost_bar.max_value = GameConfig.BOOST_ENERGY_MAX; _boost_bar.value = 100; _boost_bar.show_percentage = false
	_boost_label.add_theme_font_size_override("font_size", 16)
	_boost_bar.custom_minimum_size = Vector2(280, 15); box.add_child(_boost_bar)
	var fill := StyleBoxFlat.new(); fill.bg_color = Color(0.15, 0.85, 1.0); fill.set_corner_radius_all(8)
	_boost_bar.add_theme_stylebox_override("fill", fill)
	_challenge = Label.new(); _challenge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_challenge.position = Vector2(-280, 132); _challenge.size = Vector2(560, 52)
	_challenge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _challenge.theme_type_variation = &"HeadingLabel"
	_challenge.add_theme_font_size_override("font_size", 30)
	_challenge.add_theme_color_override("font_color", Color(0.1, 0.9, 1.0)); _challenge.visible = false; add_child(_challenge)

## Botón grande para ratón y pantalla táctil. Sin foco de teclado, así Enter o
## Espacio nunca lo activan por accidente y el salto no se dispara al pulsarlo.
func _build_pause_button() -> void:
	_pause_button = Button.new()
	_pause_button.name = "PauseButton"
	_pause_button.text = "II"
	_pause_button.tooltip_text = "Pausa (Enter)"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.custom_minimum_size = Vector2(56, 56)
	_pause_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_pause_button.add_theme_font_size_override("font_size", 25)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.55, 0.15) if state != "pressed" else Color(0.9, 0.42, 0.08)
		if state == "hover": style.bg_color = Color(1.0, 0.65, 0.25)
		style.set_corner_radius_all(28); style.border_width_bottom = 4 if state != "pressed" else 1
		style.border_color = Color(0.7, 0.3, 0.05)
		_pause_button.add_theme_stylebox_override(state, style)
	_pause_button.pressed.connect(GameManager.toggle_pause)
	var right := $Margin/TopBar/Right
	var audio_controls := AudioControls.new()
	right.add_child(audio_controls)
	add_child(_pause_button)
	_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_button.offset_left = -76
	_pause_button.offset_top = 14
	_pause_button.offset_right = -20
	_pause_button.offset_bottom = 70

func _build_mission_panel() -> void:
	var panel := PanelContainer.new()
	panel.name = "MissionPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(20, 140)
	panel.add_theme_stylebox_override("panel", _compact_panel_style(12, 8))
	add_child(panel)
	var box := VBoxContainer.new(); box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 12); box.add_child(head)
	_mission_title = Label.new(); _mission_title.theme_type_variation = &"CaptionLabel"
	_mission_title.add_theme_color_override("font_color", BONUS_COLOR)
	_mission_title.add_theme_font_size_override("font_size", 15)
	head.add_child(_mission_title)
	_mission_timer = Label.new(); _mission_timer.theme_type_variation = &"CaptionLabel"
	_mission_timer.add_theme_font_size_override("font_size", 15)
	_mission_timer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_mission_timer)
	for i in 3:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 7); box.add_child(row)
		var dot := Panel.new(); dot.custom_minimum_size = Vector2(13, 13); dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var label := Label.new(); label.add_theme_font_size_override("font_size", 16)
		row.add_child(label)
		_objective_rows.append({"row": row, "dot": dot, "label": label, "done": null})
	_bonus_label = Label.new(); _bonus_label.add_theme_font_size_override("font_size", 14)
	_bonus_label.add_theme_color_override("font_color", BONUS_COLOR)
	box.add_child(_bonus_label)

func _build_intro_card() -> void:
	_intro = PanelContainer.new()
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_intro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_intro.position.y = 82
	_intro.add_theme_stylebox_override("panel", _compact_panel_style(12, 5))
	add_child(_intro)
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 1); _intro.add_child(box)
	_intro_title = Label.new(); _intro_title.theme_type_variation = &"HeadingLabel"
	_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_title.add_theme_color_override("font_color", BONUS_COLOR)
	_intro_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_intro_title)
	_intro_body = Label.new(); _intro_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_body.add_theme_font_size_override("font_size", 14)
	_intro_body.custom_minimum_size.x = 560
	_intro_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_intro_body)
	_intro.modulate.a = 0.0

func _refresh_mission() -> void:
	_mission_title.text = "MISIÓN %d" % GameManager.mission
	var left := GameManager.mission_time_left()
	if left >= 0.0:
		_mission_timer.text = "QUEDAN %s" % _clock(left)
		_mission_timer.add_theme_color_override("font_color", Color(1, 0.4, 0.35) if left < 10.0 else Color.WHITE)
	else:
		_mission_timer.text = _clock(GameManager.mission_time)
		_mission_timer.remove_theme_color_override("font_color")
	var objectives := GameManager.objectives
	for i in _objective_rows.size():
		var row: Dictionary = _objective_rows[i]
		(row.row as Control).visible = i < objectives.size()
		if i >= objectives.size(): continue
		var o: Dictionary = objectives[i]
		var label: Label = row.label
		label.text = _objective_line(o)
		var done := bool(o.done)
		if row.done != done:
			row.done = done
			(row.dot as Panel).add_theme_stylebox_override("panel", _dot_style(done))
			label.add_theme_color_override("font_color", DONE_COLOR if done else Color.WHITE)
	var b := GameManager.bonus
	var state := ""
	match int(b.get("type", -1)):
		GameConfig.Objective.CLEAN: state = "  ✓" if GameManager.mission_hits == 0 else "  ✗"
		GameConfig.Objective.TIME: state = "" if GameManager.mission_time <= float(b.target) else "  ✗"
		GameConfig.Objective.COINS: state = "  ✓" if GameManager.mission_coins >= int(b.target) else "  %d/%d" % [GameManager.mission_coins, int(b.target)]
	_bonus_label.text = "EXTRA x2: %s%s" % [GameConfig.objective_text(int(b.get("type", 0)), int(b.get("target", 0)), true), state]

func _objective_line(o: Dictionary) -> String:
	var type := int(o.type)
	var target := int(o.target)
	var text := GameConfig.objective_text(type, target)
	match type:
		GameConfig.Objective.DISTANCE: return "%s   %d/%d" % [text, mini(int(o.progress), target), target]
		GameConfig.Objective.BOOST: return "%s   %.1f/%d" % [text, minf(float(o.progress), target), target]
		GameConfig.Objective.TIME: return "Llega antes de que acabe el tiempo"
	return "%s   %d/%d" % [text, mini(int(o.progress), target), target]

func _dot_style(done: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.bg_color = DONE_COLOR if done else Color(1, 1, 1, 0.08)
	style.set_border_width_all(2)
	style.border_color = Color(1, 1, 1, 0.85) if not done else DONE_COLOR.darkened(0.3)
	return style

static func _clock(seconds: float) -> String:
	var s := int(ceil(seconds))
	return "%d:%02d" % [floori(s / 60.0), s % 60]

func _on_mission_started(mission: int) -> void:
	_guide_shown = false
	_guide.visible = false
	_refresh_mission()
	_intro_title.text = "MISIÓN %d · %s" % [mission, str(DinoStory.for_mission(mission).titulo)]
	_intro_body.text = str(DinoStory.for_mission(mission).intro)
	_intro.reset_size()
	_intro.position = Vector2((size.x - _intro.size.x) * 0.5, 82.0)
	if _intro_tween: _intro_tween.kill()
	_intro_tween = create_tween()
	_intro_tween.tween_property(_intro, "modulate:a", 1.0, 0.18)
	_intro_tween.tween_interval(INTRO_TIME)
	_intro_tween.tween_property(_intro, "modulate:a", 0.0, 0.22)

func _on_coins_changed(value: int) -> void:
	_coins_label.text = str(value)
	if value > 0: _bump(_coins_label)
func _on_world_changed(world: int) -> void:
	_world_label.text = "MUNDO %d · %s" % [world, GameConfig.world_name(world)]
func _on_boost_changed(active: bool) -> void:
	_boost_label.text = "¡TURBO ACTIVO!" if active else "TURBO  [SHIFT]"
	_boost_label.add_theme_color_override("font_color", Color(0.1, 0.9, 1.0) if active else Color.WHITE)
func _on_challenge_changed(active: bool) -> void:
	_challenge.visible = active
	if active: _show_banner("¡PUERTA TURBO! MANTÉN SHIFT")
func _bump(label: Label) -> void:
	label.pivot_offset = label.size * 0.5; label.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _show_banner(text: String) -> void:
	_banner.text = text; _banner.pivot_offset = _banner.size * 0.5; _banner.scale = Vector2(0.7, 0.7)
	if _banner_tween: _banner_tween.kill()
	_banner_tween = create_tween(); _banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(1.1)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.5)
