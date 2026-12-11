extends SceneTree
var main: Node
var player: Player
var gm
var g
func _initialize() -> void: run()
func jump_once() -> void:
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
func drive(seconds: float, label: String) -> bool:
	var frames := int(seconds * 60)
	var holes_rescued := 0
	var jumped_at := -100
	for i in frames:
		await physics_frame
		if gm.state != gm.State.PLAYING:
			print("  MUERTE en %s a t=%.1f x=%.1f speed=%.1f y=%.2f hole=%s" % [label, gm.play_time, player.position.x, gm.scroll_speed(1.0), player.position.y, g.hole_active])
			for o in g._obstacles:
				print("     obstaculo dx=%.2f tipo=%d" % [o.position.x - player.position.x, o.kind])
			if g.hole_active: print("     agujero dx=%.2f" % (g.hole_x - player.position.x))
			return false
		if not player.is_on_floor() or i - jumped_at < 20:
			continue
		var sp: float = gm.scroll_speed(1.0)
		var px := player.position.x
		var need := false
		for o in g._obstacles:
			var dx: float = o.position.x - px
			var half: float = GameConfig.obstacle_size(o.kind).x * 0.5 + 0.5
			var air: float = 2.0 * GameConfig.jump_velocity(GameConfig.jump_rows_for(player.size_factor)) / GameConfig.GRAVITY
			if dx > half - 0.2 and dx < sp * (air - 0.55) + half:
				need = true
		if g.hole_active:
			var dl: float = (g.hole_x - g.hole_width * 0.5) - px
			if dl > 0.0 and dl < sp * 0.28:
				need = true
		if need:
			jumped_at = i
			Input.action_press("jump")
			await physics_frame
			Input.action_release("jump")
	return true
func run() -> void:
	gm = root.get_node("GameManager")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	player = main.get_node("Player"); g = main.get_node("WorldGenerator")
	g._next_purple = 1e9
	for c in g._coins:
		if c.coin_type == GameConfig.PickupType.PURPLE_BILL: c.queue_free()
	for i in 5: await physics_frame
	gm.start_run()
	for i in 220: await physics_frame
	var ok_all := true
	var holes_seen := 0
	for t in [0.0, 300.0, 600.0, 900.0, 1000.0]:
		gm.play_time = t
		gm._update_world()
		var ok = await drive(75.0, "t=%d" % int(t))
		print("fase t=%d -> %s (score=%d coins=%d vel=%.1f mundo=%d nodos obst=%d monedas=%d)" % [int(t), "SOBREVIVE" if ok else "MUERE", gm.score, gm.coins, gm.scroll_speed(1.0), gm.world, g._obstacles.size(), g._coins.size()])
		if not ok: ok_all = false; break
	print("BOT: ", "sobrevivio todo" if ok_all else "murio")
	quit(0)
