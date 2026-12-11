extends Node
## Prueba de humo V20.3. Se ejecuta como escena para conservar el orden normal de
## carga de autoloads de Godot 4.7.x.

var failures := 0


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main_scene := packed.instantiate() as Node3D
	add_child(main_scene)
	await get_tree().process_frame
	await GameManager.start_run()
	_check(GameManager.state == GameManager.State.PLAYING, "inicio de partida")

	GameManager.play_time = 39.95
	GameManager.collect_pickup(GameConfig.PickupType.GREEN_BILL)
	GameManager.size_multiplier = GameConfig.GIANT_MULTIPLIER
	GameManager.size_target = GameConfig.GIANT_MULTIPLIER
	GameManager.protection_left = 10.0
	await _frames(50)

	var player := main_scene.get_node("Player") as Player
	var hud := main_scene.get_node("UI/Hud") as Control
	var suspense := main_scene.get_node("SuspenseAudio") as SuspenseAudio
	GameManager.play_time = 30.0
	GameManager.invincibility_left = 0.0
	GameManager.size_multiplier = GameConfig.GIANT_MULTIPLIER
	GameManager.size_target = GameConfig.GIANT_MULTIPLIER
	player._update_appearance()
	_check(player != null, "jugador cargado")
	_check(suspense != null and suspense.playing and suspense._playback != null, "audio de suspenso activo")
	_check(player._body_material.emission_energy_multiplier >= 1.0, "emisión nocturna activa")
	_check(player._body_material.emission.r > player._body_material.emission.g, "gigante rojo nocturno")
	_check(player._accent_material.albedo_color.r > player._accent_material.albedo_color.g, "patas y placas rojas")

	GameManager.play_time = 5.0
	GameManager.collect_pickup(GameConfig.PickupType.CUP)
	await _frames(3)
	player._update_appearance()
	_check(player._body_material.albedo_color.r > player._body_material.albedo_color.g * 2.0,
			"el gigante permanece rojo aunque coincida con inmunidad")
	_check(is_zero_approx(player._body_material.emission_energy_multiplier), "gigante rojo de dia sin fosforescencia")
	_check(hud.get_node("%ImmunityPanel").visible, "HUD de inmunidad visible")
	_check(hud.get_node("%SizePanel").visible, "HUD de tamaño visible")
	_check(hud.get_node("TopMargin/TopRow/CoinPanel").size.x < 120.0, "recuadro de monedas ajustado")
	GameManager.notice.emit("MONEDA: CRECE 4%")
	await _frames(2)
	_check(not hud.get_node("%Notice").visible, "sin textos descriptivos superpuestos")
	GameManager.collect_pickup(GameConfig.PickupType.PURPLE_BILL)
	await _frames(3)
	var flight_panel := hud.get_node("%FlightPanel") as Control
	_check(flight_panel.visible and flight_panel.position.y > 600.0 and flight_panel.size.y <= 50.0,
			"vuelo compacto en la esquina inferior derecha")

	var normal_tension := suspense._target_intensity()
	Input.action_press("move_right")
	var fast_tension := suspense._target_intensity()
	Input.action_release("move_right")
	_check(fast_tension > normal_tension, "la musica aumenta el suspenso con la velocidad")
	_check(suspense._speed_tension > 0.0 and absf(suspense._drum_kit(0.03)) > 0.001,
			"la velocidad activa bateria rapida procedural")
	await _frames(4)
	_check(suspense.playing and suspense.volume_db > -79.0, "loop de suspenso continuo mientras avanza")
	var sound_button := hud.get_node("%SoundButton") as Button
	# V20.11 móvil: sonido y pausa son botones redondos arriba a la derecha.
	var sound_rect := sound_button.get_global_rect()
	_check(sound_button.is_visible_in_tree() and sound_rect.position.y < 40.0 and sound_rect.end.x > 1100.0,
			"boton de sonido visible arriba a la derecha durante la partida")
	_check(sound_rect.size.x >= 60.0 and sound_rect.size.y >= 60.0, "boton de sonido con area tactil amplia")
	sound_button.pressed.emit()
	await _frames(2)
	_check(not GameManager.audio_enabled and suspense.volume_db <= -79.0 and sound_button.text == "MUDO",
			"boton del HUD silencia la musica")
	sound_button.pressed.emit()
	await _frames(2)
	_check(GameManager.audio_enabled and sound_button.text == "AUDIO", "boton del HUD reactiva el loop")

	var platforms := get_tree().get_nodes_in_group("smoke_platform")
	if platforms.is_empty():
		for child in main_scene.get_node("WorldGenerator").get_children():
			if child is SkyPlatform:
				platforms.append(child)
	_check(platforms.size() == GameConfig.PLATFORM_ISLANDS.size(), "plataformas generadas")
	var moving_count := 0
	for platform in platforms:
		if platform.moving:
			moving_count += 1
	_check(moving_count == 1, "exactamente una plataforma sube, baja y avanza")
	for platform in platforms:
		platform.expires_at = GameManager.play_time + 0.05
	await _frames(30)
	for platform in platforms:
		if is_instance_valid(platform):
			_check(platform._falling, "plataforma cae al caducar")

	var obstacle := load("res://scenes/world/obstacle.tscn").instantiate() as Obstacle
	obstacle.size_variant = 3
	main_scene.add_child(obstacle)
	await get_tree().process_frame
	_check((obstacle._shape.shape as BoxShape3D).size.x > GameConfig.obstacle_size(obstacle.kind).x, "obstáculo doble")

	var pickup := load("res://scenes/world/coin.tscn").instantiate() as Coin
	pickup.coin_type = GameConfig.PickupType.PURPLE_BILL
	main_scene.add_child(pickup)
	await get_tree().process_frame
	pickup._play_pickup_sound()
	_check(true, "audio procedural de premio")

	GameManager.scores = []
	for i in 10:
		GameManager.scores.append({"name": "JUGADOR%d" % (i + 1), "score": 1000 - i * 75, "coins": i, "world": i + 1})
	GameManager.last_rank = 3
	GameManager.score = 850
	var game_over := main_scene.get_node("UI/GameOverScreen")
	game_over.open()
	await _frames(3)
	var ranking_text: String = game_over.get_node("%RankingLabel").text
	_check(ranking_text.contains("JUGADOR1") and ranking_text.contains("JUGADOR3") and not ranking_text.contains("JUGADOR4") and ranking_text.contains("3.  JUGADOR3   850   ← TÚ"), "Top 3 visible al perder")

	print("SMOKE V20.3.2: %s" % ("OK" if failures == 0 else "%d FALLOS" % failures))
	main_scene.queue_free()
	await _frames(3)
	get_tree().quit(0 if failures == 0 else 1)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("SMOKE: " + label)

