extends Node
var checks := 0
var failures := 0

func _ready() -> void:
	# Inspect the source scene before _ready: the classic geometry is editor-visible.
	var source := load("res://scenes/player/player.tscn").instantiate() as Player
	var visual := source.get_node("Anim/Visual")
	_check((visual.get_node("Body") as MeshInstance3D).mesh is BoxMesh and (visual.get_node("HeadPivot/Head") as MeshInstance3D).mesh is BoxMesh, "cuerpo y cabeza clásicos editables en la escena")
	_check(visual.has_node("HeadPivot/MouthFront") and visual.has_node("HeadPivot/NostrilLeft"), "retoques de cara visibles sin ejecutar el juego")
	var source_children := visual.get_child_count()
	source.free()
	GameManager.nickname = "JONATHAN"
	var main := load("res://scenes/main.tscn").instantiate() as Node3D
	add_child(main)
	await _frames(70)
	var player := main.get_node("Player") as Player
	var menu := main.get_node("UI/StartScreen")
	var hero := menu.get_node("Hero") as Control
	_check(player.get_node("Anim/Visual").get_child_count() == source_children, "no añade panza ni formas redondeadas al arrancar")
	_check(player._body_material.disable_receive_shadows, "acabado del dino evita rayas de autosombra")
	_check(menu.visible and menu._nick_edit.text == "JONATHAN" and menu._profile_initial.text == "J", "menú recupera nombre e inicial del jugador")
	_check(menu._world_selector.item_count == 20, "selector conserva los 20 mundos")
	menu._world_selector.select(19)
	menu._world_selector.item_selected.emit(19)
	_check(GameManager.selected_world == 20, "seleccionar mundo 20 actualiza el inicio de partida")
	menu._nick_edit.text = "DINOCORREDORX"
	menu._nick_edit.text_changed.emit(menu._nick_edit.text)
	_check(menu._profile_initial.text == "D" and menu._dance_tag.text.contains("DINOCORREDOR") and menu._nick_edit.text.length() == 12, "escribir actualiza inicial y saludo")
	GameManager.scores = [{"name": "DINOCORREDORX", "score": 123456789}, {"name": "JONATHAN", "score": 14684}]
	menu._refresh_ranking()
	await _frames(3)
	var row: Node = menu._ranking_rows.get_node("Rank1/Columns")
	var runner := row.get_node("Runner") as Label
	var score := row.get_node("Score") as Label
	_check(runner.text == "DINOCORREDOR" and score.text == "123456789", "tabla conserva nombres largos y puntajes")
	_check(runner.get_global_rect().end.x <= score.get_global_rect().position.x, "nombre y puntaje no se superponen")
	_check(hero.get_global_rect().encloses(menu._play_button.get_global_rect()) and hero.get_global_rect().encloses(menu._ranking_rows.get_global_rect()), "botón y récords caben dentro de la tarjeta")
	var edit_rect: Rect2 = menu._nick_edit.get_global_rect()
	var world_rect: Rect2 = menu._world_selector.get_global_rect()
	_check(edit_rect.end.y <= world_rect.position.y and world_rect.end.y <= menu._play_button.get_global_rect().position.y, "campos de registro separados sin superposición")
	GameManager.audio_changed.emit(false)
	_check(menu._sound_button.text == "SONIDO DESACTIVADO", "botón refleja el silencio")
	GameManager.audio_changed.emit(true)
	menu._nick_edit.text = "JONATHAN"
	menu._play_button.pressed.emit()
	await _frames(200)
	_check(GameManager.state == GameManager.State.PLAYING and GameManager.world == 20 and GameManager.is_flying, "botón inicia el mundo elegido con vuelo automático")
	_check(not menu.visible and not player._dancing, "inicio oculta registro y termina baile")
	print("CLASSIC MENU: %d verificaciones, %d fallos" % [checks, failures])
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await _frames(3)
	get_tree().quit(failures)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	print("%s %s" % ["OK" if ok else "FAIL", label])
	if not ok:
		failures += 1
		push_error(label)
