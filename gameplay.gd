extends GameShell

const GAME_ID := "baloos_chase"
const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Inputs = preload("res://games/baloos_chase/chase/input_router.gd")
const View = preload("res://games/baloos_chase/chase/backyard_view.gd")
const Hud = preload("res://games/baloos_chase/ui/chase_hud.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const Sounds = preload("res://games/baloos_chase/chase/sounds.gd")
const Options = preload("res://games/baloos_chase/options.gd")

var state: RefCounted
var inputs := Inputs.new()
var records := Records.new()
var view: Node3D
var chase_hud: Control
var _container: SubViewportContainer
var _viewport_3d: SubViewport
var _result_delay := 0.0
var _last_event := 0
var _saved_round := -1
var _save_notice := ""


func _ready() -> void:
	GameCatalog.select(GAME_ID)
	GameSession.configure_single_player()
	AudioManager.stop_music(0.25)
	super()


func game_id() -> String:
	return GAME_ID


func _build_playfield() -> void:
	if records.load_record() != OK:
		_save_notice = "Best time couldn't be loaded. Your existing save has been kept."
	_container = SubViewportContainer.new()
	_container.name = "Backyard"
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playfield.add_child(_container)
	_viewport_3d = SubViewport.new()
	_viewport_3d.name = "BackyardViewport"
	_viewport_3d.own_world_3d = true
	_viewport_3d.gui_disable_input = true
	_viewport_3d.msaa_3d = Viewport.MSAA_2X
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_container.add_child(_viewport_3d)
	view = View.new()
	_viewport_3d.add_child(view)
	chase_hud = Hud.new()
	chase_hud.name = "ChaseHUD"
	_hud.get_node("Overlay").add_child(chase_hud)
	mount_hud_help(chase_hud.action_slot)
	_pause_button.reparent(chase_hud.action_slot, false)
	_pause_button.show()
	register_hud_controls(chase_hud.guide, chase_hud.layout_hud, false)
	get_viewport().size_changed.connect(_resize)
	_resize()
	_refresh_controls()
	chase_hud.set_notice(_save_notice)


func _reset_round_state() -> void:
	_clear_world_fx()
	state = State.new()
	inputs.state = state
	inputs.clear_input(false)
	_result_delay = 0.0
	_last_event = 0
	_refresh_controls()
	view.present(state, 0.0, _reduced_motion_enabled, true)
	_present_hud()
	get_viewport().gui_release_focus()


func _activate_round() -> void:
	pass


func _configure_mode_ui() -> void:
	super()
	_shell_hud_margins.hide()
	_callout.hide()
	_hint.hide()
	_time_progress.hide()
	_round_player_one_score.get_parent().get_node("Caption").text = "BALLS RECOVERED"
	_round_instructions.text = "One throw. One chase. Unlimited retries."
	_play_again_button.text = "Throw again"
	if chase_hud != null:
		_pause_button.show()
		_refresh_controls()


func _update_round(delta: float, _time_left: float) -> void:
	if Router.is_transitioning() or state == null:
		return
	var command := inputs.frame(delta)
	if command["retry"]:
		_start_round()
		return
	var previous: int = state.phase
	state.step(delta, command["steering"], command["jump"], command["retrieve"])
	_round_elapsed = state.chase_time
	if previous != state.phase:
		inputs.clear_input()
	if state.event_serial != _last_event:
		_last_event = state.event_serial
		AudioManager.play_sfx(Sounds.cue(state.last_event), -8.0)
		var captions := {
			"throw": "Ball thrown",
			"pickup": "Baloo has the ball - get ready!",
			"chase": "Chase! Forward running is automatic.",
			"jump": "Jump",
			"sniff": "Baloo is sniffing - catch up!",
			"stumble": "Stumble - keep going!",
			"retrieve": "Ball recovered!",
			"lost": state.reason,
		}
		AudioManager.request_caption(captions.get(state.last_event, state.last_event))
	view.present(state, delta, _reduced_motion_enabled)
	_present_hud()
	if state.phase in [State.Phase.WON, State.Phase.LOST]:
		_result_delay += delta
		if _result_delay >= (0.65 if state.phase == State.Phase.WON else 0.3):
			_scores[0] = 1 if state.phase == State.Phase.WON else 0
			_end_round()


func _present_hud() -> void:
	var touch_mode := Settings.tunable_choice(Options.TOUCH_MODE)
	var touch := (
		touch_mode == 1
		or (
			touch_mode == 0
			and (DisplayServer.is_touchscreen_available() or inputs.last_device == "touch")
		)
	)
	chase_hud.present(state, inputs, records.best_time, touch)
	inputs.aim_rect = chase_hud.aim_rect
	inputs.touch_rects = chase_hud.touch_rects.duplicate()


func _input(event: InputEvent) -> void:
	if not _round_active or get_tree().paused or Router.is_transitioning():
		return
	# GUI controls can consume a release outside the lawn; it must still clear a held action.
	if (
		(event is InputEventKey and not event.pressed)
		or (event is InputEventMouseButton and not event.pressed)
		or (event is InputEventScreenTouch and not event.pressed)
		or (event is InputEventJoypadButton and not event.pressed)
	):
		inputs.handle(event)


func _handle_gameplay_input(event: InputEvent) -> void:
	if not Router.is_transitioning() and inputs.handle(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused and not Router.is_transitioning() and not _round_active:
		if (
			event.is_action_pressed(Options.ACTIONS["retry"])
			or (
				event is InputEventJoypadButton
				and event.pressed
				and event.device == inputs.device
				and event.button_index == JOY_BUTTON_Y
			)
		):
			get_viewport().set_input_as_handled()
			_start_round()
			return
	super(event)


func open_pause_menu() -> void:
	inputs.clear_input()
	super()


func _on_pause_closed() -> void:
	super()
	inputs.clear_input(false)
	get_viewport().gui_release_focus()
	_refresh_controls()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and inputs != null:
		inputs.clear_input()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _round_active and is_inside_tree():
		open_pause_menu()


func _refresh_controls() -> void:
	for action: String in Options.ACTIONS:
		inputs.bindings[action] = Settings.control_keycode(Options.ACTIONS[action])
	inputs.device = GameSession.controller_device_for_player(0)
	inputs.deadzone = Settings.controller_deadzone()
	inputs.sensitivity = Settings.tunable(Options.AIM_SENSITIVITY)
	inputs.tap_throw = Settings.tunable_choice(Options.THROW_MODE) == 1
	var controls := (
		(
			"THROW\nMouse or right stick aims. Hold/release Throw, or use two-press mode in Settings.\n\n"
			+ "CHASE\n%s / %s or left stick steers. %s / south button jumps. %s / west button retrieves.\n\n"
			+ "Touch: drag to aim, then use the separate action buttons. "
			+ "%s / north button retries. Escape / Menu pauses."
		)
		% [
			Settings.control_key_label(Options.ACTIONS["left"]),
			Settings.control_key_label(Options.ACTIONS["right"]),
			Settings.control_key_label(Options.ACTIONS["jump"]),
			Settings.control_key_label(Options.ACTIONS["retrieve"]),
			Settings.control_key_label(Options.ACTIONS["retry"]),
		]
	)
	_hint.text = controls
	if chase_hud != null:
		chase_hud.set_guide(controls)
		chase_hud.ui_scale = float(Settings.get_value("ui/scale", 1.0))
		chase_hud.layout_hud()


func _on_controls_changed() -> void:
	inputs.clear_input()
	_refresh_controls()


func _on_gamepad_availability_changed(_available: bool) -> void:
	_refresh_controls()
	inputs.clear_input(false)


func _on_game_setting_changed(_key: String, _value: Variant) -> void:
	inputs.clear_input()
	_refresh_controls()
	if state != null and chase_hud != null:
		_present_hud()


func _resize() -> void:
	var screen := get_viewport_rect().size
	_container.size = screen
	_container.stretch_shrink = maxi(1, floori(screen.x / maxf(get_window().size.x, 1)))
	chase_hud.size = screen
	chase_hud.layout_hud()
	inputs.aim_rect = chase_hud.aim_rect
	inputs.touch_rects = chase_hud.touch_rects.duplicate()


func _finish_round() -> void:
	inputs.clear_input()
	if (
		state != null
		and not _round_active
		and state.phase not in [State.Phase.WON, State.Phase.LOST]
	):
		state.lose("The round ended before the ball was recovered. Try another throw.")
	if state != null and state.phase == State.Phase.WON and _saved_round != _round_id:
		_saved_round = _round_id
		if records.record(state.chase_time) != OK:
			_save_notice = "Ball recovered, but the best time couldn't be saved."
			chase_hud.set_notice(_save_notice)
			AudioManager.request_caption(_save_notice)


func _describe_round_outcome(_one: int, _two: int) -> Dictionary:
	var won: bool = state != null and state.phase == State.Phase.WON
	return {
		"result": "GOOD DOG!" if won else "ONE MORE THROW?",
		"subtitle":
		(
			(
				"Ball recovered in %.2f seconds of chasing. %s"
				% [
					state.chase_time,
					"A clean run!" if state.stumbles == 0 else "%d stumbles." % state.stumbles,
				]
			)
			if won
			else state.reason
		),
		"color": Color("ffc866") if won else Color("f1c7a2"),
	}


func _round_highlight_summary() -> String:
	var text := (
		"Best backyard recovery: %.2f s" % records.best_time
		if records.best_time > 0.0
		else "A gentle throw gives Baloo a smaller head start."
	)
	if not _save_notice.is_empty():
		text += "\n" + _save_notice
	return text


func _round_length_phrase() -> String:
	return "%.2f seconds of chasing" % (state.chase_time if state != null else 0.0)


func _award_round_achievements(_one: int, _two: int) -> void:
	if state != null and state.phase == State.Phase.WON:
		_unlock_round_achievement("baloo_first_fetch")
		if state.stumbles == 0:
			_unlock_round_achievement("baloo_clean_fetch")


func _round_totals() -> Dictionary:
	return {"hits": _scores[0], "attempts": 1}


func _player_stats(player_index: int) -> Dictionary:
	if player_index != 0:
		return super(player_index)
	return {
		"score": _scores[0],
		"hits": _scores[0],
		"misses": state.stumbles if state != null else 0,
		"accuracy": 100 if _scores[0] > 0 else 0,
		"streak": state.jumps if state != null else 0,
	}


func _populate_score_screen(result_text: String, result_color: Color) -> void:
	super(result_text, result_color)
	if state != null:
		_game_duration_stat.text = "%.2f SEC" % state.chase_time
