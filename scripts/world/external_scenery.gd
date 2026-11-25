class_name ExternalScenery
extends Node3D
## Selección ligera del Nature Kit de Kenney (CC0), tres modelos por mundo.

const BASE := "res://assets/external/kenney_nature_kit/"
const WORLD_ASSETS := [
	["tree_oak", "flower_yellowC", "log_large"],
	["cactus_tall", "rock_tallA", "cliff_blockHalf_rock"],
	["tree_palm", "lily_large", "canoe"],
	["stone_largeA", "tree_pineTallA_detailed", "rock_tallA"],
	["tree_detailed", "crops_bambooStageB", "plant_bushDetailed"],
	["campfire_stones", "campfire_logs", "rock_largeA"],
	["canoe", "lily_large", "tree_palm"],
	["cactus_tall", "rock_tallA", "cliff_blockHalf_rock"],
	["mushroom_redGroup", "tree_default_dark", "flower_purpleC"],
	["statue_columnDamaged", "statue_head", "sign"],
	["lily_large", "hanging_moss", "mushroom_tanGroup"],
	["rock_tallA", "tree_pineRoundA", "flower_purpleC"],
	["statue_obelisk", "statue_columnDamaged", "pot_large"],
	["tree_pineTallA_detailed", "stone_largeA", "tree_pineRoundA"],
	["tree_blocks", "stone_largeA", "flower_purpleC"],
	["statue_ring", "mushroom_redGroup", "flower_yellowC"],
	["bridge_stoneRoundNarrow", "statue_head", "tree_oak"],
]
const SCALES := {
	"tree_oak": 1.3, "flower_yellowC": 1.8, "log_large": 1.3,
	"cactus_tall": 1.25, "rock_tallA": 1.25, "cliff_blockHalf_rock": 1.0,
	"tree_palm": 1.3, "lily_large": 1.8, "canoe": 1.2,
	"stone_largeA": 1.4, "tree_pineTallA_detailed": 1.35,
	"tree_detailed": 1.25, "crops_bambooStageB": 1.3, "plant_bushDetailed": 1.5,
	"campfire_stones": 1.35, "campfire_logs": 1.35,
	"rock_largeA": 1.4, "mushroom_redGroup": 1.65, "tree_default_dark": 1.3,
	"flower_purpleC": 1.8, "statue_columnDamaged": 1.3, "statue_head": 1.25,
	"sign": 1.35, "hanging_moss": 1.7, "mushroom_tanGroup": 1.65,
	"tree_pineRoundA": 1.35, "statue_obelisk": 1.25, "pot_large": 1.5,
	"tree_blocks": 1.3, "statue_ring": 1.4, "bridge_stoneRoundNarrow": 1.0,
}
static var _scenes := {}

static func names_for_world(world: int) -> Array:
	return WORLD_ASSETS[clampi(world - 1, 0, WORLD_ASSETS.size() - 1)]

func populate(world: int, half_length: float) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var names := names_for_world(world)
	for i in names.size():
		var asset_name: String = names[i]
		var scene: PackedScene = _scenes.get(asset_name)
		if scene == null:
			scene = load(BASE + asset_name + ".glb") as PackedScene
			if scene == null:
				push_warning("No se pudo cargar el asset CC0: " + asset_name)
				continue
			_scenes[asset_name] = scene
		var instance := scene.instantiate() as Node3D
		if instance == null:
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		instance.position = Vector3(side * (6.8 + i * 1.3 + randf_range(-0.5, 0.5)), 0.0, lerpf(-half_length * 0.72, half_length * 0.72, float(i) / maxf(names.size() - 1.0, 1.0)))
		instance.rotation.y = randf_range(-0.45, 0.45) + (PI * 0.5 if side < 0 else -PI * 0.5)
		instance.scale = Vector3.ONE * float(SCALES.get(asset_name, 1.0))
		add_child(instance)
		_prepare_geometry(instance)

func _prepare_geometry(node: Node) -> void:
	if node is GeometryInstance3D:
		var geometry := node as GeometryInstance3D
		geometry.visibility_range_end = GameConfig.SCENERY_VISIBLE_RANGE
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_prepare_geometry(child)
