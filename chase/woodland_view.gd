extends "res://games/baloos_chase/chase/backyard_view.gd"

const Terrain = preload("res://games/baloos_chase/chase/terrain_mesh.gd")


func _build_yard() -> void:
	_terrain("ForestFloor", Rect2(-90, -12, 180, 160), Color("698450"), -0.06)
	_terrain("TrailGround", Rect2(-5.95, -8, 11.9, 146), Color("8ba464"))
	_terrain("LeafTrail", Rect2(-4.9, 30, 9.8, 105), Color("a6a071"), 0.006)
	for area: Rect2 in course.paving:
		_terrain("StonePath", area, Color("c2c0a3"), 0.035)
		for distance in range(ceili(area.position.y), floori(area.end.y)):
			_terrain(
				"StoneJoint",
				Rect2(area.position.x, distance, area.size.x, 0.045),
				Color("959b7e"),
				0.037
			)
	for area: Rect2 in course.mud:
		_terrain("WoodlandMud", area, Color("806548"), 0.012)
		for index in 5:
			_terrain(
				"MudGlint",
				Rect2(
					area.position.x + 0.3 + fmod(index * 0.7, area.size.x - 1.6),
					area.position.y + 0.7 + index * 0.8,
					1.1,
					0.45
				),
				Color("a18c65"),
				0.016
			)
	for data: Dictionary in course.obstacles:
		_build_obstacle(data)
	Toy.box(
		self, "BankBoard", course.bank_board["position"], course.bank_board["size"], Color("b18c5a")
	)
	_build_edges()
	_sign(course.ground_position(-4.7, 3), "HILLS AHEAD", Color("648873"))
	_sign(course.ground_position(4.7, 3), "STONE PATH", Color("9c995e"))
	_sign(course.ground_position(4.7, 29), "JUMP LOGS", Color("d89b52"))
	_sign(course.ground_position(4.7, 42), "KEEP LEFT", Color("4c9681"))
	_sign(course.ground_position(-4.7, 53), "MUD / RIGHT", Color("b38a58"))
	_sign(course.ground_position(-4.7, 70), "KEEP RIGHT", Color("4c9681"))
	_sign(course.ground_position(4.7, 87), "JUMP", Color("d89b52"))
	_sign(course.ground_position(4.7, 110), "KEEP LEFT", Color("4c9681"))
	_sign(course.ground_position(4.7, 124), "LAST CHANCE", Color("c77d65"))
	for distance: float in course.sniff_spots:
		for side in [-1, 1]:
			_sign(course.ground_position(side * 5.0, distance - 1.0), "SNIFF SPOT", Color("c77d88"))
			_pinecones(course.ground_position(side * 5.0, distance))
	var random := RandomNumberGenerator.new()
	random.seed = 63821
	for index in 64:
		var side := -1 if index % 2 == 0 else 1
		var position := course.ground_position(
			side * random.randf_range(9.2, 18.0), -4 + index * 2.35
		)
		var size := random.randf_range(0.85, 1.5)
		if index % 4 == 0:
			_tree(position, size, index % 3)
		else:
			_pine(position, size, index % 3)
	for index in 48:
		var side := -1 if index % 2 == 0 else 1
		var position := course.ground_position(side * 5.5, index * 2.8)
		var fern := Toy.oval(
			self,
			"TrailFern",
			position + Vector3.UP * 0.13,
			Vector3(0.55, 0.3, 0.8),
			Color("66864d")
		)
		fern.basis = Basis(Quaternion(Vector3.UP, course.floor_normal(position)))
		fern.scale = Vector3(0.55, 0.3, 0.8)
	_build_gate()


func _terrain(title: String, area: Rect2, color: Color, offset := 0.0) -> void:
	Toy.part(self, title, Terrain.build(course, area, offset), Vector3.ZERO, color)


func _build_edges() -> void:
	for side in [-1, 1]:
		var x: float = side * (course.half_width + 0.45)
		for distance in range(-8, 137, 4):
			Toy.cylinder(
				self,
				"TrailPost",
				course.ground_position(x, distance) + Vector3.UP * 0.45,
				0.1,
				0.9,
				Color("917953"),
				0.08
			)
		for index in range(1, course.terrain_profile.size()):
			var start := course.ground_position(x, course.terrain_profile[index - 1].x)
			var finish := course.ground_position(x, course.terrain_profile[index].x)
			var rail := Toy.box(
				self,
				"TrailRail",
				(start + finish) * 0.5 + Vector3.UP * 0.65,
				Vector3(0.07, 0.1, start.distance_to(finish)),
				Color("b8a47a")
			)
			rail.look_at(finish + Vector3.UP * 0.65)


func _pine(position: Vector3, size: float, palette: int) -> void:
	var root := Node3D.new()
	root.position = position
	root.scale = Vector3.ONE * size
	add_child(root)
	Toy.cylinder(root, "PineTrunk", Vector3(0, 1.35, 0), 0.22, 2.7, Color("806246"), 0.14)
	var colors := [Color("48765b"), Color("598461"), Color("76935d")]
	for layer in 3:
		Toy.cylinder(
			root,
			"PineCrown",
			Vector3(0, 2.6 + layer * 1.3, 0),
			2.15 - layer * 0.5,
			2.7 - layer * 0.2,
			colors[(palette + layer) % 3],
			0.0
		)


func _pinecones(position: Vector3) -> void:
	for index in 5:
		var point := position + Vector3((index % 2) * 0.4 - 0.2, 0, -0.5 + index * 0.25)
		point.y = course.terrain_height(point) + 0.15
		Toy.oval(
			self,
			"Pinecone",
			point,
			Vector3(0.25, 0.32, 0.25),
			Color("9c774b") if index % 2 == 0 else Color("b48e54")
		)


func _build_gate() -> void:
	for side in [-1, 1]:
		Toy.cylinder(
			self,
			"WoodlandGatePost",
			Vector3(side * 5.5, 1.8, -course.exit_distance),
			0.2,
			3.6,
			Color("92704c")
		)
	Toy.box(
		self,
		"WoodlandGateArch",
		Vector3(0, 3.4, -course.exit_distance),
		Vector3(11.4, 0.65, 0.35),
		Color("486f53")
	)
	Toy.label(
		self,
		"WoodlandGateTitle",
		"THE WOODLAND GATE",
		Vector3(0, 3.42, -course.exit_distance + 0.2),
		64
	)
	_terrain("FinishLine", Rect2(-5.4, course.exit_distance - 0.12, 10.8, 0.25), GOLD, 0.018)
