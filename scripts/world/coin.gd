class_name Coin
extends Area3D
## Moneda coleccionable. Verde = puntos, morada = inmunidad corta, dorada = inmunidad larga.

const BASE_HEIGHT := 1.1
const SPIN_SPEED := 3.0

static var _materials := {}
static var _ring_mesh: TorusMesh
static var _star_mesh: PrismMesh

@export var coin_type: GameConfig.CoinType = GameConfig.CoinType.GREEN

var _time := randf() * TAU
var _collected := false

@onready var _pivot: Node3D = $Pivot
@onready var _mesh: MeshInstance3D = $Pivot/Mesh


func _ready() -> void:
	var data := GameConfig.coin_data(coin_type)
	_pivot.scale = Vector3.ONE * float(data["scale"]) * 0.85
	_pivot.position.y = BASE_HEIGHT
	var material := _material_for(coin_type, data["color"])
	_mesh.material_override = material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.visibility_range_end = GameConfig.SCENERY_VISIBLE_RANGE
	# Aro metálico exterior y emblema brillante; mallas compartidas por todas las monedas.
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.31; _ring_mesh.outer_radius = 0.43
		_ring_mesh.rings = 16; _ring_mesh.ring_segments = 6
		_star_mesh = PrismMesh.new(); _star_mesh.size = Vector3(0.36, 0.32, 0.14)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = _material_for(-1 - coin_type, (data["color"] as Color).lightened(0.35))
	ring.rotation.x = PI * 0.5
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = GameConfig.SCENERY_VISIBLE_RANGE
	_pivot.add_child(ring)
	if coin_type != GameConfig.CoinType.GREEN:
		var emblem := MeshInstance3D.new()
		emblem.mesh = _star_mesh
		emblem.material_override = _material_for(-10, Color(1, 1, 0.9))
		emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pivot.add_child(emblem)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_pivot.rotate_y(SPIN_SPEED * delta)
	if not _collected:
		_pivot.position.y = BASE_HEIGHT + sin(_time * 3.0) * 0.15


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body is Player:
		return
	_collected = true
	set_deferred("monitoring", false)
	GameManager.collect_coin(coin_type)
	var color: Color = GameConfig.coin_data(coin_type)["color"]
	if FxPool.instance != null:
		FxPool.instance.burst(_pivot.global_position, color.lightened(0.3), 10 if coin_type == GameConfig.CoinType.GREEN else 22)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_pivot, "scale", Vector3.ONE * 0.01, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(_pivot, "position:y", BASE_HEIGHT + 1.2, 0.25)
	tween.chain().tween_callback(queue_free)


static func _material_for(type: int, color: Color) -> StandardMaterial3D:
	if not _materials.has(type):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.9
		material.metallic = 0.7
		material.roughness = 0.25
		material.rim_enabled = true
		material.rim = 0.6
		_materials[type] = material
	return _materials[type]
