extends Node
var failed := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok: failed += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.pause_on_focus_loss = false
	call_deferred("_run")

func shot(filename: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/" + filename + ".png")

func _run() -> void:
	await get_tree().process_frame
	check(DinoStory.STORY.size() == 17, "17 capítulos")
	var limits := {"titulo": 28, "intro": 90, "dialogo_guia": 60, "exito": 140, "exito_extra": 70, "fracaso": 70}
	for tale in DinoStory.STORY:
		for key in limits:
			check(str(tale[key]).length() <= int(limits[key]), "Límite de " + key)
	check(DinoStory.for_mission(18).titulo == "La aventura continúa", "Epílogo después de misión 17")
	for world in range(1, 18):
		var names := ExternalScenery.names_for_world(world)
		check(names.size() == 3, "Tres assets externos en mundo %d" % world)
		for asset_name in names:
			check(ResourceLoader.exists(ExternalScenery.BASE + str(asset_name) + ".glb"), "Asset disponible: " + str(asset_name))
	AudioManager.set_volume(40)
	check(AudioManager.volume_percent == 40 and not AudioManager.muted, "Botón de bajar volumen modifica el nivel")
	check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.4)), "El volumen se aplica al bus maestro")
	AudioManager.toggle_mute()
	check(AudioServer.is_bus_mute(0), "Botón MUTE silencia el juego")
	AudioManager.toggle_mute()
	await shot("v2_menu")
	GameManager.unlocked_mission = 1
	GameManager.start_run()
	GameManager.activate_invincibility(9999)
	await get_tree().create_timer(0.6).timeout
	check(get_tree().current_scene.find_child("AudioControls", true, false) != null, "Controles de volumen visibles")
	var external := get_tree().current_scene.find_child("ExternalScenery", true, false)
	check(external != null and external.get_child_count() == 3, "Modelos externos instanciados en la pista")
	await shot("v2_intro")
	var hud := get_tree().current_scene.find_child("HUD", true, false)
	if hud == null: hud = get_tree().current_scene.find_child("Hud", true, false)
	# Verifica las seis familias y repetición por muestras para cada mundo.
	for world in range(1, 18):
		AudioManager._select_world(world)
		var stream := AudioManager._music.stream as AudioStreamWAV
		check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end == stream.data.size() / 2, "Loop por muestras mundo %d" % world)
		check(AudioManager._theme == AudioManager.WORLD_THEMES[world - 1], "Familia mundo %d" % world)
	AudioManager._select_world(1)
	GameManager.mission_time = 10.0
	await get_tree().create_timer(0.2).timeout
	await shot("v2_guia")
	GameManager._complete_mission()
	check(bool(GameManager.last_result.new_unlock), "Primer triunfo desbloquea misión")
	await get_tree().create_timer(0.8).timeout
	await shot("v2_exito")
	await get_tree().create_timer(6.5).timeout
	check(GameManager.state == GameManager.State.MISSION_COMPLETE, "La historia espera al jugador")
	GameManager.continue_after_mission()
	GameManager._begin_mission(17)
	GameManager.world_changed.emit(17)
	GameManager._complete_mission()
	await get_tree().create_timer(0.6).timeout
	await shot("v2_final")
	GameManager.continue_after_mission()
	check(GameManager.mission == 18 and GameManager.world == 17, "Continuación infinita")
	GameManager.end_run("¡Se acabó el tiempo!")
	await get_tree().create_timer(1.0).timeout
	await shot("v2_reintento")
	print("STORY TEST: %d fallos" % failed)
	for player in AudioManager._players: player.stop()
	AudioManager._music.stop()
	AudioManager._previous.stop()
	await get_tree().process_frame
	get_tree().quit(failed)
