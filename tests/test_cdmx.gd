extends Node
var failures := 0
var checks := 0

func _ready() -> void:
	var architecture := CdmxArchitecture.new()
	var source := Node3D.new()
	architecture.revolution(source)
	var mesh := MeshBatch.bake(source)
	var faces := mesh.get_faces()
	_check(not _hit(faces, Vector3(0, 3, 10), Vector3(0, 3, -10)), "cruce central abierto de frente a fondo")
	_check(not _hit(faces, Vector3(10, 3, 0), Vector3(-10, 3, 0)), "cruce central abierto de lado a lado")
	_check(not _hit(faces, Vector3(0, 7.0, 10), Vector3(0, 7.0, -10)), "luz superior del arco conservada")
	_check(_hit(faces, Vector3(0, 7.9, 10), Vector3(0, 7.9, -10)), "bóveda curva incluida en malla agrupada")
	_check(_hit(faces, Vector3(3, 8.0, 10), Vector3(3, 8.0, -10)), "pilares sostienen la cornisa sin hueco superior")
	var closed := true
	for i in 48:
		var direction := Vector3(cos(TAU * (i + 0.37) / 48), 0, sin(TAU * (i + 0.37) / 48))
		closed = closed and _hit(faces, Vector3(0, 10.4, 0), Vector3(0, 10.4, 0) + direction * 7.0)
	_check(closed, "cúpula cerrada en 48 direcciones: sin paneles desaparecidos")
	source.free()
	var builders := [architecture.angel, architecture.revolution, architecture.latino, architecture.bellas]
	var surfaces := 0
	var triangle_count := 0
	for build in builders:
		source = Node3D.new()
		build.call(source)
		mesh = MeshBatch.bake(source)
		surfaces += mesh.get_surface_count()
		triangle_count += mesh.get_faces().size() / 3
		_check(mesh.get_aabb().size.y > 7.0 and mesh.get_surface_count() <= 10, "monumento completo con superficies acotadas")
		source.free()
	_check(surfaces <= 34, "máximo 34 superficies para los cuatro monumentos")
	for style in 4:
		source = architecture.street_building(style)
		mesh = MeshBatch.bake(source)
		_check(mesh.get_aabb().size.y > 4.0 and mesh.get_surface_count() <= 6, "fachada de barrio agrupada y completa")
		source.free()
	print("CDMX GEOMETRY: %d checks, %d failures; %d surfaces, %d triangles" % [checks, failures, surfaces, triangle_count])
	get_tree().quit(failures)

func _hit(faces: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

func _check(ok: bool, label: String) -> void:
	checks += 1
	print("%s %s" % ["OK" if ok else "FAIL", label])
	if not ok:
		failures += 1
