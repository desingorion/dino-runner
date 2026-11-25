class_name SceneryBackdrop
extends Node3D
## Horizonte del mundo: montañas lejanas y nubes con parallax suave, más partículas
## ambientales propias de cada bioma (polen, nieve, brasas, luciérnagas...).
## Todo con MultiMesh y un único emisor de partículas para que sea barato.
const MOUNTAINS := 26
const CLOUDS := 14
const FAR_Z := -420.0
const NEAR_Z := -60.0
@export var player: Node3D
var _mountains := MultiMeshInstance3D.new()
var _clouds := MultiMeshInstance3D.new()
var _mountain_data: Array[Vector4] = []  # x, z, radio, altura
var _cloud_data: Array[Vector4] = []     # x, y, z, escala
var _mountain_mat := StandardMaterial3D.new()
var _cloud_mat := StandardMaterial3D.new()
var _particles := CPUParticles3D.new()
var _particle_mat := StandardMaterial3D.new()

func _ready() -> void:
	_mountain_mat.roughness = 1.0
	_mountain_mat.disable_receive_shadows = true
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.albedo_color = Color(1, 1, 1, 0.92)
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cone := CylinderMesh.new(); cone.top_radius = 0.08; cone.bottom_radius = 1.0; cone.height = 1.0; cone.radial_segments = 7; cone.rings = 1
	var puff := SphereMesh.new(); puff.radius = 1.0; puff.height = 1.0; puff.radial_segments = 10; puff.rings = 4
	_setup_multimesh(_mountains, cone, _mountain_mat, MOUNTAINS)
	_setup_multimesh(_clouds, puff, _cloud_mat, CLOUDS * 3)
	for i in MOUNTAINS:
		var side := -1.0 if i % 2 == 0 else 1.0
		_mountain_data.append(Vector4(side * randf_range(80.0, 190.0), randf_range(FAR_Z, NEAR_Z), randf_range(28.0, 55.0), randf_range(30.0, 75.0)))
	for i in CLOUDS:
		_cloud_data.append(Vector4(randf_range(-150.0, 150.0), randf_range(38.0, 62.0), randf_range(FAR_Z, NEAR_Z), randf_range(6.0, 12.0)))
	_setup_particles()
	_apply_world(GameConfig.palette_for_world(GameManager.world), false)
	GameManager.world_changed.connect(func(world: int) -> void: _apply_world(GameConfig.palette_for_world(world), true))
	_update_instances(0.0)

func _process(delta: float) -> void:
	if player != null:
		global_position = Vector3(0, 0, player.global_position.z)
	var playing := GameManager.state == GameManager.State.PLAYING
	_update_instances(GameManager.speed * delta if playing else delta * 0.5)

func _update_instances(advance: float) -> void:
	for i in _mountain_data.size():
		var m := _mountain_data[i]
		m.y += advance * 0.12  # se acercan muy despacio: sensación de distancia
		if m.y > NEAR_Z: m.y = FAR_Z
		_mountain_data[i] = m
		_mountains.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(m.z, m.w, m.z)), Vector3(m.x, m.w * 0.5 - 2.0, m.y)))
	for i in _cloud_data.size():
		var c := _cloud_data[i]
		c.z += advance * 0.2
		if c.z > NEAR_Z: c.z = FAR_Z
		_cloud_data[i] = c
		for j in 3:
			var offset := Vector3((j - 1) * c.w * 1.1, (1 - absi(j - 1)) * c.w * 0.35, 0)
			var size := c.w * (1.25 if j == 1 else 0.9)
			_clouds.multimesh.set_instance_transform(i * 3 + j, Transform3D(Basis().scaled(Vector3(size, size * 0.55, size * 0.8)), Vector3(c.x, c.y, c.z) + offset))

func _setup_multimesh(node: MultiMeshInstance3D, mesh: Mesh, material: Material, count: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -10, -500), Vector3(800, 200, 600))
	add_child(node)

func _setup_particles() -> void:
	var quad := QuadMesh.new(); quad.size = Vector2(0.18, 0.18)
	_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_particle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_particle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_particle_mat.vertex_color_use_as_albedo = true
	_particle_mat.albedo_texture = FxPool.soft_dot()
	quad.material = _particle_mat
	_particles.mesh = quad
	_particles.amount = 70
	_particles.lifetime = 4.0
	_particles.preprocess = 4.0
	_particles.local_coords = true
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(16, 6, 28)
	_particles.position = Vector3(0, 5, -22)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_particles.color_ramp = fade
	add_child(_particles)

func _apply_world(palette: Dictionary, animate: bool) -> void:
	var sky: Color = palette["sky"]
	var night: bool = palette["night"]
	var mountain := (palette["ground"] as Color).lerp(palette["sky_top"], 0.45).darkened(0.1)
	var cloud := Color(0.55, 0.6, 0.85, 0.5) if night else sky.lerp(Color.WHITE, 0.8)
	if animate:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(_mountain_mat, "albedo_color", mountain, 1.5)
		tween.tween_property(_cloud_mat, "albedo_color", cloud, 1.5)
	else:
		_mountain_mat.albedo_color = mountain
		_cloud_mat.albedo_color = cloud
	_configure_particles(int(palette["ambient"]), palette["particle"])

func _configure_particles(kind: int, color: Color) -> void:
	var glowing := kind in [GameConfig.Ambient.SPARKLE, GameConfig.Ambient.EMBER, GameConfig.Ambient.FIREFLY, GameConfig.Ambient.STAR, GameConfig.Ambient.SPORE]
	_particle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glowing else BaseMaterial3D.BLEND_MODE_MIX
	_particles.color = color
	_particles.direction = Vector3(0, 0, 1)
	_particles.spread = 15.0
	_particles.initial_velocity_min = 4.0; _particles.initial_velocity_max = 8.0
	_particles.gravity = Vector3.ZERO
	_particles.scale_amount_min = 0.6; _particles.scale_amount_max = 1.4
	match kind:
		GameConfig.Ambient.SNOW:
			_particles.gravity = Vector3(0.4, -1.6, 0); _particles.scale_amount_min = 0.8; _particles.scale_amount_max = 1.8
		GameConfig.Ambient.LEAVES:
			_particles.gravity = Vector3(0.6, -0.9, 0); _particles.scale_amount_min = 1.0; _particles.scale_amount_max = 1.8
		GameConfig.Ambient.SAND:
			_particles.direction = Vector3(1, 0.05, 0.4); _particles.initial_velocity_min = 6.0; _particles.initial_velocity_max = 10.0
		GameConfig.Ambient.EMBER:
			_particles.gravity = Vector3(0, 1.4, 0)
		GameConfig.Ambient.BUBBLE:
			_particles.gravity = Vector3(0, 1.0, 0); _particles.scale_amount_max = 2.0
		GameConfig.Ambient.FIREFLY, GameConfig.Ambient.STAR:
			_particles.initial_velocity_min = 1.0; _particles.initial_velocity_max = 3.0; _particles.spread = 180.0
		GameConfig.Ambient.SPORE:
			_particles.gravity = Vector3(0, 0.5, 0); _particles.initial_velocity_min = 2.0
