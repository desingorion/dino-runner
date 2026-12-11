extends Control
func _ready() -> void:
	var architecture := CdmxArchitecture.new()
	var builders := [architecture.angel, architecture.revolution, architecture.latino, architecture.bellas]
	var titles := ["ÁNGEL DE LA INDEPENDENCIA", "MONUMENTO A LA REVOLUCIÓN", "TORRE LATINOAMERICANA", "PALACIO DE BELLAS ARTES"]
	var screen := get_viewport().get_visible_rect().size
	var tile := screen / 2.0
	for i in 4:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.size = Vector2i(960, 540)
		viewport.msaa_3d = Viewport.MSAA_2X
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var source := Node3D.new()
		builders[i].call(source)
		var model := MeshInstance3D.new()
		model.mesh = MeshBatch.bake(source)
		model.rotation.y = deg_to_rad(-14.0)
		source.free()
		viewport.add_child(model)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color8(37, 49, 63)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color8(214, 224, 239)
		env.environment.ambient_light_energy = 0.6
		viewport.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, -25, 0)
		sun.light_energy = 0.9
		viewport.add_child(sun)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		var box := model.get_aabb()
		camera.size = maxf(box.size.y * 1.22, box.size.x / (960.0 / 540.0) * 1.35)
		camera.position = Vector3(1.8, box.size.y * 0.76, 25.0)
		viewport.add_child(camera)
		camera.look_at(Vector3(0, box.size.y * 0.48, 0))
		var texture := TextureRect.new()
		texture.position = Vector2(i % 2, floori(i / 2.0)) * tile
		texture.size = tile - Vector2(2, 2)
		texture.texture = viewport.get_texture()
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(texture)
		var label := Label.new()
		label.text = titles[i]
		label.position = texture.position + Vector2(18, 12)
		label.add_theme_font_size_override("font_size", 20)
		add_child(label)
	for j in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://work/cdmx_gallery.png")
	print("CDMX GALLERY OK")
	get_tree().quit()
