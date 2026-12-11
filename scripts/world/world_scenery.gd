extends Node3D
## Escenografía de fondo de cada mundo: montañas, sol/luna, nubes, estrellas (de noche),
## aurora (mundo 16) y vegetación/decoración propia de cada mundo. El fondo se mueve con
## paralaje como en el Excel (montañas 0.25, nubes 0.13, sol 0.03); la decoración vive en
## el mundo y se recicla hacia delante, tomando el estilo del mundo actual al reaparecer.
## Solo presentación: sin colisiones ni física.

const PAD := 10.0
const SPAN := GameConfig.VIEW_COLUMNS + 2.0 * PAD
# FIX: Más elementos de decoración para escenarios más ricos
const ITEM_COUNT := 32
const ITEM_SPACING := 4.5
const COLOR_TWEEN_TIME := 1.5

var _from := {}
var _to := {}
var _blend := 1.0
var _parallax: Array[Dictionary] = []
var _items: Array[Dictionary] = []
var _stars: Array[MeshInstance3D] = []
var _aurora: Array[MeshInstance3D] = []
var _sun: MeshInstance3D
var _clouds: Array[MeshInstance3D] = []
var _mountains: Array[MeshInstance3D] = []
var _mat_mountain_a := _flat()
var _mat_mountain_b := _flat()
var _mat_sun := _flat(true)
var _mat_cloud := _flat(true)
var _mat_star := _flat(true)
var _mat_a := StandardMaterial3D.new()
var _mat_b := StandardMaterial3D.new()
var _mat_base := StandardMaterial3D.new()
var _mat_glow_a := _glow()
var _mat_glow_b := _glow()
var _decor_world := 1
var _fireflies: Array[MeshInstance3D] = []
var _city_architecture := CdmxArchitecture.new()
var _decor_cache: Dictionary = {}
var _ambient_parts: Array[CPUParticles3D] = []


func _ready() -> void:
	process_physics_priority = 120
	_to = GameConfig.world_data(1)
	_from = _to
	GameManager.world_changed.connect(_on_world_changed)
	_build_sky()
	for i in ITEM_COUNT:
		_items.append({"node": null, "x": float(i) * ITEM_SPACING - 6.0, "z": 0.0, "world": 0})
		_respawn(_items[i], _items[i]["x"])
	_apply_colors()
	_update_parallax()
	_build_ambient()


func _physics_process(_delta: float) -> void:
	_apply_colors()
	_update_parallax()
	var sx := GameManager.scroll_x
	var refreshed := 0
	for item in _items:
		if int(item["world"]) != _decor_world and refreshed < 2:
			_respawn(item, float(item["x"]))
			refreshed += 1
		if float(item["x"]) < sx - 14.0:
			_respawn(item, float(item["x"]) + ITEM_COUNT * ITEM_SPACING)
	# FIX V20.4: luciérnagas + ambiente animado
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	for f in _fireflies:
		f.visible = night > 0.4
		if f.visible:
			f.position.y = 1.5 + sin(Time.get_ticks_msec() * 0.002 + f.position.x * 1.7) * 0.8
	for p in _ambient_parts:
		p.visible = GameManager.state == GameManager.State.PLAYING
		if p.visible:
			p.position.x = GameManager.scroll_x + 8.0


# --- Ambiente animado -------------------------------------------------------------

func _build_ambient() -> void:
	var part := CPUParticles3D.new()
	part.amount = 40
	part.lifetime = 3.5
	part.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	part.emission_box_extents = Vector3(60, 18, 20)
	part.gravity = Vector3(-2, -1.5, 0)
	part.initial_velocity_min = 0.5
	part.initial_velocity_max = 2.5
	part.angle_max = 360.0
	part.scale_amount_min = 0.08
	part.scale_amount_max = 0.22
	part.color = Color(1, 1, 1, 0.35)
	add_child(part)
	_ambient_parts.append(part)
	# FIX V20.4.1: eliminadas las "líneas de viento" (rayas horizontales en todos los mundos).


# --- Cielo y fondo ------------------------------------------------------------------

func _build_sky() -> void:
	# FIX: Tres capas de montañas para mayor profidad visual
	for i in 5:
		_add_mountain(i * 14.0, 0.12, -58.0, 13.0 + (i % 2) * 5.0, 10.0, _mat_mountain_a)
	for i in 4:
		_add_mountain(i * 18.0 + 5.0, 0.20, -44.0, 10.0 + (i % 3) * 3.0, 8.0, _mat_mountain_b)
	for i in 3:
		_add_mountain(i * 24.0 + 10.0, 0.28, -32.0, 7.0 + (i % 2) * 2.0, 6.0, _mat_mountain_a)
	_sun = _sphere(Vector3(7, 7, 1.0), _mat_sun)
	_register(_sun, 0.03, 31.0, -90.0, -1.0, 150.0)
	for k in 3:
		for j in 3:
			var cloud := _sphere(Vector3(6.5 - j * 1.3, 1.4, 1.0), _mat_cloud)
			_clouds.append(cloud)
			_register(cloud, 0.13, 21.0 + (k % 2) * 3.0 + j * 0.3, -60.0, k * 18.0 + j * 3.2, 120.0)
	# FIX: Más estrellas para cielo nocturno más impresionante
	for i in 45:
		var star := _box(Vector3(0.4 + randf() * 0.3, 0.4 + randf() * 0.3, 0.2), _mat_star)
		_stars.append(star)
		_register(star, 0.05, 24.0 + randf() * 14.0, -90.0, randf() * SPAN, 150.0)
		star.visible = false
	for i in 3:
		var ribbon := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(34.0, 18.0)
		ribbon.mesh = quad
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = Color(0.3, 1.0, 0.7, 0.13) if i != 1 else Color(0.8, 0.4, 1.0, 0.11)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		ribbon.material_override = material
		add_child(ribbon)
		ribbon.visible = false
		_aurora.append(ribbon)
		_register(ribbon, 0.06, 32.0, -80.0, i * 24.0 + 4.0, 140.0)
	# FIX: luciérnagas que aparecen de noche (más vida a los escenarios nocturnos)
	for i in 20:
		var fly := _box(Vector3(0.12, 0.12, 0.12), _mat_glow_b)
		fly.position = Vector3(randf() * 90.0 - 10.0, 1.5, -3.0 - randf() * 8.0)
		fly.visible = false
		_fireflies.append(fly)


func _add_mountain(col: float, rate: float, z: float, height: float, radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 4
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	instance.material_override = material
	instance.rotation_degrees.y = 45.0
	add_child(instance)
	_mountains.append(instance)
	_register(instance, rate, height * 0.5, z, col, 60.0 - z)


func _register(node: Node3D, rate: float, y: float, z: float, col: float, distance: float) -> void:
	_parallax.append({"node": node, "rate": rate, "y": y, "z": z, "col": col, "d": distance})


func _update_parallax() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var sx := GameManager.scroll_x
	var cx := camera.global_position.x
	var half_view := GameConfig.VIEW_COLUMNS * 0.5
	# FIX: tangente del semiancho real de la vista (misma fórmula que usa la cámara:
	# view_columns / (2 * distance)). Así el wrap de cada capa ocurre JUSTO FUERA de
	# lo visible a su profundidad: nada "salta" dentro de la pantalla (el corte que
	# se veía de noche y a turbo en todos los mundos).
	var tan_h := tan(deg_to_rad(camera.fov) * 0.5)
	for entry in _parallax:
		var node: Node3D = entry["node"]
		var depth := camera.global_position.z - float(entry["z"])
		var scale_to_world := depth * tan_h / (half_view + PAD)
		var raw := (float(entry["col"]) - float(entry["rate"]) * sx) * scale_to_world
		var half_span := depth * tan_h + PAD * scale_to_world
		var wrapped := wrapf(raw, -half_span, half_span)
		var next := Vector3(cx + wrapped, float(entry["y"]), float(entry["z"]))
		var teleported := absf(next.x - node.position.x) > 20.0
		node.position = next
		if teleported:
			node.reset_physics_interpolation()
	for mountain in _mountains:
		mountain.scale.y = 0.38 if _decor_world == 19 else 1.0
		if _decor_world == 19:
			mountain.position.y *= 0.38
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	for star in _stars:
		star.visible = night > 0.25
	for ribbon in _aurora:
		ribbon.visible = _decor_world == 16
		ribbon.position.y = 30.0 + sin(Time.get_ticks_msec() * 0.0006 + ribbon.position.x) * 1.2


# --- Colores (paleta del mundo con transición suave y noche) ---------------------------

func _apply_colors() -> void:
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	var mountain := _mix("mountain")
	_mat_mountain_a.albedo_color = mountain.lightened(0.18).lerp(_mix("sky"), 0.25)
	_mat_mountain_b.albedo_color = mountain.darkened(0.1)
	_mat_mountain_a.albedo_color = _mat_mountain_a.albedo_color.darkened(0.45 * night)
	_mat_mountain_b.albedo_color = _mat_mountain_b.albedo_color.darkened(0.45 * night)
	_mat_sun.albedo_color = _mix("sun").lerp(Color(0.92, 0.94, 1.0), night)
	_mat_cloud.albedo_color = _mix("cloud").lerp(_mix("sky").darkened(0.4), night * 0.75)
	_mat_star.albedo_color = Color(1.0, 0.96, 0.8)
	_mat_a.albedo_color = _mix("decor_a")
	_mat_b.albedo_color = _mix("decor_b")
	_mat_base.albedo_color = _mix("decor_base")
	_mat_glow_a.albedo_color = _mat_a.albedo_color
	_mat_glow_a.emission = _mat_a.albedo_color
	_mat_glow_b.albedo_color = _mat_b.albedo_color
	_mat_glow_b.emission = _mat_b.albedo_color
	var glow := 0.9 + 0.8 * night
	_mat_glow_a.emission_energy_multiplier = glow
	_mat_glow_b.emission_energy_multiplier = glow


func _mix(key: String) -> Color:
	return (_from[key] as Color).lerp(_to[key] as Color, _blend)


func _on_world_changed(world: int) -> void:
	var snapshot := {}
	for key in _to:
		snapshot[key] = _mix(key) if _to[key] is Color else _to[key]
	_from = snapshot
	_to = GameConfig.world_data(world)
	_decor_world = world
	_blend = 0.0
	create_tween().tween_property(self, "_blend", 1.0, COLOR_TWEEN_TIME)


# --- Decoración propia de cada mundo --------------------------------------------------

func _respawn(item: Dictionary, x: float) -> void:
	if item["node"] != null:
		(item["node"] as Node3D).queue_free()
	var kind: String = GameConfig.WORLDS[_decor_world - 1]["decor"]
	var variant := randi() % 4
	if _decor_world == 19:
		kind = "cdmx_block"
	var key := kind + str(variant)
	if not _decor_cache.has(key):
		var source := _city_architecture.street_building(variant) if kind == "cdmx_block" else _build_decor(kind)
		_decor_cache[key] = MeshBatch.bake(source)
		source.free()
	var node := MeshInstance3D.new()
	node.mesh = _decor_cache[key]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(x + randf() * 2.0, 0.0, -4.5 - randf() * 17.0)
	node.rotation.y = randf() * TAU
	node.scale = Vector3.ONE * randf_range(0.8, 1.5)
	if _decor_world == 19:
		node.scale *= 0.42
		node.rotation.y = float(variant % 2) * PI / 2.0
		node.position.z = -6.0 - randf() * 5.0
	add_child(node)
	node.reset_physics_interpolation()
	item["node"] = node
	item["x"] = node.position.x
	item["z"] = node.position.z
	item["world"] = _decor_world


func _build_decor(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"round":
			_cyl(root, 0.25, 0.25, 1.6, _mat_base, Vector3(0, 0.8, 0))
			_ball(root, Vector3(2.6, 2.4, 2.6), _mat_a, Vector3(0, 2.6, 0))
			for i in 3:
				_ball(root, Vector3(0.45, 0.45, 0.45), _mat_b, Vector3(sin(i * 2.1) * 1.1, 2.3 + i * 0.35, cos(i * 2.1) * 1.1))
		"saguaro":
			_cube(root, Vector3(0.75, 3.4, 0.75), _mat_a, Vector3(0, 1.7, 0))
			_cube(root, Vector3(0.9, 0.5, 0.5), _mat_a, Vector3(-0.7, 1.6, 0))
			_cube(root, Vector3(0.5, 1.3, 0.5), _mat_a, Vector3(-1.1, 2.1, 0))
			_cube(root, Vector3(0.9, 0.5, 0.5), _mat_a, Vector3(0.7, 2.2, 0))
			_cube(root, Vector3(0.5, 1.1, 0.5), _mat_a, Vector3(1.1, 2.6, 0))
			_ball(root, Vector3(0.45, 0.45, 0.45), _mat_b, Vector3(0, 3.55, 0))
		"palm":
			_cyl(root, 0.18, 0.28, 4.0, _mat_base, Vector3(0, 2.0, 0))
			for i in 6:
				var frond := _ball(root, Vector3(2.2, 0.16, 0.6), _mat_a, Vector3(0, 4.1, 0))
				frond.rotation.y = i * PI / 3.0
				frond.rotation.z = 0.35
				frond.position += Vector3(cos(i * PI / 3.0), 0, -sin(i * PI / 3.0)) * 0.9
			_ball(root, Vector3(0.4, 0.4, 0.4), _mat_b, Vector3(0.2, 3.8, 0.2))
		"pine":
			_cyl(root, 0.2, 0.28, 1.2, _mat_base, Vector3(0, 0.6, 0))
			for i in 3:
				_cone(root, 1.5 - i * 0.35, 1.8, _mat_a, Vector3(0, 1.8 + i * 1.1, 0))
			_ball(root, Vector3(0.35, 0.35, 0.35), _mat_glow_b, Vector3(0, 4.6, 0))
		"snowpine":
			_cyl(root, 0.2, 0.28, 1.2, _mat_base, Vector3(0, 0.6, 0))
			_cone(root, 1.5, 1.8, _mat_b, Vector3(0, 1.8, 0))
			_cone(root, 1.15, 1.8, _mat_b, Vector3(0, 2.9, 0))
			_cone(root, 0.8, 1.6, _mat_a, Vector3(0, 3.9, 0))
		"mesa":
			_cube(root, Vector3(3.4, 1.6, 2.6), _mat_base, Vector3(0, 0.8, 0))
			_cube(root, Vector3(2.6, 1.4, 2.0), _mat_a, Vector3(0, 2.3, 0))
			_cube(root, Vector3(1.6, 1.2, 1.4), _mat_b, Vector3(0, 3.6, 0))
		"volcano":
			_cone(root, 3.2, 4.2, _mat_base, Vector3(0, 2.1, 0))
			_cone(root, 0.9, 1.0, _mat_glow_b, Vector3(0, 4.3, 0))
			_ball(root, Vector3(0.7, 0.7, 0.7), _mat_glow_b, Vector3(0.9, 5.0, 0))
		"stalagmite":
			for i in 3:
				_cone(root, 0.55 + i * 0.1, 2.0 + i * 1.1, _mat_a, Vector3(i * 0.9 - 0.9, 1.0 + i * 0.55, 0))
			_cube(root, Vector3(0.35, 0.9, 0.35), _mat_glow_b, Vector3(1.6, 0.5, 0.3)).rotation.z = 0.3
		"reed":
			for i in 7:
				var h := 2.2 + randf() * 1.6
				_cyl(root, 0.05, 0.06, h, _mat_a, Vector3(i * 0.28 - 0.8, h * 0.5, randf() * 0.4))
				_cyl(root, 0.1, 0.1, 0.4, _mat_b, Vector3(i * 0.28 - 0.8, h, 0.0))
		"building":
			var h := 4.0 + randf() * 5.0
			_cube(root, Vector3(2.2, h, 2.0), _mat_a, Vector3(0, h * 0.5, 0))
			for i in int(h / 1.3):
				_cube(root, Vector3(0.45, 0.4, 0.05), _mat_glow_b, Vector3(-0.5 + (i % 2) * 1.0, 0.9 + i * 1.2, 1.02))
		"ruin":
			_cube(root, Vector3(3.2, 0.4, 2.2), _mat_base, Vector3(0, 0.2, 0))
			_cyl(root, 0.38, 0.4, 3.0, _mat_a, Vector3(-0.9, 1.9, 0))
			_cyl(root, 0.38, 0.4, 1.6, _mat_a, Vector3(0.9, 1.2, 0))
			_cube(root, Vector3(1.0, 0.4, 0.9), _mat_b, Vector3(-0.9, 3.5, 0))
		"crystal":
			for i in 4:
				var c := _cube(root, Vector3(0.7, 1.8 + i * 0.6, 0.7), _mat_glow_a if i % 2 == 0 else _mat_glow_b, Vector3(i * 0.7 - 1.0, 1.0 + i * 0.3, 0))
				c.rotation.z = (i - 1.5) * 0.18
		"moonrock":
			_ball(root, Vector3(2.8, 1.6, 2.8), _mat_a, Vector3(0, 0.5, 0))
			_cyl(root, 0.6, 0.6, 0.1, _mat_b, Vector3(0.6, 1.22, 0.2))
		_:
			_ball(root, Vector3(1.5, 1.5, 1.5), _mat_a, Vector3(0, 0.8, 0))
	return root


func _cyl(parent: Node3D, top: float, bottom: float, height: float, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	return _mesh(parent, mesh, material, pos)


func _cone(parent: Node3D, radius: float, height: float, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return _mesh(parent, mesh, material, pos)


func _ball(parent: Node3D, size: Vector3, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var instance := _mesh(parent, mesh, material, pos)
	instance.scale = size
	return instance


func _cube(parent: Node3D, size: Vector3, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, material, pos)


func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance


func _sphere(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	instance.material_override = material
	instance.scale = size
	add_child(instance)
	return instance


func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance


static func _flat(unshaded := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 1.0
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _glow() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.roughness = 0.6
	return material
