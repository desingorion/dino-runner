extends WorldEnvironment
## Dirección artística atmosférica por bioma: cielo, niebla, sol y luz ambiental.
const COLOR_TWEEN_TIME := 1.5
var _sky_material: ProceduralSkyMaterial
@onready var _sun: DirectionalLight3D = get_node_or_null("../Sun")
@onready var _fill: DirectionalLight3D = get_node_or_null("../SkyFill")

func _ready() -> void:
	if environment.sky != null:
		_sky_material = environment.sky.sky_material as ProceduralSkyMaterial
	var targets := _targets(GameConfig.palette_for_world(GameManager.world))
	for object in targets:
		for property in targets[object]:
			object.set(property, targets[object][property])
	GameManager.world_changed.connect(_on_world_changed)

func _targets(palette: Dictionary) -> Dictionary:
	var sky: Color = palette["sky"]
	var top: Color = palette["sky_top"]
	var night: bool = palette["night"]
	var result := {
		environment: {
			"fog_light_color": sky.lerp(Color.WHITE, 0.1),
			"fog_density": float(palette["fog"]),
			"ambient_light_color": sky.lerp(top, 0.35).lightened(0.25),
			"ambient_light_energy": 0.75 if night else 0.55,
			"tonemap_exposure": 1.15 if night else 0.98,
		},
	}
	if _sky_material != null:
		result[_sky_material] = {
			"sky_top_color": top,
			"sky_horizon_color": sky,
			"ground_horizon_color": sky.darkened(0.05),
			"ground_bottom_color": (palette["ground"] as Color).darkened(0.5),
			"sun_angle_max": 8.0 if night else 14.0,
		}
	if _sun != null:
		result[_sun] = {"light_color": palette["sun"], "light_energy": float(palette["sun_energy"])}
	if _fill != null:
		result[_fill] = {"light_color": top.lightened(0.3), "light_energy": 0.45 if night else 0.3}
	return result

func _on_world_changed(world: int) -> void:
	var targets := _targets(GameConfig.palette_for_world(world))
	var tween := create_tween().set_parallel(true)
	for object in targets:
		for property in targets[object]:
			tween.tween_property(object, property, targets[object][property], COLOR_TWEEN_TIME)
