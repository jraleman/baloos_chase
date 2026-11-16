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
var ball := Ball.new()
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
	dog = dog.move_toward(target, 13.5 * STEP)
	dog.x = clampf(dog.x, -4.15, 4.15)
	_face_movement(previous)
	if ball.touched_ground and ball.position.y < 0.85 and dog.distance_to(target) < 0.8:
		pickup = dog
		route_side = -1.0 if ball.position.x < 0.5 else 1.0
		_change_phase(Phase.READY)
		_event("pickup")
	elif phase_time > 10.0:
		lose("Baloo couldn't reach the ball. Aim for the open lawn and try again.")


func _chase(steering: float) -> void:
	chase_time += STEP
	stumble_left = maxf(0.0, stumble_left - STEP)
	if _jump_pending and player.y < 0.01 and stumble_left <= 0.0:
		_player_y_speed = 7.6
		jumps += 1
		_event("jump")
	_lateral_speed = move_toward(_lateral_speed, steering * 5.2, 23.0 * STEP)
	player.x = clampf(
		player.x + _lateral_speed * STEP,
		-Course.HALF_WIDTH + Course.PLAYER_RADIUS,
		Course.HALF_WIDTH - Course.PLAYER_RADIUS
	)
	var speed := RUN_SPEED
	if stumble_left > 0.0:
		speed = 2.7
	elif Course.on_mud(player) and player.y < 0.15:
		speed = 4.4
	player.z = maxf(-Course.EXIT_DISTANCE + 0.4, player.z - speed * STEP)
	_player_y_speed -= Ball.GRAVITY * STEP
	player.y = maxf(0.0, player.y + _player_y_speed * STEP)
	if player.y <= 0.0:
		_player_y_speed = 0.0
	for obstacle in Course.OBSTACLES:
		var id: String = obstacle["id"]
		if not hit_obstacles.has(id) and Course.overlaps(player, obstacle, Course.PLAYER_RADIUS):
			hit_obstacles[id] = true
			stumbles += 1
			stumble_left = 0.85
			_event("stumble")
	_run_dog()
	if _retrieve_pending and can_retrieve():
		_change_phase(Phase.WON)
		reason = "Ball recovered!"
		_event("retrieve")
	elif -dog.z >= Course.EXIT_DISTANCE:
		lose("Baloo reached the garden gate first. Jump cleanly and catch him while he sniffs.")


func _run_dog() -> void:
	var distance := -dog.z
	for index in Course.SNIFF_SPOTS.size():
		if distance >= Course.SNIFF_SPOTS[index] and not sniffed_spots.has(index):
			sniffed_spots[index] = true
			sniff_left = 0.85 if index == 0 else 1.65
			_event("sniff")
	sniff_left = maxf(0.0, sniff_left - STEP)
	var speed := 0.65 if sniff_left > 0.0 else DOG_SPEED
	var previous := dog
	dog.z -= speed * STEP
	dog.x = move_toward(dog.x, Course.route_x(-dog.z + 0.6, pickup, route_side), 3.8 * STEP)
	for obstacle in Course.OBSTACLES:
		if obstacle["kind"] != "hurdle":
			continue
		var ahead := -Vector3(obstacle["position"]).z - distance
		var box := Course.bounds(obstacle)
		if (
			ahead > 0.0
			and ahead < 2.1
			and dog.y <= 0.01
			and dog.x > box.position.x - 0.35
			and dog.x < box.end.x + 0.35
		):
			_dog_y_speed = 6.7
	_dog_y_speed -= Ball.GRAVITY * STEP
	dog.y = maxf(0.0, dog.y + _dog_y_speed * STEP)
	if dog.y <= 0.0:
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
		and player.y < 0.65
		and dog.y < 0.65
		and stumble_left <= 0.0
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
	var trial := Ball.new()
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
