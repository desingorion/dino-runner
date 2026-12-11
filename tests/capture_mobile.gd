extends Node
## Capturas de la UI móvil a la resolución de la ventana (no cambia los récords guardados):
## godot --path . --resolution 2400x1080 res://tests/capture_mobile.tscn -- out=work/cap [world=4]
var out := "user://cap"
var world := 1

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
		elif arg.begins_with("world="):
			world = int(arg.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	var saved_scores: Array = GameManager.scores.duplicate(true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	(main.get_node("UI/TouchControls") as TouchControls).force_visible = true
	await _frames(40)
	_shot("0_credits")
	await _frames(200)
	_shot("1_menu")
	GameManager.selected_world = world
	GameManager.start_run()
	await _frames(260)
	_shot("2_hud")
	GameManager.pause()
	await _frames(30)
	_shot("3_pause")
	GameManager.resume()
	await _frames(5)
	GameManager.score = 1234
	GameManager.end_run()
	await _frames(150)
	_shot("4_gameover")
	GameManager.scores = saved_scores
	GameManager.highscore = int(saved_scores[0]["score"]) if not saved_scores.is_empty() else 0
	GameManager._save()
	get_tree().quit()

func _shot(name: String) -> void:
	RenderingServer.force_draw()
	var size := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png("%s/%s_w%d_%dx%d.png" % [out, name, world, int(size.x), int(size.y)])

func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
