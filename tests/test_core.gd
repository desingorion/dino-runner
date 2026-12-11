extends SceneTree
# Pruebas V20.3: crecimiento, colores prioritarios, botellas, vuelo, inmunidad, golpes, pausa, mundo y noche
var main: Node
var player: Player
var gm
var g
var fails := 0
var passed := 0

func ck(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL "), m)
	if c: passed += 1
	else: fails += 1
func fr(n: int) -> void:
	for i in n: await physics_frame

func new_game(quiet := true) -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await process_frame
		await process_frame
	paused = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	player = main.get_node("Player"); g = main.get_node("WorldGenerator")
	await fr(3)
	gm.state = gm.State.PLAYING
	gm.state_changed.emit(gm.state)
	if quiet:
		g._next_obstacle = 1e9; g._next_hole_time = 1e9; g._next_coin = 1e9
		g._next_green = 1e9; g._next_purple = 1e9; g._next_block = 1e9; g._next_platform_time = 1e9
		for o in g._obstacles: o.queue_free()
		g._obstacles.clear()
		for c in g._coins: c.queue_free()
		g._coins.clear()
		for ch in g.get_children():
			if ch is BonusBlock: ch.queue_free()
	await fr(2)

func pickup(type: int, at := Vector3.INF) -> Coin:
	var c := load("res://scenes/world/coin.tscn").instantiate() as Coin
	c.coin_type = type as GameConfig.PickupType
	g.add_child(c)
	c.global_position = player.global_position if at == Vector3.INF else at
	return c

func obstacle_at_player(kind := 1) -> Obstacle:
	var o := load("res://scenes/world/obstacle.tscn").instantiate() as Obstacle
	o.kind = kind as Obstacle.Kind
	g.add_child(o)
	o.global_position = Vector3(player.global_position.x + 0.2, player.global_position.y, 0)
	return o

func _initialize() -> void: run()

func run() -> void:
	gm = root.get_node("GameManager")
	await new_game()

	print("# [4] Crecimiento 4% acumulativo (monedas reales)")
	var c1 := pickup(0)
	await fr(6)
	ck(gm.coins == 1 and is_equal_approx(gm.size_target, 1.04), "1 moneda -> 1.04x (coins=%d target=%.4f)" % [gm.coins, gm.size_target])
	for n in [5, 10, 20]:
		await new_game()
		for i in n:
			gm.collect_pickup(GameConfig.PickupType.BRONZE)
		await fr(10)
		var expected: float = pow(1.04, n)
		var h: float = GameConfig.DINO_HEIGHT * expected
		var vis: float = player._visual.scale.y * Player.MODEL_HEIGHT
		var hurt: BoxShape3D = player._hurt_shape.shape
		var feet_bottom: float = player._hurt_shape.position.y - hurt.size.y * 0.5
		ck(absf(gm.size_multiplier - expected) < 1e-4, "%2d monedas -> %.4fx (obtenido %.4f)" % [n, expected, gm.size_multiplier])
		ck(absf(vis - h) < 1e-3 and absf(hurt.size.y - h) < 1e-3 and absf(feet_bottom) < 1e-4, "   escala visual %.3f, hitbox %.3f, base en el suelo (%.5f)" % [vis, hurt.size.y, feet_bottom])
	ck(not gm.is_feroz, "las monedas conservan el estado verde aunque aumenten el tamaño")
	print("# [5] El aterrizaje no cancela el crecimiento")
	await new_game()
	for i in 5: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(10)
	var before: float = player._visual.scale.y
	Input.action_press("jump"); await fr(2); Input.action_release("jump")
	await fr(20)
	var airborne := not player.is_on_floor()
	await fr(100)
	ck(airborne and player.is_on_floor(), "salta y aterriza")
	ck(is_equal_approx(player._visual.scale.y, before) and is_equal_approx(gm.size_multiplier, pow(1.04, 5)), "tras aterrizar la escala sigue siendo %.4f" % player._visual.scale.y)
	ck(not "_squash" in player and not player.has_method("_squash"), "player.gd ya no tiene _squash(): ninguna animación toca la escala")

	print("# [6] Billetes: visibles, recogibles y funcionales")
	await new_game()
	for t in [3, 4, 5]:
		var c := pickup(t, Vector3(500, 0, 0))
		await fr(2)
		var meshes := 0; var labels := 0
		for ch in c.get_node("Pivot").get_children():
			if ch is MeshInstance3D: meshes += 1
			if ch is Label3D: labels += 1
		ck(meshes >= 1, "tipo %d tiene geometria (%d mallas, %d etiquetas)" % [t + 1, meshes, labels])
		c.queue_free()
	var s0: int = gm.score
	pickup(3); await fr(6)
	ck(gm.green_bills == 1 and is_equal_approx(gm.size_target, 7.0) and gm.is_feroz, "verde: gigante 7x y feroz")
	await fr(40)
	ck(absf(gm.size_multiplier - 7.0) < 1e-3, "el tamano llega a 7x (%.3f)" % gm.size_multiplier)
	ck(gm.score - s0 >= 50, "verde suma 50 puntos (valor 5 x 10)")
	await new_game()
	pickup(4); await fr(6)
	ck(gm.purple_bills == 1 and gm.is_flying and absf(gm.flight_left - 45.0) < 0.2, "morado: vuelo de 45 s (%.2f)" % gm.flight_left)
	await new_game()
	pickup(5); await fr(6)
	ck(gm.cups == 1 and gm.is_invincible and absf(gm.invincibility_left - 20.0) < 0.2, "copa ORO: inmunidad 20 s (%.2f)" % gm.invincibility_left)

	print("# [9] Vuelo: subir, bajar y moverse")
	await new_game()
	pickup(4); await fr(30)
	var y0: float = player.position.y
	Input.action_press("jump"); await fr(30); Input.action_release("jump")
	var y1: float = player.position.y
	ck(y1 > y0 + 1.0, "subir con salto/arriba (%.2f -> %.2f)" % [y0, y1])
	var vy_hover: float = player.velocity.y
	await fr(30)
	ck(absf(player.position.y - y1) < 0.05, "sin gravedad: se queda suspendido (dy=%.3f)" % (player.position.y - y1))
	Input.action_press("move_down"); await fr(20); Input.action_release("move_down")
	ck(player.position.y < y1 - 1.0, "bajar con la flecha abajo (%.2f)" % player.position.y)
	var ox: float = player.position.x - gm.scroll_x
	Input.action_press("move_right"); await fr(30); Input.action_release("move_right")
	var dxr: float = player.position.x - gm.scroll_x - ox
	ck(dxr > 4.0 and dxr < 5.0, "movimiento lateral en vuelo ~9 col/s (%.2f col en 0.5 s)" % dxr)
	Input.action_press("move_right"); await fr(1)
	var turbo: bool = gm.scroll_speed(1.0) > 0.0
	Input.action_release("move_right")

	print("# [13] Penalizaciones fieles al Excel V16")
	await new_game()
	for i in 5: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(10)
	var ob := obstacle_at_player()
	await fr(6)
	ck(gm.state == gm.State.PLAYING and is_equal_approx(gm.size_multiplier, 1.0), "tamano > 1.1x: el golpe devuelve a 1x y sigue vivo (%.3f)" % gm.size_multiplier)
	ck(absf(gm.protection_left - 1.5) < 0.2, "protege 1.5 s tras el golpe (%.2f)" % gm.protection_left)
	await fr(30)
	ck(not is_instance_valid(ob) or ob.is_queued_for_deletion(), "el obstaculo golpeado desaparece")
	var ob2 := obstacle_at_player(2)
	await fr(6)
	ck(gm.state == gm.State.PLAYING, "durante la proteccion no hay penalizacion duplicada")
	await new_game()
	obstacle_at_player(); await fr(6)
	ck(gm.state == gm.State.GAME_OVER, "tamano 1x: un cactus termina la partida")
	await new_game()
	gm.collect_pickup(GameConfig.PickupType.BRONZE); gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(10)
	obstacle_at_player(2); await fr(6)
	ck(gm.state == gm.State.GAME_OVER, "tamano 1.08x (<= 1.1x): tambien es mortal (umbral del VBA)")
	await new_game()
	pickup(4); await fr(5)
	obstacle_at_player(); await fr(6)
	ck(gm.state == gm.State.PLAYING and gm.is_flying, "con la proteccion de 0.6 s del billete no pasa nada")
	await fr(50)
	obstacle_at_player(); await fr(6)
	ck(gm.state == gm.State.GAME_OVER and not gm.is_flying, "volando a 1x: el golpe corta el vuelo y es mortal")
	await new_game()
	pickup(4); for i in 5: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(50)
	obstacle_at_player(); await fr(6)
	ck(gm.state == gm.State.PLAYING and not gm.is_flying and is_equal_approx(gm.size_multiplier, 1.0), "volando y grande: pierde vuelo y tamano, sigue vivo")
	await new_game()
	pickup(5); await fr(5)
	for i in 5: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(5)
	var imm_obs := obstacle_at_player(); await fr(8)
	ck(gm.state == gm.State.PLAYING and gm.size_multiplier > 1.1, "inmune: el obstaculo no penaliza ni encoge")
	ck(is_instance_valid(imm_obs) and not imm_obs.is_queued_for_deletion(), "inmune: el obstaculo no se destruye (como en el VBA)")

	print("# [3] Pausa congela los cronometros")
	await new_game()
	pickup(4); pickup(5, player.global_position + Vector3(0, 0, 0))
	await fr(10)
	var pt: float = gm.play_time; var fl: float = gm.flight_left; var im: float = gm.invincibility_left
	var wt: float = gm.world_time_left()
	gm.pause(); await fr(60)
	ck(is_equal_approx(gm.play_time, pt) and is_equal_approx(gm.flight_left, fl) and is_equal_approx(gm.invincibility_left, im) and is_equal_approx(gm.world_time_left(), wt), "pausa: tiempo %.2f, vuelo %.2f, inmunidad %.2f, mundo %.2f sin cambios" % [gm.play_time, gm.flight_left, gm.invincibility_left, gm.world_time_left()])
	gm.resume(); await fr(30)
	ck(gm.flight_left < fl and gm.invincibility_left < im, "al reanudar vuelven a correr")

	print("# [14] Cambio de mundo conserva efectos")
	await new_game()
	gm.play_time = 59.95
	for i in 4: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	pickup(4); pickup(5)
	await fr(5)
	var score_b: int = gm.score; var coins_b: int = gm.coins; var size_b: float = gm.size_multiplier
	await fr(20)
	ck(gm.world == 2, "cruza al mundo 2 sin reiniciar")
	ck(gm.is_flying and gm.is_invincible and gm.coins == coins_b and absf(gm.size_multiplier - size_b) < 1e-4 and gm.score >= score_b, "conserva vuelo, inmunidad, monedas (%d), tamano (%.3f) y puntos" % [gm.coins, gm.size_multiplier])

	print("# Velocidad y transiciones de mundo")
	var v_a: float = GameConfig.scroll_speed(100.0, 10, 59.99, 1.0)
	var v_b: float = GameConfig.scroll_speed(100.0, 10, 60.00, 1.0)
	var v_c: float = GameConfig.scroll_speed(100.0, 10, 44.99, 1.0)
	var v_d: float = GameConfig.scroll_speed(100.0, 10, 45.00, 1.0)
	var v_e: float = GameConfig.scroll_speed(100.0, 10, 59.0, 1.0)
	ck(is_equal_approx(v_a, v_e) and absf(v_b / v_a - 1.16 / 1.12) < 1e-6 and absf(v_d / v_c - 1.12 / 1.08) < 1e-6, "la velocidad no depende del mundo: solo el paso de +0.04 cada 15 s del VBA (x%.4f en el seg. 60 y x%.4f en el 45)" % [v_b / v_a, v_d / v_c])
	print("# Ciclo dia/noche (independiente de los mundos)")
	ck(GameConfig.night_amount(14.0) == 0.0 and GameConfig.night_amount(18.0) == 1.0 and GameConfig.night_amount(44.0) == 1.0 and GameConfig.night_amount(48.5) == 0.0, "noche desde el segundo 15 (transicion 3 s) hasta el 45")
	ck(GameConfig.night_amount(15.0 + 60.0 + 5.0) == 1.0, "el ciclo se repite cada 60 s, sin relacion con el mundo")
	await new_game()
	gm.play_time = 5.0
	gm.collect_pickup(GameConfig.PickupType.GREEN_BILL)
	await fr(2)
	player._update_appearance()
	ck(gm.is_feroz and player._body_material.albedo_color.r > player._body_material.albedo_color.g,
			"el 7x vuelve rojo al dinosaurio inmediatamente")
	ck(not player._body_material.emission_enabled, "de dia el 7x rojo no es fosforescente")
	gm.collect_pickup(GameConfig.PickupType.CUP)
	await fr(2)
	player._update_appearance()
	ck(gm.is_invincible and player._body_material.albedo_color.r > player._body_material.albedo_color.g * 2.0,
			"el 7x sigue rojo aun cuando coincide con inmunidad")
	await new_game()
	gm.play_time = 30.0; await fr(5)
	ck(player._body_material.emission_enabled and player._body_material.emission_energy_multiplier >= 1.0, "el dinosaurio es fosforescente verde de noche (%.2f)" % player._body_material.emission_energy_multiplier)
	gm.collect_pickup(GameConfig.PickupType.GREEN_BILL); await fr(40)
	ck(player._body_material.emission.r > player._body_material.emission.g and player._accent_material.albedo_color.r > player._accent_material.albedo_color.g, "el gigante es rojo fosforescente completo durante la noche")
	await new_game()
	gm.play_time = 5.0
	gm.collect_pickup(GameConfig.PickupType.CUP)
	await fr(2)
	player._update_appearance()
	ck(player._body_material.albedo_color.r > 0.9 and player._body_material.albedo_color.g > 0.6,
			"la inmunidad vuelve dorado al dinosaurio")
	ck(not player._body_material.emission_enabled, "la inmunidad dorada no es fosforescente de dia")
	gm.play_time = 30.0
	player._update_appearance()
	ck(not player._body_material.emission_enabled and player._body_material.albedo_color.g > 0.6,
			"la inmunidad sigue dorada y sin fosforescencia durante la noche")

	print("# Camara adaptable al crecimiento")
	await new_game()
	var cam: Camera3D = main.get_node("Camera3D")
	await fr(120)
	var fov0: float = cam.fov
	gm.collect_pickup(GameConfig.PickupType.GREEN_BILL); await fr(120)
	ck(cam.fov > fov0 + 0.5, "la vista se abre con el tamano (fov %.2f -> %.2f)" % [fov0, cam.fov])

	print("# [15] Reiniciar limpia todos los estados")
	await new_game()
	pickup(3); pickup(4); pickup(5)
	for i in 3: gm.collect_pickup(GameConfig.PickupType.BRONZE)
	await fr(10)
	gm.restart()
	await process_frame
	await process_frame
	await fr(6)
	var m2 = current_scene
	var p2: Player = m2.get_node("Player")
	ck(gm.size_multiplier == 1.0 and gm.size_target == 1.0 and not gm.is_flying and not gm.is_invincible and gm.protection_left == 0.0 and gm.coins == 0 and gm.green_bills == 0 and gm.purple_bills == 0 and gm.cups == 0 and not gm.rescue_active, "GameManager limpio tras reiniciar")
	ck(is_equal_approx(p2.size_factor, 1.0) and gm.score < 100, "dinosaurio nuevo a 1x y puntos reiniciados (%d)" % gm.score)

	print("\nRESULTADO CORE: %d OK, %d FALLOS" % [passed, fails])
	quit(fails)
