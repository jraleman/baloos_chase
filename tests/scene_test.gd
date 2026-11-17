extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const Options = preload("res://games/baloos_chase/options.gd")

var failures := PackedStringArray()
var game: Node
var session: Node
var achievements: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	session = root.get_node("GameSession")
	achievements = root.get_node("AchievementManager")
	GameCatalog.select("baloos_chase")
	var existing_progress := FileAccess.file_exists(Records.PATH)
	for id in [
		"baloo_first_fetch", "baloo_park_fetch", "baloo_woodland_fetch", "baloo_clean_fetch"
	]:
		existing_progress = existing_progress or achievements.call("is_unlocked", id)
	if existing_progress:
		printerr("Baloo scene tests require a fresh disposable user profile.")
		quit(1)
		return
	await _test_course_picker(false)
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
	await _test_locked_start()
	await _test_pause_and_throw()
	await _test_results_and_retry()
	await _test_medal_results()
	_test_jump_prompts()
	for scale in [1.0, 1.3]:
		root.get_node("Settings").call("set_value", "ui/scale", scale)
		await _test_layouts()
	root.get_node("Settings").call("set_value", "ui/scale", 1.0)
	game.queue_free()
	await process_frame
	await process_frame
	await _test_course_picker(true, true)
	await _test_legacy_unlock(packed)
	await create_timer(0.5, true, false, true).timeout
	if failures.is_empty():
		print(
			"Baloo scene tests passed: live courses, progression, pause/retry, saves and layouts."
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


func _test_locked_start() -> void:
	var levels: Array = session.call("level_options")
	_expect(
		(
			levels.size() == 3
			and not session.call("setup_option_is_unlocked", levels[1])
			and not session.call("setup_option_is_unlocked", levels[2])
		),
		"A fresh profile must list all three courses, with the park and woodland locked."
	)
	_expect(
		"Backyard" in str(session.call("setup_option_requirement", levels[1])),
		"The locked park must explain how to open it."
	)
	_expect(
		"Park" in str(session.call("setup_option_requirement", levels[2])),
		"The locked woodland must explain its own prerequisite."
	)
	session.call("set_level", "park")
	_expect(
		session.call("selected_level")["id"] == "backyard",
		"The shared picker must reject a locked park selection."
	)
	session.call("set_level", "woodland")
	_expect(
		session.call("selected_level")["id"] == "backyard",
		"The shared picker must reject skipping straight to the woodland."
	)
	game.call("_next_course")
	_expect(game.get("state").course.id == "backyard", "Next cannot bypass a locked course.")
	game.get("state").lose("An unsuccessful first throw.")
	for frame in 45:
		game.call("_update_round", State.STEP, 0.0)
	_expect(
		(
			not achievements.call("is_unlocked", "baloo_first_fetch")
			and not FileAccess.file_exists(Records.PATH)
			and not game.get("_next_course_button").visible
			and game.get("_round_medal") == Medals.NONE
			and game.get("_medal_title").text == "NO MEDAL"
		),
		"A failed backyard attempt must not save completion or offer the park."
	)
	game.call("_on_play_again_pressed")
	await process_frame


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


func _drive_to_result(jump_obstacles := true, finish := true) -> void:
	var state: RefCounted = game.get("state")
	for frame in 3600:
		if not bool(game.get("_round_active")):
			break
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
			_key(KEY_A, direction < 0)
			_key(KEY_D, direction > 0)
			var jump := false
			for obstacle: Dictionary in state.course.obstacles:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if jump_obstacles and Course.is_jumpable(obstacle) and ahead > 2.6 and ahead < 3.1:
					jump = true
			_key(KEY_SPACE, jump)
			_key(KEY_E, state.can_retrieve())
			Input.flush_buffered_events()
		game.call("_update_round", State.STEP, 0.0)
		if not finish and state.phase in [State.Phase.WON, State.Phase.LOST]:
			return


func _test_results_and_retry() -> void:
	var state: RefCounted = game.get("state")
	_drive_to_result()
	_expect(
		state.phase == State.Phase.WON, "Normal scene input must recover the actual thrown ball."
	)
	_expect(game.get_node("%RoundOver").visible, "The shared results panel must appear.")
	_expect(game.get_node("%ResultLabel").text == "GOOD DOG!", "Results must describe a recovery.")
	_expect(game.get("_scores")[0] == 1, "Only a successful retrieval earns a recovered ball.")
	var stored := Records.new()
	_expect(
		stored.load_record() == OK and stored.best_time("backyard") > 0.0,
		"A successful result must persist a readable best recovery time."
	)
	_expect(
		(
			stored.best_medal("backyard") == Medals.GOLD
			and game.get("_medal_title").text == "GOLD MEDAL"
			and game.get("_medal_badge").medal == Medals.GOLD
			and game.get("_medal_best").text == "NEW BEST MEDAL!"
			and "First recovery record" in game.get_node("%RoundHighlight").text
		),
		"A first clean, fast recovery must show and save Gold alongside its first-time record."
	)
	var first_feedback: String = game.get_node("%RoundHighlight").text
	var header: Label = game.get("chase_hud").get("_record")
	_expect(
		"GOLD" in header.text and "%.2f s" % stored.best_time("backyard") in header.text,
		"The HUD behind the results must immediately show the newly saved time and medal."
	)
	game.call("_finish_round")
	_expect(
		game.call("_round_highlight_summary") == first_feedback,
		"Finishing an already saved round must not replace its original record comparison."
	)
	var before: float = stored.best_time("backyard")
	_expect(
		(
			session.call("setup_option_is_unlocked", session.call("level_options")[1])
			and game.get("_next_course_button").visible
			and "Park is open" in game.get_node("%RoundHighlight").text
			and not session.call("setup_option_is_unlocked", session.call("level_options")[2])
		),
		"A genuine backyard recovery must unlock and offer the park on the results screen."
	)
	game.call("_on_see_score_pressed")
	_expect(
		game.get_node("%ScorePanel").visible, "The shared detailed score screen must remain usable."
	)
	game.call("_on_back_to_results_pressed")
	await _test_course_action_layouts()
	_key(KEY_E, false)
	_key(KEY_F, true)
	await process_frame
	game.get("_next_course_button").pressed.emit()
	state = game.get("state")
	_expect(
		(
			state.course.id == "park"
			and state.phase == State.Phase.AIM
			and game.get("view").course.id == "park"
			and session.call("selected_level")["id"] == "park"
		),
		"Next must start the selected park rules and scenery, not just change the label."
	)
	_key(KEY_F, true)
	game.call("_update_round", 0.1, 0.0)
	_expect(not state.charging, "A throw held across the course change must remain blocked.")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)
	await process_frame
	state.set_aim(0.08, deg_to_rad(38))
	_key(KEY_F, true)
	await process_frame
	game.call("_update_round", 0.55, 0.0)
	_key(KEY_F, false)
	await process_frame
	_drive_to_result()
	_expect(
		state.phase == State.Phase.WON and state.route_side > 0.0,
		"Normal scene input must retrieve a real throw on the park's paved fork."
	)
	_expect(
		(
			achievements.call("is_unlocked", "baloo_park_fetch")
			and session.call("setup_option_is_unlocked", session.call("level_options")[2])
			and game.get("_next_course_button").visible
			and game.get("_next_course_button").text == "Next: The Woodland Trail"
			and "Woodland Trail is open" in game.get_node("%RoundHighlight").text
			and not achievements.call("is_unlocked", "baloo_woodland_fetch")
		),
		"A park recovery must award park completion and offer the newly unlocked woodland."
	)
	await _test_course_action_layouts()
	stored.load_record()
	var park_before: float = stored.best_time("park")
	_expect(
		park_before > 0.0 and stored.best_time("backyard") == before,
		"A park result must save separately from the backyard record."
	)
	achievements.get("_unlocked").clear()
	achievements.call("_load_state")
	_expect(
		(
			achievements.call("is_unlocked", "baloo_first_fetch")
			and achievements.call("is_unlocked", "baloo_park_fetch")
		),
		"Both course completions must survive reloading the host's achievement save."
	)
	_key(KEY_E, false)
	await process_frame
	game.call("_on_play_again_pressed")
	state = game.get("state")
	_expect(
		(
			state.phase == State.Phase.AIM
			and state.player == Vector3.ZERO
			and state.course.id == "park"
		),
		"Shared Play Again must reset the same selected course to safe aiming."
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
		stored.best_time("backyard") == before and stored.best_time("park") == park_before,
		"A failed attempt must not overwrite either course's successful best time."
	)
	game.call("_on_play_again_pressed")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)
	await process_frame
	await _test_woodland_progression(before)


func _test_woodland_progression(backyard_record: float) -> void:
	_key(KEY_F, true)
	await process_frame
	game.call("_update_round", 0.55, 0.0)
	_key(KEY_F, false)
	await process_frame
	_drive_to_result()
	var stored := Records.new()
	_expect(stored.load_record() == OK, "The repeated park result must remain readable.")
	var park_record: float = stored.best_time("park")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)
	await process_frame
	game.get("_next_course_button").pressed.emit()
	var state: RefCounted = game.get("state")
	var woodland_ready: bool = (
		state.course.id == "woodland"
		and state.phase == State.Phase.AIM
		and is_instance_valid(game.get("view"))
		and game.get("view").is_inside_tree()
		and game.get("view").course.id == "woodland"
		and session.call("selected_level")["id"] == "woodland"
	)
	_expect(
		woodland_ready,
		"The second Next action must start woodland physics, scenery and session selection."
	)
	if not woodland_ready:
		return
	_test_woodland_presentation()
	_key(KEY_F, true)
	await process_frame
	game.call("_update_round", 0.25, 0.0)
	_key(KEY_F, false)
	await process_frame
	for tick in 1200:
		game.call("_update_round", State.STEP, 0.0)
		if state.phase != State.Phase.FETCH:
			break
	_expect(
		(
			state.phase == State.Phase.READY
			and state.dog.y > 0.65
			and absf(state.course.height_above_ground(state.dog)) < 0.0001
		),
		"A real woodland throw must let Baloo fetch from the elevated hillside."
	)
	_drive_to_result()
	_expect(
		(
			state.phase == State.Phase.WON
			and achievements.call("is_unlocked", "baloo_woodland_fetch")
			and not game.get("_next_course_button").visible
		),
		"A genuine woodland recovery must award completion and hide Next on the final course."
	)
	stored.load_record()
	_expect(
		(
			stored.best_time("woodland") > 0.0
			and stored.best_time("park") == park_record
			and stored.best_time("backyard") == backyard_record
		),
		"The woodland result must save without changing either previous course's record."
	)
	achievements.get("_unlocked").clear()
	achievements.call("_load_state")
	_expect(
		(
			achievements.call("is_unlocked", "baloo_first_fetch")
			and achievements.call("is_unlocked", "baloo_park_fetch")
			and achievements.call("is_unlocked", "baloo_woodland_fetch")
		),
		"All three course completions must survive reloading the achievement save."
	)
	game.call("_next_course")
	_expect(game.get("state") == state, "The final course cannot wrap Next back to the backyard.")
	_key(KEY_E, false)
	await process_frame
	var scenery: Node3D = game.get("view")
	game.call("_on_play_again_pressed")
	_expect(
		(
			game.get("state").course.id == "woodland"
			and game.get("state").phase == State.Phase.AIM
			and game.get("view") == scenery
		),
		"Woodland retry must keep its course and reuse its scenery."
	)


func _test_woodland_presentation() -> void:
	var scenery: Node3D = game.get("view")
	var camera: Camera3D = scenery.get("camera")
	var base_camera_y := camera.position.y
	var hill := State.new("woodland")
	hill.phase = State.Phase.CHASE
	hill.player = hill.course.ground_position(-2, 8)
	hill.dog = hill.course.ground_position(-2, 9.5)
	scenery.call("present", hill, 0.0, true, true)
	var runner: Node3D = scenery.get("runner")
	var baloo: Node3D = scenery.get("baloo")
	_expect(
		(
			runner.position == hill.player
			and baloo.position == hill.dog
			and runner.basis.y.dot(hill.course.floor_normal(hill.player)) > 0.999
			and baloo.basis.y.dot(hill.course.floor_normal(hill.dog)) > 0.999
		),
		"Both rendered actors must follow the simulation's hillside position and ground normal."
	)
	_expect(
		is_equal_approx(camera.position.y - base_camera_y, hill.course.terrain_height(hill.player)),
		"The chase camera must rise with the terrain."
	)
	var camera_position := camera.position
	hill.player.y += 1.2
	scenery.call("present", hill, 0.0, true, true)
	_expect(
		camera.position.is_equal_approx(camera_position) and runner.position == hill.player,
		"A jump must lift the runner without introducing camera head bob."
	)
	for obstacle: Dictionary in hill.course.obstacles:
		var model := scenery.get_node(str(obstacle["id"])) as Node3D
		_expect(
			is_equal_approx(model.position.y, Course.bounds(obstacle).position.y),
			"Every elevated obstacle must be rendered at its collision box's base."
		)
	var terrain := scenery.get_node("TrailGround") as MeshInstance3D
	_expect(terrain.mesh.get_aabb().size.y >= 2.4, "Woodland scenery must contain real hills.")
	var aim := State.new("woodland")
	aim.set_aim(0.0, deg_to_rad(20))
	aim.begin_charge()
	scenery.call("present", aim, 0.0, true, true)
	var landing: Node3D = scenery.get("landing")
	var normal: Vector3 = aim.course.floor_normal(landing.position)
	_expect(
		normal != Vector3.UP and landing.basis.y.dot(normal) > 0.999,
		"The first-bounce marker must align with the hillside instead of clipping through it."
	)
	scenery.call("present", game.get("state"), 0.0, true, true)


func _throw_again(course_id: String, power: float) -> void:
	session.call("set_level", course_id)
	game.call("_start_round")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)
	await process_frame
	game.get("state").set_aim(-0.08, deg_to_rad(38))
	_key(KEY_F, true)
	await process_frame
	game.call("_update_round", (power - 0.2) / 0.65, 0.0)
	_key(KEY_F, false)
	await process_frame


func _test_medal_results() -> void:
	for sample in [[Medals.BRONZE, 0.25, false], [Medals.SILVER, 1.0, true]]:
		await _throw_again("backyard", sample[1])
		_drive_to_result(sample[2])
		_expect(
			(
				game.get("state").phase == State.Phase.WON
				and game.get("_round_medal") == sample[0]
				and Medals.label(sample[0]).to_upper() in game.get("_medal_title").text
				and game.get("_medal_best").text == "BEST SAVED: GOLD"
				and "slower than your best" in game.get_node("%RoundHighlight").text
			),
			(
				"A real slower %s run must show its own tier without downgrading saved Gold."
				% Medals.label(sample[0])
			)
		)
		_expect(
			(
				Medals.next_goal(sample[0], Course.new().gold_target)
				in game.get_node("%RoundInstructions").text
			),
			"Results must explain the next clean-run or timed goal."
		)
	await _throw_again("backyard", 0.25)
	_drive_to_result()
	_expect(
		(
			game.get("_round_medal") == Medals.GOLD
			and "New personal best!" in game.get_node("%RoundHighlight").text
			and "faster" in game.get_node("%RoundHighlight").text
			and game.get("_medal_best").text == "BEST SAVED: GOLD"
		),
		"A faster clean retry must compare against the previous time without re-awarding saved Gold."
	)
	var original: RefCounted = game.get("records")
	var before := FileAccess.get_file_as_bytes(Records.PATH)
	var failing := Records.new("user://missing_baloo_scene_%d/records.cfg" % Time.get_ticks_usec())
	_expect(failing.load_record() == OK, "The unwritable scene fixture must start empty.")
	game.set("records", failing)
	await _throw_again("backyard", 0.25)
	_drive_to_result(true, false)
	Engine.print_error_messages = false
	for frame in 90:
		if bool(game.get("_round_active")):
			game.call("_update_round", State.STEP, 0.0)
	Engine.print_error_messages = true
	_expect(
		(
			game.get("_round_medal") == Medals.GOLD
			and not game.get("_record_saved")
			and failing.best_medal() == Medals.NONE
			and game.get("_medal_best").text == "BEST SAVED: NONE"
			and "not saved" in game.get_node("%RoundHighlight").text
			and "couldn't be saved" in game.get("_save_notice")
			and FileAccess.get_file_as_bytes(Records.PATH) == before
		),
		"A failed write must distinguish this run's Gold from saved progress and keep existing bytes."
	)
	game.set("records", original)
	await _throw_again("backyard", 0.25)
	_drive_to_result()
	_expect(
		(
			"Matched your best" in game.get_node("%RoundHighlight").text
			and game.get("_save_notice").is_empty()
			and game.get("_medal_best").text == "BEST SAVED: GOLD"
		),
		"An identical retry must show a tie, not a false PB, and clear a previous save failure."
	)
	game.call("_on_see_score_pressed")
	var extra := game.find_child("ExtraStats", true, false)
	_expect(
		extra != null and extra.get_child_count() == 3 and "Gold" in extra.get_child(0).text,
		"The shared detailed report must include the run medal and saved medal/time comparison."
	)
	game.call("_on_back_to_results_pressed")
	session.call("set_level", "woodland")
	game.call("_start_round")
	await process_frame


func _test_course_action_layouts() -> void:
	var settings := root.get_node("Settings")
	var next: Button = game.get("_next_course_button")
	var choose := game.find_child("ChooseCourseButton", true, false) as Button
	await create_timer(0.4).timeout
	for scale in [1.0, 1.3]:
		settings.call("set_value", "ui/scale", scale)
		for dimensions in [Vector2i(390, 844), Vector2i(844, 390)]:
			root.size = dimensions
			await _settle_layout()
			var badge: Control = game.get("_medal_badge")
			var physical_size: Vector2 = (
				badge.size * float(root.size.x) / root.get_visible_rect().size.x / float(scale)
			)
			_expect(
				physical_size.x >= 60.0 and physical_size.y >= 60.0,
				"Medal artwork must stay legible in physical UI units at %s." % dimensions
			)
			var card: Control = (
				game.get("_medal_title").get_parent().get_parent().get_parent().get_parent()
			)
			for field: Control in [
				game.get("_medal_title"),
				game.get("_medal_stats"),
				game.get("_medal_best"),
				game.get("_medal_badge"),
			]:
				_expect(
					card.get_global_rect().grow(1.0).encloses(field.get_global_rect()),
					(
						"Medal labels and badge must fit their card at %s, UI %.1f."
						% [dimensions, scale]
					)
				)
			for button: Button in [next, choose]:
				button.grab_focus()
				await _settle_layout()
				# The shared scroll uses integer offsets, including at fractional UI scales.
				_expect(
					root.get_visible_rect().grow(1.0).encloses(button.get_global_rect()),
					(
						"%s must fit at %s, UI %.1f: button %s, viewport %s."
						% [
							button.name,
							dimensions,
							scale,
							button.get_global_rect(),
							root.get_visible_rect(),
						]
					)
				)
	settings.call("set_value", "ui/scale", 1.0)
	root.size = Vector2i(1280, 720)
	await _settle_layout()


func _settle_layout() -> void:
	for frame in 8:
		await process_frame


func _test_jump_prompts() -> void:
	var hud: Control = game.get("chase_hud")
	var input: RefCounted = game.get("inputs")
	var original_device: String = input.last_device
	var original_key: int = input.bindings["jump"]
	input.bindings["jump"] = KEY_J
	var state := State.new("woodland")
	state.phase = State.Phase.CHASE
	for context in [
		["keyboard", false, "press J to jump"],
		["gamepad", false, "south / A"],
		["touch", true, "tap Jump"],
	]:
		input.last_device = context[0]
		hud.call("present", state, input, -1.0, context[1])
		_expect(
			context[2] in str(hud.get("_detail").text),
			"Log-jumping help must name the active control, including rebound keys and touch."
		)
	input.last_device = original_device
	input.bindings["jump"] = original_key
	game.call("_present_hud")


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
		var goal: Label = hud.get("_goal")
		_expect(
			(
				goal.visible
				and "%.2f s" % state.course.gold_target in goal.text
				and hud.get("_card").get_global_rect().encloses(goal.get_global_rect())
				and not goal.get_global_rect().intersects(hud.get("_power").get_global_rect())
			),
			"The course's optional Gold target must fit above the power bar at %s." % dimensions
		)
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


func _test_course_picker(unlocked: bool, woodland_unlocked := false) -> void:
	var menu := (load("res://scenes/menus/mode_select.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var picker: OptionButton = menu.get("_level_choice")
	_expect(
		(
			picker != null
			and picker.item_count == 3
			and picker.is_item_disabled(1) != unlocked
			and picker.is_item_disabled(2) != woodland_unlocked
		),
		"The actual shared course picker must display and independently gate all three courses."
	)
	if picker != null and unlocked:
		picker.select(1)
		picker.item_selected.emit(1)
		_expect(
			session.call("selected_level")["id"] == "park",
			"The shared picker must select the newly unlocked park."
		)
		if woodland_unlocked:
			picker.select(2)
			picker.item_selected.emit(2)
			_expect(
				session.call("selected_level")["id"] == "woodland",
				"The shared picker must select the newly unlocked woodland."
			)
		picker.select(0)
		picker.item_selected.emit(0)
		_expect(
			session.call("selected_level")["id"] == "backyard",
			"The shared picker must allow returning to the backyard."
		)
	menu.queue_free()
	await process_frame
	await process_frame


func _test_legacy_unlock(packed: PackedScene) -> void:
	for include_park in [false, true]:
		_expect(
			achievements.call("erase_save", "baloos_chase") == OK,
			"The disposable profile's achievements must reset for the legacy migration check."
		)
		var legacy := ConfigFile.new()
		legacy.set_value("backyard", "best_time", 12.25)
		if include_park:
			legacy.set_value("park", "best_time", 14.75)
		_expect(legacy.save(Records.PATH) == OK, "The legacy course save format must be writable.")
		session.call("set_level", "backyard")
		game = packed.instantiate()
		root.add_child(game)
		game.set_process(false)
		await process_frame
		await process_frame
		_expect(
			(
				game.get("records").best_time("backyard") == 12.25
				and game.get("records").best_medal("backyard") == Medals.BRONZE
				and session.call("setup_option_is_unlocked", session.call("level_options")[1])
				and not achievements.call("is_unlocked", "baloo_clean_fetch")
			),
			"An old recovery restores Bronze and park access, but cannot prove a clean run."
		)
		_expect(
			(
				achievements.call("is_unlocked", "baloo_park_fetch") == include_park
				and (
					session.call("setup_option_is_unlocked", session.call("level_options")[2])
					== include_park
				)
				and not achievements.call("is_unlocked", "baloo_woodland_fetch")
			),
			"Only an existing park record may restore woodland access; neither old save completes it."
		)
		game.queue_free()
		await process_frame
		await process_frame
		await _test_course_picker(true, include_park)
