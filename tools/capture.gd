extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const Options = preload("res://games/baloos_chase/options.gd")

var game: Node
var destination := ""
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="):
			destination = argument.trim_prefix("--capture-dir=")
	if destination.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Capture requires a graphics window and --capture-dir=<output directory>.")
		quit(1)
		return
	var achievements := root.get_node("AchievementManager")
	var existing_progress := FileAccess.file_exists(Records.PATH)
	for id in [
		"baloo_first_fetch", "baloo_park_fetch", "baloo_woodland_fetch", "baloo_clean_fetch"
	]:
		existing_progress = existing_progress or achievements.call("is_unlocked", id)
	if existing_progress:
		printerr("Baloo captures require a fresh disposable user profile.")
		quit(1)
		return
	var error := DirAccess.make_dir_recursive_absolute(destination)
	if error != OK:
		printerr("Could not create capture directory: %s" % error_string(error))
		quit(1)
		return
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1280, 720)
	GameCatalog.select("baloos_chase")
	var settings := root.get_node("Settings")
	settings.call("set_value", Options.TOUCH_MODE, 0)
	var packed := load("res://games/baloos_chase/gameplay.tscn") as PackedScene
	game = packed.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	await _save("01-aim.png")
	_throw()
	_drive(22.0)
	await _save("02-chase.png")
	_drive(0.0, true)
	await _save("03-retrieve.png")
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("04-results.png")
	await _resize_window(Vector2i(390, 844))
	await _save("13-results-portrait.png")
	await _resize_window(Vector2i(844, 390))
	await _save("14-results-landscape.png")
	var choose := game.find_child("ChooseCourseButton", true, false) as Button
	choose.grab_focus()
	for frame in 8:
		await process_frame
	if not root.get_visible_rect().grow(1.0).encloses(choose.get_global_rect()):
		printerr("The compact results did not scroll the course action into view.")
		failed = true
	await _save("15-results-landscape-actions.png")
	await _resize_window(Vector2i(1280, 720))
	await _wait_for_toasts()
	game.call("_next_course")
	if game.get("state").course.id != "park":
		printerr("The real backyard recovery did not open the park.")
		quit(1)
		return
	await _save("09-park-aim.png")
	_throw()
	_drive(34.0)
	await _save("10-park-meadow.png")
	game.call("_on_play_again_pressed")
	game.get("state").set_aim(0.10, deg_to_rad(38))
	_throw()
	_drive(41.0)
	await _save("11-park-paving.png")
	_drive(0.0, true)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("12-park-results.png")
	await _resize_window(Vector2i(390, 844))
	await _save("16-woodland-unlock-portrait.png")
	settings.call("set_value", "ui/scale", 1.3)
	var next: Button = game.get("_next_course_button")
	next.grab_focus()
	for frame in 8:
		await process_frame
	await _save("24-woodland-unlock-scaled.png")
	settings.call("set_value", "ui/scale", 1.0)
	await _resize_window(Vector2i(844, 390))
	next.grab_focus()
	for frame in 8:
		await process_frame
	await _save("17-woodland-unlock-landscape.png")
	await _resize_window(Vector2i(1280, 720))
	await _wait_for_toasts()
	game.call("_next_course")
	if game.get("state").course.id != "woodland":
		printerr("The real park recovery did not open the woodland.")
		quit(1)
		return
	await _save("18-woodland-aim.png")
	_throw()
	_drive(11.0)
	await _save("19-woodland-hill.png")
	_drive(34.0)
	await _save("20-woodland-log.png")
	_drive(77.0)
	await _save("21-woodland-timber.png")
	_drive(93.0)
	await _save("22-woodland-downhill.png")
	_drive(0.0, true)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("23-woodland-results.png")
	await _wait_for_toasts()
	await _capture_medal_results()
	settings.call("set_value", Options.TOUCH_MODE, 1)
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	game.call("_on_play_again_pressed")
	game.call("_resize")
	game.call("_present_hud")
	await _save("05-touch-aim.png")
	settings.call("set_value", "ui/scale", 1.3)
	for frame in 8:
		await process_frame
	await _save("31-touch-gold-target-scaled.png")
	settings.call("set_value", "ui/scale", 1.0)
	_throw()
	_drive(22.0)
	await _save("06-touch-chase.png")
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	game.call("_on_play_again_pressed")
	game.call("_resize")
	game.call("_present_hud")
	await _save("07-touch-landscape.png")
	root.size = Vector2i(960, 960)
	await process_frame
	await process_frame
	game.call("_resize")
	game.get_node("HUD/Overlay").hide()
	var view: Node3D = game.get("view")
	var baloo: Node3D = view.get("baloo")
	var camera: Camera3D = view.get("camera")
	view.get("runner").hide()
	view.get("landing").hide()
	view.get("dog_label").hide()
	view.get("ball").hide()
	for dot: MeshInstance3D in view.get("dots"):
		dot.hide()
	camera.position = baloo.position + Vector3(2.4, 1.8, 4.1)
	camera.fov = 32
	camera.look_at(baloo.position + Vector3(0, 0.96, 0))
	await _save("08-baloo.png")
	game.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	print("Baloo captures complete: %s" % destination)
	quit(1 if failed else 0)


func _key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	game.call("_handle_gameplay_input", event)


func _throw(charge_frames := 38) -> void:
	_key(KEY_F, true)
	for frame in charge_frames:
		game.call("_update_round", 1.0 / 60.0, 0.0)
	_key(KEY_F, false)


func _retry() -> void:
	game.call("_on_play_again_pressed")
	for code in [KEY_A, KEY_D, KEY_SPACE, KEY_E, KEY_F]:
		_key(code, false)


func _capture_medal_results() -> void:
	_retry()
	_throw(5)
	_drive(0.0, true)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("25-woodland-gold-pb.png")
	await _wait_for_toasts()
	_retry()
	_throw(5)
	_drive(0.0, true)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("26-woodland-matched-pb.png")
	_retry()
	_throw(5)
	_drive(0.0, true, false)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("27-woodland-bronze.png")
	_retry()
	_throw(74)
	_drive(0.0, true)
	_retrieve_and_finish()
	await create_timer(0.4).timeout
	await _save("28-woodland-silver.png")
	game.call("_on_see_score_pressed")
	for frame in 8:
		await process_frame
	await _save("30-medal-details.png")
	game.call("_on_back_to_results_pressed")
	_retry()
	_throw(5)
	for frame in 2400:
		if not bool(game.get("_round_active")):
			break
		game.call("_update_round", 1.0 / 60.0, 0.0)
	if game.get("state").phase != State.Phase.LOST or bool(game.get("_round_active")):
		printerr("The no-retrieval capture did not reach a genuine lost result.")
		failed = true
	await create_timer(0.4).timeout
	await _save("29-woodland-no-medal.png")


func _retrieve_and_finish() -> void:
	_key(KEY_E, true)
	_key(KEY_E, false)
	for frame in 90:
		if not bool(game.get("_round_active")):
			return
		game.call("_update_round", 1.0 / 60.0, 0.0)
	printerr("Capture retrieval did not reach the shared results screen.")
	failed = true


func _resize_window(dimensions: Vector2i) -> void:
	root.size = dimensions
	await process_frame
	await process_frame
	game.call("_resize")


func _wait_for_toasts() -> void:
	var manager := root.get_node("AchievementManager")
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		if (
			not is_instance_valid(manager.get("_current_toast"))
			and manager.get("_toast_queue").is_empty()
		):
			return
		await create_timer(0.2).timeout
	printerr("Achievement toasts did not settle before the next capture.")
	failed = true


func _drive(distance: float, catch_window := false, jump_obstacles := true) -> void:
	var state: RefCounted = game.get("state")
	for frame in 2400:
		if state.phase == State.Phase.CHASE:
			if (
				(catch_window and state.can_retrieve())
				or (not catch_window and -state.player.z >= distance)
			):
				return
			var target: float = state.course.route_x(
				-state.player.z + 2.0, state.pickup, state.route_side
			)
			if state.gap() < 5.0:
				target = state.dog.x
			_key(KEY_A, target < state.player.x - 0.16)
			_key(KEY_D, target > state.player.x + 0.16)
			var jump := false
			for obstacle: Dictionary in state.course.obstacles:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if jump_obstacles and Course.is_jumpable(obstacle) and ahead > 2.6 and ahead < 3.1:
					jump = true
			_key(KEY_SPACE, jump)
		game.call("_update_round", 1.0 / 60.0, 0.0)
		if state.phase == State.Phase.LOST:
			break
	printerr("Capture driver did not reach its target: %s" % state.reason)
	failed = true


func _save(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(destination.path_join(filename))
	if error != OK:
		printerr("Could not save %s: %s" % [filename, error_string(error)])
		failed = true
