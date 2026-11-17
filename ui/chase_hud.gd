extends Control

const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const INK := Color("18372f")
const CREAM := Color("fff3d8")
const GOLD := Color("ffc866")

var action_slot: HBoxContainer
var guide: Panel
var aim_rect := Rect2()
var touch_rects: Dictionary = {}
var ui_scale := 1.0
var show_touch := false
var _header: Panel
var _card: Panel
var _title: Label
var _subtitle: Label
var _record: Label
var _step: Label
var _headline: Label
var _detail: Label
var _stats: Label
var _goal: Label
var _power_text: Label
var _power: ProgressBar
var _guide_text: Label
var _notice: Label
var _buttons: Dictionary = {}
var _phase := -1
var _unit := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header = _panel("Header", Color("18372fee"))
	add_child(_header)
	_title = _label(_header, "Baloo's Chase", CREAM)
	_subtitle = _label(_header, "THE BACKYARD  /  01", Color("b9d1b5"))
	_record = _label(_header, "YOUR FIRST FETCH", GOLD)
	_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action_slot = HBoxContainer.new()
	action_slot.name = "SharedActions"
	action_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(action_slot)
	_card = _panel("PhaseCard", Color("18372ff2"))
	add_child(_card)
	_step = _label(_card, "01 / THROW", GOLD)
	_headline = _label(_card, "", CREAM)
	_detail = _label(_card, "", Color("d4e0c9"))
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats = _label(_card, "", GOLD)
	_goal = _label(_card, "", GOLD)
	_power_text = _label(_card, "", GOLD)
	_power_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_power = ProgressBar.new()
	_power.show_percentage = false
	_power.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power.add_theme_stylebox_override("background", _style(Color("456352"), 4))
	_power.add_theme_stylebox_override("fill", _style(GOLD, 4))
	_card.add_child(_power)
	_notice = _label(self, "", Color("fff1bd"))
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for action in ["left", "right", "jump", "retrieve", "throw"]:
		var button := Button.new()
		button.name = action.capitalize()
		button.text = {
			"left": "<", "right": ">", "jump": "JUMP", "retrieve": "RETRIEVE", "throw": "THROW"
		}[action]
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.accessibility_name = action.capitalize()
		button.add_theme_stylebox_override("normal", _style(Color("234b40ed"), 14, Color("7ca28b")))
		button.add_theme_stylebox_override("pressed", _style(Color("497a60"), 14, GOLD))
		button.add_theme_color_override("font_color", CREAM)
		add_child(button)
		_buttons[action] = button
	guide = _panel("ControlsGuide", Color("142e29fa"))
	guide.mouse_filter = Control.MOUSE_FILTER_STOP
	guide.hide()
	add_child(guide)
	_guide_text = _label(guide, "", CREAM)
	_guide_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(layout_hud)
	layout_hud()


func _panel(title: String, color: Color) -> Panel:
	var panel := Panel.new()
	panel.name = title
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(color, 16, Color("68866c")))
	return panel


func _style(color: Color, radius: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.shadow_color = Color(0.06, 0.13, 0.1, 0.16)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	return style


func _label(parent: Node, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _place_label(label: Label, rect: Rect2, font_size: float) -> void:
	label.position = rect.position * _unit
	label.size = rect.size * _unit
	label.add_theme_font_size_override("font_size", roundi(font_size * _unit))


func layout_hud() -> void:
	if not is_node_ready() or _header == null or size.x <= 0.0:
		return
	_unit = size.x / maxf(float(get_window().size.x), 1.0) * ui_scale
	var screen := size / _unit
	var portrait := screen.y > screen.x
	var short_screen := screen.y < 480.0 and not portrait
	var margin := 12.0 if screen.x < 600 else 22.0
	var header_height := 58.0 if short_screen else 72.0
	_header.position = Vector2(margin, margin) * _unit
	_header.size = Vector2(screen.x - margin * 2, header_height) * _unit
	_place_label(_title, Rect2(16, 8, maxf(120, screen.x - 156), 30), 21 if screen.x < 600 else 26)
	_place_label(_subtitle, Rect2(17, 38, 250, 22), 10 if short_screen else 11)
	_record.visible = screen.x >= 760
	_place_label(_record, Rect2(screen.x - margin * 2 - 365, 25, 235, 24), 13)
	action_slot.position = Vector2(_header.size.x - 108 * _unit, 12 * _unit)
	action_slot.size = Vector2(94, 44) * _unit
	action_slot.add_theme_constant_override("separation", roundi(6 * _unit))
	for child in action_slot.get_children():
		if child is Button:
			child.custom_minimum_size = Vector2(44, 44) * _unit
			child.expand_icon = true
			child.add_theme_constant_override("icon_max_width", roundi(20 * _unit))
			child.add_theme_font_size_override("font_size", roundi(15 * _unit))
	var card_width := minf(660.0, screen.x - margin * 2)
	var card_height := 148.0 if _phase == State.Phase.AIM else 128.0
	var card_y := screen.y - card_height - margin
	if show_touch and portrait:
		card_y -= 152
	if short_screen:
		card_width = minf(400, screen.x * 0.61)
		card_y = margin * 2 + header_height
	_card.position = Vector2((screen.x - card_width) * 0.5, card_y) * _unit
	if short_screen:
		_card.position.x = margin * _unit
	_card.size = Vector2(card_width, card_height) * _unit
	_place_label(_step, Rect2(17, 10, card_width - 34, 17), 10)
	_place_label(_headline, Rect2(17, 29, card_width - 34, 29), 18 if screen.x < 600 else 22)
	_place_label(_detail, Rect2(17, 60, card_width - 34, 39), 12 if screen.x < 600 else 13)
	_place_label(_stats, Rect2(17, 104, card_width - 34, 18), 11)
	_place_label(_goal, Rect2(17, 100, card_width - 34, 18), 11)
	_power.position = Vector2(17, 129) * _unit
	_power.size = Vector2(card_width - 105, 7) * _unit
	_place_label(_power_text, Rect2(card_width - 80, 119, 64, 23), 12)
	touch_rects.clear()
	for button: Button in _buttons.values():
		button.hide()
		button.add_theme_font_size_override("font_size", roundi(14 * _unit))
	if show_touch:
		var bottom := screen.y - margin
		var left := Vector2(margin, bottom - 72)
		if _phase == State.Phase.AIM:
			_touch_button("throw", Rect2(screen.x - margin - 112, bottom - 80, 112, 80))
		elif _phase in [State.Phase.READY, State.Phase.CHASE]:
			_touch_button("left", Rect2(left, Vector2(64, 72)))
			_touch_button("right", Rect2(left + Vector2(72, 0), Vector2(64, 72)))
			if portrait:
				_touch_button("jump", Rect2(screen.x - margin - 112, bottom - 144, 112, 64))
				_touch_button("retrieve", Rect2(screen.x - margin - 112, bottom - 72, 112, 72))
			else:
				_touch_button("jump", Rect2(screen.x - margin - 208, bottom - 72, 88, 72))
				_touch_button("retrieve", Rect2(screen.x - margin - 112, bottom - 72, 112, 72))
	var aim_top := (margin * 2 + header_height) * _unit
	if short_screen:
		aim_top = _card.position.y + _card.size.y + 8 * _unit
	aim_rect = Rect2(
		Vector2(0, aim_top),
		Vector2(size.x, maxf(20 * _unit, _card.position.y - aim_top - 8 * _unit))
	)
	if short_screen:
		aim_rect.size.y = maxf(
			20 * _unit, size.y - aim_top - (90 if show_touch else margin) * _unit
		)
	var guide_width := minf(540, screen.x - margin * 2)
	guide.position = Vector2((screen.x - guide_width) * 0.5, margin * 2 + header_height) * _unit
	guide.size = Vector2(guide_width, minf(270, screen.y - header_height - margin * 3)) * _unit
	_place_label(_guide_text, Rect2(18, 14, guide_width - 36, guide.size.y / _unit - 28), 14)
	_place_label(
		_notice, Rect2(margin + 4, margin * 2 + header_height, screen.x - margin * 2 - 8, 48), 13
	)


func _touch_button(action: String, rect: Rect2) -> void:
	var button: Button = _buttons[action]
	button.position = rect.position * _unit
	button.size = rect.size * _unit
	button.show()
	touch_rects[action] = Rect2(button.position, button.size)


func set_guide(text: String) -> void:
	_guide_text.text = text


func set_notice(message: String) -> void:
	_notice.text = message
	_notice.visible = not message.is_empty()


func present(
	state: RefCounted, input: RefCounted, best_time: float, touch: bool, best_medal := Medals.NONE
) -> void:
	for action: String in _buttons:
		_buttons[action].set_pressed_no_signal(input.is_action_held(action))
	if _phase != state.phase or show_touch != touch:
		_phase = state.phase
		show_touch = touch
		layout_hud()
	_record.text = "BEST RECOVERY  %.2f s" % best_time if best_time > 0 else "YOUR FIRST FETCH"
	if best_time > 0.0 and best_medal != Medals.NONE:
		_record.text = "BEST  %.2f s / %s" % [best_time, Medals.label(best_medal).to_upper()]
	var park: bool = state.course.id == "park"
	var woodland: bool = state.course.id == "woodland"
	_subtitle.text = "%s  /  %02d" % [state.course.title.to_upper(), state.course.number]
	if park and state.phase not in [State.Phase.AIM, State.Phase.FETCH]:
		_subtitle.text += "  /  " + state.course.route_name(state.route_side).to_upper()
	var retrieve_key := OS.get_keycode_string(int(input.bindings["retrieve"]))
	var throw_key := OS.get_keycode_string(int(input.bindings["throw"]))
	var jump_key := OS.get_keycode_string(int(input.bindings["jump"]))
	var jump_hint := "press %s to jump" % jump_key
	if input.last_device == "gamepad":
		jump_hint = "press south / A to jump"
	elif show_touch:
		jump_hint = "tap Jump"
	_power.visible = state.phase == State.Phase.AIM
	_power_text.visible = _power.visible
	_goal.visible = _power.visible
	_goal.text = "OPTIONAL GOLD: CLEAN IN %.2f s" % state.course.gold_target
	_stats.visible = not _power.visible
	_power.value = state.power * 100.0
	_power_text.text = "%d%%" % roundi(state.power * 100)
	_stats.text = (
		"BALOO  %.1f m     CHASE  %.2f s     STUMBLES  %d"
		% [
			state.gap(),
			state.chase_time,
			state.stumbles,
		]
	)
	match state.phase:
		State.Phase.AIM:
			_step.text = "01 / THROW     >     02 / CHASE     >     03 / RETRIEVE"
			_headline.text = "A good throw starts a great chase."
			if park:
				_step.text = "01 / THROW  -  LEFT: MEADOW  /  RIGHT: PAVING"
				_headline.text = "Your throw chooses the fork."
			elif woodland:
				_step.text = "01 / THROW  -  READ THE HILL"
				_headline.text = "Hills change the bounce."
			_detail.text = (
				"Move the mouse to aim. Hold %s or left click; release to throw." % throw_key
			)
			if input.last_device == "gamepad":
				_detail.text = "Right stick aims. Hold RT to charge; release to throw."
			elif show_touch:
				_detail.text = "Drag the lawn to aim. Hold Throw to charge; release to throw."
			if input.tap_throw:
				_detail.text = "Aim, then press Throw once to charge and again to launch."
			_buttons["throw"].text = (
				("THROW NOW" if input.tap_throw else "RELEASE") if state.charging else "THROW"
			)
		State.Phase.FETCH:
			_step.text = "01 / FETCH"
			_headline.text = "He's got places to be."
			_detail.text = "Watch the bounce. Baloo is fetching your ball..."
			if woodland:
				_detail.text = "Stones roll; grass grips. Watch the slope."
		State.Phase.READY:
			_step.text = "02 / GET READY"
			_headline.text = (
				"Chase in %d..." % maxi(1, ceili(State.READY_SECONDS - state.phase_time))
			)
			_detail.text = "Forward running is automatic. Steer freely; jump the striped hurdles."
			if park:
				_detail.text = (
					"Follow Baloo %s at the hedge. Jump rails; steer around benches."
					% ("left" if state.route_side < 0.0 else "right")
				)
			elif woodland:
				_detail.text = "Jump cream-striped logs; steer around timber and mud."
		State.Phase.CHASE:
			_step.text = "02 / CHASE     >     03 / RETRIEVE"
			_headline.text = "Catch that cheeky dog."
			var obstacle: Dictionary = state.course.next_obstacle(-state.player.z, state.route_side)
			_detail.text = "Stay close. Baloo's sniff breaks are your chance to catch up."
			if not obstacle.is_empty():
				match obstacle["kind"]:
					"hurdle", "log":
						_detail.text = ("Striped %s ahead - %s." % [obstacle["kind"], jump_hint])
					"hedge":
						_detail.text = (
							"Take the %s fork with Baloo. The hedge blocks the middle."
							% ("left" if state.route_side < 0.0 else "right")
						)
					"bench":
						_detail.text = "Park bench ahead - steer around it."
					"timber":
						_detail.text = "Stacked timber ahead - steer around it."
					_:
						_detail.text = "Garden crates ahead - steer around them."
			if state.sniff_left > 0.0:
				_headline.text = "SNIFF BREAK - close the gap!"
			if state.stumble_left > 0.0:
				_headline.text = "A stumble! Keep going."
				_detail.text = "Jump low obstacles. Steer around tall ones."
			if state.can_retrieve():
				_headline.text = "NOW! Retrieve the ball!"
				_detail.text = "Press %s to take it back. Good dog!" % retrieve_key
				if input.last_device == "gamepad":
					_detail.text = "Press west / X to take it back. Good dog!"
				elif show_touch:
					_detail.text = "Tap Retrieve to take it back. Good dog!"
		State.Phase.WON:
			_step.text = "03 / RETRIEVED"
			_headline.text = "Who's fetching now?"
			_detail.text = "One happy dog. One recovered ball."
		State.Phase.LOST:
			_step.text = "ANOTHER THROW?"
			_headline.text = "Let's try that again."
			_detail.text = state.reason
	_headline.add_theme_color_override("font_color", GOLD if state.can_retrieve() else CREAM)
	var retrieve_button: Button = _buttons["retrieve"]
	retrieve_button.add_theme_color_override("font_color", GOLD if state.can_retrieve() else CREAM)
