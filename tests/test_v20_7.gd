extends Node
var failures := 0
var checks := 0
var main: Node3D
var player: Player
var combat: AirCombat
var generator: WorldGenerator

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(2)
	player = main.get_node("Player")
	combat = main.get_node("AirCombat")
	generator = main.get_node("WorldGenerator")
	GameManager.audio_enabled = true
	_check(GameConfig.WORLDS.size() == 20 and GameConfig.world_for_time(1140.0) == 20, "20 mundos accesibles")
	GameManager._set_state(GameManager.State.PLAYING)
	player._rescue = {"pending": true}
	GameManager.rescue_active = true
	_world(4)
	await _frames(5)
	_check(GameManager.is_flying and player._rescue.is_empty() and not GameManager.rescue_active, "mundo 4 activa vuelo sin botella y cancela rescate")
	_check(not generator.hole_active, "vuelo sin hoyos ni plataformas")
	player.position.y = 5.0
	GameManager.takeoff_left = 0.0
	var y := player.position.y
	var before := combat.shots_fired
	Input.action_press("fire")
	await _frames(60)
	Input.action_release("fire")
	_check(combat.shots_fired - before >= 6 and combat.shots_fired - before <= 8, "espacio sostenido: 7 bolas por segundo")
	_check(absf(player.position.y - y) < 0.02, "espacio dispara sin subir")
	Input.action_press("move_up")
	await _frames(10)
	Input.action_release("move_up")
	_check(player.position.y > y + 0.5, "flecha arriba sube")
	y = player.position.y
	Input.action_press("move_down")
	await _frames(10)
	Input.action_release("move_down")
	_check(player.position.y < y - 0.5, "flecha abajo baja")
	Input.action_press("move_down")
	await _frames(150)
	Input.action_release("move_down")
	_check(player.position.y >= 1.24 and GameManager.is_flying, "mundo aéreo nunca aterriza ni corta vuelo al bajar")
	var relative := player.position.x - GameManager.scroll_x
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(player.position.x - GameManager.scroll_x > relative + 1.0, "flecha derecha avanza en pantalla")
	Input.action_press("move_left")
	await _frames(12)
	Input.action_release("move_left")
	_check(absf(player.position.x - GameManager.scroll_x - relative) < 0.1, "flecha izquierda retrocede")
	GameManager.flight_left = 0.001
	await _frames(10)
	_check(GameManager.is_flying, "vuelo de mundo 4 no caduca")
	combat.clear_shots()
	combat.shoot()
	var normal: Dictionary = combat._shots[0].duplicate()
	GameManager.collect_pickup(GameConfig.PickupType.GREEN_BILL)
	await _frames(35)
	combat.clear_shots()
	combat.shoot()
	_check(combat._shots[0]["damage"] > normal["damage"] and combat._shots[0]["radius"] > normal["radius"], "billete: fuego más grande y poderoso")
	_check(combat._giant_sound.data != combat._normal_sound.data, "sonido de fuego gigante distinto")
	combat.clear_shots()
	_clear_targets()
	GameManager.reset_size()
	player.set_size_factor(1.0)
	player.position.y = 5.0
	GameManager.protection_left = 10000.0
	var obstacle := _target(Obstacle.Kind.PLANE, player.position + Vector3(8.0, 0.45, 0))
	_check(not obstacle.take_fire(1) and obstacle.health == 2, "avión resiste una bola normal")
	_check(not obstacle.take_fire(1) and obstacle.take_fire(1), "tres impactos normales destruyen avión")
	obstacle = _target(Obstacle.Kind.PLANE, player.position + Vector3(8.0, 0.45, 0))
	_check(obstacle.take_fire(5), "fuego gigante destruye avión de un golpe")
	await _frames(20)
	_clear_targets()
	combat.clear_shots()
	var mouth := (player.get_node("Anim/Visual/HeadPivot") as Node3D).to_global(Vector3(0, 0.35, -0.88))
	obstacle = _target(Obstacle.Kind.CACTUS, Vector3(mouth.x + 5.0, mouth.y - 0.5, 0))
	combat.shoot()
	var destroyed := combat.targets_destroyed
	await _frames(15)
	_check(combat.targets_destroyed > destroyed, "bola sale de la boca y colisiona con objetivo")
	_check(AirCombat._segment_hit(Vector2(-20, 0), Vector2(20, 0), Vector2.ONE) >= 0, "colisión barrida detecta cruce a alta velocidad")
	combat.shoot()
	var shot_x: float = combat._shots[0]["node"].position.x
	GameManager.pause()
	await _frames(10)
	_check(is_equal_approx(combat._shots[0]["node"].position.x, shot_x), "pausa congela proyectiles")
	GameManager.resume()
	GameManager.audio_enabled = false
	for voice in combat._voices:
		voice.stop()
	combat.shoot()
	_check(not combat._voices.any(func(v: AudioStreamPlayer) -> bool: return v.playing), "silencio respeta efectos de fuego")
	_world(5)
	await _frames(2)
	_check(not GameManager.is_flying, "salir del mundo 4 restaura carrera")
	_world(19)
	await _frames(35)
	var skyline := main.get_node("MexicoSkyline") as MexicoSkyline
	_check(skyline.visible and skyline._monuments.size() == 4, "CDMX: cuatro monumentos presentes en mundo 19")
	_world(20)
	await _frames(5)
	_check(GameManager.is_flying and not skyline.visible, "mundo 20 activa vuelo y oculta CDMX")
	GameManager.size_multiplier = 3.0
	GameManager.size_target = 3.0
	GameManager.protection_left = 0.0
	_check(GameManager.register_hit() == GameManager.HitResult.SHRUNK and GameManager.is_flying, "golpe en batalla reduce tamaño y conserva vuelo")
	GameManager.protection_left = 10000.0
	var kinds := {}
	for i in 4:
		generator._next_aerial = 0.0
		generator._spawn_aerial(GameManager.scroll_x, 0.1)
		for spawned in generator._obstacles:
			kinds[spawned.kind] = true
	_check(kinds.has(Obstacle.Kind.BIRD) and kinds.has(Obstacle.Kind.PLANE) and kinds.has(Obstacle.Kind.CACTUS) and kinds.has(Obstacle.Kind.MISSILE), "batalla genera pájaros, aviones, cactus y misiles")
	var incoming: Obstacle = generator._obstacles.back()
	var old_x: float = incoming.position.x
	await _frames(5)
	_check(incoming.position.x < old_x, "obstáculos viajan hacia el dino")
	Input.action_press("fire")
	for i in 3600:
		await get_tree().process_frame
		GameManager.protection_left = 10000.0
		if i % 120 == 0:
			player.position.y = 2.0 + float((i / 120) % 5) * 1.4
	Input.action_release("fire")
	_check(GameManager.is_flying and GameManager.state == GameManager.State.PLAYING, "batalla sostenida durante 60 segundos")
	_check(combat._shots.size() == 40 and generator._obstacles.size() < 96, "pools y obstáculos acotados tras prueba larga")
	player._update_appearance()
	_check(player.get_node("Anim").visible, "dino visible sin parpadeo de protección")
	print("TEST V20.7: %d verificaciones, %d fallos" % [checks, failures])
	GameManager._set_state(GameManager.State.MENU)
	main.queue_free()
	await _frames(4)
	get_tree().quit(failures)

func _world(number: int) -> void:
	GameManager.play_time = (number - 1) * GameConfig.SECONDS_PER_WORLD + 0.01
	GameManager._update_world()
	GameManager.protection_left = 10000.0

func _target(kind: Obstacle.Kind, at: Vector3) -> Obstacle:
	var target := load("res://scenes/world/obstacle.tscn").instantiate() as Obstacle
	target.kind = kind
	target.position = at
	main.add_child(target)
	return target

func _clear_targets() -> void:
	for node in get_tree().get_nodes_in_group("air_targets"):
		node.queue_free()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	print("  %s  %s" % ["OK" if ok else "FAIL", label])
	if not ok:
		failures += 1
		push_error(label)

