extends Node
## Pruebas de humo dentro del árbol normal del juego.
## Tiene tres fases porque reiniciar misión y volver al menú recargan la escena.
var passed := 0
var failed := 0
var results: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # debe seguir funcionando durante la pausa
	GameManager.pause_on_focus_loss = false  # la ventana de prueba puede perder el foco
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passed += 1
	else: failed += 1
	results.append({"test": label, "ok": condition})
	print(("PASS " if condition else "FAIL ") + label)

func _run() -> void:
	var phase := int(Engine.get_meta("test_phase", 1))
	if Engine.has_meta("test_results"):
		var saved: Dictionary = Engine.get_meta("test_results")
		passed = saved.passed; failed = saved.failed; results = saved.results
	await get_tree().process_frame
	match phase:
		1: await _phase_gameplay()
		2: await _phase_restart()
		3: _phase_menu()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout

func _key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode; event.physical_keycode = keycode; event.pressed = pressed
	Input.parse_input_event(event)

func _click(control: Control) -> void:
	var center := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed
		event.position = center; event.global_position = center
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

func _phase_gameplay() -> void:
	var root := get_tree().current_scene
	var player := root.get_node("Player") as Player
	var camera := root.get_node("Camera3D") as Camera3D
	var visual := player.get_node("Visual") as Node3D
	check(GameManager.state == GameManager.State.MENU, "La escena principal abre en el menú")
	check(root.find_child("WorldGenerator", true, false) != null, "El generador de mundo existe")
	check(GameManager.ranking is Array, "El ranking local está disponible")
	check(GameConfig.MISSIONS.size() == GameConfig.WORLD_COUNT, "Hay una misión por cada uno de los 17 mundos")
	var all_have_goals := true
	for m in range(1, 18):
		var data := GameConfig.mission_data(m)
		all_have_goals = all_have_goals and data["main"].size() >= 2 and data["main"][0][0] == GameConfig.Objective.DISTANCE
	check(all_have_goals, "Cada misión tiene objetivos claros (distancia + otro)")
	check(GameConfig.mission_data(17)["main"][0][1] > GameConfig.mission_data(1)["main"][0][1] * 3, "Las misiones se alargan progresivamente")
	check(GameConfig.mission_reward(10).coins > GameConfig.mission_reward(1).coins, "Las recompensas crecen con la misión")
	check(GameConfig.palette_for_world(1) != GameConfig.palette_for_world(8), "Los mundos tienen paletas diferentes")
	check(GameConfig.world_name(17) == "Reino Infinito", "Los 17 mundos tienen identidad")
	await _wait(0.6)
	var to_camera := (camera.global_position - player.global_position).normalized()
	check(visual.global_transform.basis.z.dot(to_camera) > 0.2, "En el menú el dino mira hacia la cámara del menú")

	GameManager.set_player_name("TEST")
	GameManager.set_start_mission(1)
	GameManager.start_run()
	GameManager.activate_invincibility(999.0)  # evita choques mientras se prueba
	check(GameManager.state == GameManager.State.PLAYING, "La partida puede iniciarse")
	check(GameManager.mission == 1 and GameManager.objectives.size() == 2, "La misión 1 empieza con sus objetivos")
	var hud := root.find_child("Hud", true, false) as Control
	check(hud.find_child("MissionPanel", true, false) != null, "El HUD muestra el panel de misión")
	await _wait(1.2)
	check(visual.global_transform.basis.z.z < -0.9, "En carrera el dino mira al horizonte (-Z)")
	check(camera.global_position.z > player.global_position.z + 3.0, "La cámara va detrás del dino")
	check(GameManager.mission_distance > 5.0, "La distancia de misión avanza")

	var start_x := player.position.x
	Input.action_press("move_right"); await _wait(0.3); Input.action_release("move_right")
	check(player.position.x > start_x + 0.5, "El movimiento lateral funciona")
	_key(KEY_SPACE, true); await _wait(0.15); _key(KEY_SPACE, false)
	check(player.position.y > 0.4, "El salto funciona")
	await _wait(0.8)

	GameManager._clear_invincibility()
	var old_coins := GameManager.coins
	var old_score := GameManager.score
	GameManager.collect_coin(GameConfig.CoinType.GOLD)
	check(GameManager.coins == old_coins + 10, "La moneda dorada suma 10 monedas")
	check(GameManager.mission_coins >= 10, "Las monedas cuentan para la misión")
	check(GameManager.score >= old_score + 150, "La moneda dorada suma puntos")
	check(GameManager.is_invincible, "La moneda dorada activa inmunidad")
	Input.action_press("sprint")
	await _wait(0.2)
	check(GameManager.is_boosting, "SHIFT activa el turbo")
	check(GameManager.speed > GameConfig.BASE_SPEED, "El turbo aumenta la velocidad real")
	check(GameManager.mission_boost_time > 0.0, "El turbo cuenta para la misión")
	Input.action_release("sprint")
	await _wait(0.1)
	check(not GameManager.is_boosting, "Soltar SHIFT desactiva el turbo")
	GameManager.challenge_active = true
	GameManager.complete_boost_gate()
	check(not GameManager.challenge_active, "La puerta turbo completa el desafío")
	check(GameManager.boost_energy == GameConfig.BOOST_ENERGY_MAX, "El desafío recarga la energía")

	var obstacle_scene := load("res://scenes/world/obstacle.tscn")
	var dodged := GameManager.mission_dodges
	var passed_obstacle := obstacle_scene.instantiate() as Obstacle
	passed_obstacle.kind = Obstacle.Kind.HURDLE
	passed_obstacle.position = Vector3(3.5, 0, player.global_position.z + 4.0)
	root.add_child(passed_obstacle)
	var sweeper := obstacle_scene.instantiate() as Obstacle
	sweeper.kind = Obstacle.Kind.SWEEPER
	sweeper.position = Vector3(20, 0, 0)
	root.add_child(sweeper)
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameManager.mission_dodges > dodged, "Los obstáculos esquivados cuentan para la misión")
	var sweep_x := sweeper.position.x
	await _wait(0.25)
	check(absf(sweeper.position.x - sweep_x) > 0.01, "El obstáculo dinámico se mueve")

	# --- Pausa con Enter ---
	var pause_screen := root.find_child("PauseScreen", true, false) as Control
	var resume_button := pause_screen.find_child("ResumeButton", true, false) as Button
	var accidental := [0]
	resume_button.pressed.connect(func() -> void: accidental[0] += 1)
	_key(KEY_ENTER, true); await get_tree().process_frame; _key(KEY_ENTER, false)
	await get_tree().process_frame
	check(GameManager.state == GameManager.State.PAUSED and get_tree().paused, "Enter pausa el juego")
	check(pause_screen.visible, "Aparece el menú de pausa")
	var frozen := {"z": player.global_position.z, "score": GameManager.score, "time": GameManager.mission_time, "sweep": sweeper.position.x}
	await _wait(0.4)
	check(is_equal_approx(player.global_position.z, frozen.z), "En pausa el jugador se detiene")
	check(GameManager.score == frozen.score and GameManager.mission_time == frozen.time, "En pausa se detienen puntuación y cronómetro")
	check(is_equal_approx(sweeper.position.x, frozen.sweep), "En pausa se detienen los obstáculos")
	_key(KEY_ENTER, true); await get_tree().process_frame; _key(KEY_ENTER, false)
	await get_tree().process_frame
	check(GameManager.state == GameManager.State.PLAYING and not get_tree().paused, "Una segunda pulsación de Enter reanuda")
	check(accidental[0] == 0, "Enter no confirma el botón enfocado del menú de pausa")
	check(GameManager.jump_lock > 0.0, "Al reanudar se bloquea el salto un instante")

	# --- Botón visible de pausa (clic real) ---
	await _wait(0.4)
	var pause_button := hud.find_child("PauseButton", true, false) as Button
	check(pause_button != null and pause_button.is_visible_in_tree(), "El botón de pausa es visible durante la partida")
	var y_before := player.velocity.y
	await _click(pause_button)
	check(GameManager.state == GameManager.State.PAUSED, "El botón de pausa pausa el juego")
	check(player.velocity.y <= maxf(y_before, 0.0) + 0.01, "Pulsar el botón de pausa no provoca un salto")
	await _wait(0.2)
	await _click(pause_button)
	check(GameManager.state == GameManager.State.PLAYING, "El botón de pausa también reanuda")

	# --- Misión completada y cambio de mundo ---
	var score_before := GameManager.score
	GameManager.mission_distance = 10000.0
	GameManager.mission_coins = 1000
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameManager.state == GameManager.State.MISSION_COMPLETE and get_tree().paused, "Al cumplir los objetivos se completa la misión")
	var complete_screen := root.find_child("MissionCompleteScreen", true, false) as Control
	check(complete_screen.visible, "Aparece la pantalla de Misión completada")
	check(GameManager.score > score_before + 200, "La misión entrega recompensa")
	await _wait(0.7)
	_key(KEY_ENTER, true); await get_tree().process_frame; _key(KEY_ENTER, false)
	await get_tree().process_frame
	check(GameManager.state == GameManager.State.PLAYING and GameManager.mission == 2 and GameManager.world == 2, "Enter pasa a la misión 2 y al mundo 2")
	check(GameManager.unlocked_mission >= 2, "La misión siguiente queda desbloqueada")

	# --- Contrarreloj agotado ---
	GameManager._begin_mission(5)
	GameManager.mission_time = 999.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameManager.state == GameManager.State.GAME_OVER and "tiempo" in GameManager.game_over_reason, "El contrarreloj termina la carrera si se agota")
	Engine.set_meta("test_phase", 2)
	Engine.set_meta("test_results", {"passed": passed, "failed": failed, "results": results})
	GameManager.restart_mission()

func _phase_restart() -> void:
	await _wait(0.3)
	check(GameManager.state == GameManager.State.PLAYING, "Reiniciar misión vuelve directo a la carrera")
	check(GameManager.mission == 5 and GameManager.world == 5, "Reiniciar misión conserva la misión actual")
	GameManager.pause()
	Engine.set_meta("test_phase", 3)
	Engine.set_meta("test_results", {"passed": passed, "failed": failed, "results": results})
	GameManager.go_to_menu()

func _phase_menu() -> void:
	check(GameManager.state == GameManager.State.MENU and not get_tree().paused, "Volver al menú principal funciona")
	for i in 5:
		GameManager.score = 500 - i * 40
		GameManager._record_result()
	check(GameManager.ranking.size() == 5, "El ranking conserva cinco mejores resultados")
	check(int(GameManager.ranking[0].score) >= int(GameManager.ranking[4].score), "El ranking queda ordenado")
	var file := FileAccess.open("res://tests/results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"passed": passed, "failed": failed, "results": results}, "\t"))
	print("RESULT: %d passed, %d failed" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
