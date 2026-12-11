extends WorldEnvironment
## Cielo, luz ambiente y luz del sol de cada mundo, con transición suave entre mundos y
## ciclo día/noche independiente (la noche empieza a los 15 s de juego activo; ver GameConfig).
## Es solo presentación: no toca física, puntos ni temporizadores.
## FIX: Mejor iluminación, niebla atmosférica suave, mejor ambiente visual.

const COLOR_TWEEN_TIME := 1.5

var _from := {}
var _to := {}
var _blend := 1.0
var _sky_material: ProceduralSkyMaterial

@onready var _sun: DirectionalLight3D = get_node_or_null("../Sun")


func _ready() -> void:
	_to = GameConfig.world_data(1)
	_from = _to
	# FIX: Configurar environment para mejor atmósfera
	environment.background_mode = Environment.BG_SKY
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_curve = 0.24
	_sky_material.ground_curve = 0.35
	_sky_material.sun_angle_max = 0.0
	var gradient_sky := Sky.new()
	gradient_sky.sky_material = _sky_material
	environment.sky = gradient_sky
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.8, 0.9, 1.0)
	environment.fog_density = 0.0008
	environment.fog_sky_affect = 0.3
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	GameManager.world_changed.connect(_on_world_changed)
	# FIX V20.4.2: la sombra se configuraba en CADA frame y parpadeaba; ahora una vez y estable.
	if _sun:
		_sun.shadow_enabled = true
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_blend_splits = true
		_sun.directional_shadow_max_distance = 110.0
		_sun.directional_shadow_fade_start = 0.85
		_sun.shadow_bias = 0.08
		_sun.shadow_normal_bias = 1.0
		_sun.shadow_blur = 1.5
	_apply()


func _process(_delta: float) -> void:
	_apply()


func _mix(key: String) -> Color:
	return (_from[key] as Color).lerp(_to[key] as Color, _blend)


func _apply() -> void:
	var night := GameManager.night_amount() if GameManager.state != GameManager.State.MENU else 0.0
	var day_sky := _mix("sky")
	# FIX: Noche más azul profunda con mejor contraste
	var night_sky := Color(day_sky.r * 0.22 + 0.02, day_sky.g * 0.25 + 0.04, day_sky.b * 0.42 + 0.12)
	var sky := day_sky.lerp(night_sky, night)

	# FIX: Mejor configuración de cielo y niebla
	environment.background_color = sky
	_sky_material.sky_top_color = sky.darkened(0.26)
	_sky_material.sky_horizon_color = sky.lightened(0.14)
	_sky_material.ground_bottom_color = sky.darkened(0.25)
	_sky_material.ground_horizon_color = sky.lightened(0.14)
	environment.fog_light_color = sky.lerp(Color(0.9, 0.95, 1.0), 0.3)
	environment.fog_density = lerpf(0.0006, 0.0012, night)
	environment.ambient_light_color = sky.lerp(Color.WHITE, 0.6)
	environment.ambient_light_energy = lerpf(0.52, 0.38, night)

	if _sun:
		# FIX: Luz del sol más cálida de día, más fría de noche
		var day_light := _mix("sun").lerp(Color.WHITE, 0.55)
		_sun.light_color = day_light.lerp(Color(0.55, 0.68, 1.0), night)
		_sun.light_energy = lerpf(0.88, 0.35, night)


func _on_world_changed(world: int) -> void:
	var snapshot := {}
	for key in _to:
		snapshot[key] = _mix(key) if _to[key] is Color else _to[key]
	_from = snapshot
	_to = GameConfig.world_data(world)
	_blend = 0.0
	create_tween().tween_property(self, "_blend", 1.0, COLOR_TWEEN_TIME)
