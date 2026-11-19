extends RefCounted

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const Options = preload("res://games/baloos_chase/options.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const COURSE_STARTS: Array[float] = [0.0, 27.0, 45.0]
const THROW_DELAYS: Array[float] = [8.0, 2.0, 2.0]
const STEPS: Array[Dictionary] = [
	{
		"time": 0.0,
		"title": "He gets the ball. You do the fetching.",
		"body": "Throw, chase, retrieve. Catch Baloo before the gate to open the next course.",
	},
	{
		"time": 4.0,
		"title": "Aim for the open lawn",
		"body": "A / D aims sideways; W / S changes height. The dotted arc shows the first impact.",
	},
	{
		"time": 7.0,
		"title": "Hold F, then release",
		"body":
		"More charge gives Baloo a bigger head start. Grass grips; paving lets the ball roll.",
	},
	{
		"time": 10.0,
		"title": "Get ready to chase",
		"body":
		"Baloo fetches the actual bouncing ball. After the countdown, you run automatically.",
	},
	{
		"time": 13.0,
		"title": "You run. Baloo leads.",
		"body":
		"A / D steers freely. Watch the course ahead, not just the dog. Reach him before the gate.",
	},
	{
		"time": 15.5,
		"title": "Steer and jump",
		"body":
		"Space jumps the striped hurdles. Go around tall crates, and avoid mud that slows you.",
	},
	{
		"time": 19.0,
		"title": "Sniff stops are your chance",
		"body":
		"Close the gap while Baloo sniffs. Press E when Retrieve appears, with both feet down.",
	},
	{
		"time": 23.0,
		"title": "Good dog! Next course",
		"body":
		"Any recovery opens the next course. Use Next course to head straight into The Park.",
	},
	{
		"time": 27.0,
		"title": "Pick your park fork",
		"body": "A left-lawn pickup takes the meadow; right takes the paving. Follow Baloo's side.",
	},
	{
		"time": 32.0,
		"title": "The hedge is not a shortcut",
		"body": "Jump low rails, steer around benches and stay on your side of the central hedge.",
	},
	{
		"time": 36.0,
		"title": "Catch him before the gate",
		"body":
		"Watch the gap and sniff signs. Retrieve needs a clear reach, not a catch through a hedge.",
	},
	{
		"time": 41.0,
		"title": "The woodland trail opens",
		"body":
		"Recover the ball in The Park to unlock the third course. Medals never gate progress.",
	},
	{
		"time": 45.0,
		"title": "Hills change the throw",
		"body":
		"The real terrain redirects the ball. Soft ground grips; stone lets it roll downhill.",
	},
	{
		"time": 51.0,
		"title": "Logs, timber and muddy ground",
		"body": "Space clears marked logs. Steer around tall timber and mud, then close in for E.",
	},
	{
		"time": 57.0,
		"title": "Recoveries earn medals",
		"body":
		"Bronze: recover. Silver: no stumbles. Gold: clean and within this course's time target.",
	},
	{
		"time": 62.0,
		"title": "Another throw, another chance",
		"body":
		"Throw again replays this course. R retries; Escape pauses. Mouse, gamepad and touch work too.",
	},
]

var results: Array[Dictionary] = []
var _course_index := 0
var _phase := -1
var _held: Dictionary = {}
var _phases: Dictionary = {}
var _aimed := false
var _retrieve_since := -1.0
var _showed_retrieve := false


func configure(variant: String) -> bool:
	if variant != "solo":
		return false
	var tree := Engine.get_main_loop() as SceneTree
	var achievements := tree.root.get_node("AchievementManager")
	var existing_progress := FileAccess.file_exists(Records.PATH)
	for id in [
		"baloo_first_fetch", "baloo_park_fetch", "baloo_woodland_fetch", "baloo_clean_fetch"
	]:
		existing_progress = existing_progress or bool(achievements.call("is_unlocked", id))
	if existing_progress:
		push_error("Baloo tutorial recording requires a fresh disposable user profile.")
		return false
	results.clear()
	_course_index = 0
	_phase = -1
	_held.clear()
	_phases.clear()
	_aimed = false
	_retrieve_since = -1.0
	_showed_retrieve = false
	return true


func steps() -> Array[Dictionary]:
	return STEPS


func duration() -> float:
	return 67.0


func settings_overrides() -> Dictionary:
	var overrides := {
		Options.AIM_SENSITIVITY: 1.0,
		Options.THROW_MODE: 0,
		Options.TOUCH_MODE: 2,
	}
	for binding: Dictionary in Options.bindings():
		overrides[binding["key"]] = binding["default"]
	return overrides


func configure_session(session: Node) -> void:
	session.call("configure_single_player")
	session.call("set_level", "backyard")


func start(scene: Node) -> void:
	_release_keys(scene)


func update(scene: Node, time: float, _delta: float) -> void:
	var state := scene.get("state") as State
	if state.phase != _phase:
		_release_keys(scene)
		_phase = state.phase
		_phases["%s:%d" % [state.course.id, state.phase]] = true
		print(
			"Baloo tutorial %s / %s at %.2f" % [state.course.id, State.Phase.find_key(_phase), time]
		)
	if state.phase == State.Phase.AIM:
		(scene.get("chase_hud") as Control).show()
		_retrieve_since = -1.0
		var local_time := time - COURSE_STARTS[_course_index]
		if _course_index == 0 and local_time < 5.3:
			_key(scene, KEY_D, local_time >= 4.3 and local_time < 4.65)
			_key(scene, KEY_A, local_time >= 4.65)
		elif local_time >= 1.0:
			_key(scene, KEY_A, state.aim_yaw > -0.065)
			_key(scene, KEY_D, state.aim_yaw < -0.095)
			_aimed = _aimed or state.aim_yaw < -0.065
		if local_time >= THROW_DELAYS[_course_index]:
			var power_target := 0.85 if _course_index == 0 else 0.61
			_key(scene, KEY_F, not state.charging or state.power < power_target)
	elif state.phase == State.Phase.CHASE:
		_chase(scene, state)
	elif state.phase == State.Phase.WON and not bool(scene.get("_round_active")):
		(scene.get("chase_hud") as Control).hide()
		_observe_result(scene, state, time)
		if _course_index + 1 < COURSE_STARTS.size() and time >= COURSE_STARTS[_course_index + 1]:
			var next := scene.get("_next_course_button") as Button
			if next.visible and not next.disabled:
				_release_keys(scene)
				next.pressed.emit()
				_course_index += 1
				_phase = -1


func _chase(scene: Node, state: State) -> void:
	var target := state.course.route_x(-state.player.z + 2.0, state.pickup, state.route_side)
	if state.gap() < 5.0:
		target = state.dog.x
	_key(scene, KEY_A, target < state.player.x - 0.16)
	_key(scene, KEY_D, target > state.player.x + 0.16)
	var jump := false
	for obstacle: Dictionary in state.course.obstacles:
		var ahead := -Vector3(obstacle["position"]).z + state.player.z
		if Course.is_jumpable(obstacle) and ahead > 2.6 and ahead < 3.1:
			jump = true
	_key(scene, KEY_SPACE, jump)
	var can_retrieve := state.can_retrieve()
	if not can_retrieve:
		_retrieve_since = -1.0
	elif _retrieve_since < 0.0:
		_retrieve_since = state.clock
	# Leave the first retrieval prompt visible for a readable beat.
	var showed_prompt := can_retrieve and state.clock - _retrieve_since >= 0.4
	_showed_retrieve = _showed_retrieve or showed_prompt
	_key(scene, KEY_E, can_retrieve and (_course_index > 0 or showed_prompt))


func _observe_result(scene: Node, state: State, time: float) -> void:
	if results.size() > _course_index:
		return
	(
		results
		. append(
			{
				"course": state.course.id,
				"at": time,
				"recovery": state.chase_time,
				"jumps": state.jumps,
				"stumbles": state.stumbles,
				"sniffs": state.sniffed_spots.size(),
				"saved": bool(scene.get("_record_saved")),
			}
		)
	)
	print("Baloo tutorial recovery: %s" % results.back())


func validate_finished(scene: Node) -> bool:
	_release_keys(scene)
	var state := scene.get("state") as State
	var complete := (
		_aimed
		and _showed_retrieve
		and results.size() == Course.IDS.size()
		and state.course.id == "woodland"
		and state.phase == State.Phase.WON
		and not bool(scene.get("_round_active"))
		and (scene.get_node("%RoundOver") as Control).visible
	)
	for index in results.size():
		var result := results[index]
		complete = (
			complete
			and result["course"] == Course.IDS[index]
			and result["jumps"] > 0
			and result["sniffs"] > 0
			and result["stumbles"] == 0
			and result["saved"]
		)
		for phase in [State.Phase.FETCH, State.Phase.READY, State.Phase.CHASE]:
			complete = complete and _phases.has("%s:%d" % [result["course"], phase])
	if not complete:
		push_error("Baloo tutorial did not finish its real-input lessons: %s" % results)
	return complete


func _key(scene: Node, code: int, pressed: bool) -> void:
	if bool(_held.get(code, false)) == pressed:
		return
	if pressed:
		_held[code] = true
	else:
		_held.erase(code)
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	scene.call("_handle_gameplay_input", event)


func _release_keys(scene: Node) -> void:
	for code: int in _held.keys():
		_key(scene, code, false)
