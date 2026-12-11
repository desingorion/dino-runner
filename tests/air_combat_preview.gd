extends Node

func _ready() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await get_tree().process_frame
	GameManager.play_time = 1140.01
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager._update_world()
	GameManager.protection_left = 10000.0
	GameManager.takeoff_left = 0.0
	var player := main.get_node("Player") as Player
	player.set_dancing(false)
	player.position.y = 6.0
	main.get_node("Camera3D")._blend = 1.0
	var enemy := main.get_node("EnemyFire") as EnemyFire
	var warning_saved := false
	var first_shot := -1
	for frame in 900:
		await get_tree().process_frame
		if GameManager.state == GameManager.State.PAUSED:
			GameManager.resume()
		GameManager.protection_left = 10000.0
		if not warning_saved:
			for plane in get_tree().get_nodes_in_group("enemy_planes"):
				if plane.gun_charge > 0.0 and plane.gun_charge < 0.15:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("res://work/planes_warning.png")
					warning_saved = true
					break
		if first_shot < 0 and enemy.shots_fired > 0:
			first_shot = frame
			Input.action_press("move_up")
		if first_shot >= 0 and frame >= first_shot + 12:
			Input.action_release("move_up")
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://work/planes_fire.png")
			print("PREVIEW OK: active flight, %d planes, %d shots, arrows raised dino to %.2f" % [get_tree().get_nodes_in_group("enemy_planes").size(), enemy.shots_fired, player.position.y])
			GameManager._set_state(GameManager.State.MENU)
			main.queue_free()
			await get_tree().process_frame
			get_tree().quit()
			return
	push_error("No plane fire in preview")
	get_tree().quit(1)
