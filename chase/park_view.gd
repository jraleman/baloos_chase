extends "res://games/baloos_chase/chase/backyard_view.gd"


func _build_yard() -> void:
	Toy.box(self, "ParkMeadow", Vector3(0, -0.35, -50), Vector3(160, 0.6, 250), Color("7ca261"))
	Toy.box(
		self,
		"ParkCourse",
		Vector3(0, -0.08, -55),
		Vector3(course.half_width * 2.0 + 0.6, 0.16, 124),
		Color("91b96d")
	)
	Toy.box(
		self, "MeadowTrail", Vector3(-3.5, 0.002, -50), Vector3(4.7, 0.008, 40), Color("a5c37a")
	)
	for area: Rect2 in course.paving:
		var centre := area.get_center()
		Toy.box(
			self,
			"ParkPaving",
			Vector3(centre.x, 0.016, -centre.y),
			Vector3(area.size.x, 0.038, area.size.y),
			Color("dfd2ad")
		)
		for distance in range(ceili(area.position.y), floori(area.end.y), 2):
			Toy.box(
				self,
				"PavingJoint",
				Vector3(centre.x, 0.036, -distance),
				Vector3(area.size.x, 0.002, 0.045),
				Color("bdae8c")
			)
	for area: Rect2 in course.mud:
		var centre := area.get_center()
		Toy.box(
			self,
			"MeadowMud",
			Vector3(centre.x, 0.008, -centre.y),
			Vector3(area.size.x, 0.025, area.size.y),
			Color("876b4c")
		)
		for index in 5:
			Toy.oval(
				self,
				"MudGlint",
				Vector3(centre.x + (index % 2) * 0.5, 0.027, -area.position.y - 0.7 - index),
				Vector3(1.2, 0.018, 0.65),
				Color("ab8e67")
			)
	for data: Dictionary in course.obstacles:
		_build_obstacle(data)
	Toy.box(
		self, "BankBoard", course.bank_board["position"], course.bank_board["size"], Color("c68e5b")
	)
	for side in [-1, 1]:
		for distance in range(-4, 117, 4):
			Toy.cylinder(
				self,
				"ParkPost",
				Vector3(side * (course.half_width + 0.45), 0.5, -distance),
				0.1,
				1.0,
				Color("4c7562")
			)
		Toy.box(
			self,
			"ParkRail",
			Vector3(side * (course.half_width + 0.45), 0.7, -56),
			Vector3(0.1, 0.13, 120),
			Color("426d5c")
		)
		Toy.oval(
			self,
			"BackgroundHill",
			Vector3(side * 28, -0.5, -66),
			Vector3(35, 7, 80),
			Color("729a60")
		)
	_sign(Vector3(-3.5, 0, -25), "MEADOW", Color("6c9253"))
	_sign(Vector3(3.5, 0, -25), "PAVING", Color("4c9681"))
	_sign(Vector3(-5.65, 0, -33), "JUMP", Color("e4a449"))
	_sign(Vector3(5.65, 0, -40), "KEEP LEFT", Color("4c9681"))
	_sign(Vector3(-5.65, 0, -50), "KEEP RIGHT", Color("4c9681"))
	_sign(Vector3(5.65, 0, -57), "JUMP", Color("e4a449"))
	_sign(Vector3(-5.65, 0, -74), "JUMP", Color("e4a449"))
	_sign(Vector3(5.65, 0, -91), "GO LEFT", Color("4c9681"))
	_sign(Vector3(5.65, 0, -104), "LAST CHANCE", Color("c77d65"))
	for distance: float in course.sniff_spots:
		for side in [-1, 1]:
			_sign(Vector3(side * 5.65, 0, -distance + 1), "SNIFF SPOT", Color("c77d88"))
			_flower_bed(Vector3(side * 5.65, 0, -distance - 0.5))
	var random := RandomNumberGenerator.new()
	random.seed = 41963
	for index in 30:
		var side := -1 if index % 2 == 0 else 1
		_tree(
			Vector3(side * random.randf_range(9.5, 17.0), 0, -index * 4.3 + 6),
			random.randf_range(0.9, 1.4),
			index % 3
		)
	for index in 46:
		var side := -1 if index % 2 == 0 else 1
		Toy.oval(
			self,
			"ParkGrass",
			Vector3(side * 6.05, 0.09, -index * 2.5),
			Vector3(0.3, 0.24, 0.5),
			Color("639858")
		)
	_bench(Vector3(-8.1, 0, -21))
	_bench(Vector3(8.4, 0, -71))
	_fountain(Vector3(-10.2, 0, -68))
	for side in [-1, 1]:
		Toy.box(
			self,
			"ParkGatePost",
			Vector3(side * 6.0, 1.8, -course.exit_distance),
			Vector3(0.35, 3.6, 0.35),
			Color("e8d8ae")
		)
	Toy.box(
		self,
		"ParkGateArch",
		Vector3(0, 3.4, -course.exit_distance),
		Vector3(12.4, 0.65, 0.35),
		Color("3d7563")
	)
	Toy.label(
		self, "ParkGateTitle", "THE PARK GATE", Vector3(0, 3.42, -course.exit_distance + 0.2), 72
	)
	Toy.box(
		self, "FinishLine", Vector3(0, 0.05, -course.exit_distance), Vector3(12, 0.035, 0.25), GOLD
	)
	_bunting(-7.0)
	_bunting(-102.0)


func _fountain(position: Vector3) -> void:
	var root := Node3D.new()
	root.name = "ParkFountain"
	root.position = position
	add_child(root)
	Toy.cylinder(root, "Basin", Vector3(0, 0.23, 0), 2.2, 0.46, Color("c8bc9e"))
	Toy.cylinder(root, "Water", Vector3(0, 0.47, 0), 1.9, 0.03, Color("7eafb7"))
	Toy.cylinder(root, "Pillar", Vector3(0, 1.0, 0), 0.3, 1.5, Color("e1d3af"), 0.18)
	Toy.cylinder(root, "Bowl", Vector3(0, 1.75, 0), 0.75, 0.2, Color("c8bc9e"), 0.9)
	Toy.oval(root, "WaterJet", Vector3(0, 2.12, 0), Vector3(0.14, 0.65, 0.14), Color("a2d0d4"))
