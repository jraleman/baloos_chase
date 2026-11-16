extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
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
	_key(KEY_E, true)
	_key(KEY_E, false)
	for frame in 50:
		game.call("_update_round", 1.0 / 60.0, 0.0)
	await create_timer(0.4).timeout
	await _save("04-results.png")
	settings.call("set_value", Options.TOUCH_MODE, 1)
	root.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	game.call("_on_play_again_pressed")
	game.call("_resize")
	game.call("_present_hud")
	await _save("05-touch-aim.png")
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


func _throw() -> void:
	_key(KEY_F, true)
	for frame in 38:
		game.call("_update_round", 1.0 / 60.0, 0.0)
	_key(KEY_F, false)


func _drive(distance: float, catch_window := false) -> void:
	var state: RefCounted = game.get("state")
	for frame in 2400:
		if state.phase == State.Phase.CHASE:
			if (
				(catch_window and state.can_retrieve())
				or (not catch_window and -state.player.z >= distance)
			):
				return
			var target := Course.route_x(-state.player.z + 2.0, state.pickup, state.route_side)
			if state.gap() < 5.0:
				target = state.dog.x
			_key(KEY_A, target < state.player.x - 0.16)
			_key(KEY_D, target > state.player.x + 0.16)
			var jump := false
			for obstacle in Course.OBSTACLES:
				var ahead: float = -Vector3(obstacle["position"]).z + state.player.z
				if obstacle["kind"] == "hurdle" and ahead > 2.6 and ahead < 3.1:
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
