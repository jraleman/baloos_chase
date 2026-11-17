extends RefCounted

const Course = preload("res://games/baloos_chase/chase/course.gd")
const RADIUS := 0.18
const GRAVITY := 16.0

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var first_impact := Vector3.INF
var touched_ground := false
var resting := false
var bounces := 0
var course: Course


func _init(selected_course: Course = null) -> void:
	course = selected_course if selected_course != null else Course.new()


func launch(origin: Vector3, yaw: float, elevation: float, power: float) -> void:
	position = origin
	var speed := lerpf(9.5, 17.5, clampf(power, 0.0, 1.0))
	velocity = (
		Vector3(sin(yaw) * cos(elevation), sin(elevation), -cos(yaw) * cos(elevation)) * speed
	)
	first_impact = Vector3.INF
	touched_ground = false
	resting = false
	bounces = 0


func step(delta: float) -> void:
	if resting:
		return
	velocity.y -= GRAVITY * delta
	position += velocity * delta
	var normal := course.floor_normal(position)
	var floor_y := course.floor_height(position) + RADIUS / normal.y
	if position.y <= floor_y:
		position.y = floor_y
		if first_impact == Vector3.INF:
			first_impact = position
		touched_ground = true
		var paving := course.on_paving(position)
		var normal_speed := velocity.dot(normal)
		var tangent := velocity - normal * normal_speed
		if normal_speed < -1.2:
			normal_speed *= -0.62 if paving else -0.37
			tangent *= 0.94 if paving else 0.77
			bounces += 1
		else:
			normal_speed = 0.0
		tangent = tangent.move_toward(Vector3.ZERO, (1.8 if paving else 5.5) * delta)
		velocity = tangent + normal * normal_speed
	_collide_box(Course.bounds(course.bank_board))
	for obstacle in course.obstacles:
		_collide_box(Course.bounds(obstacle))
	normal = course.floor_normal(position)
	floor_y = course.floor_height(position) + RADIUS / normal.y
	var downhill_acceleration := (Vector3.DOWN * GRAVITY).slide(normal).length()
	var friction := 1.8 if course.on_paving(position) else 5.5
	# A slow ball cannot sleep on a slope that overcomes its surface friction.
	if (
		touched_ground
		and position.y <= floor_y + 0.001
		and velocity.length() < 0.18
		and downhill_acceleration <= friction
	):
		velocity = Vector3.ZERO
		resting = true


func _collide_box(box: AABB) -> void:
	var closest := position.clamp(box.position, box.end)
	var separation := position - closest
	var distance := separation.length()
	if distance >= RADIUS:
		return
	var normal: Vector3
	if distance > 0.00001:
		normal = separation / distance
		position = closest + normal * RADIUS
	else:
		var distances := [
			position.x - box.position.x,
			box.end.x - position.x,
			position.y - box.position.y,
			box.end.y - position.y,
			position.z - box.position.z,
			box.end.z - position.z,
		]
		var normals := [
			Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK
		]
		var face: int = distances.find(distances.min())
		normal = normals[face]
		position += normal * (float(distances[face]) + RADIUS)
	if first_impact == Vector3.INF:
		first_impact = position
	if velocity.dot(normal) < 0.0:
		velocity = velocity.bounce(normal) * 0.62


func outside_lawn() -> bool:
	return (
		absf(position.x) > course.half_width
		or position.z > 4.0
		or position.z < -course.fetch_limit
		or position.y < -2.0
	)
