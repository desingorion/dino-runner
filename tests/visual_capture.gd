extends Node
## Capturas de validación dentro del árbol normal del juego (user://captures).
## Uso: Godot --path . -- --visual-test [--worlds=1,4,9]
const DIR := "user://captures"
var _worlds := [1, 2, 3, 4, 5, 6, 7, 9, 12, 15, 17]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--worlds="):
			_worlds = Array(arg.get_slice("=", 1).split(",")).map(func(s: String) -> int: return int(s))
	DirAccess.make_dir_recursive_absolute(DIR)
	call_deferred("_run")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [DIR, name])

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _run() -> void:
	GameManager.pause_on_focus_loss = false
	await _frames(30)
	await _shot("00_menu")
	GameManager.start_run()
	GameManager.activate_invincibility(9999.0)
	await _frames(20)
	await _shot("01_intro_mision")
	for world in _worlds:
		if world != GameManager.mission:
			GameManager._begin_mission(world)
			GameManager.world_changed.emit(world)
			GameManager.mission_started.emit(world)
		for o in GameManager.objectives: o.target = 1000000  # que no termine durante la captura
		# Avanza rápido para que la pista se regenere con el bioma nuevo.
		Engine.time_scale = 4.0
		Input.action_press("sprint")
		await get_tree().create_timer(8.0, true, false, true).timeout
		Engine.time_scale = 1.0
		Input.action_release("sprint")
		await _frames(30)
		await _shot("world_%02d" % world)
	Input.action_press("sprint")
	await _frames(25)
	await _shot("turbo")
	Input.action_release("sprint")
	GameManager.pause()
	await _frames(20)
	await _shot("pausa")
	GameManager.resume()
	await _frames(5)
	for o in GameManager.objectives: o.target = 1
	await _frames(40)
	await _shot("mision_completada")
	print("Capturas visuales guardadas en ", ProjectSettings.globalize_path(DIR))
	get_tree().quit()
