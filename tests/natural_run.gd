extends Node
## Partida simulada: piloto automático que sigue el pasillo y recoge monedas.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.pause_on_focus_loss = false
	call_deferred("_run")
func _run() -> void:
	await get_tree().create_timer(0.5).timeout
	GameManager.start_run()
	GameManager.activate_invincibility(9999.0)
	Engine.time_scale = 3.0
	var t := 0.0
	var player := get_tree().current_scene.get_node("Player")
	while t < 60.0 and GameManager.state == GameManager.State.PLAYING:
		await get_tree().process_frame
		t += get_process_delta_time()
		var target := sin(t * 0.8) * 2.5
		Input.action_release("move_left"); Input.action_release("move_right")
		if player.position.x < target - 0.3: Input.action_press("move_right")
		elif player.position.x > target + 0.3: Input.action_press("move_left")
		if fmod(t, 4.0) < 1.5: Input.action_press("sprint")
		else: Input.action_release("sprint")
	Engine.time_scale = 1.0
	print("NATURAL state=%d mission=%d time=%.1f dist=%.0f coins=%d dodges=%d boost=%.1f bonus=%s" % [GameManager.state, GameManager.mission, GameManager.mission_time, GameManager.mission_distance, GameManager.mission_coins, GameManager.mission_dodges, GameManager.mission_boost_time, str(GameManager.last_result)])
	get_tree().quit()
