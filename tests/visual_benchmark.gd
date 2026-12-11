extends Node
## Actual rendered-frame timing (not headless/fixed-fps). No scores are saved.
var frame_times: Array[float] = []
var slow_frames: Array[Dictionary] = []

func _ready() -> void:
	var options := {}
	for arg in OS.get_cmdline_user_args():
		if arg.contains("="):
			options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var world := int(options.get("world", 4))
	var output := String(options.get("output", "res://work/benchmark"))
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await get_tree().process_frame
	GameManager.play_time = (world - 1) * 60.0 + 3.0
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager._update_world()
	GameManager.protection_left = 10000.0
	var player := main.get_node("Player") as Player
	player.set_dancing(false)
	main.get_node("Camera3D")._blend = 1.0
	if world == 4 or world == 20:
		GameManager._activate_flight()
		player.position.y = 5.0
		GameManager.takeoff_left = 0.0
		Input.action_press("fire")
	if options.has("giant"):
		GameManager.collect_pickup(GameConfig.PickupType.GREEN_BILL)
	var frames := int(options.get("frames", 420))
	var last := Time.get_ticks_usec()
	var draws := 0
	var max_nodes := 0
	var max_bullets := 0
	var enemy := main.get_node("EnemyFire") as EnemyFire
	for i in frames:
		await get_tree().process_frame
		if GameManager.state == GameManager.State.PAUSED:
			GameManager.resume()
		GameManager.protection_left = 10000.0
		var now := Time.get_ticks_usec()
		if i > 120:
			frame_times.append((now - last) / 1000.0)
			if (now - last) > 35000:
				slow_frames.append({"frame": i, "ms": (now - last) / 1000.0, "time": GameManager.play_time, "size": GameManager.size_multiplier})
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			max_nodes = maxi(max_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		var active_bullets := 0
		for shot in enemy._shots:
			if float(shot["life"]) > 0.0:
				active_bullets += 1
		max_bullets = maxi(max_bullets, active_bullets)
		last = now

	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output + ".png")
	Input.action_release("fire")
	frame_times.sort()
	var mean := 0.0
	for value in frame_times:
		mean += value
	mean /= maxf(frame_times.size(), 1)
	var result := {"enemy_shots": enemy.shots_fired, "enemy_bullets_max": max_bullets, "slow_frames": slow_frames, "world": world, "frames": frame_times.size(), "mean_ms": mean, "average_fps": 1000.0 / maxf(mean, 0.001), "p95_ms": frame_times[int(frame_times.size() * 0.95)], "p99_ms": frame_times[int(frame_times.size() * 0.99)], "max_ms": frame_times.back(), "draw_calls_max": draws, "nodes_max": max_nodes, "renderer": RenderingServer.get_video_adapter_name()}
	var file := FileAccess.open(output + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("BENCHMARK ", JSON.stringify(result))
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()
