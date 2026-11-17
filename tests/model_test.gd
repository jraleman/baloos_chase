extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Ball = preload("res://games/baloos_chase/chase/ball_physics.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const Terrain = preload("res://games/baloos_chase/chase/terrain_mesh.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_ball_and_preview()
	_test_frame_rates()
	_test_complete_loop()
	_test_failures_and_stumbles()
	_test_fetch_reachability()
	_test_park_forks()
	_test_hedge_and_retrieval()
	_test_slope_rolling()
	_test_terrain_geometry()
	_test_hill_movement_and_retrieval()
	_test_woodland_route()
	_test_medals()
	if failures.is_empty():
		print("Baloo model tests passed: ball physics, preview, full loop, fairness and failures.")
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _throw(state: RefCounted, power: float, yaw := -0.045) -> void:
	state.set_aim(yaw, deg_to_rad(38))
	state.begin_charge()
	state.step((power - 0.2) / 0.65)
	_expect(state.release_throw(), "A freshly charged throw must launch.")


func _test_medals() -> void:
	for course_id in Course.IDS:
		var course := Course.new(course_id)
		var target: float = course.gold_target
		_expect(
			Medals.for_recovery(target - 1.0, 1, target) == Medals.BRONZE,
			"%s: even a fast recovery with a stumble earns only Bronze." % course_id
		)
		_expect(
			Medals.for_recovery(target - 1.0, -1, target) == Medals.BRONZE,
			"An unknown stumble count must never prove a clean recovery."
		)
		_expect(
			Medals.for_recovery(target + State.STEP, 0, target) == Medals.SILVER,
			"%s: a clean recovery one tick after the deadline earns Silver, not Gold." % course_id
		)
		var elapsed := 0.0
		for tick in roundi(target / State.STEP):
			elapsed += State.STEP
		_expect(
			(
				Medals.for_recovery(target, 0, target) == Medals.GOLD
				and Medals.for_recovery(elapsed, 0, target) == Medals.GOLD
			),
			(
				"%s: the exact Gold deadline is inclusive, including accumulated fixed steps."
				% course_id
			)
		)
		var state := State.new(course_id)
		_throw(state, 0.25, -0.08)
		drive(state)
		_expect(
			(
				state.phase == State.Phase.WON
				and Medals.for_recovery(state.chase_time, state.stumbles, target) == Medals.GOLD
			),
			"%s must offer an achievable Gold through a real throw, chase and recovery." % course_id
		)


func _test_ball_and_preview() -> void:
	for course_id in Course.IDS:
		_test_course_preview(course_id)
	var grass := Ball.new()
	var paving := Ball.new()
	grass.launch(Vector3(-2, Ball.RADIUS, -5), 0, 0, 0.3)
	paving.launch(Vector3(2, Ball.RADIUS + 0.035, -5), 0, 0, 0.3)
	for tick in 120:
		grass.step(State.STEP)
		paving.step(State.STEP)
	_expect(
		paving.position.z < grass.position.z - 1.0,
		"Paving must preserve more rolling distance than grass."
	)
	var bank := Ball.new()
	bank.launch(Vector3(-4, 0.4, -13), -PI / 2.0, 0, 0.3)
	for tick in 8:
		bank.step(State.STEP)
	_expect(bank.velocity.x > 0.0, "A bank shot must reflect off the actual garden board.")


func _test_course_preview(course_id: String) -> void:
	for yaw in [-0.12, 0.0, 0.12]:
		var state := State.new(course_id)
		state.set_aim(yaw, deg_to_rad(38))
		state.begin_charge()
		state.step(0.6)
		var preview := state.trajectory()
		state.release_throw()
		var trial := Ball.new(state.course)
		trial.launch(State.THROW_ORIGIN, state.aim_yaw, state.aim_pitch, state.power)
		for tick in 600:
			trial.step(State.STEP)
			if trial.first_impact != Vector3.INF:
				break
		_expect(
			trial.first_impact.distance_to(preview[-1]) < 0.00001,
			"%s preview must match the simulated first collision on grass and paving." % course_id
		)
		_expect(
			trial.bounces > 0 and trial.velocity.dot(state.course.floor_normal(trial.position)) > 0,
			"The real ball must bounce, not stop at an authored endpoint."
		)
		for tick in 2400:
			trial.step(State.STEP)
		_expect(trial.resting, "Friction must eventually stop an unattended ball.")


func _test_frame_rates() -> void:
	for course_id in Course.IDS:
		var reference := Vector3.ZERO
		var reference_player := Vector3.ZERO
		var reference_ball := Vector3.ZERO
		for fps in [30, 60, 144]:
			var state := State.new(course_id)
			_throw(state, 0.65)
			for frame in fps * 5:
				state.step(1.0 / fps, 0.2)
			if fps == 30:
				reference = state.dog
				reference_player = state.player
				reference_ball = state.ball.position
			else:
				_expect(
					(
						state.dog.distance_to(reference) < 0.0001
						and state.player.distance_to(reference_player) < 0.0001
						and state.ball.position.distance_to(reference_ball) < 0.0001
					),
					(
						"%s must have identical ball and character motion at 30, 60 and 144 Hz."
						% course_id
					)
				)


func drive(state: RefCounted, seconds := 25.0, retrieve := true) -> void:
	for frame in int(seconds * 120):
		var steer := 0.0
		var jump := false
		if state.phase == State.Phase.CHASE:
			var target_x: float = state.course.route_x(
				-state.player.z + 2.0, state.pickup, state.route_side
			)
			if state.gap() < 5.0:
				target_x = state.dog.x
			steer = clampf((target_x - state.player.x) * 3.0, -1.0, 1.0)
			for obstacle in state.course.obstacles:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if Course.is_jumpable(obstacle) and ahead > 2.6 and ahead < 3.1:
					jump = true
		state.step(State.STEP, steer, jump, retrieve and state.can_retrieve())
		if state.phase == State.Phase.WON or state.phase == State.Phase.LOST:
			return


func _test_complete_loop() -> void:
	for course_id in Course.IDS:
		_test_course_loop(course_id)
	var state := State.new()
	_expect(not state.release_throw(), "A release without a charge must not throw.")
	state.begin_charge()
	state.step(0.5)
	state.cancel_charge()
	_expect(
		not state.release_throw() and state.phase == State.Phase.AIM,
		"Canceling a charge must make a subsequent release harmless."
	)


func _test_course_loop(course_id: String) -> void:
	for power in [0.25, 0.55, 1.0]:
		for yaw in [-0.08, 0.08]:
			var state := State.new(course_id)
			_throw(state, power, yaw)
			drive(state)
			_expect(
				state.phase == State.Phase.WON,
				(
					"%s must allow recovery (power %.2f, yaw %.2f): %s; gap %.2f."
					% [course_id, power, yaw, state.reason, state.gap()]
				)
			)
			_expect(
				state.chase_time > 0.0 and state.chase_time < state.clock,
				"Recovery time must exclude the safe aiming, fetch and transition phases."
			)


func _test_failures_and_stumbles() -> void:
	var missed := State.new()
	_throw(missed, 0.55)
	drive(missed, 30, false)
	_expect(
		missed.phase == State.Phase.LOST and "gate" in missed.reason,
		"Missing retrieval must end at the marked gate, with a reason."
	)
	var outside := State.new()
	_throw(outside, 1.0, deg_to_rad(22))
	drive(outside)
	_expect(
		outside.phase == State.Phase.LOST and "lawn" in outside.reason,
		"An out-of-bounds throw must offer a retry, never a scored teleport."
	)
	var bumped := State.new()
	_throw(bumped, 1.0)
	for frame in 2400:
		bumped.step(State.STEP)
		if bumped.stumbles > 0:
			break
	_expect(
		bumped.stumbles == 1 and bumped.stumble_left > 0.0,
		"Running into the first hurdle must cause a readable stumble."
	)
	var z: float = bumped.player.z
	bumped.step(0.2)
	_expect(
		bumped.stumbles == 1 and bumped.player.z < z,
		"One obstacle cannot repeatedly punish the player or leave them stuck."
	)


func _test_fetch_reachability() -> void:
	for course_id in Course.IDS:
		_test_course_fetches(course_id)


func _test_course_fetches(course_id: String) -> void:
	for yaw in [-22.0, -10.0, 0.0, 10.0, 22.0]:
		for pitch in [20.0, 38.0, 58.0]:
			for power in [0.2, 0.6, 1.0]:
				var state := State.new(course_id)
				state.set_aim(deg_to_rad(yaw), deg_to_rad(pitch))
				state.begin_charge()
				state.step((power - 0.2) / 0.65)
				state.release_throw()
				for frame in 1440:
					state.step(State.STEP)
					if state.phase != State.Phase.FETCH:
						break
				_expect(
					state.phase in [State.Phase.READY, State.Phase.LOST],
					"Every %s throw must fetch or explain a failure, never hang." % course_id
				)


func _test_park_forks() -> void:
	for side in [-1.0, 1.0]:
		var state := State.new("park")
		_throw(state, 0.85, side * 0.12)
		var clipped := false
		var seen_fork := false
		for tick in 3600:
			state.step(State.STEP)
			if state.phase == State.Phase.CHASE:
				for obstacle: Dictionary in state.course.obstacles:
					if Course.overlaps(state.dog, obstacle, 0.28):
						clipped = true
				if -state.dog.z > 36.0 and -state.dog.z < 65.0:
					seen_fork = true
					if state.dog.x * side < 1.0:
						clipped = true
			if state.phase in [State.Phase.WON, State.Phase.LOST]:
				break
		_expect(
			state.route_side == side and seen_fork,
			"A real %s-lawn pickup must choose and travel the corresponding fork." % side
		)
		_expect(not clipped, "Baloo must clear every obstacle on the %s park fork." % side)
		_expect(
			state.phase == State.Phase.LOST and "park gate" in state.reason,
			"Each missed park chase must end at its own marked gate."
		)
	var yard := State.new()
	var park := State.new("park")
	_expect(
		yard.course.exit_distance == 88.0 and park.course.exit_distance == 112.0,
		"Creating a park run must not change an existing backyard simulation."
	)


func _test_hedge_and_retrieval() -> void:
	var state := State.new("park")
	state.phase = State.Phase.CHASE
	state.player = Vector3(0, 0, -30)
	state.pickup = Vector3(2, 0, -15)
	state.route_side = 1.0
	state.dog = Vector3(3.4, 0, -40)
	state.step(0.8)
	_expect(
		state.player.z > -32.0 and state.stumbles == 1,
		"The fork hedge must block a shortcut without repeatedly penalizing the runner."
	)
	state.step(1.2, 1.0)
	_expect(
		state.player.x > 1.2 and state.player.z < -32.0 and state.stumbles == 1,
		"A runner blocked by the hedge must be able to steer out and continue."
	)
	state.player = Vector3(-1.16, 0, -50)
	state.dog = Vector3(1.06, 0, -50)
	state.stumble_left = 0.0
	_expect(
		state.gap() < State.CATCH_DISTANCE and not state.can_retrieve(),
		"A nearby dog across the hedge must not be retrievable through it."
	)
	state.dog = Vector3(-2, 0, -51)
	_expect(state.can_retrieve(), "The same catch window must work on the runner's side.")
	var obstacle: Dictionary = state.course.next_obstacle(39.0, -1.0)
	_expect(
		obstacle.get("id") == "meadow_bench",
		"A meadow runner must not receive the other fork's bench warning."
	)


func _ground_ball(course: RefCounted, x: float, distance: float) -> RefCounted:
	var ball := Ball.new(course)
	ball.position = course.ground_position(x, distance)
	ball.position.y = (
		course.floor_height(ball.position) + Ball.RADIUS / course.floor_normal(ball.position).y
	)
	return ball


func _test_slope_rolling() -> void:
	var course := Course.new("woodland")
	var stone := _ground_ball(course, 2.0, 20.0)
	var grass := _ground_ball(course, -2.0, 20.0)
	var flat := _ground_ball(Course.new("park"), 2.0, 20.0)
	for tick in 120:
		stone.step(State.STEP)
		grass.step(State.STEP)
		flat.step(State.STEP)
	_expect(
		stone.position.z < -20.8 and stone.velocity.z < -0.5 and not stone.resting,
		"A stationary ball on the downhill stone path must roll under gravity, not sleep."
	)
	_expect(
		(
			grass.resting
			and is_equal_approx(grass.position.z, -20.0)
			and flat.resting
			and is_equal_approx(flat.position.z, -20.0)
		),
		"Grass must grip the same hill, while a flat stone path cannot create downhill motion."
	)
	var uphill := _ground_ball(course, 2.0, 7.0)
	uphill.velocity = Vector3.FORWARD.slide(course.floor_normal(uphill.position)).normalized() * 3.0
	var deepest := 0.0
	for tick in 240:
		uphill.step(State.STEP)
		var floor_y: float = (
			course.floor_height(uphill.position)
			+ Ball.RADIUS / course.floor_normal(uphill.position).y
		)
		deepest = minf(deepest, uphill.position.y - floor_y)
	_expect(
		uphill.position.z > -7.0 and uphill.velocity.z > 0.0,
		"A weak uphill roll on stone must slow, reverse and roll back down."
	)
	_expect(deepest > -0.0001, "Slope changes must not let the ball sink into the terrain.")


func _test_terrain_geometry() -> void:
	var course := Course.new("woodland")
	for area in [Rect2(-6, -5, 12, 145), course.paving[0], course.mud[0]]:
		var mesh := Terrain.build(course, area)
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var height_error := 0.0
		var normal_error := 0.0
		for index in range(0, vertices.size(), 3):
			var centre := (vertices[index] + vertices[index + 1] + vertices[index + 2]) / 3.0
			var face_normal := (
				(vertices[index + 2] - vertices[index])
				. cross(vertices[index + 1] - vertices[index])
				. normalized()
			)
			height_error = maxf(height_error, absf(centre.y - course.terrain_height(centre)))
			normal_error = maxf(
				normal_error, normals[index].distance_to(course.floor_normal(centre))
			)
			normal_error = maxf(normal_error, normals[index].distance_to(face_normal))
		_expect(
			height_error < 0.0001 and normal_error < 0.0001,
			"Every rendered terrain triangle must agree with the collision height and normal."
		)


func _test_hill_movement_and_retrieval() -> void:
	var state := State.new("woodland")
	state.phase = State.Phase.CHASE
	state.player = state.course.ground_position(-3, 6)
	state.dog = state.course.ground_position(-3, 20)
	state.step(1.0)
	_expect(
		state.player.y > 2.0 and absf(state.course.height_above_ground(state.player)) < 0.0001,
		"Grounded auto-running must climb the real hill rather than pass through it."
	)
	state.step(State.STEP, 0.0, true)
	_expect(
		state.jumps == 1 and state.course.height_above_ground(state.player) > 0.05,
		"Jump must work from an elevated hill, not only at world height zero."
	)
	state.step(1.9)
	_expect(
		absf(state.course.height_above_ground(state.player)) < 0.0001,
		"A hillside jump must land on the terrain below its new position."
	)
	for jump in [false, true]:
		var muddy := State.new("woodland")
		muddy.phase = State.Phase.CHASE
		muddy.player = muddy.course.ground_position(-3, 56.0)
		muddy.step(0.5, 0.0, jump)
		var travelled := -muddy.player.z - 56.0
		_expect(
			travelled > 3.3 if jump else absf(travelled - 2.2) < 0.01,
			"Elevated mud must slow grounded runners, but not a jump above it."
		)
	state = State.new("woodland")
	state.phase = State.Phase.CHASE
	state.chase_time = 1.0
	state.player = state.course.ground_position(-2, 44.0)
	state.dog = state.course.ground_position(-2, 45.5)
	_expect(state.can_retrieve(), "A grounded hilltop catch must use height above terrain.")
	state.step(State.STEP, 0.0, false, true)
	_expect(state.phase == State.Phase.WON, "A hilltop Retrieve must actually recover the ball.")


func _test_woodland_route() -> void:
	for yaw in [-0.12, 0.12]:
		var state := State.new("woodland")
		_throw(state, 1.0, yaw)
		var clipped := false
		var underground := false
		var climbed := false
		for tick in 4800:
			state.step(State.STEP)
			if state.phase == State.Phase.CHASE:
				for obstacle: Dictionary in state.course.obstacles:
					if Course.overlaps(state.dog, obstacle, 0.28):
						clipped = true
				underground = underground or state.course.height_above_ground(state.dog) < -0.0001
				climbed = climbed or state.dog.y > 2.0
			if state.phase in [State.Phase.WON, State.Phase.LOST]:
				break
		_expect(
			climbed and not clipped and not underground,
			"Baloo must traverse every woodland hill and clear all logs and timber without clipping."
		)
		_expect(
			state.phase == State.Phase.LOST and "woodland gate" in state.reason,
			"A missed woodland recovery must end at the correct course exit."
		)
