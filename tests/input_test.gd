extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Inputs = preload("res://games/baloos_chase/chase/input_router.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_charge_contexts()
	_test_multitouch()
	_test_gamepad()
	_test_three_complete_input_runs()
	if failures.is_empty():
		print("Baloo input tests passed: keyboard, mouse, pad, multitouch and phase gates.")
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func router(state: RefCounted) -> RefCounted:
	var input := Inputs.new()
	input.state = state
	input.device = 0
	input.aim_rect = Rect2(0, 0, 800, 450)
	input.touch_rects = {
		"left": Rect2(0, 500, 70, 70),
		"right": Rect2(80, 500, 70, 70),
		"throw": Rect2(700, 500, 90, 70),
		"jump": Rect2(500, 500, 90, 70),
		"retrieve": Rect2(600, 500, 90, 70),
	}
	return input


func key(code: int, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	return event


func pad(button: int, pressed: bool, device := 0) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	return event


func axis(which: int, value: float, device := 0) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = which
	event.axis_value = value
	return event


func touch(index: int, point: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	return event


func tick(state: RefCounted, input: RefCounted, delta := 1.0 / 120.0) -> void:
	var phase: int = state.phase
	var command: Dictionary = input.frame(delta)
	state.step(delta, command["steering"], command["jump"], command["retrieve"])
	if state.phase != phase:
		input.clear_input()


func _test_charge_contexts() -> void:
	var state := State.new()
	var input := router(state)
	input.handle(key(KEY_F, true))
	tick(state, input, 0.6)
	_expect(state.charging and state.power > 0.5, "A held keyboard throw must charge.")
	input.clear_input()
	input.handle(key(KEY_F, false))
	_expect(
		state.phase == State.Phase.AIM and not state.charging,
		"Releasing a pre-pause charge must not throw."
	)
	input.handle(key(KEY_F, true))
	tick(state, input, 0.3)
	input.handle(key(KEY_F, false))
	_expect(state.phase == State.Phase.FETCH, "A fresh press after pause must work.")
	var old := state.ball.position
	input.handle(key(KEY_F, true))
	input.handle(key(KEY_F, false))
	_expect(state.ball.position == old, "A second throw cannot replace a live ball.")
	state = State.new()
	input.state = state
	input.clear_input()
	input.tap_throw = true
	input.handle(key(KEY_F, true))
	input.handle(key(KEY_F, false))
	tick(state, input, 0.5)
	_expect(state.charging, "Two-press mode must keep charging after the first release.")
	input.handle(key(KEY_F, true))
	_expect(state.phase == State.Phase.FETCH, "The second fresh press must launch.")
	state = State.new()
	input.state = state
	input.tap_throw = false
	input.clear_input(false)
	input.bindings["throw"] = KEY_T
	input.handle(key(KEY_F, false))
	input.handle(key(KEY_F, true))
	_expect(not state.charging, "An old binding must stop controlling the action.")
	input.handle(key(KEY_T, true))
	_expect(state.charging, "The rebound action must be usable.")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = Vector2(400, 200)
	mouse.pressed = true
	input.handle(mouse)
	input.handle(key(KEY_T, false))
	_expect(state.charging, "Releasing one of two held throw sources must not launch early.")
	mouse.pressed = false
	input.handle(mouse)
	_expect(state.phase == State.Phase.FETCH, "The last throw-source release must launch once.")


func _test_multitouch() -> void:
	var state := State.new()
	var input := router(state)
	input.handle(touch(4, Vector2(300, 200), true))
	input.handle(touch(7, Vector2(740, 530), true))
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = Vector2(380, 160)
	input.handle(drag)
	tick(state, input, 0.3)
	_expect(
		state.charging and state.aim_yaw > 0.0,
		"One finger must aim while an independent finger charges."
	)
	input.handle(touch(4, Vector2(740, 530), false))
	_expect(state.charging, "Lifting the aim finger over Throw must not release the throw finger.")
	var canceled := touch(7, Vector2(740, 530), false)
	canceled.canceled = true
	input.handle(canceled)
	_expect(
		state.phase == State.Phase.AIM and not state.charging,
		"Canceled touches must cancel, not launch, a throw."
	)
	input.tap_throw = true
	input.handle(touch(7, Vector2(740, 530), true))
	_expect(state.charging, "A fresh tap-mode touch must start charging.")
	input.handle(canceled)
	_expect(not state.charging, "A canceled touch must also cancel two-press charging.")
	input.tap_throw = false
	state.phase = State.Phase.CHASE
	input.handle(touch(1, Vector2(110, 530), true))
	input.handle(touch(2, Vector2(540, 530), true))
	tick(state, input, 0.1)
	_expect(
		state.player.x > 0 and state.player.y > 0,
		"Independent fingers must steer and jump simultaneously."
	)
	input.handle(touch(1, Vector2(110, 530), false))
	tick(state, input, 0.4)
	var x: float = state.player.x
	tick(state, input, 0.4)
	_expect(is_equal_approx(x, state.player.x), "Released steering must not stick.")


func _test_gamepad() -> void:
	var state := State.new()
	var input := router(state)
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 1, 1))
	_expect(not state.charging, "Unassigned controllers must not affect the game.")
	input.handle(axis(JOY_AXIS_RIGHT_X, 0.9))
	tick(state, input, 0.3)
	_expect(state.aim_yaw > 0.0, "The assigned right stick must aim.")
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 1))
	tick(state, input, 0.4)
	input.clear_input()
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 1))
	_expect(not state.charging, "A trigger held across a context reset must remain blocked.")
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 0))
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 1))
	_expect(state.charging, "Returning the trigger to neutral must re-arm it.")
	input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 0))
	_expect(state.phase == State.Phase.FETCH, "The assigned trigger release must throw.")
	state.phase = State.Phase.CHASE
	input.handle(pad(JOY_BUTTON_X, true))
	input.clear_input()
	_expect(not input.frame(0.1)["retrieve"], "A held retrieval cannot leak across a phase.")
	input.handle(axis(JOY_AXIS_LEFT_X, 0.1))
	_expect(is_zero_approx(input.frame(0.1)["steering"]), "Stick drift must respect the deadzone.")


func _test_three_complete_input_runs() -> void:
	for scheme in ["keyboard", "gamepad", "touch"]:
		_complete_input_run(scheme, "backyard", -0.045)
		for course_id in ["park", "woodland"]:
			for yaw in [-0.08, 0.08]:
				_complete_input_run(scheme, course_id, yaw)


func _complete_input_run(scheme: String, course_id: String, yaw: float) -> void:
	var state := State.new(course_id)
	state.set_aim(yaw, deg_to_rad(38))
	var input := router(state)
	match scheme:
		"keyboard":
			input.handle(key(KEY_F, true))
		"gamepad":
			input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 1))
		"touch":
			input.handle(touch(9, Vector2(740, 530), true))
	for frame in 64:
		tick(state, input)
	match scheme:
		"keyboard":
			input.handle(key(KEY_F, false))
		"gamepad":
			input.handle(axis(JOY_AXIS_TRIGGER_RIGHT, 0))
		"touch":
			input.handle(touch(9, Vector2(740, 530), false))
	for frame in 3600:
		if state.phase == State.Phase.CHASE:
			var target: float = state.course.route_x(
				-state.player.z + 2.0, state.pickup, state.route_side
			)
			if state.gap() < 5.0:
				target = state.dog.x
			var direction := (
				0
				if absf(target - state.player.x) < 0.16
				else (1 if target > state.player.x else -1)
			)
			var jump := false
			for obstacle: Dictionary in state.course.obstacles:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if Course.is_jumpable(obstacle) and ahead > 2.6 and ahead < 3.1:
					jump = true
			_actions(input, scheme, direction, jump, state.can_retrieve())
		tick(state, input)
		if state.phase in [State.Phase.WON, State.Phase.LOST]:
			break
	_expect(
		state.phase == State.Phase.WON,
		(
			"%s must recover the %s throw (yaw %.2f) through its input adapter."
			% [scheme, course_id, yaw]
		)
	)


func _actions(
	input: RefCounted, scheme: String, direction: int, jump: bool, retrieve: bool
) -> void:
	match scheme:
		"keyboard":
			input.handle(key(KEY_A, direction < 0))
			input.handle(key(KEY_D, direction > 0))
			input.handle(key(KEY_SPACE, jump))
			input.handle(key(KEY_E, retrieve))
		"gamepad":
			input.handle(axis(JOY_AXIS_LEFT_X, float(direction)))
			input.handle(pad(JOY_BUTTON_A, jump))
			input.handle(pad(JOY_BUTTON_X, retrieve))
		"touch":
			input.handle(touch(1, Vector2(30, 530), direction < 0))
			input.handle(touch(2, Vector2(110, 530), direction > 0))
			input.handle(touch(3, Vector2(540, 530), jump))
			input.handle(touch(4, Vector2(640, 530), retrieve))
