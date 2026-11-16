extends RefCounted

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Options = preload("res://games/baloos_chase/options.gd")
const PAD_BUTTONS := {
	JOY_BUTTON_A: "jump",
	JOY_BUTTON_X: "retrieve",
	JOY_BUTTON_Y: "retry",
	JOY_BUTTON_DPAD_LEFT: "left",
	JOY_BUTTON_DPAD_RIGHT: "right",
}

var state: RefCounted
var bindings := Options.DEFAULT_KEYS.duplicate()
var device := -1
var deadzone := 0.22
var sensitivity := 1.0
var tap_throw := false
var aim_rect := Rect2()
var touch_rects: Dictionary = {}
var last_device := "keyboard"
var _held: Dictionary = {}
var _active: Dictionary = {}
var _blocked: Dictionary = {}
var _touches: Dictionary = {}
var _steer_axis := 0.0
var _aim_axis := Vector2.ZERO
var _stick_blocked := false
var _aim_blocked := false
var _jump := false
var _retrieve := false
var _retry := false


func handle(event: InputEvent) -> bool:
	if state == null:
		return false
	if event is InputEventKey:
		return _key_input(event)
	if event is InputEventMouse:
		return _mouse_input(event)
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		return _gamepad_input(event)
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return _touch_input(event)
	return false


func _key_input(event: InputEventKey) -> bool:
	if event.echo:
		return false
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	var action := ""
	for candidate: String in bindings:
		if int(bindings[candidate]) == key:
			action = candidate
			break
	if action.is_empty():
		action = {KEY_LEFT: "left", KEY_RIGHT: "right", KEY_UP: "up", KEY_DOWN: "down"}.get(key, "")
	var source := "key:%d" % key
	if action.is_empty() and not _held.has(source) and not _blocked.has(source):
		return false
	last_device = "keyboard"
	_button(source, action, event.pressed)
	return true


func _mouse_input(event: InputEventMouse) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventMouseMotion:
		if state.phase == State.Phase.AIM and aim_rect.has_point(event.position):
			_aim(event.relative)
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var role := _role_at(event.position)
		if role == "aim":
			role = "throw"
		if role.is_empty() and event.pressed:
			return false
		last_device = "keyboard"
		_button("mouse", role, event.pressed, event.canceled)
		return true
	return false


func _gamepad_input(event: InputEvent) -> bool:
	if device < 0 or event.device != device:
		return false
	last_device = "gamepad"
	if event is InputEventJoypadButton:
		if not PAD_BUTTONS.has(event.button_index):
			return false
		_button("pad:%d" % event.button_index, PAD_BUTTONS[event.button_index], event.pressed)
		return true
	match event.axis:
		JOY_AXIS_LEFT_X:
			_steer_axis = event.axis_value
			if absf(_steer_axis) <= deadzone:
				_stick_blocked = false
		JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
			if event.axis == JOY_AXIS_RIGHT_X:
				_aim_axis.x = event.axis_value
			else:
				_aim_axis.y = event.axis_value
			if _aim_axis.length() <= deadzone:
				_aim_blocked = false
		JOY_AXIS_TRIGGER_RIGHT:
			if event.axis_value >= 0.55:
				_button("trigger", "throw", true)
			elif event.axis_value <= 0.25:
				_button("trigger", "throw", false)
		_:
			return false
	return true


func _touch_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		last_device = "touch"
		if not event.pressed:
			var source := "touch:%d" % event.index
			_touches.erase(event.index)
			_button(source, "", false, event.canceled)
			return true
		var role := _role_at(event.position)
		if role.is_empty():
			return false
		_touches[event.index] = {"role": role, "position": event.position}
		if role != "aim":
			_button("touch:%d" % event.index, role, true)
		return true
	if event is InputEventScreenDrag and _touches.has(event.index):
		var touch: Dictionary = _touches[event.index]
		if touch["role"] == "aim":
			_aim(event.position - Vector2(touch["position"]))
		touch["position"] = event.position
		return true
	return false


func _role_at(position: Vector2) -> String:
	for role: String in touch_rects:
		if Rect2(touch_rects[role]).has_point(position):
			return role
	return "aim" if aim_rect.has_point(position) else ""


func _aim(relative: Vector2) -> void:
	if state.phase == State.Phase.AIM:
		var unit := sensitivity * 1.1 / maxf(aim_rect.size.x, 1.0)
		state.set_aim(state.aim_yaw + relative.x * unit, state.aim_pitch - relative.y * unit)


func _button(source: String, action: String, pressed: bool, canceled := false) -> void:
	if not pressed:
		var previous: String = _active.get(source, "")
		_active.erase(source)
		_held.erase(source)
		_blocked.erase(source)
		if previous == "throw":
			if canceled:
				state.cancel_charge()
			elif not tap_throw and not _active.values().has("throw"):
				state.release_throw()
		return
	if _held.has(source):
		return
	_held[source] = true
	if _blocked.has(source):
		return
	_active[source] = action
	match action:
		"throw":
			if tap_throw and state.charging:
				state.release_throw()
			else:
				state.begin_charge()
		"jump":
			_jump = state.phase == State.Phase.CHASE
		"retrieve":
			_retrieve = state.phase == State.Phase.CHASE
		"retry":
			_retry = true


func frame(delta: float) -> Dictionary:
	var horizontal := float(_active.values().has("right")) - float(_active.values().has("left"))
	var vertical := float(_active.values().has("up")) - float(_active.values().has("down"))
	var stick := 0.0 if _stick_blocked else _axis(_steer_axis)
	if state.phase == State.Phase.AIM:
		var aiming := (
			Vector2.ZERO if _aim_blocked else Vector2(_axis(_aim_axis.x), _axis(_aim_axis.y))
		)
		state.set_aim(
			state.aim_yaw + (horizontal + aiming.x) * delta * 0.65 * sensitivity,
			state.aim_pitch + (vertical - aiming.y) * delta * 0.65 * sensitivity
		)
	var result := {
		"steering": clampf(horizontal + stick, -1.0, 1.0),
		"jump": _jump,
		"retrieve": _retrieve,
		"retry": _retry,
	}
	_jump = false
	_retrieve = false
	_retry = false
	return result


func _axis(value: float) -> float:
	return signf(value) * maxf(0.0, absf(value) - deadzone) / maxf(0.01, 1.0 - deadzone)


func is_action_held(action: String) -> bool:
	return _active.values().has(action)


func clear_input(block_held := true) -> void:
	var blocked := _blocked.duplicate() if block_held else {}
	if block_held:
		for source: String in _held:
			blocked[source] = true
	_held.clear()
	_active.clear()
	_touches.clear()
	_jump = false
	_retrieve = false
	_retry = false
	var keys: Array = bindings.values() + [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
	for key: int in keys:
		if Input.is_physical_key_pressed(key):
			blocked["key:%d" % key] = true
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		blocked["mouse"] = true
	var steer := _steer_axis if block_held else 0.0
	var aim := _aim_axis if block_held else Vector2.ZERO
	if device >= 0 and Input.get_connected_joypads().has(device):
		steer = Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		aim = Vector2(
			Input.get_joy_axis(device, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		)
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.25:
			blocked["trigger"] = true
		for button: int in PAD_BUTTONS:
			if Input.is_joy_button_pressed(device, button):
				blocked["pad:%d" % button] = true
	_steer_axis = steer
	_aim_axis = aim
	_stick_blocked = absf(steer) > deadzone
	_aim_blocked = aim.length() > deadzone
	_blocked = blocked
	if state != null:
		state.cancel_charge()
