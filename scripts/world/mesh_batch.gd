class_name MeshBatch
extends RefCounted
## Bake static parts into one surface per shared material, retaining original normals.
static func bake(root: Node3D) -> ArrayMesh:
	var groups: Dictionary = {}
	_collect(root, Transform3D.IDENTITY, groups)
	var result := ArrayMesh.new()
	for material in groups:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(material)
		for entry in groups[material]:
			st.append_from(entry["mesh"], 0, entry["transform"])
		st.commit(result)
	return result

static func _collect(node: Node3D, parent_transform: Transform3D, groups: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var t: Transform3D = parent_transform * child.transform
		if child is MeshInstance3D:
			var mat: Material = child.material_override
			if not groups.has(mat):
				groups[mat] = []
			groups[mat].append({"mesh": child.mesh, "transform": t})
		_collect(child, t, groups)
