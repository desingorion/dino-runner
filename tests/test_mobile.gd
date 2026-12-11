extends Node
## Pruebas de la edición Android: créditos, pausa real (también en la cuenta atrás),
## continuar sin perder estado, ciclo de vida, botón Atrás, controles táctiles,
## reinicio sin duplicados, Game Over, vuelta al menú y botones dentro de pantalla.
## godot --headless --path . --fixed-fps 60 res://tests/test_mobile.tscn
## (también con --resolution 2400x1080, 1280x720 o 1280x960 sin --headless)

var checks := 0
var failures := 0
var _saved_scores: Array


func _ready() -> void:
	_saved_scores = GameManager.scores.duplicate(true)
	_run.call_deferred()


func _run() -> void:
	# main.tscn pasa a ser la escena actual para que reiniciar/menú la recarguen
	# como en el juego real; este nodo vive aparte en la raíz.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await _frames(20)
	var ui := main.get_node("UI")
	var credits := ui.get_node("CreditsScreen") as Control
	_check(credits.visible, "créditos CMX al abrir el juego")
	_check(credits.get_node("Column/Subtitle").text == "CREADO POR JONATHAN FALCAO", "créditos con el mismo autor que las otras apps")
	GameManager.go_back()   # Atrás en Android con los créditos abiertos
	await _frames(40)
	_check(GameManager.state == GameManager.State.MENU and not credits.visible, "Atrás cierra los créditos sin salir")
	var start := ui.get_node("StartScreen") as Control
	_check(start.visible, "menú visible tras los créditos")
	_check_inside(ui, "menú")
	start.get_node("%CreditsButton").pressed.emit()
	await _frames(30)
	_check(credits.visible and credits.get_node("%BackButton").visible, "CRÉDITOS desde el menú con botón VOLVER")
	credits.get_node("%BackButton").pressed.emit()
	await _frames(40)
	_check(not credits.visible and start.visible, "VOLVER regresa al menú")

	# --- Pausa durante la cuenta atrás -----------------------------------------
	GameManager.selected_world = 1
	start.get_node("%PlayButton").pressed.emit()
	await _frames(10)
	_check(GameManager.state == GameManager.State.COUNTDOWN, "JUGAR inicia la cuenta atrás")
	GameManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)   # llamada / cambio de app
	await _frames(240)
	_check(GameManager.state == GameManager.State.PAUSED and get_tree().paused, "salir de la app en la cuenta atrás pausa y la congela")
	GameManager.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _frames(10)
	_check(GameManager.state == GameManager.State.PAUSED, "al volver espera en pausa a que el jugador decida")
	ui.get_node("PauseScreen/%ResumeButton").pressed.emit()
	await _frames(5)
	_check(GameManager.state == GameManager.State.COUNTDOWN, "CONTINUAR retoma la cuenta atrás donde iba")
	await _frames(260)
	_check(GameManager.state == GameManager.State.PLAYING, "la cuenta atrás termina y empieza la carrera")
	await _frames(60)

	# --- Pausa real en carrera -------------------------------------------------
	var player := main.get_node("Player") as Node3D
	var touch := ui.get_node("TouchControls") as TouchControls
	touch.force_visible = true
	touch.refresh()
	_check(touch.visible, "controles táctiles visibles en carrera")
	ui.get_node("Hud/%PauseButton").pressed.emit()
	await _frames(2)
	var snap := _snapshot(player)
	_check(GameManager.state == GameManager.State.PAUSED and get_tree().paused, "botón de pausa del HUD pausa")
	_check(not touch.visible, "controles táctiles ocultos tras el panel de pausa")
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	await _frames(120)
	Input.action_release(&"move_right")
	Input.action_release(&"jump")
	_check(_snapshot(player) == snap, "en pausa no cambian posición, puntos, tiempo ni distancia")
	_check((ui.get_node("PauseScreen") as Control).visible, "panel JUEGO EN PAUSA visible")
	_check_inside(ui, "pausa")
	ui.get_node("PauseScreen/%ResumeButton").pressed.emit()
	_check(GameManager.state == GameManager.State.PLAYING and _snapshot(player) == snap, "CONTINUAR recupera exactamente el estado anterior")
	await _frames(30)
	_check(GameManager.play_time > snap[2], "la carrera sigue tras continuar")

	# --- Controles táctiles --------------------------------------------------------
	GameManager.start_protection(60.0)   # que un cactus no acabe la carrera a mitad de la prueba
	var jump := _touch_button(touch, &"jump")
	_check(jump != null and jump.visible, "botón SALTAR en tierra")
	if jump:
		_touch(jump.global_position, true)
		await _frames(1)
		_check(Input.is_action_pressed(&"jump"), "tocar SALTAR pulsa la acción jump")
		_touch(jump.global_position, false)
		await _frames(1)
		_check(not Input.is_action_pressed(&"jump"), "soltar SALTAR la libera")
	var stick := touch.joystick
	_check(stick != null and stick.is_visible_in_tree(), "joystick visible en carrera")
	var view := get_viewport().get_visible_rect().size
	_check(stick.global_position.x < view.x * 0.25 and stick.global_position.y > view.y * 0.7, "joystick abajo a la izquierda")
	_check(jump.global_position.x > view.x * 0.75 and jump.global_position.y > view.y * 0.7, "botón de acción abajo a la derecha")
	if stick and jump:
		var center := stick.global_position
		_touch(center, true, 0)
		_drag(center + Vector2(0.8, -0.8) * TouchControls.STICK_RADIUS, 0)
		_touch(jump.global_position, true, 1)
		await _frames(1)
		_check(Input.is_action_pressed(&"move_right") and Input.is_action_pressed(&"move_up") and not Input.is_action_pressed(&"move_left"),
				"joystick en diagonal pulsa derecha + arriba")
		_check(Input.is_action_pressed(&"jump"), "multitáctil: joystick y SALTAR a la vez")
		_drag(center + Vector2(-1.0, 0.1) * TouchControls.STICK_RADIUS, 0)
		await _frames(1)
		_check(Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"move_up"),
				"joystick a la izquierda frena y suelta lo demás")
		_touch(center, false, 0)
		_touch(jump.global_position, false, 1)
		await _frames(1)
		_check(not Input.is_action_pressed(&"move_left") and stick.finger == -1, "soltar el joystick suelta todas las direcciones")
		_touch(Vector2(view.x * 0.5, view.y * 0.3), true, 0)
		await _frames(1)
		_check(stick.finger == -1, "tocar el centro de la pantalla no mueve el joystick")
		_touch(Vector2(view.x * 0.5, view.y * 0.3), false, 0)

	# --- Encuadre móvil: los controles nunca tapan al dino ------------------------
	await _frames(30)
	var camera := get_viewport().get_camera_3d()
	var band_top := view.y * (1.0 - GameManager.touch_band)
	var feet := camera.unproject_position(player.global_position)
	var head := camera.unproject_position(player.global_position + Vector3.UP * GameConfig.DINO_HEIGHT)
	_check(GameManager.touch_band > 0.15 and feet.y <= band_top + 2.0, "el suelo queda sobre la franja de controles (pies %.0f, franja %.0f)" % [feet.y, band_top])
	_check(head.y > view.y * 0.1, "el dino se ve entero bajo el HUD")
	var ceiling := camera.unproject_position(Vector3(player.global_position.x, GameConfig.CEILING_ROWS * GameConfig.ROW, 0))
	_check(ceiling.y > 0.0, "el techo de vuelo cabe en pantalla (%.0f)" % ceiling.y)

	# --- Proporciones constantes al saltar ------------------------------------------
	var anim := player.get_node("Anim") as Node3D
	var scales := {}
	Input.action_press(&"jump")
	for i in 50:
		await _frames(1)
		if i == 2:
			Input.action_release(&"jump")
		scales[anim.scale] = true
	_check(scales.size() == 1 and scales.has(Vector3.ONE), "el dino no se estira ni se aplasta al saltar y aterrizar")

	# --- Botón Atrás en carrera y reinicio sin duplicados -------------------------
	GameManager.go_back()
	await _frames(5)
	_check(GameManager.state == GameManager.State.PAUSED, "Atrás en carrera abre la pausa")
	var root_children := get_tree().root.get_child_count()
	ui.get_node("PauseScreen/%RestartButton").pressed.emit()
	await _frames(30)
	main = get_tree().current_scene
	ui = main.get_node("UI")
	_check(GameManager.state == GameManager.State.COUNTDOWN and not get_tree().paused, "REINICIAR PARTIDA arranca una carrera nueva")
	_check(GameManager.score == 0 and GameManager.coins == 0, "reiniciar pone la puntuación a cero")
	_check(get_tree().get_nodes_in_group("player").size() == 1 and get_tree().get_nodes_in_group("world_generator").size() == 1 \
			and get_tree().root.get_child_count() == root_children, "reiniciar no duplica dino, mundo ni escenas")
	_check(not (ui.get_node("CreditsScreen") as Control).visible, "los créditos no se repiten al reiniciar")
	await _frames(260)
	_check(GameManager.state == GameManager.State.PLAYING, "una sola cuenta atrás tras reiniciar")

	# --- Caché e índice --------------------------------------------------------------
	_check(GameManager.player == main.get_node("Player") and GameManager.world_generator == main.get_node("WorldGenerator"),
			"índice de GameManager apunta al dino y al mundo de la escena nueva")
	var before := main.find_children("*", "CPUParticles3D", true, false).size()
	for i in 60:
		Fx.burst(main, Vector3(i * 0.1, 1, 0), Color.WHITE, 8)
	await _frames(2)
	var during := main.find_children("*", "CPUParticles3D", true, false).size()
	_check(during - before <= Fx.MAX_BURSTS, "60 ráfagas usan como máximo %d emisores reciclados (%d)" % [Fx.MAX_BURSTS, during - before])
	await _frames(90)
	Fx.burst(main, Vector3.ZERO, Color.RED, 8)
	await _frames(2)
	_check(main.find_children("*", "CPUParticles3D", true, false).size() == during, "una ráfaga nueva reutiliza un emisor libre")
	_check(main.get_node(Fx.BURST_POOL).get_child_count() <= Fx.MAX_BURSTS, "el pool de partículas vive en la escena nueva tras reiniciar")

	# --- Game Over -------------------------------------------------------------------
	GameManager.end_run()
	await _frames(120)
	var game_over := ui.get_node("GameOverScreen") as Control
	_check(GameManager.state == GameManager.State.GAME_OVER and game_over.visible, "Game Over visible")
	_check(not game_over.get_node("%RestartButton").disabled, "VOLVER A JUGAR activo tras la pausa de seguridad")
	_check_inside(ui, "game over")
	game_over.get_node("%QuitButton").pressed.emit()
	await _frames(40)
	main = get_tree().current_scene
	_check(GameManager.state == GameManager.State.MENU and (main.get_node("UI/StartScreen") as Control).visible, "MENÚ PRINCIPAL vuelve al menú")
	_check(get_tree().get_nodes_in_group("player").size() == 1, "volver al menú no duplica el dino")

	print("TEST MOBILE: %d verificaciones, %d fallos" % [checks, failures])
	GameManager.scores = _saved_scores
	GameManager.highscore = int(_saved_scores[0]["score"]) if not _saved_scores.is_empty() else 0
	GameManager._save()
	get_tree().quit(failures)


func _snapshot(player: Node3D) -> Array:
	var gm := GameManager
	return [player.global_position, gm.score, gm.play_time, gm.distance, gm.coins]


func _touch_button(touch: Node, action: StringName) -> TouchScreenButton:
	for button in touch.find_children("*", "TouchScreenButton", true, false):
		if (button as TouchScreenButton).action == action and button.visible:
			return button
	return null


func _drag(at: Vector2, index := 0) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * at
	Input.parse_input_event(event)


func _touch(at: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)


## Todo botón visible de la UI cabe entero en pantalla.
func _check_inside(ui: Node, where: String) -> void:
	var screen := get_viewport().get_visible_rect()
	var bad := []
	for button in ui.find_children("*", "Button", true, false):
		var b := button as Button
		if b.is_visible_in_tree() and not screen.grow(0.5).encloses(b.get_global_rect()):
			bad.append(b.name)
	_check(bad.is_empty(), "%s: botones dentro de pantalla %s" % [where, "" if bad.is_empty() else str(bad)])


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  OK  ", label)
	else:
		failures += 1
		push_error("MOBILE: " + label)
		print("  FALLO  ", label)
