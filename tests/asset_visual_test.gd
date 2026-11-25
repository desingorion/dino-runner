extends Node
## Galería rápida para revisar assets externos y controles de volumen.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.pause_on_focus_loss = false
	call_deferred("_run")

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/%s.png" % name)

func _run() -> void:
	await _frames(15)
	GameManager.start_run()
	GameManager.activate_invincibility(9999.0)
	var generator := get_tree().current_scene.find_child("WorldGenerator", true, false) as WorldGenerator
	for world in [1, 5, 9, 13, 17]:
		GameManager._begin_mission(world)
		GameManager.world_changed.emit(world)
		GameManager.mission_started.emit(world)
		for segment in generator._segments:
			segment.randomize_scenery()
		await _frames(20)
		await _shot("assets_world_%02d" % world)
	print("Galería de assets completada")
	get_tree().quit()
