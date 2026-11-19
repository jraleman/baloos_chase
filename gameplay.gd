extends GameShell

const GAME_ID := "baloos_chase"
const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Inputs = preload("res://games/baloos_chase/chase/input_router.gd")
const View = preload("res://games/baloos_chase/chase/backyard_view.gd")
const ParkView = preload("res://games/baloos_chase/chase/park_view.gd")
const WoodlandView = preload("res://games/baloos_chase/chase/woodland_view.gd")
const Hud = preload("res://games/baloos_chase/ui/chase_hud.gd")
const Records = preload("res://games/baloos_chase/chase/records.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const MedalBadge = preload("res://games/baloos_chase/ui/medal_badge.gd")
const Sounds = preload("res://games/baloos_chase/chase/sounds.gd")
const Options = preload("res://games/baloos_chase/options.gd")
const COURSE_ACHIEVEMENTS := {
	"backyard": "baloo_first_fetch",
	"park": "baloo_park_fetch",
	"woodland": "baloo_woodland_fetch",
}

var state: RefCounted
var inputs := Inputs.new()
var records := Records.new()
var view: Node3D
var chase_hud: Control
var _container: SubViewportContainer
var _viewport_3d: SubViewport
var _capture_inset := 0.0
var _result_delay := 0.0
var _last_event := 0
var _saved_round := -1
var _save_notice := ""
var _next_course_button: Button
var _new_course_title := ""
var _round_medal: int = Medals.NONE
var _previous_best := -1.0
var _previous_medal: int = Medals.NONE
var _record_saved := false
var _medal_badge: MedalBadge
var _medal_title: Label
var _medal_stats: Label
var _medal_best: Label


func _ready() -> void:
	GameCatalog.select(GAME_ID)
	GameSession.configure_single_player()
	AudioManager.stop_music(0.25)
	super()


func game_id() -> String:
	return GAME_ID


func _build_playfield() -> void:
	if records.load_record() != OK:
		_save_notice = "Course records couldn't be loaded. Your existing save has been kept."
	else:
		for course_id: String in COURSE_ACHIEVEMENTS:
			if records.best_time(course_id) > 0.0:
				AchievementManager.unlock(COURSE_ACHIEVEMENTS[course_id])
	_container = SubViewportContainer.new()
	_container.name = "Course"
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playfield.add_child(_container)
	_viewport_3d = SubViewport.new()
	_viewport_3d.name = "CourseViewport"
	_viewport_3d.own_world_3d = true
	_viewport_3d.gui_disable_input = true
	_viewport_3d.msaa_3d = Viewport.MSAA_2X
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_container.add_child(_viewport_3d)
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
	_build_course_actions()
	_build_medal_summary()


func _build_medal_summary() -> void:
	var layout := _round_player_one_score.get_parent() as VBoxContainer
	var summary := HBoxContainer.new()
	summary.name = "MedalSummary"
	summary.add_theme_constant_override("separation", 12)
	layout.add_child(summary)
	_medal_badge = MedalBadge.new()
	summary.add_child(_medal_badge)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 6)
	summary.add_child(details)
	_medal_title = _create_medal_label(details, "NO MEDAL", 28)
	_medal_stats = _create_medal_label(details, "", 14)
	_medal_best = _create_medal_label(details, "", 14)
	_layout_medal_summary()


func _layout_medal_summary() -> void:
	if _medal_badge == null:
		return
	# Custom artwork and spacing need the same physical UI units as the host's labels.
	var unit := (
		get_viewport_rect().size.x
		/ maxf(get_window().size.x, 1.0)
		* float(Settings.get_value("ui/scale", 1.0))
	)
	_medal_badge.ui_unit = unit
	var summary := _medal_badge.get_parent() as HBoxContainer
	var details := _medal_title.get_parent() as VBoxContainer
	summary.add_theme_constant_override("separation", roundi(12.0 * unit))
	details.add_theme_constant_override("separation", roundi(6.0 * unit))


func _create_medal_label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _build_course_actions() -> void:
	var actions := _play_again_button.get_parent()
	var primary := HBoxContainer.new()
	primary.name = "CourseActions"
	primary.add_theme_constant_override("separation", 12)
	actions.add_child(primary)
	actions.move_child(primary, 0)
	_play_again_button.reparent(primary)
	_play_again_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_course_button = Button.new()
	_next_course_button.name = "NextCourseButton"
	_next_course_button.text = "Next course"
	_next_course_button.theme_type_variation = &"PrimaryButton"
	_next_course_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_course_button.pressed.connect(_next_course)
	_next_course_button.hide()
	primary.add_child(_next_course_button)
	var choose_course := Button.new()
	choose_course.name = "ChooseCourseButton"
	choose_course.text = "Choose course"
	choose_course.theme_type_variation = &"NavigationButton"
	choose_course.custom_minimum_size = _see_score_button.custom_minimum_size
	choose_course.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose_course.tooltip_text = "Choose an unlocked course. Throw again keeps this course."
	choose_course.pressed.connect(_choose_course)
	_see_score_button.get_parent().add_child(choose_course)
	AudioManager.attach_ui_sounds(_next_course_button)
	AudioManager.attach_ui_sounds(choose_course)


func _next_course() -> void:
	if (
		_round_active
		or not _round_over.visible
		or Router.is_transitioning()
		or state.phase != State.Phase.WON
	):
		return
	var next := _next_course_option()
	if next.is_empty() or not GameSession.setup_option_is_unlocked(next):
		return
	GameSession.set_level(str(next["id"]))
	_start_round()


func _next_course_option() -> Dictionary:
	var levels := GameSession.level_options()
	for index in range(levels.size() - 1):
		if levels[index]["id"] == state.course.id:
			return levels[index + 1]
	return {}


func _choose_course() -> void:
	if _round_over.visible and not Router.is_transitioning():
		inputs.clear_input()
		Router.goto("res://scenes/menus/mode_select.tscn")


func _reset_round_state() -> void:
	_clear_world_fx()
	state = State.new(str(GameSession.selected_level()["id"]))
	if view == null or view.course.id != state.course.id:
		if view != null:
			_viewport_3d.remove_child(view)
			view.queue_free()
		match state.course.id:
			"woodland":
				view = WoodlandView.new()
			"park":
				view = ParkView.new()
			_:
				view = View.new()
		view.course = state.course
		_viewport_3d.add_child(view)
	inputs.state = state
	inputs.clear_input(false)
	_result_delay = 0.0
	_last_event = 0
	_new_course_title = ""
	_round_medal = Medals.NONE
	_previous_best = -1.0
	_previous_medal = Medals.NONE
	_record_saved = false
	_next_course_button.hide()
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
	# Keep the shell's score references intact; the visible card describes this recovery.
	_round_player_one_score.hide()
	_round_player_one_score.get_parent().get_node("Caption").hide()
	_round_instructions.text = "Throw again keeps this course. Retries are unlimited."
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
	chase_hud.present(
		state,
		inputs,
		records.best_time(state.course.id),
		touch,
		records.best_medal(state.course.id)
	)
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
	_layout_medal_summary()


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


func _set_capture_inset(bottom: float) -> void:
	_capture_inset = maxf(0.0, bottom)
	_resize()


func _resize() -> void:
	var screen := get_viewport_rect().size
	var content := Vector2(screen.x, maxf(1.0, screen.y - _capture_inset))
	_container.size = content
	_container.stretch_shrink = maxi(1, floori(screen.x / maxf(get_window().size.x, 1)))
	chase_hud.size = content
	_round_over.position.y = -_capture_inset * 0.5
	chase_hud.layout_hud()
	inputs.aim_rect = chase_hud.aim_rect
	inputs.touch_rects = chase_hud.touch_rects.duplicate()
	_layout_medal_summary()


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
		_previous_best = records.best_time(state.course.id)
		_previous_medal = records.best_medal(state.course.id)
		_round_medal = Medals.for_recovery(
			state.chase_time, state.stumbles, state.course.gold_target
		)
		_record_saved = records.record(state.chase_time, state.course.id, state.stumbles) == OK
		if not _record_saved:
			_save_notice = "Ball recovered, but this run's time and medal couldn't be saved."
			AudioManager.request_caption(_save_notice)
		else:
			_save_notice = ""
		chase_hud.set_notice(_save_notice)
		_present_hud()


func _describe_round_outcome(_one: int, _two: int) -> Dictionary:
	var won: bool = state != null and state.phase == State.Phase.WON
	return {
		"result": "GOOD DOG!" if won else "ONE MORE THROW?",
		"subtitle":
		(
			(
				"%s: ball recovered in %.2f seconds. %s"
				% [
					state.course.title,
					state.chase_time,
					(
						"A clean run!"
						if state.stumbles == 0
						else (
							"%d %s."
							% [state.stumbles, "stumble" if state.stumbles == 1 else "stumbles"]
						)
					),
				]
			)
			if won
			else state.reason
		),
		"color": Color("ffc866") if won else Color("f1c7a2"),
	}


func _round_highlight_summary() -> String:
	var text := _time_feedback()
	if not _new_course_title.is_empty():
		text += "\n%s is open! Take Baloo on a new adventure." % _new_course_title
	if not _save_notice.is_empty():
		text += "\n" + _save_notice
	return text


func _time_feedback() -> String:
	if state.phase != State.Phase.WON:
		var best := records.best_time(state.course.id)
		return (
			"Best recovery: %.2f s" % best
			if best > 0.0
			else "A gentle throw gives Baloo a smaller head start."
		)
	if not _record_saved:
		return "Recovery time: %.2f s (not saved)." % state.chase_time
	if _previous_best < 0.0:
		return "First recovery record: %.2f s!" % state.chase_time
	var difference: float = _previous_best - state.chase_time
	if absf(difference) <= Medals.TIME_EPSILON:
		return "Matched your best: %.2f s." % _previous_best
	if difference > 0.0:
		return "New personal best! %.2f s faster." % difference
	return "%.2f s slower than your best (%.2f s)." % [-difference, _previous_best]


func _round_length_phrase() -> String:
	return "%.2f seconds of chasing" % (state.chase_time if state != null else 0.0)


func _award_round_achievements(_one: int, _two: int) -> void:
	if state != null and state.phase == State.Phase.WON:
		var next := _next_course_option()
		var was_locked := not next.is_empty() and not GameSession.setup_option_is_unlocked(next)
		_unlock_round_achievement(COURSE_ACHIEVEMENTS[state.course.id])
		if state.stumbles == 0:
			_unlock_round_achievement("baloo_clean_fetch")
		if not next.is_empty():
			_next_course_button.text = "Next: %s" % next["title"]
			_next_course_button.visible = GameSession.setup_option_is_unlocked(next)
			if was_locked and _next_course_button.visible:
				_new_course_title = str(next["title"])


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
		"details":
		(
			[
				{"label": "Medal this run", "value": Medals.label(_round_medal)},
				{
					"label": "Best saved medal",
					"value": Medals.label(records.best_medal(state.course.id)),
				},
				{"label": "Personal best", "value": _time_feedback()},
			]
			if state != null
			else []
		),
	}


func _populate_score_screen(result_text: String, result_color: Color) -> void:
	super(result_text, result_color)
	if state != null:
		_game_duration_stat.text = "%.2f SEC" % state.chase_time
		_medal_badge.medal = _round_medal
		_medal_title.text = (
			"NO MEDAL"
			if _round_medal == Medals.NONE
			else Medals.label(_round_medal).to_upper() + " MEDAL"
		)
		_medal_title.add_theme_color_override("font_color", Medals.color(_round_medal))
		_medal_stats.text = (
			"%d BALL%s | %d STUMBLE%s | %d JUMP%s"
			% [
				_scores[0],
				"" if _scores[0] == 1 else "S",
				state.stumbles,
				"" if state.stumbles == 1 else "S",
				state.jumps,
				"" if state.jumps == 1 else "S",
			]
		)
		var best_medal := records.best_medal(state.course.id)
		_medal_best.text = (
			"NEW BEST MEDAL!"
			if _record_saved and _round_medal > _previous_medal
			else "BEST SAVED: " + Medals.label(best_medal).to_upper()
		)
		_medal_best.add_theme_color_override("font_color", Medals.color(best_medal))
		_round_instructions.text = (
			Medals.next_goal(_round_medal, state.course.gold_target)
			+ "\nThrow again keeps this course. Retries are unlimited."
		)
