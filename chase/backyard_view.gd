extends Node3D

const Toy = preload("res://games/baloos_chase/chase/toy_mesh.gd")
const Detail = preload("res://scripts/miniature_detail.gd")
const Dog = preload("res://games/baloos_chase/chase/baloo_model.gd")
const State = preload("res://games/baloos_chase/chase/chase_state.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const GOLD := Color("ffc866")

var course := Course.new()
var camera: Camera3D
var baloo: Node3D
var runner: Node3D
var _runner_head: Node3D
var ball: Node3D
var dog_label: Label3D
var landing: Node3D
var landing_label: Label3D
var dots: Array[MeshInstance3D] = []
var obstacles: Dictionary = {}
var runner_legs: Array[Node3D] = []
var runner_arms: Array[Node3D] = []
var _preview_key := Vector3.INF
var _time := 0.0
var _last_phase := -1
var _phase_time := 0.0
var _dog_yaw := PI


## The cover and live courses share the same ball without constructing an entire yard.
static func create_ball() -> Node3D:
	var visual := Node3D.new()
	visual.name = "FetchBall"
	Toy.oval(visual, "Ball", Vector3.ZERO, Vector3.ONE * 0.36, Color("f5ac42"))
	var seam := TorusMesh.new()
	seam.inner_radius = 0.172
	seam.outer_radius = 0.184
	seam.rings = 16
	seam.ring_segments = 6
	Toy.part(visual, "CreamSeam", seam, Vector3.ZERO, Color("fff3cf"))
	var stripe := Toy.part(visual, "ClubStripe", seam, Vector3.ZERO, Color("367e83"))
	stripe.rotation.z = PI * 0.41
	return visual


func _ready() -> void:
	_lighting()
	_build_yard()
	_fetch_pennants()
	_ball_library()
	baloo = Dog.new()
	add_child(baloo)
	_build_runner()
	ball = create_ball()
	add_child(ball)
	dog_label = Toy.label(self, "BalooCue", "BALOO", Vector3.ZERO, 42)
	dog_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dog_label.pixel_size = 0.009
	for index in 100:
		var dot := Toy.oval(self, "ArcDot%d" % index, Vector3.ZERO, Vector3.ONE * 0.1, GOLD)
		dot.material_override = Toy.material(GOLD, true)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.hide()
		dots.append(dot)
	landing = Node3D.new()
	landing.name = "FirstImpact"
	add_child(landing)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.48
	ring.outer_radius = 0.57
	ring.rings = 24
	ring.ring_segments = 6
	var marker := Toy.part(landing, "Ring", ring, Vector3.ZERO, GOLD)
	marker.material_override = Toy.material(GOLD, true)
	landing_label = Toy.label(landing, "ImpactLabel", "FIRST BOUNCE", Vector3(0, 0.55, 0), 32)
	landing_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.current = true
	camera.near = 0.08
	camera.far = 220.0
	add_child(camera)


func _fetch_pennants() -> void:
	var trim := Detail.new()
	var teal := Color("347e80")
	var canvas := Color("f4c368")
	for side: float in [-1, 1]:
		var post := Vector3(side * (course.half_width + 0.75), 0, -4.5)
		post.y = course.terrain_height(post)
		trim.rod(post, post + Vector3.UP * 2.75, 0.075, teal)
		trim.oval(post + Vector3.UP * 2.80, Vector3.ONE * 0.22, canvas)
		var offset := Vector3.RIGHT * side
		var flag := post + offset * 0.60 + Vector3.UP * 2.20
		trim.box(flag, Vector3(1.18, 0.78, 0.05), canvas)
		trim.panel(flag + offset * 0.58 + Vector3.UP * 0.39,
			flag + offset * 1.18 + Vector3.UP * 0.22,
			flag + offset * 0.58 - Vector3.UP * 0.28, Vector3.BACK, canvas)
		var stamp := flag + Vector3(0, -0.06, 0.035)
		trim.oval(stamp, Vector3(0.34, 0.22, 0.04), teal)
		for toe in 3:
			trim.oval(stamp + Vector3((toe - 1) * 0.15, 0.18 - absf(toe - 1) * 0.04, 0),
				Vector3(0.105, 0.14, 0.04), teal)
	trim.attach(self, "FetchClubPennants")


func _ball_library() -> void:
	var booth := Detail.new()
	var at := Vector3(6.7, 0, -9.3)
	at.y = course.terrain_height(at)
	var teal := Color("407877")
	var paper := Color("f0dfbc")
	booth.box(at + Vector3.UP * 1.08, Vector3(2.72, 2.16, 1.45), teal)
	booth.box(at + Vector3(0, 1.10, 0.74), Vector3(2.37, 1.57, 0.09), Color("324d50"))
	for shelf in 2:
		var y := 0.48 + shelf * 0.75
		booth.box(at + Vector3(0, y, 0.80), Vector3(2.40, 0.12, 0.36), paper)
		for ball_index in 3 - shelf:
			booth.oval(at + Vector3(-0.74 + ball_index * 0.72, y + 0.30, 0.83),
				Vector3.ONE * 0.49, [GOLD, paper, Color("c7765e")][ball_index])
	booth.box(at + Vector3.UP * 2.26, Vector3(3.19, 0.24, 1.85), paper)
	booth.rod(at + Vector3.UP * 2.37, at + Vector3.UP * 2.93, 0.11, teal)
	var crest := at + Vector3.UP * 3.20
	booth.oval(crest, Vector3.ONE * 0.88, GOLD)
	booth.box(crest, Vector3(0.91, 0.10, 0.33), teal, Vector3(0, 0, 0.40))
	booth.attach(self, "ClubBallLibrary")


func _lighting() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("7fbacb")
	sky_material.sky_horizon_color = Color("e1e6c6")
	sky_material.ground_bottom_color = Color("658b59")
	sky_material.ground_horizon_color = Color("c5d5ad")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e4f0e2")
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "AfternoonSun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("fff1d3")
	sun.light_energy = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 100.0
	sun.shadow_bias = 0.04
	add_child(sun)


func _build_yard() -> void:
	Toy.box(
		self, "NeighborhoodLawn", Vector3(0, -0.35, -40), Vector3(160, 0.6, 220), Color("719757")
	)
	var lawn := Toy.box(self, "FetchingLawn", Vector3(0, -0.08, -42),
		Vector3(10.3, 0.16, 97), Color("89b265"))
	var turf := ShaderMaterial.new()
	turf.shader = preload("res://games/baloos_chase/chase/fetch_lawn.gdshader")
	lawn.material_override = turf
	for distance in range(3, 30):
		for column in 2:
			Toy.box(
				self,
				"PavingStone",
				Vector3(1.63 + column * 1.24, 0.016, -distance - 0.47),
				Vector3(1.2, 0.038, 0.94),
				Color("d2c4a0") if (distance + column) % 3 == 0 else Color("e2d5b3")
			)
	Toy.box(self, "SoftMud", Vector3(2.4, 0.008, -61.5), Vector3(3.8, 0.025, 5), Color("876b4c"))
	for index in 5:
		Toy.oval(
			self,
			"MudGlint",
			Vector3(1.05 + (index % 2) * 1.7, 0.027, -59.7 - index * 0.84),
			Vector3(1.1, 0.018, 0.68),
			Color("a48a65")
		)
	for side in [-1, 1]:
		for distance in range(-5, 94, 3):
			Toy.cylinder(
				self,
				"FencePost",
				Vector3(side * 5.3, 0.62, -distance),
				0.115,
				1.25,
				Color("e7d9b8"),
				0.09
			)
		for height in [0.35, 0.85]:
			Toy.box(
				self,
				"FenceRail",
				Vector3(side * 5.3, height, -43),
				Vector3(0.1, 0.13, 98),
				Color("e2cfa5")
			)
	var board := course.bank_board
	Toy.box(self, "BankBoard", board["position"], board["size"], Color("c68e5b"))
	for data in course.obstacles:
		_build_obstacle(data)
	_sign(Vector3(-3.9, 0, -25), "JUMP", Color("e4a449"))
	_sign(Vector3(3.8, 0, -40), "GO LEFT", Color("4c9681"))
	_sign(Vector3(-3.9, 0, -52), "JUMP / RIGHT", Color("e4a449"))
	_sign(Vector3(3.9, 0, -66), "SNIFF SPOT", Color("c77d88"))
	_sign(Vector3(-3.9, 0, -36), "SNIFF SPOT", Color("c77d88"))
	_sign(Vector3(3.9, 0, -81), "LAST CHANCE", Color("c77d65"))
	_flower_bed(Vector3(-3.95, 0, -38))
	_flower_bed(Vector3(3.95, 0, -68))
	_house(Vector3(-9, 0, 7), Color("eac985"), Color("c46f50"), Vector3(9, 4, 7))
	_house(Vector3(8.7, 0, -65), Color("609b8a"), Color("3b6260"), Vector3(5, 2.8, 5))
	_house(Vector3(-7.3, 0, -13), Color("c87c62"), Color("785c4d"), Vector3(2, 1.4, 2.3))
	var random := RandomNumberGenerator.new()
	random.seed = 73291
	for index in 20:
		var side := -1 if index % 2 == 0 else 1
		_tree(
			Vector3(side * random.randf_range(8.0, 16.0), 0, -index * 5.1 + 3),
			random.randf_range(0.8, 1.3),
			index % 3
		)
	for index in 34:
		var side := -1 if index % 2 == 0 else 1
		Toy.oval(
			self,
			"GrassClump",
			Vector3(side * (4.65 + random.randf_range(-0.08, 0.1)), 0.09, -index * 2.7),
			Vector3(0.38, 0.24, 0.5),
			Color("5e9659")
		)
	_bench(Vector3(-7, 0, -42))
	_bench(Vector3(7.5, 0, -26))
	for side in [-1, 1]:
		Toy.box(
			self, "GatePost", Vector3(side * 4.7, 1.8, -88), Vector3(0.3, 3.6, 0.3), Color("f2deb4")
		)
	Toy.box(self, "GateArch", Vector3(0, 3.4, -88), Vector3(9.7, 0.65, 0.3), Color("477d68"))
	Toy.label(self, "GateTitle", "THE GARDEN GATE", Vector3(0, 3.42, -87.82), 72)
	Toy.box(self, "FinishLine", Vector3(0, 0.016, -88), Vector3(9.5, 0.035, 0.25), GOLD)
	_bunting(-7.0)
	_bunting(-73.0)
	for index in 4:
		var cloud := Node3D.new()
		cloud.position = Vector3(-26 + index * 19, 16 + (index % 2) * 5, -45 - index * 17)
		add_child(cloud)
		for puff in 3:
			Toy.oval(
				cloud,
				"Cloud",
				Vector3(puff * 3.0, (puff % 2) * 0.5, 0),
				Vector3(7, 2.1, 3),
				Color("f7f2dc")
			)


func _build_obstacle(data: Dictionary) -> void:
	var root := Node3D.new()
	root.name = data["id"]
	var centre: Vector3 = data["position"]
	var size: Vector3 = data["size"]
	root.position = Vector3(centre.x, centre.y - size.y * 0.5, centre.z)
	add_child(root)
	if data["kind"] != "hedge":
		obstacles[data["id"]] = root
	if data["kind"] == "hurdle":
		Toy.box(
			root,
			"SoftGardenRail",
			Vector3(0, size.y - 0.12, 0),
			Vector3(size.x, 0.23, size.z),
			Color("fff0cf")
		)
		var stripes := ceili(size.x / 0.7)
		for index in stripes:
			Toy.box(
				root,
				"JumpStripe",
				Vector3(-size.x * 0.5 + 0.2 + index * 0.7, size.y - 0.12, size.z * 0.5 + 0.007),
				Vector3(0.25, 0.23, 0.02),
				Color("e69e49")
			)
		for side in [-1, 1]:
			Toy.box(
				root,
				"RailFoot",
				Vector3(side * (size.x * 0.5 - 0.2), size.y * 0.5, 0),
				Vector3(0.16, size.y, size.z),
				Color("597d60")
			)
	elif data["kind"] == "log":
		_log(root, Vector3(0, size.y * 0.5, 0), size.x, size.y)
		for x in [-size.x * 0.35, 0.0, size.x * 0.35]:
			var band := Toy.cylinder(
				root,
				"JumpBand",
				Vector3(x, size.y * 0.5, 0),
				size.y * 0.5 + 0.002,
				0.22,
				Color("fff0cf")
			)
			band.rotation.z = PI / 2.0
	elif data["kind"] == "timber":
		for layer in 3:
			for row in 2:
				_log(
					root,
					Vector3(0, size.y * (layer + 0.5) / 3.0, size.z * (row - 0.5) * 0.5),
					size.x,
					size.y / 3.0
				)
	elif data["kind"] == "bench":
		Toy.box(root, "Seat", Vector3(0, 0.6, 0), Vector3(size.x, 0.16, size.z), Color("cda76b"))
		Toy.box(
			root,
			"Back",
			Vector3(0, size.y - 0.32, -size.z * 0.43),
			Vector3(size.x, 0.64, size.z * 0.14),
			Color("e1bd7c")
		)
		for side in [-1, 1]:
			Toy.box(
				root,
				"BenchLeg",
				Vector3(side * (size.x * 0.5 - 0.22), 0.3, 0),
				Vector3(0.18, 0.6, size.z * 0.85),
				Color("3d7060")
			)
	elif data["kind"] == "hedge":
		Toy.box(root, "Planter", Vector3(0, 0.2, 0), Vector3(size.x, 0.4, size.z), Color("c0ae86"))
		Toy.box(
			root,
			"Hedge",
			Vector3(0, (size.y + 0.4) * 0.5, 0),
			Vector3(size.x, size.y - 0.4, size.z),
			Color("467951")
		)
		for distance in range(1, int(size.z), 2):
			Toy.box(
				root,
				"LeafBand",
				Vector3(0, size.y - 0.2, -size.z * 0.5 + distance),
				Vector3(size.x, 0.4, 0.7),
				Color("6a9857")
			)
	else:
		var count := maxi(2, roundi(size.x / 1.25))
		var width := size.x / count
		for index in count:
			var x := -size.x * 0.5 + width * (index + 0.5)
			Toy.box(
				root,
				"GardenCrate",
				Vector3(x, size.y * 0.5, 0),
				Vector3(width - 0.06, size.y, size.z),
				Color("b88655")
			)
			for y in [0.12, size.y - 0.12]:
				Toy.box(
					root,
					"CrateFrame",
					Vector3(x, y, size.z * 0.5 + 0.02),
					Vector3(width, 0.12, 0.06),
					Color("e4ba78")
				)
			var brace := Toy.box(
				root,
				"CrateBrace",
				Vector3(x, size.y * 0.5, size.z * 0.5 + 0.025),
				Vector3(0.12, size.y, 0.06),
				Color("e4ba78")
			)
			brace.rotation.z = -0.45


func _log(parent: Node3D, position: Vector3, width: float, diameter: float) -> void:
	var trunk := Toy.cylinder(parent, "Bark", position, diameter * 0.5, width, Color("795c43"))
	trunk.rotation.z = PI / 2.0
	for side in [-1, 1]:
		var cut := Toy.cylinder(
			parent,
			"CutEnd",
			position + Vector3(side * (width * 0.5 - 0.008), 0, 0),
			diameter * 0.44,
			0.02,
			Color("d6b77c")
		)
		cut.rotation.z = PI / 2.0


func _tree(position: Vector3, size: float, palette: int) -> void:
	var root := Node3D.new()
	root.position = position
	root.scale = Vector3.ONE * size
	add_child(root)
	Toy.cylinder(root, "Trunk", Vector3(0, 1.25, 0), 0.28, 2.5, Color("886745"), 0.16)
	var colors := [Color("548960"), Color("6b9b63"), Color("91ab63")]
	Toy.oval(root, "Canopy", Vector3(0, 3.05, 0), Vector3(3.7, 3.5, 3.4), colors[palette])
	Toy.oval(
		root,
		"CanopySide",
		Vector3(1.1, 2.85, 0.3),
		Vector3(2.4, 2.2, 2.5),
		colors[(palette + 1) % 3]
	)


func _house(position: Vector3, color: Color, roof_color: Color, size: Vector3) -> void:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	Toy.box(root, "Walls", Vector3(0, size.y * 0.5, 0), size, color)
	for side in [-1, 1]:
		var roof := Toy.box(
			root,
			"Roof",
			Vector3(side * size.x * 0.25, size.y + size.x * 0.12, 0),
			Vector3(size.x * 0.59, 0.17, size.z + 0.6),
			roof_color
		)
		roof.rotation.z = side * -0.42
	Toy.box(
		root,
		"Door",
		Vector3(0, size.y * 0.3, size.z * 0.5 + 0.02),
		Vector3(size.x * 0.23, size.y * 0.6, 0.06),
		Color("465c54")
	)
	for side in [-1, 1]:
		Toy.box(
			root,
			"WindowFrame",
			Vector3(side * size.x * 0.3, size.y * 0.62, size.z * 0.5 + 0.025),
			Vector3(size.x * 0.19, size.y * 0.3, 0.08),
			Color("f1e4c4")
		)
		Toy.box(
			root,
			"Window",
			Vector3(side * size.x * 0.3, size.y * 0.62, size.z * 0.5 + 0.07),
			Vector3(size.x * 0.15, size.y * 0.24, 0.035),
			Color("77aab4")
		)


func _bench(position: Vector3) -> void:
	var root := Node3D.new()
	root.position = position
	root.rotation.y = 0.2
	add_child(root)
	Toy.box(root, "Seat", Vector3(0, 0.6, 0), Vector3(2.5, 0.14, 0.8), Color("c79a65"))
	Toy.box(root, "Back", Vector3(0, 1.1, -0.35), Vector3(2.5, 0.75, 0.12), Color("d3b078"))
	for side in [-1, 1]:
		Toy.box(
			root, "Leg", Vector3(side * 0.85, 0.3, 0), Vector3(0.15, 0.6, 0.65), Color("537367")
		)


func _sign(position: Vector3, text: String, color: Color) -> void:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	Toy.box(root, "Post", Vector3(0, 0.6, 0), Vector3(0.1, 1.2, 0.1), Color("9b784e"))
	Toy.box(root, "Sign", Vector3(0, 1.25, 0), Vector3(1.6, 0.65, 0.12), color)
	Toy.label(root, "Words", text, Vector3(0, 1.25, 0.075), 26)


func _flower_bed(position: Vector3) -> void:
	var root := Node3D.new()
	root.position = position
	add_child(root)
	Toy.oval(root, "GardenSoil", Vector3(0, 0.01, 0), Vector3(1.0, 0.06, 2.2), Color("99744d"))
	for index in 8:
		var x := -0.28 + (index % 2) * 0.56
		var z := -0.75 + float(index / 2) * 0.48
		Toy.cylinder(root, "Stem", Vector3(x, 0.19, z), 0.025, 0.38, Color("477d57"))
		Toy.oval(
			root,
			"Flower",
			Vector3(x, 0.4, z),
			Vector3(0.25, 0.14, 0.25),
			Color("f5c576") if index % 3 == 0 else Color("dd9296")
		)


func _bunting(z: float) -> void:
	Toy.box(self, "BuntingCord", Vector3(0, 3.6, z), Vector3(10.5, 0.018, 0.018), Color("ece0b9"))
	for index in 13:
		var x := -4.8 + index * 0.8
		(
			Toy
			. polygon(
				self,
				"Pennant",
				PackedVector3Array(
					[
						Vector3(x, 3.6, z),
						Vector3(x + 0.55, 3.6, z),
						Vector3(x + 0.27, 3.0, z),
					]
				),
				[Color("e2a353"), Color("d27b78"), Color("4e9988")][index % 3]
			)
		)


func _build_runner() -> void:
	runner = Node3D.new()
	runner.name = "Runner"
	add_child(runner)
	Toy.molded_oval(runner, "Tee", Vector3(0, 1.05, 0), Vector3(0.64, 0.72, 0.4), Color("367e83"))
	var detail := Detail.new()
	var skin := Color("d7a47b")
	var ink := Color("33414c")
	_runner_head = Node3D.new()
	_runner_head.position.y = 1.40
	runner.add_child(_runner_head)
	Toy.molded_oval(_runner_head, "Head", Vector3(0, 0.23, -0.04), Vector3(0.43, 0.47, 0.4), skin)
	Toy.molded_oval(_runner_head, "Cap", Vector3(0, 0.44, 0), Vector3(0.49, 0.2, 0.47), GOLD)
	Toy.box(_runner_head, "CapBrim", Vector3(0, 0.40, -0.28), Vector3(0.45, 0.06, 0.33), GOLD)
	var face := Detail.new()
	face.oval(Vector3(0, 0.21, -0.228), Vector3(0.095, 0.10, 0.10), skin)
	face.grin(Vector3(0, 0.134, -0.225), Vector3.RIGHT * 0.077, Vector3.UP * 0.049,
		Vector3.FORWARD * 0.021, -0.15)
	face.oval(Vector3(0, 0.36, 0.095), Vector3(0.39, 0.13, 0.20), Color("64473b"))
	face.oval(Vector3(0, 0.418, 0.219), Vector3(0.16, 0.064, 0.034), ink)
	detail.oval(Vector3(0, 1.38, 0), Vector3(0.32, 0.11, 0.29), GOLD)
	detail.oval(Vector3(0, 0.77, 0), Vector3(0.52, 0.21, 0.34), ink)
	# A little scarf knot reads from behind, where most of the chase is seen.
	detail.oval(Vector3(0.05, 1.35, 0.14), Vector3(0.13, 0.12, 0.10), GOLD)
	detail.oval(Vector3(0.10, 1.26, 0.17), Vector3(0.10, 0.22, 0.055), GOLD, Vector3(0, 0, 0.38))
	for side in [-1, 1]:
		face.oval(Vector3(side * 0.20, 0.22, -0.015), Vector3(0.10, 0.13, 0.10), skin)
		face.oval(Vector3(side * 0.09, 0.28, -0.213), Vector3(0.107, 0.091, 0.046), Color("fff3df"))
		face.oval(Vector3(side * 0.088, 0.277, -0.233), Vector3(0.06, 0.068, 0.029), ink)
		face.oval(Vector3(side * 0.088 - 0.006, 0.292, -0.247), Vector3.ONE * 0.018, Color.WHITE)
		face.oval(Vector3(side * 0.087, 0.337, -0.195), Vector3(0.111, 0.025, 0.041),
			Color("64473b"), Vector3(0, 0, side * -0.18))
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.18, 0.79, 0)
		runner.add_child(leg)
		runner_legs.append(leg)
		Toy.molded_oval(leg, "Trousers", Vector3(0, -0.3, 0), Vector3(0.23, 0.62, 0.25), Color("3a4957"))
		Toy.molded_oval(leg, "Shoe", Vector3(0, -0.71, -0.08), Vector3(0.27, 0.18, 0.43), Color("cf6c55"))
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.38, 1.28, 0)
		runner.add_child(arm)
		runner_arms.append(arm)
		Toy.molded_oval(arm, "Sleeve", Vector3(0, -0.1, 0), Vector3(0.23, 0.29, 0.26), Color("367e83"))
		Toy.molded_oval(arm, "Arm", Vector3(0, -0.33, 0), Vector3(0.16, 0.38, 0.18), Color("d7a47b"))
		var hand := Detail.new()
		hand.oval(Vector3(side * 0.009, -0.175, 0), Vector3(0.208, 0.052, 0.238), GOLD)
		hand.oval(Vector3(0, -0.47, -0.035), Vector3(0.19, 0.19, 0.22), skin)
		hand.oval(Vector3(-side * 0.06, -0.45, -0.10), Vector3(0.095, 0.12, 0.10), skin)
		hand.attach(arm, "CuffAndHand")
	face.attach(_runner_head, "FaceAndHair")
	detail.attach(runner, "NeckerchiefAndWaist")
	Detail.ink_figure(runner)


func present(state: RefCounted, delta: float, reduced_motion: bool, snap := false) -> void:
	if camera == null:
		return
	_time += delta
	if state.phase != _last_phase:
		_last_phase = state.phase
		_phase_time = 0.0
	_phase_time += delta
	runner.position = state.player
	baloo.position = state.dog
	var running: bool = state.phase in [State.Phase.FETCH, State.Phase.CHASE]
	var sniffing: bool = state.phase == State.Phase.CHASE and state.sniff_left > 0.0
	var facing := atan2(-state.dog_facing.x, -state.dog_facing.z)
	if (
		state.phase == State.Phase.AIM
		or (state.phase == State.Phase.READY and state.phase_time < 0.9)
	):
		facing = PI
	_dog_yaw = facing if snap else lerp_angle(_dog_yaw, facing, minf(delta * 9.0, 1.0))
	baloo.basis = _actor_basis(state.dog, _dog_yaw)
	baloo.pose(_time, running and not sniffing, sniffing, reduced_motion)
	var chasing: bool = state.phase == State.Phase.CHASE
	for index in runner_legs.size():
		var wave := sin(_time * 15 + index * PI) if chasing else 0.0
		runner_legs[index].rotation.x = wave * 0.6
		runner_arms[index].rotation.x = -wave * 0.6
		if state.phase == State.Phase.WON:
			runner_arms[index].rotation.z = -1.8 if index == 0 else 1.8
		else:
			runner_arms[index].rotation.z = 0.0
	if state.phase == State.Phase.FETCH and state.phase_time < 0.3:
		runner_arms[1].rotation.x = 2.5 - state.phase_time * 7
	var to_dog: Vector3 = state.dog - state.player
	_runner_head.rotation.y = (
		clampf(atan2(-to_dog.x, maxf(-to_dog.z, 0.1)), -0.52, 0.52)
		if chasing and not reduced_motion else 0.0
	)
	_runner_head.rotation.z = 0.21 if state.stumble_left > 0.0 else 0.0
	runner.basis = _actor_basis(state.player, 0.0)
	runner.rotate_object_local(Vector3.BACK, -0.13 if state.stumble_left > 0 else 0.0)
	match state.phase:
		State.Phase.AIM:
			ball.position = State.THROW_ORIGIN
		State.Phase.FETCH:
			ball.position = state.ball.position
			ball.rotate_x(delta * 12)
		State.Phase.READY, State.Phase.CHASE:
			ball.position = baloo.to_global(Vector3(0, 1.01, -1.15))
		State.Phase.WON:
			ball.position = ball.position.lerp(
				state.player + State.THROW_ORIGIN, minf(delta * 12, 1)
			)
	dog_label.position = state.dog + Vector3(0, 2.1, 0)
	dog_label.text = "SNIFF!" if sniffing else ("RETRIEVE!" if state.can_retrieve() else "BALOO")
	dog_label.modulate = GOLD if state.can_retrieve() else Color("fff3cf")
	for id: String in obstacles:
		var obstacle: Node3D = obstacles[id]
		var tipped: bool = state.hit_obstacles.has(id)
		obstacle.rotation.x = lerpf(
			obstacle.rotation.x, -1.35 if tipped else 0.0, minf(delta * 14, 1)
		)
		obstacle.scale.y = lerpf(obstacle.scale.y, 0.2 if tipped else 1.0, minf(delta * 14, 1))
		if snap:
			obstacle.rotation.x = 0
			obstacle.scale.y = 1
	_update_preview(state)
	var viewport_size := get_viewport().get_visible_rect().size
	var portrait := viewport_size.y > viewport_size.x
	var aiming: bool = state.phase in [State.Phase.AIM, State.Phase.FETCH]
	var anchor: Vector3 = Vector3.ZERO if aiming else state.player
	var desired := Vector3(
		anchor.x * 0.42 + (1.7 if aiming else 0.4),
		course.terrain_height(anchor) + (6.4 if portrait else 4.4),
		anchor.z + (12.0 if portrait else 8.3)
	)
	camera.fov = 77.0 if portrait else 62.0
	var target := Vector3(anchor.x * 0.28, 0.65, anchor.z - (4.0 if portrait else 6.0))
	target.y += course.terrain_height(target)
	camera.position = (
		desired
		if snap or reduced_motion
		else camera.position.lerp(desired, 1.0 - exp(-delta * 9.0))
	)
	camera.look_at(target)


func _actor_basis(position: Vector3, yaw: float) -> Basis:
	var up := Vector3.UP
	if course.height_above_ground(position) < 0.1:
		up = course.floor_normal(position)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw).slide(up).normalized()
	return Basis.looking_at(forward, up)


func _update_preview(state: RefCounted) -> void:
	var show_preview: bool = state.phase == State.Phase.AIM
	landing.visible = show_preview
	if not show_preview:
		for dot in dots:
			dot.hide()
		_preview_key = Vector3.INF
		return
	var key := Vector3(state.aim_yaw, state.aim_pitch, state.power)
	if key.is_equal_approx(_preview_key):
		return
	_preview_key = key
	var points: PackedVector3Array = state.trajectory()
	for index in dots.size():
		dots[index].visible = index < points.size()
		if index < points.size():
			dots[index].position = points[index]
	var last := points[-1]
	var valid := absf(last.x) < course.half_width and -last.z < course.fetch_limit
	landing.position = Vector3(last.x, course.floor_height(last) + 0.07, last.z)
	landing.basis = Basis(Quaternion(Vector3.UP, course.floor_normal(last)))
	landing_label.text = "FIRST BOUNCE" if valid else "OUT OF BOUNDS"
	landing_label.modulate = GOLD if valid else Color("ff9c86")
