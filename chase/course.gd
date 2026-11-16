extends RefCounted

const HALF_WIDTH := 4.8
const EXIT_DISTANCE := 88.0
const FETCH_LIMIT := 30.0
const PLAYER_RADIUS := 0.34
const PAVING := Rect2(1.0, 3.0, 2.5, 27.0)
const MUD := Rect2(0.5, 59.0, 3.8, 5.0)
const SNIFF_SPOTS := [38.0, 67.0]
const OBSTACLES: Array[Dictionary] = [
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
const BANK_BOARD := {
	"id": "bank_board",
	"kind": "board",
	"position": Vector3(-4.65, 0.42, -13),
	"size": Vector3(0.2, 0.84, 5),
}


static func on_paving(position: Vector3) -> bool:
	return PAVING.has_point(Vector2(position.x, -position.z))


static func on_mud(position: Vector3) -> bool:
	return MUD.has_point(Vector2(position.x, -position.z))


static func floor_height(position: Vector3) -> float:
	return 0.035 if on_paving(position) else 0.0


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


static func route_x(distance: float, pickup: Vector3, side: float) -> float:
	var points: Array[Vector2] = [
		Vector2(-pickup.z, pickup.x),
		Vector2(31, side * 1.65),
		Vector2(42, -2.55),
		Vector2(49, -2.55),
		Vector2(55, 2.35),
		Vector2(67, 2.35),
		Vector2(79, 1.6),
		Vector2(EXIT_DISTANCE, 0),
	]
	for index in range(1, points.size()):
		if distance <= points[index].x:
			var start := points[index - 1]
			var finish := points[index]
			var weight := clampf((distance - start.x) / maxf(finish.x - start.x, 0.01), 0.0, 1.0)
			return lerpf(start.y, finish.y, smoothstep(0.0, 1.0, weight))
	return 0.0


static func next_obstacle(distance: float) -> Dictionary:
	for obstacle in OBSTACLES:
		if -Vector3(obstacle["position"]).z > distance + 0.5:
			return obstacle
	return {}
