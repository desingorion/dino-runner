class_name Fx
extends RefCounted
## Efectos de animación reutilizables (partículas y textos flotantes). Solo presentación:
## ninguno toca física, puntos ni temporizadores. Mallas, materiales y emisores de ráfaga
## se guardan en caché y se reutilizan.

static var _mesh: SphereMesh
static var _shrink: Curve
static var _materials := {}


static func _unshaded(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = material
	return _materials[key]


## Configura un emisor CPUParticles3D reutilizable (polvo, chispas, estela).
static func make_emitter(color: Color, amount: int, lifetime: float, size: float, speed: float,
		direction: Vector3, spread: float, gravity: Vector3) -> CPUParticles3D:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.5
		_mesh.height = 1.0
		_mesh.radial_segments = 6
		_mesh.rings = 3
		_shrink = Curve.new()
		_shrink.add_point(Vector2(0.0, 1.0))
		_shrink.add_point(Vector2(1.0, 0.0))
	var p := CPUParticles3D.new()
	p.mesh = _mesh
	p.material_override = _unshaded(color)
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	p.scale_amount_curve = _shrink
	p.emitting = false
	return p


## Emisores de ráfaga reutilizables. Antes cada salto, aterrizaje o moneda creaba y
## destruía un CPUParticles3D; ahora se recicla uno libre (se congelan con la pausa).
const MAX_BURSTS := 16
const BURST_POOL := "FxBurstPool"


## Ráfaga de partículas en una posición del mundo.
static func burst(from: Node, world_pos: Vector3, color: Color, amount := 10, speed := 4.0,
		lifetime := 0.5, size := 0.14, gravity := -8.0, direction := Vector3.UP, spread := 180.0) -> void:
	var tree := from.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var p := _take_burst(tree.current_scene)
	_configure(p, color, amount, lifetime, size, speed, direction, spread, Vector3(0, gravity, 0))
	p.global_position = world_pos
	p.restart()


## Un emisor libre de la escena actual; si los 16 están ocupados se recicla el más antiguo.
## El pool es un nodo hijo de la escena: se libera con ella al reiniciar (sin referencias
## estáticas a nodos ya liberados, que en Android provocaban errores tras cada reinicio).
static func _take_burst(scene: Node) -> CPUParticles3D:
	var pool := scene.get_node_or_null(BURST_POOL)
	if pool == null:
		pool = Node3D.new()
		pool.name = BURST_POOL
		scene.add_child(pool)
	var count := pool.get_child_count()
	for b in pool.get_children():
		if not (b as CPUParticles3D).emitting:
			return b
	if count >= MAX_BURSTS:
		var oldest := pool.get_child(0) as CPUParticles3D
		pool.move_child(oldest, -1)
		return oldest
	var p := make_emitter(Color.WHITE, 1, 0.5, 0.1, 1.0, Vector3.UP, 0.0, Vector3.ZERO)
	p.one_shot = true
	p.explosiveness = 1.0
	pool.add_child(p)
	return p


static func _configure(p: CPUParticles3D, color: Color, amount: int, lifetime: float, size: float,
		speed: float, direction: Vector3, spread: float, gravity: Vector3) -> void:
	p.material_override = _unshaded(color)
	if p.amount != amount:
		p.amount = amount
	p.lifetime = lifetime
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size


## Texto que sube y se desvanece ("+10", "7x!").
static func popup(from: Node, text: String, world_pos: Vector3, color: Color, size := 0.02) -> void:
	var tree := from.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size
	label.modulate = color
	label.outline_size = 14
	label.outline_modulate = Color(0.05, 0.08, 0.13, 0.9)
	label.no_depth_test = true
	label.shaded = false
	tree.current_scene.add_child(label)
	label.global_position = world_pos
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", world_pos.y + 1.6, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(label.queue_free)


static var _sparkle_material: StandardMaterial3D


## V20.6: textura de destello de 4 puntas (cruz brillante con centro suave), generada en código.
static func sparkle_texture() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := (n - 1) * 0.5
	for y in n:
		for x in n:
			var dx := absf(x - c) / c
			var dy := absf(y - c) / c
			var core := clampf(1.0 - sqrt(dx * dx + dy * dy) * 2.2, 0.0, 1.0)
			var arms := maxf(clampf(1.0 - dx, 0.0, 1.0) * clampf(1.0 - dy * 9.0, 0.0, 1.0),
					clampf(1.0 - dy, 0.0, 1.0) * clampf(1.0 - dx * 9.0, 0.0, 1.0))
			var a := clampf(maxf(core, arms * arms), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## V20.6: brillitos blancos que titilan alrededor del dino dorado (inmunidad). Nacen en una
## cáscara alrededor de la silueta (no encima), así se ven sobre el desierto amarillo sin tapar al dino.
static func make_sparkle_emitter(amount: int, radius: float) -> CPUParticles3D:
	if _sparkle_material == null:
		_sparkle_material = StandardMaterial3D.new()
		_sparkle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sparkle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sparkle_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_sparkle_material.albedo_texture = sparkle_texture()
		_sparkle_material.albedo_color = Color(1, 1, 1)
		_sparkle_material.vertex_color_use_as_albedo = true
		_sparkle_material.no_depth_test = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var p := CPUParticles3D.new()
	p.mesh = quad
	p.material_override = _sparkle_material
	p.amount = amount
	p.lifetime = 0.7
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, 0.3, 0)
	p.angle_min = 0.0
	p.angle_max = 45.0
	p.scale_amount_min = 0.18
	p.scale_amount_max = 0.42
	# Titileo: crece rápido, brilla y se apaga (como un destello).
	var twinkle := Curve.new()
	twinkle.add_point(Vector2(0.0, 0.0))
	twinkle.add_point(Vector2(0.25, 1.0))
	twinkle.add_point(Vector2(0.55, 0.35))
	twinkle.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = twinkle
	p.color = Color(1, 1, 1)
	p.emitting = false
	return p
