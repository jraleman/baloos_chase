extends RefCounted

static var _materials: Dictionary = {}
static var _round_mesh: ArrayMesh
static var _mold: SphereMesh
const Detail = preload("res://scripts/miniature_detail.gd")


static func material(color: Color, unshaded := false) -> StandardMaterial3D:
	var key := color.to_html() + str(unshaded)
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.roughness = 0.92
		result.metallic_specular = 0.2
		result.cull_mode = BaseMaterial3D.CULL_DISABLED
		if unshaded:
			result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = result
	return _materials[key]


static func part(
	parent: Node3D, title: String, mesh: Mesh, position: Vector3, color: Color, size := Vector3.ONE
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.position = position
	node.scale = size
	node.material_override = material(color)
	parent.add_child(node)
	return node


static func box(
	parent: Node3D, title: String, position: Vector3, size: Vector3, color: Color
) -> MeshInstance3D:
	return part(parent, title, BoxMesh.new(), position, color, size)


static func oval(
	parent: Node3D, title: String, position: Vector3, size: Vector3, color: Color
) -> MeshInstance3D:
	if _round_mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in 6:
			for sector in 10:
				var a := _sphere_point(ring, sector)
				var b := _sphere_point(ring + 1, sector)
				var c := _sphere_point(ring + 1, sector + 1)
				var d := _sphere_point(ring, sector + 1)
				_triangle(surface, a, b, c)
				_triangle(surface, a, c, d)
		_round_mesh = surface.commit()
	return part(parent, title, _round_mesh, position, color, size)


static func _sphere_point(ring: int, sector: int) -> Vector3:
	var latitude := PI * float(ring) / 6.0
	var longitude := TAU * float(sector) / 10.0
	return (
		Vector3(sin(latitude) * cos(longitude), cos(latitude), sin(latitude) * sin(longitude)) * 0.5
	)


## Figures have clean shadow bands; scenery keeps its original facets.
static func molded_oval(
	parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color
) -> MeshInstance3D:
	if _mold == null:
		_mold = SphereMesh.new()
		_mold.radius = 0.5
		_mold.height = 1.0
		_mold.radial_segments = 16
		_mold.rings = 6
	var result := part(parent, title, _mold, at, color, size)
	result.material_override = Detail.ink(color)
	return result


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot(a + b + c) < 0:
		normal = -normal
	for vertex in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)


static func cylinder(
	parent: Node3D,
	title: String,
	position: Vector3,
	radius: float,
	height: float,
	color: Color,
	top_radius := -1.0
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	return part(parent, title, mesh, position, color)


static func polygon(
	parent: Node3D, title: String, vertices: PackedVector3Array, color: Color
) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(1, vertices.size() - 1):
		var normal := (
			(vertices[index] - vertices[0]).cross(vertices[index + 1] - vertices[0]).normalized()
		)
		for vertex in [vertices[0], vertices[index], vertices[index + 1]]:
			surface.set_normal(normal)
			surface.add_vertex(vertex)
	return part(parent, title, surface.commit(), Vector3.ZERO, color)


static func label(
	parent: Node3D,
	title: String,
	text: String,
	position: Vector3,
	font_size := 48,
	color := Color("fff3cf")
) -> Label3D:
	var result := Label3D.new()
	result.name = title
	result.text = text
	result.position = position
	result.font_size = font_size
	result.pixel_size = 0.009
	result.modulate = color
	result.outline_modulate = Color("243c35")
	result.outline_size = 8
	parent.add_child(result)
	return result
