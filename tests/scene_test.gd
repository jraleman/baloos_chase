extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const Options = preload("res://games/baloos_chase/options.gd")

var failures := PackedStringArray()
var game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	GameCatalog.select("baloos_chase")
	var packed := load("res://games/baloos_chase/gameplay.tscn") as PackedScene
	if packed == null:
		printerr("Baloo gameplay scene failed to load.")
		quit(1)
		return
	game = packed.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	if game.get("state") == null or game.get("chase_hud") == null:
		printerr("Baloo gameplay scene did not initialize.")
		quit(1)
		return
	await _test_pause_and_throw()
	await _test_results_and_retry()
	await _test_layouts()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.5, true, false, true).timeout
	if failures.is_empty():
		print(
			"Baloo scene tests passed: live input, shared pause/results/retry, saves and layouts."
		)
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _test_pause_and_throw() -> void:
	var state: RefCounted = game.get("state")
	_key(KEY_F, true)
	await process_frame
	_expect(state.charging, "Real Input.parse_input_event keyboard input must reach the game.")
	game.call("_update_round", 0.5, 0.0)
	game.call("open_pause_menu")
	await process_frame
	_expect(paused, "The shared pause menu must pause the scene tree.")
	var clock: float = state.clock
	await create_timer(0.05, true).timeout
	_expect(state.clock == clock, "Pausing must freeze ball, dog, charge and chase clocks.")
	_key(KEY_F, false)
	await process_frame
	var menu: Node = game.get("_pause_menu")
	menu.call("_on_resume_pressed")
	await process_frame
	_expect(
		not paused and not state.charging and state.phase == State.Phase.AIM,
		"Resuming after a release must cancel the old throw, not launch it."
	)
	_key(KEY_F, true)
	await process_frame
	game.call("_update_round", 0.55, 0.0)
	_key(KEY_F, false)
	await process_frame
	_expect(state.phase == State.Phase.FETCH, "A fresh keyboard throw must launch after resume.")
	game.set_process(true)
	await create_timer(0.05, true).timeout
	game.call("open_pause_menu")
	await process_frame
	var ball_position: Vector3 = state.ball.position
	var dog_position: Vector3 = state.dog
	await create_timer(0.05, true).timeout
	_expect(
		state.ball.position == ball_position and state.dog == dog_position,
		"The live ball and fetching dog must stop while the normally processing scene is paused."
	)
	menu = game.get("_pause_menu")
	menu.call("_on_resume_pressed")
	await create_timer(0.05, true).timeout
	game.set_process(false)
	_expect(
		state.ball.position != ball_position, "The same ball must continue flying after resume."
	)
	for frame in 600:
		game.call("_update_round", State.STEP, 0.0)
		if state.phase == State.Phase.CHASE:
			break
	_expect(state.phase == State.Phase.CHASE, "The normal scene must fetch and enter the chase.")
	game.set_process(true)
	await process_frame
	game.call("open_pause_menu")
	await process_frame
	var player_position: Vector3 = state.player
	var chase_time: float = state.chase_time
	dog_position = state.dog
	await create_timer(0.05, true).timeout
	_expect(
		(
			state.player == player_position
			and state.dog == dog_position
			and state.chase_time == chase_time
		),
		"Live auto-running, dog motion and recovery time must all freeze under the shared pause."
	)
	menu = game.get("_pause_menu")
	menu.call("_on_resume_pressed")
	await process_frame
	game.set_process(false)


func _test_results_and_retry() -> void:
	var state: RefCounted = game.get("state")
	for frame in 3600:
		if not bool(game.get("_round_active")):
			break
		if state.phase == State.Phase.CHASE:
			var target := Course.route_x(-state.player.z + 2.0, state.pickup, state.route_side)
			if state.gap() < 5.0:
				target = state.dog.x
			var direction := (
				0
				if absf(target - state.player.x) < 0.16
				else (1 if target > state.player.x else -1)
			)
			_key(KEY_A, direction < 0)
			_key(KEY_D, direction > 0)
			var jump := false
			for obstacle in Course.OBSTACLES:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if obstacle["kind"] == "hurdle" and ahead > 2.6 and ahead < 3.1:
					jump = true
			_key(KEY_SPACE, jump)
			_key(KEY_E, state.can_retrieve())
			Input.flush_buffered_events()
		game.call("_update_round", State.STEP, 0.0)
	_expect(
		state.phase == State.Phase.WON, "Normal scene input must recover the actual thrown ball."
	)
	_expect(game.get_node("%RoundOver").visible, "The shared results panel must appear.")
	_expect(game.get_node("%ResultLabel").text == "GOOD DOG!", "Results must describe a recovery.")
	_expect(game.get("_scores")[0] == 1, "Only a successful retrieval earns a recovered ball.")
	var stored := Records.new()
	_expect(
		stored.load_record() == OK and stored.best_time > 0.0,
		"A successful result must persist a readable best recovery time."
	)
	var before: float = stored.best_time
	game.call("_on_see_score_pressed")
	_expect(
		game.get_node("%ScorePanel").visible, "The shared detailed score screen must remain usable."
	)
	game.call("_on_back_to_results_pressed")
	_key(KEY_E, false)
	await process_frame
	game.call("_on_play_again_pressed")
	state = game.get("state")
	_expect(
		state.phase == State.Phase.AIM and state.player == Vector3.ZERO,
		"Shared Play Again must reset the entire course to safe aiming."
	)
	_expect(
		not state.charging and state.stumbles == 0 and state.hit_obstacles.is_empty(),
		"Retry must clear charge, stumbles and tipped obstacles."
	)
	_key(KEY_E, true)
	await process_frame
	var input: RefCounted = game.get("inputs")
	_expect(
		input.is_action_held("retrieve"),
		"A key released on the results screen must accept its first fresh press after retry."
	)
	_key(KEY_E, false)
	await process_frame
	state.lose("A test throw left the lawn.")
	for frame in 45:
		game.call("_update_round", State.STEP, 0.0)
	_expect(game.get("_scores")[0] == 0, "A failed attempt must not award a ball.")
	stored.load_record()
	_expect(
		stored.best_time == before, "A failed attempt must not overwrite a successful best time."
	)
	game.call("_on_play_again_pressed")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)
	await process_frame


func _test_layouts() -> void:
	var settings := root.get_node("Settings")
	settings.call("set_value", Options.TOUCH_MODE, 1)
	for dimensions in [Vector2i(1280, 720), Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = dimensions
		await process_frame
		await process_frame
		game.call("_resize")
		var hud: Control = game.get("chase_hud")
		var state: RefCounted = game.get("state")
		game.call("_present_hud")
		var rects: Dictionary = hud.get("touch_rects")
		_expect(rects.has("throw"), "Touch aiming must expose a Throw button at %s." % dimensions)
		state.phase = State.Phase.CHASE
		game.call("_present_hud")
		rects = hud.get("touch_rects")
		for action in ["left", "right", "jump", "retrieve"]:
			_expect(rects.has(action), "%s must have a separate touch target." % action)
			var rect: Rect2 = rects.get(action, Rect2())
			_expect(
				Rect2(Vector2.ZERO, hud.size).encloses(rect),
				"%s must remain on-screen at %s." % [action, dimensions]
			)
			for other: String in rects:
				if action != other:
					_expect(
						not rect.intersects(rects[other]),
						"Touch targets must not overlap at %s." % dimensions
					)
		state.phase = State.Phase.AIM
		game.call("_present_hud")
