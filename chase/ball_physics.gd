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
	var floor_y := Course.floor_height(position) + RADIUS
	if position.y <= floor_y:
		position.y = floor_y
		if first_impact == Vector3.INF:
			first_impact = position
		touched_ground = true
		var paving := Course.on_paving(position)
		if velocity.y < -1.2:
			velocity.y *= -0.62 if paving else -0.37
			velocity.x *= 0.94 if paving else 0.77
			velocity.z *= 0.94 if paving else 0.77
			bounces += 1
		else:
			velocity.y = 0.0
		var horizontal := Vector2(velocity.x, velocity.z)
		horizontal = horizontal.move_toward(Vector2.ZERO, (1.8 if paving else 5.5) * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.y
	_collide_box(Course.bounds(Course.BANK_BOARD))
	for obstacle in Course.OBSTACLES:
		_collide_box(Course.bounds(obstacle))
	if touched_ground and position.y <= floor_y + 0.001 and velocity.length() < 0.18:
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
		absf(position.x) > Course.HALF_WIDTH
		or position.z > 4.0
		or position.z < -Course.FETCH_LIMIT
		or position.y < -2.0
	)
