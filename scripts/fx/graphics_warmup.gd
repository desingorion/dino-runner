class_name GraphicsWarmup
extends Node
## Compile pickup, particle, aircraft and power materials before they first enter play.
## This viewport has its own physics world and never changes scores or powers.
func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(96, 96)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4, 12)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	viewport.add_child(camera)
	camera.look_at(Vector3(0, 2, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	viewport.add_child(sun)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3, 2)
	light.omni_range = 20.0
	viewport.add_child(light)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null:
		var visual := player.get_node("Anim/Visual").duplicate() as Node3D
		visual.position = Vector3(0, 1, 0)
		visual.scale = Vector3.ONE * 2.0
		visual.get_node("WingLeft").visible = true
		visual.get_node("WingRight").visible = true
		visual.get_node("HeadPivot/FangLeft").visible = true
		visual.get_node("HeadPivot/FangRight").visible = true
		viewport.add_child(visual)
		for original in [player._dust, player._trail, player._sparks, player._glitter]:
			var particles := original.duplicate() as CPUParticles3D
			particles.position = Vector3(0, 2, 1)
			viewport.add_child(particles)
			particles.preprocess = 1.0
			particles.emitting = true
	for kind in 6:
		var pickup := preload("res://scenes/world/coin.tscn").instantiate() as Coin
		pickup.coin_type = kind as GameConfig.PickupType
		pickup.position = Vector3(-5 + kind * 2, 0, 2)
		pickup.process_mode = Node.PROCESS_MODE_DISABLED
		viewport.add_child(pickup)
		pickup.monitoring = false
	for kind in range(1, 6):
		var target := preload("res://scenes/world/obstacle.tscn").instantiate() as Obstacle
		target.kind = kind as Obstacle.Kind
		target.position = Vector3(-6 + kind * 2, 4, 0)
		target.process_mode = Node.PROCESS_MODE_DISABLED
		viewport.add_child(target)
		target.remove_from_group("air_targets")
		target.remove_from_group("enemy_planes")
		if target.muzzle_warning != null:
			target.set_gun_warning(1.0)
		target.monitoring = false
	for i in 8:
		await get_tree().process_frame
	queue_free()
