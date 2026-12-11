extends SceneTree
var main: Node
var player: Player
var gm
var g
func _initialize() -> void: run()
func run() -> void:
	gm = root.get_node("GameManager")
	var fails := 0
	for start in [0.0, 300.0, 900.0]:
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main); current_scene = main
		player = main.get_node("Player"); g = main.get_node("WorldGenerator")
		for i in 3: await physics_frame
		gm.state = gm.State.PLAYING; gm.state_changed.emit(gm.state)
		g._next_hole_time = 1e9
		gm.play_time = start
		var c := load("res://scenes/world/coin.tscn").instantiate() as Coin
		c.coin_type = GameConfig.PickupType.PURPLE_BILL
		g.add_child(c); c.global_position = player.global_position
		await physics_frame
		var alive := true
		var seen_aerial := 0
		for i in int(46.0 * 60.0):
			await physics_frame
			if gm.state != gm.State.PLAYING:
				alive = false
				print("  MUERTE en vuelo (inicio t=%d) a %.1f s dentro del vuelo" % [int(start), 45.0 - gm.flight_left])
				break
			if not gm.is_flying: continue
			var px := player.position.x
			var h: float = GameConfig.DINO_HEIGHT * player.size_factor
			var danger := []
			for o in g._obstacles:
				var dx: float = o.position.x - px
				if dx > -2.0 and dx < gm.scroll_speed(1.0) * 1.3 + 3.0:
					var sz := GameConfig.obstacle_size(o.kind)
					danger.append([o.position.y - h - 0.35, o.position.y + sz.y + 0.35])
					if o.position.y > 1.0: seen_aerial += 1
			var best: float = player.position.y
			var best_cost := 1e9
			var level := 0.2
			while level < GameConfig.ceiling_for(player.size_factor):
				var ok := true
				for d in danger:
					if level > d[0] and level < d[1]: ok = false
				if ok:
					var cost := absf(level - player.position.y)
					if cost < best_cost: best_cost = cost; best = level
				level += 0.3
			Input.action_release("jump"); Input.action_release("move_down")
			if best > player.position.y + 0.25: Input.action_press("jump")
			elif best < player.position.y - 0.25: Input.action_press("move_down")
		Input.action_release("jump"); Input.action_release("move_down")
		print("vuelo desde t=%d -> %s (obstaculos aereos vistos: %d, estado=%d)" % [int(start), "SOBREVIVE" if alive else "MUERE", seen_aerial, gm.state])
		if not alive: fails += 1
		main.free()
		await process_frame
	print("BOT VUELO: ", "ok" if fails == 0 else "%d fallos" % fails)
	quit(fails)
