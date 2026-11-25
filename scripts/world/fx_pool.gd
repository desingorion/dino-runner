class_name FxPool
extends Node3D
## Pequeño grupo reutilizable de ráfagas de partículas (monedas, golpes, confeti).
## Se pausa con el árbol, así que los efectos se congelan durante la pausa.
const POOL_SIZE := 6
static var instance: FxPool
var _bursts: Array[CPUParticles3D] = []
var _next := 0

func _ready() -> void:
	instance = self
	var mesh := QuadMesh.new(); mesh.size = Vector2(0.22, 0.22)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = soft_dot()
	mesh.material = material
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1)); fade.set_color(1, Color(1, 1, 1, 0))
	for i in POOL_SIZE:
		var p := CPUParticles3D.new()
		p.emitting = false; p.one_shot = true; p.explosiveness = 0.95
		p.amount = 24; p.lifetime = 0.55; p.local_coords = false
		p.mesh = mesh; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.direction = Vector3.UP; p.spread = 180.0
		p.initial_velocity_min = 2.5; p.initial_velocity_max = 5.5
		p.gravity = Vector3(0, -7.0, 0); p.damping_min = 1.0; p.damping_max = 2.0
		p.scale_amount_min = 0.6; p.scale_amount_max = 1.4
		p.color_ramp = fade
		add_child(p)
		_bursts.append(p)

## Punto radial suave generado en memoria, compartido por todas las partículas.
static var _dot: GradientTexture2D
static func soft_dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new(); _dot.gradient = g; _dot.width = 32; _dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL; _dot.fill_from = Vector2(0.5, 0.5); _dot.fill_to = Vector2(0.5, 0.0)
	return _dot

func _exit_tree() -> void:
	if instance == self: instance = null

func burst(at: Vector3, color: Color, amount := 16) -> void:
	var p := _bursts[_next]
	_next = (_next + 1) % _bursts.size()
	p.global_position = at
	p.color = color
	p.amount = amount
	p.restart()
