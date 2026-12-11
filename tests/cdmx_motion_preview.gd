extends Node
func _ready() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await get_tree().process_frame
	GameManager.play_time = 1080.01
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager._update_world()
	GameManager.protection_left = 1000.0
	var player := main.get_node("Player") as Player
	player.set_dancing(false)
	main.get_node("Camera3D")._blend = 1.0
	for frame in 601:
		await get_tree().process_frame
		if GameManager.state == GameManager.State.PAUSED:
			GameManager.resume()
		GameManager.protection_left = 1000.0
		if frame in [12, 180, 360, 540]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://work/motion_%03d.png" % frame)
			var skyline := main.get_node("MexicoSkyline") as MexicoSkyline
			var camera := main.get_node("Camera3D") as Camera3D
			var projected: Array[float] = []
			for model in skyline._monuments:
				projected.append(camera.unproject_position(model.position).x)
			print("MOTION FRAME ", frame, " / projected landmark x: ", projected)
	print("CDMX MOTION PREVIEW OK")
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()
