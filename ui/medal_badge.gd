extends Control

const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const INK := Color("18372f")

var medal: int = Medals.NONE:
	set(value):
		medal = value
		accessibility_name = "No medal" if value == Medals.NONE else Medals.label(value) + " medal"
		queue_redraw()

var ui_unit := 1.0:
	set(value):
		if is_equal_approx(ui_unit, value):
			return
		ui_unit = value
		update_minimum_size()
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(queue_redraw)


func _get_minimum_size() -> Vector2:
	return Vector2(72, 80) * ui_unit


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.30
	var center := Vector2(size.x * 0.5, size.y * 0.38)
	var color := Medals.color(medal)
	if medal == Medals.NONE:
		draw_arc(center, radius, 0.0, TAU, 48, color, 2.0 * ui_unit, true)
		draw_line(
			center - Vector2(radius * 0.4, 0),
			center + Vector2(radius * 0.4, 0),
			color,
			3.0 * ui_unit
		)
		return
	for side in [-1.0, 1.0]:
		var ribbon := PackedVector2Array()
		for point in [
			Vector2(0.1, 0.5),
			Vector2(0.8, 0.4),
			Vector2(0.95, 1.85),
			Vector2(0.5, 1.55),
			Vector2(0.1, 1.8),
		]:
			ribbon.append(center + Vector2(point.x * side, point.y) * radius)
		draw_colored_polygon(ribbon, color.darkened(0.3))
	draw_circle(center + Vector2(0, 2) * ui_unit, radius + 2.0 * ui_unit, INK)
	draw_circle(center, radius, color)
	draw_arc(center, radius * 0.82, 0.0, TAU, 48, color.darkened(0.35), 1.5 * ui_unit, true)
	var star := PackedVector2Array()
	for index in 10:
		var angle := -PI * 0.5 + index * PI / 5.0
		var length := radius * (0.59 if index % 2 == 0 else 0.27)
		star.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(star, INK)
