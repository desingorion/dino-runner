extends Node

func _ready() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await _frames(120)
	await _capture("classic_menu")
	var player := main.get_node("Player") as Player
	player.set_dancing(false)
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager.play_time = 0.1
	GameManager._update_world()
	GameManager.protection_left = 10000.0
	await _frames(90)
	await _capture("classic_day")
	GameManager.play_time = 30.0
	await _frames(60)
	await _capture("classic_night")
	GameManager.play_time = 180.1
	GameManager._update_world()
	GameManager.takeoff_left = 0.0
	player.position.y = 5.0
	Input.action_press("fire")
	await _frames(100)
	await _capture("classic_flight")
	GameManager.collect_pickup(GameConfig.PickupType.GREEN_BILL)
	await _frames(70)
	await _capture("classic_giant")
	Input.action_release("fire")
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await get_tree().process_frame
	print("CLASSIC VISUAL: menu, day, night, flight and giant captured")
	get_tree().quit()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		if GameManager.state == GameManager.State.PAUSED:
			GameManager.resume()

func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://work/" + label + ".png")
