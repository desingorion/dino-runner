extends Node
## Medición aproximada de rendimiento: FPS, draw calls y objetos durante una carrera.
## Uso: Godot --path . -- --perf-test [--label=nombre]
var _label := "run"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--label="): _label = arg.get_slice("=", 1)
	GameManager.pause_on_focus_loss = false
	call_deferred("_run")

func _run() -> void:
	var load_ms := Time.get_ticks_msec()
	for i in 30: await get_tree().process_frame
	GameManager.start_run()
	GameManager.activate_invincibility(999.0)
	var samples: Array[float] = []
	var draws := 0
	var objects := 0
	var t := 0.0
	var shot := false
	while t < 12.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if t > 2.0:
			samples.append(Engine.get_frames_per_second())
			draws = maxi(draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			objects = maxi(objects, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)))
		Input.action_press("sprint") if fmod(t, 3.0) < 1.5 else Input.action_release("sprint")
		if t > 6.0 and not shot:
			shot = true
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png("user://perf_%s.png" % _label)
	Input.action_release("sprint")
	var total := 0.0
	var low := 1000.0
	for s in samples:
		total += s; low = minf(low, s)
	var report := {
		"label": _label, "load_ms_to_menu": load_ms,
		"avg_fps": total / maxf(samples.size(), 1), "min_fps": low,
		"max_draw_calls": draws, "max_objects": objects,
		"nodes": get_tree().get_node_count(),
		"static_mem_mb": OS.get_static_memory_usage() / 1048576.0,
		"video_mem_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
	}
	print("PERF ", JSON.stringify(report))
	get_tree().quit()
