extends Node3D
## Escena principal: al cargarse deja el juego en el menú, o arranca directo
## la carrera si venimos de "Reintentar".


func _ready() -> void:
	GameManager.enter_menu()
	if GameManager.consume_quick_restart():
		GameManager.start_run()
	# Rutas de validación activadas solo por argumentos de línea de comandos.
	if "--story-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/story_test.gd").new())
	elif "--asset-visual-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/asset_visual_test.gd").new())
	elif "--smoke-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/test_runner.gd").new())
	elif "--visual-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/visual_capture.gd").new())
	elif "--perf-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/perf_probe.gd").new())
	elif "--natural-test" in OS.get_cmdline_user_args():
		add_child(load("res://tests/natural_run.gd").new())
