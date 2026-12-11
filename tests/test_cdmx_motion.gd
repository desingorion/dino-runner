extends Node
var failures := 0
var checks := 0

func _ready() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await get_tree().process_frame
	GameManager.set_physics_process(false)
	main.get_node("Player").set_physics_process(false)
	var camera := main.get_node("Camera3D") as Camera3D
	camera.set_physics_process(false)
	camera.position = Vector3(16, 8.6, 60)
	camera.rotation = Vector3.ZERO
	camera.fov = 42.0
	var skyline := main.get_node("MexicoSkyline") as MexicoSkyline
	skyline.set_physics_process(false)
	GameManager.play_time = 1081.0
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager._update_world()
	GameManager.scroll_x = 0.0
	skyline._physics_process(1.0 / 60)
	var initial: Array[float] = []
	for model in skyline._monuments:
		initial.append(model.position.x - camera.position.x)
	_check(initial[1] - initial[0] > 45.0 and initial[2] - initial[1] > 45.0, "monumentos escalonados, sin fila de cuatro pegada al dino")
	GameManager.scroll_x = 120.0
	camera.position.x += 120.0
	skyline._physics_process(1.0 / 60)
	var recedes := true
	for i in 4:
		var relative := skyline._monuments[i].position.x - camera.position.x
		recedes = recedes and relative < initial[i] - 10.0
	_check(recedes, "los cuatro quedan atrás respecto al corredor al avanzar")
	var positions: Array[float] = []
	for model in skyline._monuments:
		positions.append(model.position.x)
	camera.position.x += 4.0
	camera.fov = 53.0
	skyline._physics_process(1.0 / 60)
	var camera_independent := true
	for i in 4:
		camera_independent = camera_independent and is_equal_approx(skyline._monuments[i].position.x, positions[i])
	_check(camera_independent, "zoom y movimiento exclusivo de cámara no arrastran los monumentos")
	GameManager.play_time += 7.0
	skyline._physics_process(7.0)
	var no_sway := true
	for i in 4:
		no_sway = no_sway and is_equal_approx(skyline._monuments[i].position.x, positions[i])
	_check(no_sway, "sin oscilación automática cuando no avanza el recorrido")
	var recycling_valid := true
	var recycled_count := 0
	for step in 240:
		var slots: Array[float] = skyline._slots.duplicate()
		GameManager.scroll_x += 20.0
		camera.position.x += 20.0
		skyline._physics_process(1.0 / 60)
		for i in 4:
			if not is_equal_approx(slots[i], skyline._slots[i]):
				recycled_count += 1
				var depth: float = camera.position.z - MexicoSkyline.DEPTHS[i]
				var half_view := depth * tan(deg_to_rad(camera.fov) * 0.5)
				var old_x: float = skyline._origin_x + slots[i] + (GameManager.scroll_x - skyline._entry_scroll) * (1.0 - MexicoSkyline.PARALLAX_RATES[i])
				recycling_valid = recycling_valid and old_x + skyline._half_widths[i] < camera.position.x - half_view - MexicoSkyline.RECYCLE_MARGIN
				recycling_valid = recycling_valid and skyline._monuments[i].position.x - skyline._half_widths[i] > camera.position.x + half_view + MexicoSkyline.RECYCLE_MARGIN - 0.01
	_check(recycled_count >= 4 and recycling_valid, "reciclaje individual: sale completo por izquierda y reaparece fuera de la vista derecha")
	GameManager.scroll_x = 0.0
	camera.position.x = 16.0
	skyline._physics_process(1.0 / 60)
	_check(is_zero_approx(skyline._entry_scroll) and is_equal_approx(skyline._slots[0], MexicoSkyline.ROUTE_OFFSETS[0] * (60.0 - MexicoSkyline.DEPTHS[0]) / 90.0), "reinicio del recorrido restablece las posiciones")
	GameManager.world = 20
	skyline._physics_process(1.0 / 60)
	_check(not skyline.visible, "la ciudad se oculta al pasar al mundo 20")
	GameManager.world = 19
	skyline._physics_process(1.0 / 60)
	_check(skyline.visible and skyline._route_ready, "volver a CDMX prepara una ruta limpia")
	print("CDMX MOTION: %d checks, %d failures, %d safe recycles" % [checks, failures, recycled_count])
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)

func _check(ok: bool, label: String) -> void:
	checks += 1
	print("%s %s" % ["OK" if ok else "FAIL", label])
	if not ok:
		failures += 1
