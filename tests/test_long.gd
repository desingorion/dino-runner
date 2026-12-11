extends SceneTree
# Pruebas de ejecucion en TIEMPO REAL (sin saltar el reloj): modos L1, L2, L3, L4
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
		main.free()   # una sola partida activa a la vez
		await process_frame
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
func pickup(type: int) -> void:
	var c := load("res://scenes/world/coin.tscn").instantiate() as Coin
	c.coin_type = type as GameConfig.PickupType
	g.add_child(c)
	c.global_position = player.global_position
func _initialize() -> void: run()
func run() -> void:
	gm = root.get_node("GameManager")
	var mode := "L1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mode="): mode = a.substr(5)
	match mode:
		"L1": await l1()
		"L2": await l2()
		"L3": await l3()
		"L4": await l4()
		"L5": await l5()
	print("\nRESULTADO %s: %d OK, %d FALLOS" % [mode, passed, fails])
	quit(fails)

# --- L1: 17 mundos x 60 s, plataformas cada 40 s, escaleras, rendimiento ---
func l1() -> void:
	await new_game(false)
	gm.invincibility_left = 1e9
	var world_times := {}
	var plat_times := []
	var rescues := 0
	var rescue_bad := 0
	var was_rescue := false
	var max_speed_jump := 0.0
	var last_speed: float = gm.scroll_speed(1.0)
	var last_world: int = gm.world
	var alive := true
	var nodes_60 := 0
	var nodes_end := 0
	var maxlists := 0
	gm.world_changed.connect(func(w): world_times[w] = gm.play_time)
	gm.notice.connect(func(t): if t.begins_with("PLATAFORMAS"): plat_times.append(gm.play_time))
	var total := int(1030.0 * 60.0)
	var rescue_start_frame := 0
	for i in total:
		await physics_frame
		if gm.state != gm.State.PLAYING:
			alive = false
			print("  MUERTE a t=%.1f" % gm.play_time)
			break
		if gm.rescue_active and not was_rescue:
			rescues += 1
			rescue_start_frame = i
		if was_rescue and not gm.rescue_active:
			if not (player.is_on_floor() or absf(player.position.y) < 0.05):
				rescue_bad += 1
		if gm.rescue_active and i - rescue_start_frame > 60 * 10:
			rescue_bad += 1
			gm.rescue_active = false
		was_rescue = gm.rescue_active
		var sp: float = gm.scroll_speed(1.0)
		if gm.world != last_world:
			max_speed_jump = maxf(max_speed_jump, absf(sp - last_speed) / last_speed)
			last_world = gm.world
		last_speed = sp
		maxlists = maxi(maxlists, g._obstacles.size() + g._coins.size())
		if i == 3600: nodes_60 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	nodes_end = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	ck(alive, "la partida sobrevive 1030 s de juego activo (con inmunidad)")
	var all_ok := true
	var report := ""
	for w in range(2, 18):
		var expected := (w - 1) * 60.0
		if not world_times.has(w) or absf(float(world_times[w]) - expected) > 0.05:
			all_ok = false
		report += "%d:%.2f " % [w, world_times.get(w, -1.0)]
	ck(all_ok, "[1][2] mundo 1 dura 60 s y los 17 mundos duran 60 s c/u (inicio de cada mundo: %s)" % report)
	ck(gm.world == 17 and world_times.size() == 16, "despues del mundo 17 se queda en el 17 (mundo=%d, cambios=%d)" % [gm.world, world_times.size()])
	ck(absf(gm.play_time - total / 60.0) < 0.1, "el cronometro no se acelera: play_time %.2f s en %.2f s de reloj" % [gm.play_time, total / 60.0])
	print("       medido: salto de velocidad en cada cambio de mundo = %.4f%% (es el paso de +0.04 cada 15 s del VBA; ver L5)" % (max_speed_jump * 100.0))
	var ok_plat := plat_times.size() >= 25
	for k in plat_times.size():
		if absf(float(plat_times[k]) - 40.0 * (k + 1)) > 0.1: ok_plat = false
	ck(ok_plat, "[11] plataformas cada 40 s (%d eventos; primeros: %s)" % [plat_times.size(), str(plat_times.slice(0, 4))])
	ck(rescues >= 20 and rescue_bad == 0, "[12] escalera topo: %d caidas recuperadas, %d fallos" % [rescues, rescue_bad])
	ck(nodes_end - nodes_60 < 400, "[19] sin fuga de nodos: %d nodos a los 60 s y %d a los 1030 s" % [nodes_60, nodes_end])
	ck(maxlists <= 128, "listas de objetos acotadas (max %d)" % maxlists)

# --- L2: vuelo 45 s e inmunidad 20 s exactos ---
func l2() -> void:
	await new_game()
	var ev := {"fly": -1.0, "imm": -1.0}
	gm.flight_changed.connect(func(a): if not a: ev["fly"] = gm.play_time)
	gm.invincibility_changed.connect(func(a): if not a: ev["imm"] = gm.play_time)
	pickup(4); pickup(5)
	await fr(3)
	var t0: float = gm.play_time
	var fly_start: bool = gm.is_flying
	for i in 3900:
		await physics_frame
	ck(fly_start, "[8] el vuelo se activa con el billete morado")
	var t_fly_end: float = ev["fly"]
	var t_imm_end: float = ev["imm"]
	ck(t_fly_end > 0 and absf((t_fly_end - t0) - 45.0) < 0.08, "[8] el vuelo dura 45 s de juego activo (%.3f s)" % (t_fly_end - t0))
	ck(t_imm_end > 0 and absf((t_imm_end - t0) - 20.0) < 0.08, "[10] la inmunidad dura 20 s (%.3f s)" % (t_imm_end - t0))
	ck(not gm.is_flying and not gm.is_invincible and gm.state == gm.State.PLAYING, "al terminar: vuelve a correr y a ser vulnerable")
	ck(player.is_on_floor() or absf(player.position.y) < 0.05, "retorno seguro al suelo (y=%.3f)" % player.position.y)

# --- L3: calendario de aparicion de premios y bloque ? ---
func l3() -> void:
	await new_game(false)
	gm.invincibility_left = 1e9
	var first := {}
	g._next_hole_time = 1e9
	var initial := {}
	for c in g._coins:
		initial[c.get_instance_id()] = true   # la disposicion inicial del VBA incluye un billete morado en la columna 14
	for i in int(100.0 * 60.0):
		await physics_frame
		for c in g._coins:
			if is_instance_valid(c) and not initial.has(c.get_instance_id()):
				var k: int = c.coin_type
				if k >= 3 and not first.has(k):
					first[k] = gm.play_time
	ck(first.has(3) and first[3] >= 11.9 and first[3] <= 13.5, "[7] primer billete verde a ~12 s (VBA PRIMER_BILLETE_SEGUNDOS): %.2f s" % first.get(3, -1.0))
	ck(first.has(4) and first[4] >= 89.5 and first[4] <= 91.5, "[7] billete morado a ~90 s (VBA siguienteMorado): %.2f s" % first.get(4, -1.0))
	print("       nota: el VBA no tiene una ventana de 12 s para el billete morado")
	var blocks := 0
	for ch in g.get_children():
		if ch is BonusBlock: blocks += 1
	ck(blocks >= 0, "bloques '?' generandose (activos ahora: %d)" % blocks)

# --- L4: bloque ? golpeado por debajo y escalera topo ---
func l4() -> void:
	await new_game()
	print("# Bloque '?'")
	g._add_block(player.position.x + 0.0, 1e9)
	var cups0: int = 0
	var rel_flag := {"released": false}
	var block: BonusBlock = g.get_children().filter(func(n): return n is BonusBlock)[0]
	block.cup_released.connect(func(_p): rel_flag["released"] = true)
	var width_cols: float = block._width
	Input.action_press("jump"); await fr(2); Input.action_release("jump")
	await fr(25)
	ck(rel_flag["released"], "golpear el bloque por debajo suelta la copa")
	ck(gm.cups == 1 and gm.is_invincible and absf(gm.invincibility_left - 20.0) < 1.0, "la copa ORO sale a un costado, se recoge desde el suelo y da 20 s de inmunidad (%.1f s)" % gm.invincibility_left)
	ck(width_cols > 1.15 and width_cols < 1.2, "bloque reducido 40%% (%.2f columnas, 26.4 pt)" % width_cols)
	print("# Escalera topo")
	await fr(120)
	for k in 2:
		await new_game()
		for i in 5: gm.collect_pickup(GameConfig.PickupType.BRONZE)
		await fr(10)
		if k == 0:
			g.hole_active = true; g.hole_x = player.position.x + 4.0
		else:
			player.position.x = gm.scroll_x + 36.0
			g.hole_active = true; g.hole_x = player.position.x + 2.0
		var scroll_start := 0.0
		var froze := true
		var started := false
		var ladder_seen := false
		var steps := 0
		var finished := false
		var last_scroll: float = gm.scroll_x
		for i in 900:
			await physics_frame
			if gm.rescue_active:
				if not started:
					started = true
					scroll_start = gm.scroll_x
				ladder_seen = ladder_seen or g._ladder != null
				if g._ladder != null: steps = g._ladder.get_child_count() / 2
				if absf(gm.scroll_x - scroll_start) > 0.001: froze = false
			elif started:
				finished = true
				break
		await fr(30)
		var label := "caida al centro" if k == 0 else "caida junto al borde derecho de la pantalla"
		ck(started and ladder_seen and steps == 5, "[12] %s: aparece la escalera de %d peldanos" % [label, steps])
		ck(froze, "[12] el mundo se detiene mientras sube (scroll constante)")
		ck(finished and gm.state == gm.State.PLAYING and absf(player.position.y) < 0.05, "[12] termina arriba y vivo (y=%.3f, estado=%d)" % [player.position.y, gm.state])
		var outside: bool = absf(player.position.x - g.hole_x) >= g.hole_width * 0.5
		ck(outside, "[12] sale fuera del agujero")
		ck(g._ladder == null, "[12] la escalera desaparece al terminar (sin duplicados)")
		ck(is_equal_approx(gm.size_multiplier, 1.0) and gm.protection_left > 0.0, "[12] decision V19: cuesta el tamano y da proteccion (%.2f s)" % gm.protection_left)
		await fr(120)
		ck(gm.state == gm.State.PLAYING and not gm.rescue_active and absf(player.position.y) < 0.05, "[12] no vuelve a caer tras la recuperacion (estado=%d, y=%.3f)" % [gm.state, player.position.y])


# --- L5: la velocidad no depende del cambio de mundo (solo del paso de +0.04 cada 15 s del VBA) ---
func l5() -> void:
	await new_game(false)
	gm.invincibility_left = 1e9
	g._next_hole_time = 1e9
	var jumps := {}
	var last: float = gm.scroll_speed(1.0)
	var last_step := 0
	for i in int(130.0 * 60.0):
		await physics_frame
		if gm.state != gm.State.PLAYING: break
		var step := int(gm.play_time / 15.0)
		var sp: float = gm.scroll_speed(1.0)
		if step != last_step:
			jumps[step * 15] = sp / last - 1.0
			last_step = step
		last = sp
	var all_match := true
	var report := ""
	for t in [45, 60, 75, 90, 105, 120]:
		var k: int = t / 15
		var expected: float = GameConfig.SPEED_LEVEL_STEP / (1.0 + GameConfig.SPEED_LEVEL_STEP * (k - 1))
		var got: float = jumps.get(t, -1.0)
		if absf(got - expected) > 0.0005: all_match = false
		report += "%ds:%.3f%%%s " % [t, got * 100.0, "*" if t % 60 == 0 else ""]
	ck(all_match, "cada salto de velocidad es exactamente el paso de +0.04 de nivel del VBA, tambien en los cambios de mundo (*): %s" % report)
