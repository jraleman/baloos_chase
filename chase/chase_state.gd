extends RefCounted

enum Phase { AIM, FETCH, READY, CHASE, WON, LOST }

const Course = preload("res://games/baloos_chase/chase/course.gd")
const Ball = preload("res://games/baloos_chase/chase/ball_physics.gd")
const STEP := 1.0 / 120.0
const THROW_ORIGIN := Vector3(0, 1.35, -0.4)
const RUN_SPEED := 7.3
const DOG_SPEED := 6.05
const CATCH_DISTANCE := 2.25
const READY_SECONDS := 1.4

var phase := Phase.AIM
var phase_time := 0.0
var clock := 0.0
var chase_time := 0.0
var player := Vector3.ZERO
var dog := Vector3(1.4, 0, -2.8)
var dog_facing := Vector3.BACK
var course: Course
var ball: Ball
var pickup := Vector3.ZERO
var route_side := -1.0
var aim_yaw := -0.045
var aim_pitch := deg_to_rad(38.0)
var power := 0.55
var charging := false
var stumble_left := 0.0
var stumbles := 0
var jumps := 0
var sniff_left := 0.0
var hit_obstacles: Dictionary = {}
var sniffed_spots: Dictionary = {}
var reason := ""
var last_event := ""
var event_serial := 0
var _accumulator := 0.0
var _lateral_speed := 0.0
var _player_y_speed := 0.0
var _dog_y_speed := 0.0
var _jump_pending := false
var _retrieve_pending := false


func _init(course_id := "backyard") -> void:
	course = Course.new(course_id)
	ball = Ball.new(course)


func set_aim(yaw: float, elevation: float) -> void:
	if phase != Phase.AIM:
		return
	aim_yaw = clampf(yaw, deg_to_rad(-22.0), deg_to_rad(22.0))
	aim_pitch = clampf(elevation, deg_to_rad(20.0), deg_to_rad(58.0))


func begin_charge() -> void:
	if phase == Phase.AIM and not charging:
		charging = true
		power = 0.2


func cancel_charge() -> void:
	charging = false
	if phase == Phase.AIM:
		power = 0.55
	_jump_pending = false
	_retrieve_pending = false


func release_throw() -> bool:
	if phase != Phase.AIM or not charging:
		return false
	charging = false
	ball.launch(THROW_ORIGIN, aim_yaw, aim_pitch, power)
	_change_phase(Phase.FETCH)
	_event("throw")
	return true


func step(delta: float, steering := 0.0, jump := false, retrieve := false) -> void:
	if not is_finite(delta) or delta < 0.0:
		push_error("Baloo's Chase: simulation delta must be finite and non-negative.")
		return
	if phase == Phase.WON or phase == Phase.LOST:
		return
	if phase == Phase.CHASE:
		_jump_pending = _jump_pending or jump
		_retrieve_pending = _retrieve_pending or retrieve
	_accumulator += delta
	while _accumulator + 0.000000001 >= STEP:
		_accumulator -= STEP
		_tick(clampf(steering, -1.0, 1.0))
		if phase == Phase.WON or phase == Phase.LOST:
			_accumulator = 0.0
			break


func _tick(steering: float) -> void:
	clock += STEP
	phase_time += STEP
	match phase:
		Phase.AIM:
			if charging:
				power = minf(1.0, power + STEP * 0.65)
		Phase.FETCH:
			_fetch()
		Phase.READY:
			if phase_time >= READY_SECONDS:
				_change_phase(Phase.CHASE)
				_event("chase")
		Phase.CHASE:
			_chase(steering)
	_jump_pending = false
	_retrieve_pending = false


func _fetch() -> void:
	ball.step(STEP)
	if ball.outside_lawn():
		lose("That throw left the fetching lawn. Try a gentler, straighter throw.")
		return
	var target := Vector3(ball.position.x, 0, ball.position.z)
	var previous := dog
	dog = Vector3(dog.x, 0, dog.z).move_toward(target, 13.5 * STEP)
	dog.x = clampf(dog.x, -course.half_width + 0.65, course.half_width - 0.65)
	dog.y = course.terrain_height(dog)
	target.y = course.terrain_height(target)
	_face_movement(previous)
	if (
		ball.touched_ground
		and course.height_above_ground(ball.position) < 0.85
		and dog.distance_to(target) < 0.8
	):
		pickup = dog
		route_side = -1.0 if ball.position.x < 0.5 else 1.0
		_change_phase(Phase.READY)
		_event("pickup")
	elif phase_time > 10.0:
		lose("Baloo couldn't reach the ball. Aim for the open lawn and try again.")


func _chase(steering: float) -> void:
	chase_time += STEP
	var previous := player
	var grounded := course.height_above_ground(player) < 0.01 and _player_y_speed <= 0.0
	stumble_left = maxf(0.0, stumble_left - STEP)
	if _jump_pending and grounded and stumble_left <= 0.0:
		_player_y_speed = 7.6
		grounded = false
		jumps += 1
		_event("jump")
	_lateral_speed = move_toward(_lateral_speed, steering * 5.2, 23.0 * STEP)
	player.x = clampf(
		player.x + _lateral_speed * STEP,
		-course.half_width + Course.PLAYER_RADIUS,
		course.half_width - Course.PLAYER_RADIUS
	)
	var speed := RUN_SPEED
	if stumble_left > 0.0:
		speed = 2.7
	elif course.on_mud(player) and course.height_above_ground(player) < 0.15:
		speed = 4.4
	player.z = maxf(-course.exit_distance + 0.4, player.z - speed * STEP)
	var floor_y := course.terrain_height(player)
	if grounded:
		player.y = floor_y
	else:
		_player_y_speed -= Ball.GRAVITY * STEP
		player.y = maxf(floor_y, player.y + _player_y_speed * STEP)
		if player.y <= floor_y:
			_player_y_speed = 0.0
	for obstacle in course.obstacles:
		if not Course.overlaps(player, obstacle, Course.PLAYER_RADIUS):
			continue
		if obstacle["kind"] == "hedge":
			_block_hedge(previous, obstacle)
		var id: String = obstacle["id"]
		if not hit_obstacles.has(id):
			hit_obstacles[id] = true
			stumbles += 1
			stumble_left = 0.85
			_event("stumble")
	if grounded:
		player.y = course.terrain_height(player)
	_run_dog()
	if _retrieve_pending and can_retrieve():
		_change_phase(Phase.WON)
		reason = "Ball recovered!"
		_event("retrieve")
	elif -dog.z >= course.exit_distance:
		lose(
			(
				"Baloo reached the %s first. Jump cleanly and catch him while he sniffs."
				% course.gate_name
			)
		)


func _block_hedge(previous: Vector3, obstacle: Dictionary) -> void:
	var lateral := Vector3(player.x, player.y, previous.z)
	if Course.overlaps(lateral, obstacle, Course.PLAYER_RADIUS):
		player.x = previous.x
		_lateral_speed = 0.0
	if Course.overlaps(player, obstacle, Course.PLAYER_RADIUS):
		player.z = previous.z


func _run_dog() -> void:
	var distance := -dog.z
	var grounded := course.height_above_ground(dog) < 0.01 and _dog_y_speed <= 0.0
	for index in course.sniff_spots.size():
		if distance >= course.sniff_spots[index] and not sniffed_spots.has(index):
			sniffed_spots[index] = true
			sniff_left = 0.85 if index == 0 else 1.65
			_event("sniff")
	sniff_left = maxf(0.0, sniff_left - STEP)
	var speed := 0.65 if sniff_left > 0.0 else DOG_SPEED
	var previous := dog
	dog.z -= speed * STEP
	dog.x = move_toward(dog.x, course.route_x(-dog.z + 0.6, pickup, route_side), 3.8 * STEP)
	for obstacle in course.obstacles:
		if not Course.is_jumpable(obstacle):
			continue
		var ahead := -Vector3(obstacle["position"]).z - distance
		var box := Course.bounds(obstacle)
		if (
			ahead > 0.0
			and ahead < 2.1
			and grounded
			and dog.x > box.position.x - 0.35
			and dog.x < box.end.x + 0.35
		):
			_dog_y_speed = 6.7
			grounded = false
	var floor_y := course.terrain_height(dog)
	if grounded:
		dog.y = floor_y
	else:
		_dog_y_speed -= Ball.GRAVITY * STEP
		dog.y = maxf(floor_y, dog.y + _dog_y_speed * STEP)
		if dog.y <= floor_y:
			_dog_y_speed = 0.0
	_face_movement(previous)


func _face_movement(previous: Vector3) -> void:
	var movement := dog - previous
	movement.y = 0
	if movement.length_squared() > 0.0000001:
		dog_facing = movement.normalized()


func can_retrieve() -> bool:
	return (
		phase == Phase.CHASE
		and chase_time > 0.7
		and gap() <= CATCH_DISTANCE
		and course.height_above_ground(player) < 0.65
		and course.height_above_ground(dog) < 0.65
		and stumble_left <= 0.0
		and course.clear_retrieval_path(player, dog)
	)


func gap() -> float:
	return Vector2(player.x, player.z).distance_to(Vector2(dog.x, dog.z))


func lose(message: String) -> void:
	if phase == Phase.WON or phase == Phase.LOST:
		return
	reason = message
	_change_phase(Phase.LOST)
	_event("lost")


func _change_phase(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	_jump_pending = false
	_retrieve_pending = false


func _event(message: String) -> void:
	last_event = message
	event_serial += 1


func trajectory() -> PackedVector3Array:
	var trial := Ball.new(course)
	trial.launch(THROW_ORIGIN, aim_yaw, aim_pitch, power)
	var points := PackedVector3Array([trial.position])
	for tick in 600:
		trial.step(STEP)
		if trial.first_impact != Vector3.INF:
			points.append(trial.first_impact)
			break
		if tick % 5 == 0:
			points.append(trial.position)
		if trial.outside_lawn():
			points.append(trial.position)
			break
	return points
