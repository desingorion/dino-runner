extends Node
var checks := 0
var failures := 0
var main: Node3D
var player: Player
var enemy: EnemyFire
var generator: WorldGenerator


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	player = main.get_node("Player")
	enemy = main.get_node("EnemyFire")
	generator = main.get_node("WorldGenerator")
	GameManager._set_state(GameManager.State.PLAYING)
	GameManager.set_physics_process(false)
	player.set_physics_process(false)
	generator.set_physics_process(false)
	enemy.set_physics_process(false)
	main.get_node("AirCombat").set_physics_process(false)
	main.get_node("Camera3D").set_physics_process(false)
	main.get_node("Camera3D").physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for world in [4, 20]:
		_world(world)
		for i in (6 if world == 4 else 8):
			generator._next_aerial = 0.0
			generator._spawn_aerial(GameManager.scroll_x, 0.01)
		var planes: Array[Obstacle] = []
		for target in generator._obstacles:
			if target.kind == Obstacle.Kind.PLANE:
				planes.append(target)
		_check(planes.size() == 4, "mundo %d: 4 aviones donde antes salían 2" % world)
		_check(absf(planes[0].position.y - planes[1].position.y) >= 3.9 and is_equal_approx(planes[1].position.x - planes[0].position.x, 6.0), "pareja separada en altura y distancia, mundo %d" % world)
		_clear_targets()
	_world(4)
	var plane := _plane(32.0)
	enemy._physics_process(1.0 / 60.0)
	var before := enemy.shots_fired
	_check(plane.muzzle_warning.visible and plane.gun_charge > 0.0, "luz de aviso antes del disparo")
	_advance(20)
	_check(enemy.shots_fired == before, "aviso dura al menos 0.33 segundos")
	_advance(8)
	_check(enemy.shots_fired == before + 1, "avión dispara al terminar aviso")
	_check(not plane.muzzle_warning.visible, "aviso se apaga al disparar")
	var direction: Vector3 = enemy._shots[0]["velocity"]
	player.position.y += 4.0
	_advance(75)
	_check(direction.is_equal_approx(enemy._shots[0]["velocity"]), "bala mantiene trayectoria, no persigue al dino")
	_check(GameManager.state == GameManager.State.PLAYING and enemy.hits == 0, "moverse de altura esquiva el disparo")
	_clear_targets()
	_world(4)
	plane = _plane(23.0)
	GameManager.size_multiplier = 2.0
	GameManager.size_target = 2.0
	player.set_size_factor(2.0)
	plane.position.y = enemy._player_center().y - 0.58
	enemy.clear_shots()
	GameManager.protection_left = 0.0
	enemy._launch(plane)
	var hits := enemy.hits
	_advance(50, false)
	_check(enemy.hits == hits + 1 and GameManager.size_target == 1.0 and GameManager.is_flying, "bala alcanza al dino inmóvil, reduce tamaño y mantiene vuelo")
	_check(_active() == 0 and GameManager.protection_left > 0.0, "impacto consume bala y concede protección")
	_clear_targets()
	_world(20)
	plane = _plane(22.0)
	GameManager.protection_left = 1000.0
	enemy._launch(plane)
	hits = enemy.hits
	_advance(50, false)
	_check(enemy.hits == hits and _active() == 0, "protección ignora daño y consume bala")
	enemy._launch(plane)
	var shot_position: Vector3 = enemy._shots[0]["node"].position
	GameManager.pause()
	enemy._physics_process(1.0)
	_check(shot_position.is_equal_approx(enemy._shots[0]["node"].position), "pausa congela balas enemigas")
	GameManager.resume()
	GameManager.audio_enabled = false
	GameManager.audio_changed.emit(false)
	enemy._launch(plane)
	_check(not enemy._voices.any(func(v: AudioStreamPlayer) -> bool: return v.playing), "silencio incluye disparos de aviones")
	enemy.clear_shots()
	var nodes := enemy.get_child_count()
	for i in EnemyFire.CAPACITY:
		enemy._launch(plane)
	_check(_active() == EnemyFire.CAPACITY and not enemy._launch(plane) and nodes == enemy.get_child_count(), "48 balas máximas sin crear nodos durante el fuego")
	enemy.clear_shots()
	_check(enemy._launch(plane) and _active() == 1, "reutiliza los proyectiles del pool")
	_world(19)
	_check(_active() == 0 and not plane.muzzle_warning.visible, "cambio de mundo limpia balas y avisos")
	before = enemy.shots_fired
	for i in 100:
		enemy._physics_process(1.0 / 60.0)
	_check(enemy.shots_fired == before, "aviones no disparan en mundo terrestre")
	_clear_targets()
	_world(4)
	plane = _plane(90.0)
	for i in 100:
		enemy._physics_process(1.0 / 60.0)
	_check(enemy.shots_fired == before and not plane.muzzle_warning.visible, "no dispara desde fuera de pantalla")
	plane.position.x = player.position.x - 10.0
	for i in 100:
		enemy._physics_process(1.0 / 60.0)
	_check(enemy.shots_fired == before, "avión que ya pasó no dispara por detrás")
	plane.position.x = player.position.x + 30.0
	enemy._physics_process(0.01)
	plane.smash()
	for i in 50:
		enemy._physics_process(1.0 / 60.0)
	_check(enemy.shots_fired == before and not plane.muzzle_warning.visible, "destruir avión cancela su disparo")
	_clear_targets()
	_world(4)
	plane = _plane(20.0)
	GameManager.protection_left = 0.0
	enemy._launch(plane)
	_advance(50, false)
	_check(GameManager.state == GameManager.State.GAME_OVER and _active() == 0, "impacto a tamaño normal termina partida y limpia el fuego")
	print("TEST ENEMY FIRE: %d verificaciones, %d fallos" % [checks, failures])
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)


func _world(number: int) -> void:
	GameManager.play_time = (number - 1) * 60.0 + 0.01
	GameManager._update_world()
	GameManager.reset_size()
	player.set_size_factor(1.0)
	player.position = Vector3(0, 6.0, 0)
	GameManager.scroll_x = 0.0
	GameManager.takeoff_left = 0.0
	GameManager.protection_left = 1000.0
	main.get_node("Camera3D")._blend = 1.0
	main.get_node("Camera3D")._update(0.0)
	main.get_node("Camera3D").reset_physics_interpolation()
	enemy.clear_shots()


func _plane(gap: float) -> Obstacle:
	var plane := load("res://scenes/world/obstacle.tscn").instantiate() as Obstacle
	plane.kind = Obstacle.Kind.PLANE
	plane.position = Vector3(player.position.x + gap, enemy._player_center().y - 0.58, 0)
	plane.approach_speed = 6.0 if GameManager.world == 4 else 10.0
	main.add_child(plane)
	plane.set_physics_process(false)
	return plane


func _advance(frames: int, move_planes := true) -> void:
	for i in frames:
		if GameManager.state != GameManager.State.PLAYING:
			return
		player.position.x += GameManager.scroll_speed(1.0) / 60.0
		GameManager.scroll_x = player.position.x
		if move_planes:
			for plane in get_tree().get_nodes_in_group("enemy_planes"):
				plane._physics_process(1.0 / 60.0)
		main.get_node("Camera3D")._update(1.0 / 60.0)
		main.get_node("Camera3D").reset_physics_interpolation()
		if move_planes:
			enemy._physics_process(1.0 / 60.0)
		else:
			enemy._update_shots(1.0 / 60.0, enemy._player_center())
			enemy._previous_center = enemy._player_center()


func _clear_targets() -> void:
	for node in get_tree().get_nodes_in_group("air_targets"):
		node.free()
	generator._obstacles.clear()


func _active() -> int:
	var count := 0
	for shot in enemy._shots:
		if float(shot["life"]) > 0.0:
			count += 1
	return count


func _check(ok: bool, label: String) -> void:
	checks += 1
	print("  %s  %s" % ["OK" if ok else "FAIL", label])
	if not ok:
		failures += 1
		push_error(label)
