extends UIScreen
## Pantalla de "¡Misión completada!" con objetivos, recompensa y confeti.
## El juego queda en pausa hasta pulsar Siguiente (botón, Enter o tras un rato).
const AUTO_CONTINUE := 6.0
const BUTTON_DELAY := 0.5
var _title: Label
var _subtitle: Label
var _details: Label
var _reward: Label
var _next: Label
var _button: Button
var _confetti: CPUParticles2D
var _open_time := 0.0
var _story: Label

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.1, 0.18, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var center := CenterContainer.new(); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(center)
	var panel := PanelContainer.new(); center.add_child(panel)
	var box := VBoxContainer.new(); box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 10); panel.add_child(box)
	_title = _label(box, &"HeadingLabel", Color(1.0, 0.85, 0.3))
	_subtitle = _label(box, &"HintLabel")
	_story = _label(box, &"")
	_story.custom_minimum_size.x = 620
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.add_theme_font_size_override("font_size", 21)
	_details = _label(box, &"")
	_details.add_theme_font_size_override("font_size", 21)
	_reward = _label(box, &"HeadingLabel", Color(0.4, 1.0, 0.5))
	_reward.add_theme_font_size_override("font_size", 32)
	_next = _label(box, &"CaptionLabel")
	_next.add_theme_font_size_override("font_size", 18)
	_button = Button.new(); _button.text = "SIGUIENTE MISIÓN"; _button.custom_minimum_size = Vector2(0, 60)
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(request_continue)
	box.add_child(_button)
	var hint := _label(box, &"CaptionLabel"); hint.text = "o pulsa ENTER"
	_confetti = CPUParticles2D.new()
	_confetti.emitting = false; _confetti.one_shot = true; _confetti.amount = 90; _confetti.lifetime = 2.6
	_confetti.explosiveness = 0.8; _confetti.direction = Vector2(0, 1); _confetti.spread = 40.0
	_confetti.gravity = Vector2(0, 260); _confetti.initial_velocity_min = 80.0; _confetti.initial_velocity_max = 260.0
	_confetti.angular_velocity_min = -360.0; _confetti.angular_velocity_max = 360.0
	_confetti.scale_amount_min = 5.0; _confetti.scale_amount_max = 10.0
	_confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_confetti.emission_rect_extents = Vector2(640, 10)
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	colors.colors = PackedColorArray([Color("ff5ab0"), Color("ffd23a"), Color("3ae0d0"), Color("7ad64a"), Color("8a6aff")])
	_confetti.color_initial_ramp = colors
	add_child(_confetti)

func _process(delta: float) -> void:
	if not visible or GameManager.state != GameManager.State.MISSION_COMPLETE: return
	_open_time += delta
	_button.disabled = _open_time < BUTTON_DELAY
	# El jugador decide cuándo seguir para poder leer la historia.

func open() -> void:
	var r := GameManager.last_result
	var final := bool(r.get("final", false))
	var tale := DinoStory.for_mission(int(r.mission))
	_story.text = str(tale.exito)
	if bool(r.bonus): _story.text += "\n" + str(tale.exito_extra)
	_title.text = "¡LOS 17 MUNDOS SUPERADOS!" if final else "¡MISIÓN COMPLETADA!"
	_subtitle.text = "Misión %d · %s · Tiempo %s" % [int(r.mission), GameConfig.world_name(int(r.world)), _clock(float(r.time))]
	var lines: PackedStringArray = []
	for o in GameManager.objectives:
		if o.type == GameConfig.Objective.TIME:
			lines.append("✓ Contrarreloj superado")
		else:
			lines.append("✓ " + GameConfig.objective_text(int(o.type), int(o.target)))
	var b := GameManager.bonus
	lines.append(("★ EXTRA: %s  ¡x2!" if bool(r.bonus) else "· Extra: %s (no conseguido)") % GameConfig.objective_text(int(b.type), int(b.target), true))
	_details.text = "\n".join(lines)
	_reward.text = "+%d monedas   +%d puntos" % [int(r.coins), int(r.score)]
	var next_mission := int(r.mission) + 1
	_next.text = "Ahora: ¡Reino Infinito sin final!" if final else "Siguiente: Misión %d · %s" % [next_mission, GameConfig.world_name(GameConfig.world_for_mission(next_mission))]
	_next.text = str(tale.gancho)
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_open_time = 0.0
	_button.disabled = true
	_confetti.position = Vector2(size.x * 0.5, -20)
	_confetti.emission_rect_extents = Vector2(size.x * 0.5, 10)
	_confetti.restart()
	super()

func request_continue() -> void:
	if GameManager.state != GameManager.State.MISSION_COMPLETE or _open_time < BUTTON_DELAY: return
	GameManager.continue_after_mission()

func _label(parent: Control, variation: StringName, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if color != Color.WHITE: label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func _clock(seconds: float) -> String:
	var s := int(ceil(seconds))
	return "%d:%02d" % [floori(s / 60.0), s % 60]
