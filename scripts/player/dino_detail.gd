class_name DinoDetail
extends RefCounted
## Classic dinosaur material finish; shared primitive helpers for world objects.

# The classic model and its small facial details live in player.tscn,
# so they are visible and editable in Godot without running the game.
static func enhance(_root: Node3D, skin: StandardMaterial3D, dark: StandardMaterial3D) -> void:
	skin.disable_receive_shadows = true
	dark.disable_receive_shadows = true
	skin.roughness = 0.72
	skin.metallic = 0.0
	dark.roughness = 0.78
	dark.metallic = 0.0


static func ball(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = size
	parent.add_child(mi)
	return mi


static func cone(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, down := false) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if down else 0.0
	mesh.bottom_radius = 0.0 if down else radius
	mesh.height = height
	mesh.radial_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


static func wing_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [Vector3.ZERO, Vector3(side * 1.5, 0.12, -0.38), Vector3(side * 1.15, -0.06, 0.20), Vector3(side * 0.75, -0.05, 0.46), Vector3(0, 0, 0.34)]
	for i in range(1, 4):
		st.add_vertex(points[0])
		st.add_vertex(points[i])
		st.add_vertex(points[i + 1])
	st.generate_normals()
	return st.commit()
