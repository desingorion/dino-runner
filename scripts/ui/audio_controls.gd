class_name AudioControls
extends HBoxContainer
## Controles compactos y accesibles de volumen para menú, HUD y pausa.

var _level: Button
var _mute: Button

func _ready() -> void:
	name = "AudioControls"
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 4)
	var down := _button("−", "Bajar volumen")
	down.pressed.connect(func() -> void: AudioManager.adjust_volume(-10))
	_level = _button("70%", "Nivel de sonido")
	_level.custom_minimum_size.x = 52
	_level.pressed.connect(AudioManager.toggle_mute)
	var up := _button("+", "Subir volumen")
	up.pressed.connect(func() -> void: AudioManager.adjust_volume(10))
	_mute = _button("SIL.", "Silenciar o activar sonido")
	_mute.custom_minimum_size.x = 52
	_mute.pressed.connect(AudioManager.toggle_mute)
	AudioManager.volume_changed.connect(_sync)
	_sync(AudioManager.volume_percent, AudioManager.muted)

func _button(text_value: String, hint: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.tooltip_text = hint
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(38, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.content_margin_left = 8
		style.content_margin_right = 8
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		style.bg_color = Color(0.12, 0.58, 0.29)
		if state == "hover": style.bg_color = Color(0.16, 0.68, 0.36)
		if state == "pressed": style.bg_color = Color(0.08, 0.46, 0.22)
		style.set_corner_radius_all(12)
		style.border_width_bottom = 3 if state != "pressed" else 1
		style.border_color = Color(0.06, 0.38, 0.18)
		button.add_theme_stylebox_override(state, style)
	add_child(button)
	return button

func _sync(percent: int, is_muted: bool) -> void:
	_level.text = "0%" if percent == 0 else "%d%%" % percent
	_mute.text = "SON." if is_muted or percent == 0 else "SIL."
	_level.modulate = Color(1.0, 0.72, 0.35) if is_muted else Color.WHITE
