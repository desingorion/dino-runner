extends Node
## Genera assets/ui/portada_inicio.png (pantalla de arranque) con el propio juego:
## escenario y dino reales + logo. Ejecutar con ventana a 1920x1080:
## godot --path . --resolution 1920x1080 res://tests/render_portada.tscn -- world=1 t=8
var world := 1
var seconds := 8.0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("world="):
			world = int(arg.substr(6))
		elif arg.begins_with("t="):
			seconds = float(arg.substr(2))
	var saved_scores: Array = GameManager.scores.duplicate(true)
	GameManager.credits_shown = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	GameManager.selected_world = world
	GameManager.start_run()
	GameManager.start_protection(999.0)   # que nada lo derribe mientras posa
	var ui := main.get_node("UI") as CanvasLayer
	ui.visible = false
	await get_tree().create_timer(GameConfig.COUNTDOWN_SECONDS + seconds).timeout
	var overlay := CanvasLayer.new()
	overlay.layer = 50
	add_child(overlay)
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.01, 0.03, 0.035, 0.78))
	grad.set_color(1, Color(0.01, 0.03, 0.035, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 0.62)
	shade.texture = tex
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo_v20_6.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.anchor_left = 0.25
	logo.anchor_right = 0.75
	logo.anchor_top = 0.06
	logo.anchor_bottom = 0.46
	overlay.add_child(logo)
	var tag := Label.new()
	tag.text = "20 MUNDOS  ·  UNA CARRERA SIN FIN"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_override("font", load("res://resources/theme.tres").default_font)
	tag.add_theme_font_size_override("font_size", 30)
	tag.add_theme_color_override("font_color", Color(1, 0.89, 0.58))
	tag.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.035, 0.9))
	tag.add_theme_constant_override("outline_size", 8)
	tag.anchor_left = 0.0
	tag.anchor_right = 1.0
	tag.anchor_top = 0.47
	tag.anchor_bottom = 0.53
	overlay.add_child(tag)
	await _frames(6)
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png("res://assets/ui/portada_inicio.png")
	GameManager.scores = saved_scores
	GameManager.highscore = int(saved_scores[0]["score"]) if not saved_scores.is_empty() else 0
	GameManager._save()
	get_tree().quit()

func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
