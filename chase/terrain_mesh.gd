extends RefCounted

const Course = preload("res://games/baloos_chase/chase/course.gd")


static func build(course: Course, area: Rect2, height_offset := 0.0) -> ArrayMesh:
	assert(area.size.x > 0.0 and area.size.y > 0.0, "Terrain needs a positive area.")
	var distances: Array[float] = [area.position.y, area.end.y]
	for point in course.terrain_profile:
		if point.x > area.position.y and point.x < area.end.y:
			distances.append(point.x)
	distances.sort()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(1, distances.size()):
		var start := distances[index - 1]
		var finish := distances[index]
		var normal := course.floor_normal(Vector3(0, 0, -(start + finish) * 0.5))
		var points: Array[Vector3] = [
			course.ground_position(area.position.x, start),
			course.ground_position(area.end.x, start),
			course.ground_position(area.end.x, finish),
			course.ground_position(area.position.x, finish),
		]
		for corner in [0, 2, 1, 0, 3, 2]:
			surface.set_normal(normal)
			surface.add_vertex(points[corner] + Vector3.UP * height_offset)
	return surface.commit()
