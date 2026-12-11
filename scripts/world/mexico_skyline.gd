class_name MexicoSkyline
extends Node3D
## Four recognizable CDMX silhouettes, baked into a small number of opaque surfaces.
var _monuments: Array[MeshInstance3D] = []
var _gold: StandardMaterial3D
var _window: StandardMaterial3D
var _night := -1.0
var _last_world := 0
# Independent route coordinates: none of these positions follows the camera.
# Only one or two landmarks occupy the view at a time, instead of a locked row of four.
const ROUTE_OFFSETS := [8.0, 62.0, 118.0, 184.0]
const DEPTHS := [-24.0, -29.0, -32.0, -26.0]
const PARALLAX_RATES := [0.13, 0.11, 0.095, 0.10]
const REPEAT_DISTANCE := 320.0
const RECYCLE_MARGIN := 12.0
var _entry_scroll := 0.0
var _origin_x := 0.0
var _last_scroll := 0.0
var _slots: Array[float] = []
var _half_widths: Array[float] = []
var _route_ready := false

func _ready() -> void:
	process_physics_priority = 110
	var architecture := CdmxArchitecture.new()
	_gold = architecture.gold
	_window = architecture.window
	var builders := [architecture.angel, architecture.revolution, architecture.latino, architecture.bellas]
	for index in builders.size():
		var build: Callable = builders[index]
		var model := Node3D.new()
		build.call(model)
		var mi := MeshInstance3D.new()
		mi.mesh = MeshBatch.bake(model)
		mi.name = ["Angel", "Revolucion", "TorreLatino", "BellasArtes"][index]
		mi.rotation.y = deg_to_rad([-5.0, -12.0, -10.0, -7.0][index])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.free()
		add_child(mi)
		_monuments.append(mi)
		var depth_scale: float = (60.0 - DEPTHS[index]) / 90.0
		mi.scale = Vector3.ONE * depth_scale
		_half_widths.append((mi.mesh.get_aabb().size.x + mi.mesh.get_aabb().size.z) * depth_scale * 0.5)
	visible = false

func _physics_process(_delta: float) -> void:
	var entering := GameManager.world == 19 and _last_world != 19
	_last_world = GameManager.world
	visible = GameManager.world == 19
	if not visible:
		_route_ready = false
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var scroll := GameManager.scroll_x
	if entering or not _route_ready or scroll < _last_scroll - 0.01:
		_begin_route(scroll)
	_update_route(scroll, camera)
	_last_scroll = scroll
	var night := GameManager.night_amount()
	if absf(night - _night) > 0.005:
		_window.emission_enabled = true
		_window.emission = _window.albedo_color
		_window.emission_energy_multiplier = 0.03 + night * 0.45
		_gold.emission_enabled = true
		_gold.emission = Color8(238, 172, 58)
		_gold.emission_energy_multiplier = night * 0.15
		_night = night



func _begin_route(scroll: float) -> void:
	_entry_scroll = scroll
	_last_scroll = scroll
	# Fixed gameplay reference: camera transitions and giant zoom cannot drag the city.
	_origin_x = scroll + GameConfig.VIEW_COLUMNS * 0.5 - GameConfig.DINO_SCREEN_COLUMN
	_slots.clear()
	for i in _monuments.size():
		var depth_scale: float = (60.0 - DEPTHS[i]) / 90.0
		_slots.append(ROUTE_OFFSETS[i] * depth_scale)
		_monuments[i].position = Vector3(_origin_x + _slots[i], 0, DEPTHS[i])
		_monuments[i].reset_physics_interpolation()
	_route_ready = true


func _update_route(scroll: float, camera: Camera3D) -> void:
	var distance := maxf(scroll - _entry_scroll, 0.0)
	for i in _monuments.size():
		var monument := _monuments[i]
		# Relative to the runner, each landmark steadily recedes to the left.
		# Farther layers lag more; there is no timer-driven sway or camera attachment.
		var x: float = _origin_x + _slots[i] + distance * (1.0 - PARALLAX_RATES[i])
		var depth: float = maxf(camera.global_position.z - DEPTHS[i], 1.0)
		var left_edge := camera.global_position.x - depth * tan(deg_to_rad(camera.fov) * 0.5)
		var recycled := false
		if x + _half_widths[i] < left_edge - RECYCLE_MARGIN:
			var right_edge := camera.global_position.x + depth * tan(deg_to_rad(camera.fov) * 0.5)
			var spans := maxi(1, ceili((right_edge + RECYCLE_MARGIN + _half_widths[i] - x) / REPEAT_DISTANCE))
			_slots[i] += REPEAT_DISTANCE * spans
			x += REPEAT_DISTANCE * spans
			recycled = true
		monument.position = Vector3(x, 0, DEPTHS[i])
		if recycled:
			monument.reset_physics_interpolation()
