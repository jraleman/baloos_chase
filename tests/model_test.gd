extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Ball = preload("res://games/baloos_chase/chase/ball_physics.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_ball_and_preview()
	_test_frame_rates()
	_test_complete_loop()
	_test_failures_and_stumbles()
	_test_fetch_reachability()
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


func _test_ball_and_preview() -> void:
	for yaw in [-0.12, 0.0, 0.12]:
		var state := State.new()
		state.set_aim(yaw, deg_to_rad(38))
		state.begin_charge()
		state.step(0.6)
		var preview := state.trajectory()
		state.release_throw()
		var trial := Ball.new()
		trial.launch(State.THROW_ORIGIN, state.aim_yaw, state.aim_pitch, state.power)
		for tick in 600:
			trial.step(State.STEP)
			if trial.first_impact != Vector3.INF:
				break
		_expect(
			trial.first_impact.distance_to(preview[-1]) < 0.00001,
			"The preview must match the simulated first collision on grass and paving."
		)
		_expect(
			trial.bounces > 0 and trial.velocity.y > 0,
			"The real ball must bounce, not stop at an authored endpoint."
		)
		for tick in 2400:
			trial.step(State.STEP)
		_expect(trial.resting, "Friction must eventually stop an unattended ball.")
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


func _test_frame_rates() -> void:
	var reference := Vector3.ZERO
	for fps in [30, 60, 144]:
		var state := State.new()
		_throw(state, 0.65)
		for frame in fps * 5:
			state.step(1.0 / fps, 0.2)
		if fps == 30:
			reference = state.dog
		else:
			_expect(
				state.dog.distance_to(reference) < 0.0001,
				"30, 60 and 144 Hz must drive the same fixed-step dog movement."
			)


func drive(state: RefCounted, seconds := 25.0, retrieve := true) -> void:
	for frame in int(seconds * 120):
		var steer := 0.0
		var jump := false
		if state.phase == State.Phase.CHASE:
			var target_x := Course.route_x(-state.player.z + 2.0, state.pickup, state.route_side)
			if state.gap() < 5.0:
				target_x = state.dog.x
			steer = clampf((target_x - state.player.x) * 3.0, -1.0, 1.0)
			for obstacle in Course.OBSTACLES:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if obstacle["kind"] == "hurdle" and ahead > 2.6 and ahead < 3.1:
					jump = true
		state.step(State.STEP, steer, jump, retrieve and state.can_retrieve())
		if state.phase == State.Phase.WON or state.phase == State.Phase.LOST:
			return


func _test_complete_loop() -> void:
	for power in [0.25, 0.55, 1.0]:
		for yaw in [-0.08, 0.08]:
			var state := State.new()
			_throw(state, power, yaw)
			drive(state)
			_expect(
				state.phase == State.Phase.WON,
				(
					"Good play must recover an ordinary throw (power %.2f, yaw %.2f): %s; gap %.2f."
					% [power, yaw, state.reason, state.gap()]
				)
			)
			_expect(
				state.chase_time > 0.0 and state.chase_time < state.clock,
				"Recovery time must exclude the safe aiming, fetch and transition phases."
			)
	var state := State.new()
	_expect(not state.release_throw(), "A release without a charge must not throw.")
	state.begin_charge()
	state.step(0.5)
	state.cancel_charge()
	_expect(
		not state.release_throw() and state.phase == State.Phase.AIM,
		"Canceling a charge must make a subsequent release harmless."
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
	for yaw in [-22.0, -10.0, 0.0, 10.0, 22.0]:
		for pitch in [20.0, 38.0, 58.0]:
			for power in [0.2, 0.6, 1.0]:
				var state := State.new()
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
					"Every supported throw must fetch or explain a failure, never hang."
				)
