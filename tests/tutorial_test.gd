extends SceneTree

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	GameCatalog.select("baloos_chase")
	var script := load("res://games/baloos_chase/tools/tutorial_driver.gd") as GDScript
	var driver: RefCounted = script.new()
	if not driver.call("configure", "solo"):
		printerr("Baloo tutorial tests require a fresh disposable user profile.")
		quit(1)
		return
	var settings := root.get_node("Settings")
	var values: Dictionary = settings.get("_values")
	values.merge(driver.call("settings_overrides"), true)
	driver.call("configure_session", root.get_node("GameSession"))
	var packed := load("res://games/baloos_chase/gameplay.tscn") as PackedScene
	var game := packed.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	_test_caption_clearance(game)
	driver.call("start", game)
	var delta := 1.0 / 30.0
	for frame in ceili(float(driver.call("duration")) / delta):
		driver.call("update", game, (frame + 1) * delta, delta)
		if bool(game.get("_round_active")):
			game.call("_update_round", delta, 0.0)
		if frame % 30 == 0:
			await process_frame
	_expect(
		driver.call("validate_finished", game), "The full tutorial must recover all three balls."
	)
	var panel := game.get_node("%RoundPanel") as Control
	var content_size: Vector2 = game.get("chase_hud").size
	_expect(
		(
			panel.get_global_rect().position.y >= 0.0
			and panel.get_global_rect().end.y <= content_size.y
		),
		"All recovery actions must remain above the tutorial captions."
	)
	var records := Records.new()
	_expect(records.load_record() == OK, "Tutorial recoveries must use the real save path.")
	for course in ["backyard", "park", "woodland"]:
		_expect(records.best_time(course) > 0.0, "The %s recovery must persist." % course)
	_expect(
		not driver.call("configure", "solo"),
		"Recording must refuse an existing profile rather than overwrite course progress."
	)
	game.queue_free()
	await process_frame
	await create_timer(0.5, true, false, true).timeout
	if failures.is_empty():
		print(
			"Baloo tutorial tests passed: caption clearance, real recoveries and save protection."
		)
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _test_caption_clearance(game: Node) -> void:
	var state := game.get("state") as State
	var before := [state.clock, state.player, state.dog, state.aim_yaw, state.power]
	var container := game.get("_container") as Control
	var hud := game.get("chase_hud") as Control
	var original := container.size
	game.call("_set_capture_inset", 260.0)
	_expect(
		container.size == original - Vector2(0, 260) and hud.size == container.size,
		"Capture captions need reserved space beneath both the actual viewport and its HUD."
	)
	_expect(
		game.get("inputs").aim_rect == hud.get("aim_rect"),
		"Capture resizing must keep the real input hit area aligned with the HUD."
	)
	_expect(
		[state.clock, state.player, state.dog, state.aim_yaw, state.power] == before,
		"Caption clearance must not change the throw or simulation."
	)
	game.call("_set_capture_inset", 0.0)
	_expect(
		container.size == original and hud.size == original,
		"Normal gameplay must recover its full viewport when the capture inset is removed."
	)
	_expect(
		(game.get_node("%RoundOver") as Control).position == Vector2.ZERO,
		"Normal results must remain centered in the full viewport."
	)
	game.call("_set_capture_inset", 260.0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
