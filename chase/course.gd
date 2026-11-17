extends RefCounted

const IDS := ["backyard", "park", "woodland"]
const PLAYER_RADIUS := 0.34

var id := "backyard"
var title := "The Backyard"
var number := 1
var gold_target := 5.5
var half_width := 4.8
var exit_distance := 88.0
var fetch_limit := 30.0
var gate_name := "garden gate"
var terrain_profile: Array[Vector2] = []
var paving: Array[Rect2] = [Rect2(1.0, 3.0, 2.5, 27.0)]
var mud: Array[Rect2] = [Rect2(0.5, 59.0, 3.8, 5.0)]
var sniff_spots: Array[float] = [38.0, 67.0]
var obstacles: Array[Dictionary] = [
	{
		"id": "first_hurdle",
		"kind": "hurdle",
		"position": Vector3(0, 0.28, -32),
		"size": Vector3(8.5, 0.56, 0.55),
	},
	{
		"id": "garden_crates",
		"kind": "crates",
		"position": Vector3(2.15, 0.8, -46),
		"size": Vector3(3.9, 1.6, 1.3),
	},
	{
		"id": "second_hurdle",
		"kind": "hurdle",
		"position": Vector3(-1.85, 0.3, -57),
		"size": Vector3(5.3, 0.6, 0.65),
	},
	{
		"id": "last_crates",
		"kind": "crates",
		"position": Vector3(-2.6, 0.7, -76),
		"size": Vector3(2.8, 1.4, 1.2),
	},
]
var bank_board := {
	"id": "bank_board",
	"kind": "board",
	"position": Vector3(-4.65, 0.42, -13),
	"size": Vector3(0.2, 0.84, 5),
}
var route_left: Array[Vector2] = [
	Vector2(31, -1.65),
	Vector2(42, -2.55),
	Vector2(49, -2.55),
	Vector2(55, 2.35),
	Vector2(67, 2.35),
	Vector2(79, 1.6),
	Vector2(88, 0),
]
var route_right: Array[Vector2] = []


func _init(course_id := "backyard") -> void:
	assert(course_id in IDS, "Unknown Baloo course: %s" % course_id)
	id = course_id
	route_right = route_left.duplicate()
	route_right[0] = Vector2(31, 1.65)
	if id == "park":
		_build_park()
	elif id == "woodland":
		_build_woodland()


func _build_park() -> void:
	title = "The Park"
	number = 2
	gold_target = 6.5
	half_width = 6.2
	exit_distance = 112.0
	gate_name = "park gate"
	paving = [
		Rect2(1.0, 3.0, 3.9, 27.0),
		Rect2(1.15, 30.0, 4.7, 40.0),
		Rect2(-5.85, 72.0, 11.7, 40.0),
	]
	mud = [Rect2(-5.8, 43.0, 2.8, 5.5)]
	sniff_spots = [48.0, 86.0]
	bank_board = {
		"id": "bank_board",
		"kind": "board",
		"position": Vector3(-6.05, 0.42, -13),
		"size": Vector3(0.2, 0.84, 5),
	}
	obstacles = [
		{
			"id": "fork_hedge",
			"kind": "hedge",
			"position": Vector3(0, 1.05, -50),
			"size": Vector3(1.6, 2.1, 36.0),
		},
		{
			"id": "meadow_hurdle",
			"kind": "hurdle",
			"position": Vector3(-3.55, 0.3, -38),
			"size": Vector3(4.5, 0.6, 0.65),
			"route": -1,
		},
		{
			"id": "paving_bench",
			"kind": "bench",
			"position": Vector3(4.35, 0.65, -46),
			"size": Vector3(2.7, 1.3, 1.1),
			"route": 1,
		},
		{
			"id": "meadow_bench",
			"kind": "bench",
			"position": Vector3(-4.35, 0.65, -56),
			"size": Vector3(2.7, 1.3, 1.1),
			"route": -1,
		},
		{
			"id": "paving_hurdle",
			"kind": "hurdle",
			"position": Vector3(3.55, 0.32, -63),
			"size": Vector3(4.5, 0.64, 0.65),
			"route": 1,
		},
		{
			"id": "merge_hurdle",
			"kind": "hurdle",
			"position": Vector3(0, 0.32, -80),
			"size": Vector3(10.9, 0.64, 0.65),
		},
		{
			"id": "last_bench",
			"kind": "bench",
			"position": Vector3(2.9, 0.65, -98),
			"size": Vector3(3.5, 1.3, 1.1),
		},
	]
	route_left = [
		Vector2(31, -3.4),
		Vector2(40, -3.4),
		Vector2(49, -2.0),
		Vector2(59, -2.0),
		Vector2(66, -3.4),
		Vector2(74, -1.6),
		Vector2(84, -1.6),
		Vector2(92, -2.4),
		Vector2(101, -2.4),
		Vector2(112, 0),
	]
	route_right = [
		Vector2(31, 3.4),
		Vector2(38, 3.4),
		Vector2(42, 2.0),
		Vector2(49, 2.0),
		Vector2(56, 3.4),
		Vector2(66, 3.4),
		Vector2(74, 1.6),
		Vector2(84, 1.6),
		Vector2(92, -2.4),
		Vector2(101, -2.4),
		Vector2(112, 0),
	]


func _build_woodland() -> void:
	title = "The Woodland Trail"
	number = 3
	gold_target = 6.0
	half_width = 5.6
	exit_distance = 132.0
	gate_name = "woodland gate"
	terrain_profile = [
		Vector2(-8, 0),
		Vector2(4, 0),
		Vector2(12, 2.4),
		Vector2(16, 2.4),
		Vector2(24, 0),
		Vector2(32, 0),
		Vector2(42, 1.5),
		Vector2(50, 1.5),
		Vector2(62, 0),
		Vector2(70, 0),
		Vector2(82, 2.2),
		Vector2(90, 2.2),
		Vector2(104, 0),
		Vector2(132, 0),
	]
	paving = [Rect2(1.0, 3.0, 2.8, 27.0)]
	mud = [Rect2(-5.1, 55.0, 3.9, 6.0), Rect2(0.7, 95.0, 4.4, 5.5)]
	sniff_spots = [46.0, 101.0]
	bank_board = _ground_obstacle("bank_board", "board", -5.45, 26.0, Vector3(0.2, 0.84, 4))
	obstacles = [
		_ground_obstacle("first_log", "log", 0.0, 35.0, Vector3(9.8, 0.65, 0.65)),
		_ground_obstacle("hilltop_timber", "timber", 2.6, 48.0, Vector3(3.4, 1.8, 1.2)),
		_ground_obstacle("hollow_log", "log", -2.0, 61.0, Vector3(5.7, 0.7, 0.7)),
		_ground_obstacle("ridge_timber", "timber", -2.7, 78.0, Vector3(3.6, 1.8, 1.2)),
		_ground_obstacle("downhill_log", "log", 0.0, 94.0, Vector3(9.8, 0.65, 0.65)),
		_ground_obstacle("last_timber", "timber", 2.7, 116.0, Vector3(3.4, 1.8, 1.2)),
	]
	route_left = [
		Vector2(31, -1.8),
		Vector2(42, -2.4),
		Vector2(50, -2.4),
		Vector2(57, 2.6),
		Vector2(65, 2.6),
		Vector2(82, 2.4),
		Vector2(92, -0.8),
		Vector2(103, -2.4),
		Vector2(119, -2.4),
		Vector2(132, 0),
	]
	route_right = route_left.duplicate()
	route_right[0] = Vector2(31, 1.8)


func _ground_obstacle(
	obstacle_id: String, kind: String, x: float, distance: float, size: Vector3
) -> Dictionary:
	return {
		"id": obstacle_id,
		"kind": kind,
		"position": ground_position(x, distance) + Vector3.UP * size.y * 0.5,
		"size": size,
	}


func terrain_height(position: Vector3) -> float:
	if terrain_profile.is_empty():
		return 0.0
	var distance := -position.z
	if distance <= terrain_profile[0].x:
		return terrain_profile[0].y
	for index in range(1, terrain_profile.size()):
		var start := terrain_profile[index - 1]
		var finish := terrain_profile[index]
		if distance <= finish.x:
			return lerpf(start.y, finish.y, (distance - start.x) / (finish.x - start.x))
	return terrain_profile[-1].y


func floor_normal(position: Vector3) -> Vector3:
	var distance := -position.z
	if terrain_profile.is_empty() or distance <= terrain_profile[0].x:
		return Vector3.UP
	for index in range(1, terrain_profile.size()):
		var start := terrain_profile[index - 1]
		var finish := terrain_profile[index]
		if distance <= finish.x:
			return Vector3(0, 1, (finish.y - start.y) / (finish.x - start.x)).normalized()
	return Vector3.UP


func ground_position(x: float, distance: float) -> Vector3:
	var position := Vector3(x, 0, -distance)
	position.y = terrain_height(position)
	return position


func height_above_ground(position: Vector3) -> float:
	return position.y - terrain_height(position)


func on_paving(position: Vector3) -> bool:
	for area in paving:
		if area.has_point(Vector2(position.x, -position.z)):
			return true
	return false


func on_mud(position: Vector3) -> bool:
	for area in mud:
		if area.has_point(Vector2(position.x, -position.z)):
			return true
	return false


func floor_height(position: Vector3) -> float:
	return terrain_height(position) + (0.035 if on_paving(position) else 0.0)


static func is_jumpable(obstacle: Dictionary) -> bool:
	return obstacle["kind"] in ["hurdle", "log"]


static func bounds(obstacle: Dictionary) -> AABB:
	var size: Vector3 = obstacle["size"]
	return AABB(Vector3(obstacle["position"]) - size * 0.5, size)


static func overlaps(position: Vector3, obstacle: Dictionary, radius: float) -> bool:
	var box := bounds(obstacle)
	return (
		position.x + radius > box.position.x
		and position.x - radius < box.end.x
		and position.z + radius > box.position.z
		and position.z - radius < box.end.z
		and position.y < box.end.y
	)


func route_x(distance: float, pickup: Vector3, side: float) -> float:
	var points: Array[Vector2] = [Vector2(-pickup.z, pickup.x)]
	points.append_array(route_left if side < 0.0 else route_right)
	for index in range(1, points.size()):
		if distance <= points[index].x:
			var start := points[index - 1]
			var finish := points[index]
			var weight := clampf((distance - start.x) / maxf(finish.x - start.x, 0.01), 0.0, 1.0)
			return lerpf(start.y, finish.y, smoothstep(0.0, 1.0, weight))
	return 0.0


func route_name(side: float) -> String:
	return "Meadow" if side < 0.0 else "Paving"


func next_obstacle(distance: float, side := 0.0) -> Dictionary:
	var nearest := INF
	var result: Dictionary = {}
	for obstacle in obstacles:
		var branch := float(obstacle.get("route", 0))
		if side != 0.0 and branch != 0.0 and branch != side:
			continue
		var ahead := -bounds(obstacle).end.z - distance
		if ahead > 0.5 and ahead < nearest:
			nearest = ahead
			result = obstacle
	return result


func clear_retrieval_path(player: Vector3, dog: Vector3) -> bool:
	for obstacle in obstacles:
		if obstacle["kind"] == "hedge":
			var hit: Variant = bounds(obstacle).intersects_segment(
				player + Vector3.UP * 0.6, dog + Vector3.UP * 0.6
			)
			if hit != null:
				return false
	return true
