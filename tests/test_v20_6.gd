extends Node
## Prueba V20.6 (escena): arreglos integrados de V20.5 (zambullida en vuelo, salto del
## gigante, emisión al morir) y novedades (brillitos del dino dorado, batería de 8 compases).

var failures := 0


func _ready() -> void:
	var main_scene := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	add_child(main_scene)
	await get_tree().process_frame
	var player := main_scene.get_node("Player") as Player
	var g := get_tree().get_first_node_in_group("world_generator")
	var gm := GameManager

	# 1) Zambullirse volando sobre un agujero ya no mata: corta el vuelo y sale la escalera.
	await gm.start_run()
	g._next_hole_time = 1e9
	gm.invincibility_left = 0.0
	gm.collect_pickup(GameConfig.PickupType.PURPLE_BILL)
	await _frames(30)
	_check(gm.is_flying, "vuela con la botella")
	gm.protection_left = 60.0   # sin golpes de cactus aéreos durante la prueba
	player.position.y = 1.2
	g.hole_width = 7.5
	g.hole_active = true
	g.hole_x = player.position.x + 4.0
	var rescued := false
	Input.action_press("move_down")
	for i in 600:
		await get_tree().physics_frame
		if gm.rescue_active:
			rescued = true
			break
		if gm.state != gm.State.PLAYING:
			break
	Input.action_release("move_down")
	_check(rescued and gm.state == gm.State.PLAYING, "zambullida sobre agujero: escalera topo en vez de muerte (estado=%d)" % gm.state)
	for i in 900:
		await get_tree().physics_frame
		if not gm.rescue_active:
			break
	_check(not gm.rescue_active and gm.state == gm.State.PLAYING, "sale vivo de la escalera tras la zambullida")

	# 2) El gigante rojo salta alto durante todo el estado, aunque baje de 6.5x.
	_check(GameConfig.jump_rows_for(5.0, true) == GameConfig.JUMP_ROWS_BIG, "gigante con 5x salta 7 filas")
	_check(GameConfig.jump_rows_for(5.0, false) == GameConfig.JUMP_ROWS, "dino normal salta lo normal")

	# 3) Dino dorado: brillitos blancos encendidos (y apagados sin inmunidad).
	gm.protection_left = 0.0
	gm.collect_pickup(GameConfig.PickupType.CUP)
	await _frames(5)
	_check(player._glitter.emitting, "brillitos blancos con el dino dorado")
	gm.invincibility_left = 0.0
	await _frames(5)
	_check(not player._glitter.emitting, "sin brillitos al terminar la inmunidad")

	# 4) Batería: la frase recorre 8 compases (128 semicorcheas) antes de repetirse.
	var audio := main_scene.get_node("SuspenseAudio") as SuspenseAudio
	var seen := {}
	audio._step = -1
	for i in int(SuspenseAudio.MIX_RATE * 16.0):
		audio._drum_kit(0.0)
		seen[audio._step] = true
	_check(seen.size() == 16 * SuspenseAudio.PHRASE_BARS, "batería: frase de 8 compases (%d pasos)" % seen.size())

	# 5) Al morir se apagan cuerpo y acento y se ocultan los colmillos.
	gm.play_time = 30.0
	gm.protection_left = 0.0
	gm.end_run()
	await _frames(3)
	_check(not player._accent_material.emission_enabled and not player._fang_left.visible, "al morir no queda brillo ni colmillos")

	print("TEST V20.6: %s" % ("OK" if failures == 0 else "%d FALLOS" % failures))
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failures += 1
		push_error("V20.6: " + label)
