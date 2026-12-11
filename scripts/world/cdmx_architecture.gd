class_name CdmxArchitecture
extends RefCounted
## Architectural silhouettes with real depth, closed arch vaults and ribbed roofs.
## All pieces are baked by MeshBatch; there are no runtime CSG operations.
var stone := _mat(Color8(171, 159, 140))
var marble := _mat(Color8(200, 193, 176))
var trim := _mat(Color8(220, 210, 189))
var recess := _mat(Color8(82, 86, 82))
var bronze := _mat(Color8(72, 85, 75), 0.25)
var gold := _mat(Color8(218, 157, 48), 0.28)
var gold_light := _mat(Color8(239, 191, 76), 0.2)
var copper := _mat(Color8(196, 104, 42), 0.18)
var amber := _mat(Color8(227, 153, 52), 0.18)
var patina := _mat(Color8(121, 133, 119), 0.20)
var roof_rib := _mat(Color8(84, 96, 88), 0.25)
var glass := _mat(Color8(76, 127, 145), 0.18)
var dark_glass := _mat(Color8(47, 84, 99), 0.18)
var steel := _mat(Color8(137, 156, 155), 0.25)
var window := _mat(Color8(222, 183, 103))

func _init() -> void:
	window.emission_enabled = true
	window.emission = window.albedo_color
	window.emission_energy_multiplier = 0.0
	gold.emission_enabled = true
	gold.emission = gold.albedo_color
	gold.emission_energy_multiplier = 0.0


func angel(root: Node3D) -> void:
	# Broad stepped plinth and four corner sculptural groups.
	for i in 5:
		box(root, Vector3(5.9 - i * 0.55, 0.18, 4.7 - i * 0.45), Vector3(0, 0.09 + i * 0.18, 0), stone)
	box(root, Vector3(2.55, 0.25, 2.4), Vector3(0, 1.02, 0), trim)
	box(root, Vector3(1.9, 1.6, 1.8), Vector3(0, 1.95, 0), stone)
	box(root, Vector3(2.25, 0.23, 2.12), Vector3(0, 2.86, 0), trim)
	box(root, Vector3(1.72, 0.35, 1.62), Vector3(0, 3.12, 0), marble)
	box(root, Vector3(0.92, 0.64, 0.05), Vector3(0, 1.98, 0.925), bronze)
	for x in [-1.55, 1.55]:
		for z in [-1.30, 1.30]:
			box(root, Vector3(0.7, 0.3, 0.65), Vector3(x, 1.0, z), stone)
			_figure(root, Vector3(x, 1.15, z), 0.68, bronze, true)
	# Lion and guardian beside the front stair.
	ellipsoid(root, Vector3(0.9, 0.40, 0.42), Vector3(-1.0, 1.05, 1.83), bronze)
	ellipsoid(root, Vector3(0.42, 0.43, 0.40), Vector3(-1.34, 1.28, 1.86), bronze)
	cylinder(root, 0.63, 0.67, 0.22, Vector3(0, 3.40, 0), trim)
	cylinder(root, 0.49, 0.56, 7.45, Vector3(0, 7.24, 0), marble, 24)
	for i in 16:
		var angle := TAU * i / 16.0
		cylinder(root, 0.025, 0.025, 7.1, Vector3(cos(angle) * 0.505, 7.25, sin(angle) * 0.505), stone, 6)
	# Corinthian capital: foliage, volutes and a projecting circular gallery.
	cylinder(root, 0.67, 0.52, 0.38, Vector3(0, 11.05, 0), trim)
	for i in 8:
		var angle := TAU * i / 8.0
		var leaf := ellipsoid(root, Vector3(0.18, 0.44, 0.18), Vector3(cos(angle) * 0.57, 11.12, sin(angle) * 0.57), stone)
		leaf.rotation.z = cos(angle) * 0.35
	cylinder(root, 0.94, 0.94, 0.17, Vector3(0, 11.37, 0), trim)
	for i in 16:
		var a := TAU * i / 16.0
		cylinder(root, 0.025, 0.025, 0.40, Vector3(cos(a) * 0.83, 11.61, sin(a) * 0.83), bronze, 6)
	_ring(root, 0.83, 0.027, 11.80, bronze)
	cylinder(root, 0.49, 0.56, 0.38, Vector3(0, 11.64, 0), stone)
	# Winged Victory: draped body, feather silhouettes, raised wreath and chain.
	ellipsoid(root, Vector3(0.49, 0.90, 0.37), Vector3(0, 12.36, 0), gold)
	cylinder(root, 0.17, 0.38, 0.75, Vector3(0, 11.95, 0), gold, 10)
	ellipsoid(root, Vector3(0.26, 0.31, 0.27), Vector3(0, 13.0, 0), gold_light)
	for side in [-1.0, 1.0]:
		for i in 7:
			var feather := ellipsoid(root, Vector3(0.16, 0.9 - i * 0.055, 0.10), Vector3(side * (0.33 + i * 0.13), 12.70 + i * 0.055, -0.17), gold)
			feather.rotation.z = side * (-0.45 - i * 0.085)
	_segment(root, Vector3(-0.18, 12.63, 0.10), Vector3(-0.64, 13.26, 0.12), 0.072, gold)
	_segment(root, Vector3(0.18, 12.6, 0.1), Vector3(0.65, 12.28, 0.18), 0.072, gold)
	var wreath := Node3D.new()
	wreath.position = Vector3(-0.68, 13.48, 0.14)
	wreath.rotation.x = PI / 2
	root.add_child(wreath)
	_ring(wreath, 0.20, 0.035, 0, gold_light)
	for i in 4:
		var link := ellipsoid(root, Vector3(0.10, 0.14, 0.06), Vector3(0.66, 12.2 - i * 0.12, 0.19), gold)
		link.rotation.y = (i % 2) * PI / 2


func revolution(root: Node3D) -> void:
	for i in 4:
		box(root, Vector3(9.8 - i * 0.35, 0.18, 9.8 - i * 0.35), Vector3(0, 0.09 + i * 0.18, 0), stone)
	for x in [-3.0, 3.0]:
		for z in [-3.0, 3.0]:
			box(root, Vector3(2.5, 0.35, 2.5), Vector3(x, 0.86, z), stone)
			box(root, Vector3(2.25, 7.28, 2.25), Vector3(x, 4.665, z), stone)
			# Narrow inset fields and masonry courses reveal the depth of the piers.
			box(root, Vector3(1.27, 3.6, 0.055), Vector3(x, 3.3, z + signf(z) * 1.15), recess)
			box(root, Vector3(1.08, 3.3, 0.075), Vector3(x, 3.3, z + signf(z) * 1.19), marble)
			for y in [1.3, 2.7, 4.2, 5.8, 7.0, 7.8]:
				box(root, Vector3(2.31, 0.065, 2.31), Vector3(x, y, z), marble)
	# A genuinely open four-sided crossing, not a solid rectangular block.
	for side in [-1.0, 1.0]:
		var front := Node3D.new()
		front.position.z = side * 3.0
		root.add_child(front)
		_arch_wall(front, 1.88, 5.35, 2.30, 8.30, 1.90, stone)
		_arch_band(front, 1.88, 2.12, 5.35, 2.30, 1.96, marble)
		var flank := Node3D.new()
		flank.position.x = side * 3.0
		flank.rotation.y = PI / 2
		root.add_child(flank)
		_arch_wall(flank, 1.88, 5.35, 2.30, 8.30, 1.90, stone)
		_arch_band(flank, 1.88, 2.12, 5.35, 2.30, 1.96, marble)
	box(root, Vector3(8.5, 0.24, 8.5), Vector3(0, 8.42, 0), trim)
	box(root, Vector3(8.15, 0.32, 8.15), Vector3(0, 8.70, 0), stone)
	cylinder(root, 2.75, 3.10, 0.65, Vector3(0, 9.16, 0), stone, 32)
	_ring(root, 2.82, 0.12, 9.48, roof_rib)
	_ribbed_dome(root, Vector3(0, 9.48, 0), Vector2(2.78, 2.78), 2.6, patina, stone, roof_rib, 16)
	for x in [-3.05, 3.05]:
		for z in [-3.05, 3.05]:
			box(root, Vector3(1.25, 0.36, 1.25), Vector3(x, 8.97, z), stone)
			_figure(root, Vector3(x - 0.22, 9.12, z), 0.72, stone, false)
			_figure(root, Vector3(x + 0.28, 9.12, z), 0.60, marble, false)
	cylinder(root, 0.45, 0.52, 0.20, Vector3(0, 12.10, 0), roof_rib)
	for i in 8:
		var a := TAU * i / 8
		cylinder(root, 0.045, 0.045, 0.54, Vector3(cos(a) * 0.33, 12.45, sin(a) * 0.33), roof_rib, 6)
	_ribbed_dome(root, Vector3(0, 12.72, 0), Vector2(0.49, 0.49), 0.32, patina, patina, roof_rib, 8)
	cylinder(root, 0.035, 0.09, 0.45, Vector3(0, 13.2, 0), bronze)


func latino(root: Node3D) -> void:
	box(root, Vector3(4.55, 0.22, 3.9), Vector3(0, 0.11, 0), stone)
	box(root, Vector3(4.3, 1.15, 3.65), Vector3(0, 0.78, 0), recess)
	for x in [-1.75, -1.05, -0.35, 0.35, 1.05, 1.75]:
		box(root, Vector3(0.13, 1.06, 0.20), Vector3(x, 0.77, 1.88), steel)
	box(root, Vector3(4.55, 0.21, 3.9), Vector3(0, 1.43, 0), steel)
	# Continuous glazed volume avoids hundreds of coplanar panes.
	box(root, Vector3(3.12, 11.75, 2.58), Vector3(0, 7.42, 0), glass)
	for i in 36:
		var y := 1.67 + i * 0.323
		box(root, Vector3(3.22, 0.062, 2.68), Vector3(0, y, 0), steel)
		if i % 4 == 1:
			for bay in 3:
				box(root, Vector3(0.33, 0.21, 0.035), Vector3(-0.92 + bay * 0.66, y + 0.16, 1.31), dark_glass if (bay + i) % 3 else window)
	for x in [-1.5, -1.1, -0.7, -0.3, 0.3, 0.7, 1.1, 1.5]:
		box(root, Vector3(0.055, 11.68, 0.075), Vector3(x, 7.42, 1.34), steel)
		box(root, Vector3(0.055, 11.68, 0.075), Vector3(x, 7.42, -1.34), steel)
	for z in [-1.2, -0.8, -0.4, 0, 0.4, 0.8, 1.2]:
		for side in [-1.0, 1.0]:
			box(root, Vector3(0.075, 11.68, 0.055), Vector3(side * 1.62, 7.42, z), steel)
	# Setbacks, observation deck, mechanical crown and the tall antenna mast.
	_tower_tier(root, 2.85, 2.45, 13.3, 1.55)
	_tower_tier(root, 2.38, 2.04, 14.85, 1.05)
	box(root, Vector3(2.53, 0.16, 2.19), Vector3(0, 15.95, 0), steel)
	_tower_tier(root, 2.10, 1.82, 16.03, 0.62)
	box(root, Vector3(1.42, 0.57, 1.35), Vector3(0, 16.98, 0), recess)
	box(root, Vector3(1.62, 0.15, 1.52), Vector3(0, 17.32, 0), steel)
	cylinder(root, 0.045, 0.13, 3.5, Vector3(0, 19.12, 0), steel, 10)
	for y in [18.0, 18.8, 19.6]:
		cylinder(root, 0.10, 0.10, 0.065, Vector3(0, y, 0), bronze)
	ellipsoid(root, Vector3.ONE * 0.15, Vector3(0, 20.93, 0), gold)


func bellas(root: Node3D) -> void:
	for i in 4:
		box(root, Vector3(15.0 - i * 0.38, 0.14, 6.2 - i * 0.28), Vector3(0, 0.07 + i * 0.14, 0), marble)
	# Distinct central entrance and lower lateral galleries, with a deep cornice.
	box(root, Vector3(13.65, 2.86, 4.75), Vector3(0, 2.05, 0), marble)
	box(root, Vector3(7.7, 1.20, 4.15), Vector3(0, 4.10, -0.15), marble)
	for side in [-1.0, 1.0]:
		box(root, Vector3(2.5, 0.55, 4.5), Vector3(side * 5.45, 3.7, 0), marble)
		for bay in 3:
			var x: float = side * (3.55 + bay * 1.16)
			box(root, Vector3(0.75, 1.72, 0.08), Vector3(x, 2.18, 2.41), recess)
			box(root, Vector3(0.58, 1.48, 0.09), Vector3(x, 2.20, 2.47), dark_glass)
			box(root, Vector3(0.78, 0.12, 0.28), Vector3(x, 1.37, 2.56), trim)
			box(root, Vector3(0.82, 0.15, 0.32), Vector3(x, 3.14, 2.56), trim)
			_column(root, Vector3(x - side * 0.53, 0.69, 2.75), 2.73, 0.145)
			box(root, Vector3(0.055, 1.48, 0.13), Vector3(x, 2.20, 2.53), bronze)
			box(root, Vector3(0.58, 0.055, 0.13), Vector3(x, 2.20, 2.53), bronze)
	# Three tall rounded entry bays. Dark glazing is set behind the stone archivolts.
	for x in [-1.75, 0.0, 1.75]:
		var bay := Node3D.new()
		bay.position = Vector3(x, 0, 2.45)
		root.add_child(bay)
		box(bay, Vector3(1.34, 1.86, 0.055), Vector3(0, 1.67, 0), dark_glass)
		_arch_fill(bay, 0.67, 2.60, 0.63, 0.03, dark_glass)
		_arch_band(bay, 0.67, 0.83, 2.60, 0.63, 0.20, trim)
		for side in [-1.0, 1.0]:
			_column(bay, Vector3(side * 0.77, 0.66, 0.22), 2.15, 0.13)
		box(bay, Vector3(1.28, 0.075, 0.14), Vector3(0, 1.58, 0.09), bronze)
		box(bay, Vector3(0.065, 2.25, 0.12), Vector3(0, 1.90, 0.10), bronze)
	for i in 3:
		box(root, Vector3(14.0 + i * 0.14, 0.12, 5.1 + i * 0.14), Vector3(0, 3.52 + i * 0.13, 0), trim if i != 1 else stone)
	# Relief panels and a raised central curved pediment.
	for x in [-2.7, -1.35, 0, 1.35, 2.7]:
		box(root, Vector3(0.92, 0.52, 0.065), Vector3(x, 4.13, 2.0), stone)
		ellipsoid(root, Vector3(0.28, 0.37, 0.16), Vector3(x, 4.13, 2.08), trim)
	var attic := Node3D.new()
	attic.position.z = 2.02
	root.add_child(attic)
	_arch_band(attic, 3.35, 3.52, 4.37, 0.48, 0.22, trim)
	for x in [-3.55, 3.55]:
		box(root, Vector3(0.40, 0.52, 0.48), Vector3(x, 4.48, 1.98), trim)
	# Segmented amber roof: elliptical main dome and four smaller corner caps.
	box(root, Vector3(6.9, 0.20, 4.35), Vector3(0, 4.77, -0.34), stone)
	_ribbed_dome(root, Vector3(0, 4.88, -0.38), Vector2(3.25, 2.16), 2.02, amber, copper, trim, 16)
	for x in [-5.4, 5.4]:
		for z in [-1.18, 1.18]:
			cylinder(root, 0.89, 1.02, 0.25, Vector3(x, 4.13, z), trim)
			_ribbed_dome(root, Vector3(x, 4.26, z), Vector2(0.98, 0.82), 0.80, amber, gold, bronze, 8)
		_pegasus(root, Vector3(x, 4.08, 2.04), -signf(x))
	# Central rooftop sculptural group, deliberately small beside the roof.
	_figure(root, Vector3(0, 6.87, -0.35), 0.60, bronze, false)
	for side in [-1.0, 1.0]:
		var wing := ellipsoid(root, Vector3(0.88, 0.20, 0.12), Vector3(side * 0.34, 7.52, -0.40), bronze)
		wing.rotation.z = side * 0.45


func _tower_tier(root: Node3D, width: float, depth: float, bottom: float, height: float) -> void:
	box(root, Vector3(width, height, depth), Vector3(0, bottom + height * 0.5, 0), glass)
	for y in range(ceili(height / 0.3) + 1):
		box(root, Vector3(width + 0.08, 0.065, depth + 0.08), Vector3(0, bottom + minf(height, y * 0.3), 0), steel)
	for side in [-1.0, 1.0]:
		for col in 5:
			box(root, Vector3(0.05, height, 0.06), Vector3((col - 2) * width * 0.2, bottom + height / 2, side * (depth / 2 + 0.045)), steel)


func street_building(style: int) -> Node3D:
	var root := Node3D.new()
	var height := 4.2 + style * 0.85
	var width := 3.2 + (style % 2) * 0.6
	box(root, Vector3(width, height, 2.8), Vector3(0, height / 2, 0), stone if style % 2 == 0 else marble)
	box(root, Vector3(width + 0.18, 0.24, 3.0), Vector3(0, 0.12, 0), recess)
	for level in range(1, 4 + style):
		var y := level * 0.84
		if y + 0.6 > height:
			break
		for side in [-1.0, 1.0]:
			for bay in 3:
				var x: float = (bay - 1) * width * 0.27
				box(root, Vector3(width * 0.17, 0.52, 0.055), Vector3(x, y + 0.26, side * 1.44), dark_glass)
				box(root, Vector3(width * 0.19, 0.07, 0.12), Vector3(x, y - 0.035, side * 1.49), trim)
				if style == 1 or style == 2:
					box(root, Vector3(width * 0.21, 0.07, 0.34), Vector3(x, y, side * 1.55), stone)
					box(root, Vector3(width * 0.21, 0.04, 0.045), Vector3(x, y + 0.22, side * 1.70), bronze)
					for bar in [-1.0, 0.0, 1.0]:
						box(root, Vector3(0.035, 0.22, 0.035), Vector3(x + bar * width * 0.08, y + 0.11, side * 1.70), bronze)
		for side in [-1.0, 1.0]:
			for bay in 2:
				box(root, Vector3(0.055, 0.52, 0.55), Vector3(side * (width / 2 + 0.04), y + 0.26, (bay - 0.5) * 1.3), dark_glass)
	for side in [-1.0, 1.0]:
		box(root, Vector3(0.19, height - 0.4, 3.0), Vector3(side * (width / 2 - 0.10), height / 2, 0), trim)
	for i in 3:
		box(root, Vector3(width + 0.16 + i * 0.13, 0.12, 3.0 + i * 0.13), Vector3(0, height - 0.12 + i * 0.12, 0), trim if i != 1 else stone)
	box(root, Vector3(width + 0.12, 0.38, 3.0), Vector3(0, height + 0.37, 0), stone)
	box(root, Vector3(width - 0.45, 0.41, 2.43), Vector3(0, height + 0.39, 0), recess)
	box(root, Vector3(0.65, 0.9, 0.08), Vector3(0, 0.66, 1.47), recess)
	if style % 2:
		cylinder(root, 0.38, 0.38, 0.62, Vector3(0.65, height + 0.86, -0.4), bronze)
		cylinder(root, 0.40, 0.40, 0.07, Vector3(0.65, height + 1.19, -0.4), recess)
	else:
		box(root, Vector3(0.9, 0.65, 0.9), Vector3(-0.6, height + 0.68, -0.4), stone)
	return root


func _column(root: Node3D, base: Vector3, height: float, radius: float) -> void:
	box(root, Vector3(radius * 3.1, 0.13, radius * 3.1), base + Vector3(0, 0.065, 0), stone)
	cylinder(root, radius * 1.24, radius * 1.24, 0.12, base + Vector3(0, 0.19, 0), trim)
	cylinder(root, radius * 0.88, radius, height - 0.5, base + Vector3(0, height * 0.5, 0), trim, 12)
	cylinder(root, radius * 1.4, radius * 1.02, 0.18, base + Vector3(0, height - 0.20, 0), stone)
	box(root, Vector3(radius * 3.4, 0.12, radius * 3.4), base + Vector3(0, height - 0.05, 0), trim)


func _figure(root: Node3D, at: Vector3, height: float, mat: Material, seated: bool) -> void:
	var body := Node3D.new()
	body.position = at
	body.scale = Vector3.ONE * height
	root.add_child(body)
	ellipsoid(body, Vector3(0.40, 0.54, 0.30), Vector3(0, 0.59, 0), mat)
	ellipsoid(body, Vector3(0.22, 0.26, 0.22), Vector3(0, 0.97, 0), mat)
	for side in [-1.0, 1.0]:
		_segment(body, Vector3(side * 0.12, 0.38, 0), Vector3(side * 0.18, 0.08, 0.24 if seated else 0), 0.095, mat)
		_segment(body, Vector3(side * 0.20, 0.76, 0), Vector3(side * 0.33, 0.44, 0.18), 0.065, mat)


func _pegasus(root: Node3D, at: Vector3, direction: float) -> void:
	var horse := Node3D.new()
	horse.position = at
	horse.scale = Vector3.ONE * 0.8
	horse.rotation.y = PI if direction < 0 else 0.0
	root.add_child(horse)
	ellipsoid(horse, Vector3(0.90, 0.40, 0.33), Vector3(0, 0.50, 0), bronze)
	_segment(horse, Vector3(-0.30, 0.53, 0), Vector3(-0.42, 0.94, 0), 0.13, bronze)
	ellipsoid(horse, Vector3(0.36, 0.19, 0.19), Vector3(-0.52, 1.03, 0), bronze)
	for x in [-0.27, 0.27]:
		for z in [-0.12, 0.12]:
			_segment(horse, Vector3(x, 0.45, z), Vector3(x - 0.09, 0.04, z), 0.055, bronze)
	for side in [-1.0, 1.0]:
		var wing := ellipsoid(horse, Vector3(0.28, 0.82, 0.12), Vector3(0.06, 1.00, side * 0.24), bronze)
		wing.rotation.x = side * 0.45


func _arch_wall(root: Node3D, radius: float, spring: float, rise: float, top: float, depth: float, mat: Material) -> void:
	# Closed spandrel above the curve. The intrados is a proper vaulted surface.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a := PI * i / 32
		var b := PI * (i + 1) / 32
		var x1 := cos(a) * radius
		var x2 := cos(b) * radius
		var y1 := spring + sin(a) * rise
		var y2 := spring + sin(b) * rise
		for side in [-1.0, 1.0]:
			var z: float = side * depth / 2
			_quad(st, Vector3(x1, y1, z), Vector3(x1, top, z), Vector3(x2, top, z), Vector3(x2, y2, z), Vector3(0, 0, side))
		var inward := Vector3(-cos((a + b) / 2), -sin((a + b) / 2), 0).normalized()
		_quad(st, Vector3(x1, y1, -depth / 2), Vector3(x1, y1, depth / 2), Vector3(x2, y2, depth / 2), Vector3(x2, y2, -depth / 2), inward)
		_quad(st, Vector3(x1, top, -depth / 2), Vector3(x2, top, -depth / 2), Vector3(x2, top, depth / 2), Vector3(x1, top, depth / 2), Vector3.UP)
	_commit(root, st, mat)


func _arch_band(root: Node3D, inner: float, outer: float, spring: float, rise: float, depth: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := PI * i / 24
		var b := PI * (i + 1) / 24
		for side in [-1.0, 1.0]:
			var z: float = side * depth / 2
			_quad(st, Vector3(cos(a) * inner, spring + sin(a) * rise, z), Vector3(cos(a) * outer, spring + sin(a) * (rise + outer - inner), z), Vector3(cos(b) * outer, spring + sin(b) * (rise + outer - inner), z), Vector3(cos(b) * inner, spring + sin(b) * rise, z), Vector3(0, 0, side))
		for radius in [inner, outer]:
			var h := rise if is_equal_approx(radius, inner) else rise + outer - inner
			var normal := Vector3(cos((a + b) / 2), sin((a + b) / 2), 0) * (-1.0 if is_equal_approx(radius, inner) else 1.0)
			_quad(st, Vector3(cos(a) * radius, spring + sin(a) * h, -depth / 2), Vector3(cos(b) * radius, spring + sin(b) * h, -depth / 2), Vector3(cos(b) * radius, spring + sin(b) * h, depth / 2), Vector3(cos(a) * radius, spring + sin(a) * h, depth / 2), normal)
	_commit(root, st, mat)


func _arch_fill(root: Node3D, radius: float, spring: float, rise: float, z: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := PI * i / 24
		var b := PI * (i + 1) / 24
		_triangle(st, Vector3(0, spring, z), Vector3(cos(a) * radius, spring + sin(a) * rise, z), Vector3(cos(b) * radius, spring + sin(b) * rise, z), Vector3.BACK)
	_commit(root, st, mat)


func _ribbed_dome(root: Node3D, at: Vector3, radius: Vector2, height: float, primary: Material, secondary: Material, rib_mat: Material, ribs: int) -> void:
	var segment_count := ribs * 2
	for material_index in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for longitude in segment_count:
			if floori(longitude / 2.0) % 2 != material_index:
				continue
			var a := TAU * longitude / segment_count
			var b := TAU * (longitude + 1) / segment_count
			for latitude in 10:
				var p := PI / 2 * latitude / 10
				var q := PI / 2 * (latitude + 1) / 10
				var v1 := at + Vector3(cos(a) * cos(p) * radius.x, sin(p) * height, sin(a) * cos(p) * radius.y)
				var v2 := at + Vector3(cos(b) * cos(p) * radius.x, sin(p) * height, sin(b) * cos(p) * radius.y)
				var v3 := at + Vector3(cos(b) * cos(q) * radius.x, sin(q) * height, sin(b) * cos(q) * radius.y)
				var v4 := at + Vector3(cos(a) * cos(q) * radius.x, sin(q) * height, sin(a) * cos(q) * radius.y)
				var normal := Vector3(cos((a + b) / 2) * cos((p + q) / 2) / radius.x, sin((p + q) / 2) / height, sin((a + b) / 2) * cos((p + q) / 2) / radius.y).normalized()
				_quad(st, v1, v2, v3, v4, normal)
		_commit(root, st, primary if material_index == 0 else secondary)
	for rib in ribs:
		var a := TAU * rib / ribs
		for latitude in 10:
			var p := PI / 2 * latitude / 10
			var q := PI / 2 * (latitude + 1) / 10
			var v1 := at + Vector3(cos(a) * cos(p) * (radius.x + 0.025), sin(p) * (height + 0.025), sin(a) * cos(p) * (radius.y + 0.025))
			var v2 := at + Vector3(cos(a) * cos(q) * (radius.x + 0.025), sin(q) * (height + 0.025), sin(a) * cos(q) * (radius.y + 0.025))
			_segment(root, v1, v2, 0.027 if height > 1 else 0.017, rib_mat)


func _ring(root: Node3D, radius: float, thickness: float, y: float, mat: Material) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 24
	mesh.ring_segments = 6
	_part(root, mesh, Vector3(0, y, 0), mat)


func _segment(root: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 6
	mesh.rings = 1
	var part := _part(root, mesh, (from + to) / 2, mat)
	part.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	_triangle(st, a, b, c, normal)
	_triangle(st, a, c, d, normal)


static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	# Godot front faces are clockwise. Orient every face against its declared normal.
	if (b - a).cross(c - a).length_squared() < 0.000000001:
		return
	st.set_normal(normal)
	st.set_uv(Vector2.ZERO)
	var tangent := normal.cross(Vector3.UP).normalized()
	if tangent.length_squared() < 0.1:
		tangent = Vector3.RIGHT
	st.set_tangent(Plane(tangent, 1.0))
	st.add_vertex(a)
	if (b - a).cross(c - a).dot(normal) > 0:
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(b)
		st.add_vertex(c)


func _commit(root: Node3D, st: SurfaceTool, mat: Material) -> void:
	# append_from must receive indexed custom surfaces alongside PrimitiveMesh.
	st.index()
	_part(root, st.commit(), Vector3.ZERO, mat)


func box(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(root, mesh, pos, mat)


func cylinder(root: Node3D, top: float, bottom: float, height: float, pos: Vector3, mat: Material, sides := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_part(root, mesh, pos, mat)


func ellipsoid(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	return DinoDetail.ball(root, size, pos, mat)


func _part(root: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	root.add_child(part)
	return part


static func _mat(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.75
	return mat
