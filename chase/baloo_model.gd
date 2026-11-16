extends Node3D

const Toy = preload("res://games/baloos_chase/chase/toy_mesh.gd")
const WHITE := Color("eee9d9")
const BROWN := Color("4a3e38")
const INK := Color("242b2c")
const RED := Color("c94444")

var head: Node3D
var tail: Node3D
var legs: Array[Node3D] = []


func _init() -> void:
	name = "Baloo"
	Toy.oval(self, "WhiteCoat", Vector3(0, 0.76, 0.13), Vector3(0.66, 0.73, 1.13), WHITE)
	Toy.oval(self, "BackPatch", Vector3(0.1, 0.97, 0.25), Vector3(0.48, 0.36, 0.68), BROWN)
	Toy.oval(self, "WhiteChest", Vector3(0, 0.79, -0.34), Vector3(0.52, 0.65, 0.46), WHITE)
	for side in [-1, 1]:
		for front in [true, false]:
			var leg := Node3D.new()
			leg.name = ("Front" if front else "Back") + ("Left" if side < 0 else "Right")
			leg.position = Vector3(side * 0.23, 0.63, -0.28 if front else 0.48)
			add_child(leg)
			legs.append(leg)
			Toy.oval(leg, "Leg", Vector3(0, -0.22, 0), Vector3(0.17, 0.52, 0.22), WHITE)
			Toy.oval(leg, "Paw", Vector3(0, -0.54, -0.05), Vector3(0.23, 0.16, 0.32), WHITE)
			for spot in 3:
				Toy.oval(
					leg,
					"Speckle%d" % spot,
					Vector3(side * 0.07, -0.1 - spot * 0.12, -0.06 + (spot % 2) * 0.07),
					Vector3(0.025, 0.04, 0.045),
					Color("81796b")
				)
		Toy.box(
			self, "HarnessSide", Vector3(side * 0.318, 0.73, -0.11), Vector3(0.05, 0.46, 0.19), INK
		)
		Toy.box(
			self, "RedSide", Vector3(side * 0.346, 0.73, -0.11), Vector3(0.025, 0.35, 0.12), RED
		)
	Toy.box(self, "HarnessBack", Vector3(0, 1.105, 0.13), Vector3(0.15, 0.04, 0.72), INK)
	Toy.box(self, "RedBack", Vector3(0, 1.13, 0.13), Vector3(0.095, 0.02, 0.66), RED)
	(
		Toy
		. polygon(
			self,
			"HarnessTrim",
			PackedVector3Array(
				[
					Vector3(-0.3, 0.97, -0.57),
					Vector3(0.3, 0.97, -0.57),
					Vector3(0.25, 0.59, -0.57),
					Vector3(0, 0.44, -0.57),
					Vector3(-0.25, 0.59, -0.57),
				]
			),
			INK
		)
	)
	(
		Toy
		. polygon(
			self,
			"RedHarness",
			PackedVector3Array(
				[
					Vector3(-0.25, 0.94, -0.583),
					Vector3(0.25, 0.94, -0.583),
					Vector3(0.2, 0.62, -0.583),
					Vector3(0, 0.5, -0.583),
					Vector3(-0.2, 0.62, -0.583),
				]
			),
			RED
		)
	)
	Toy.oval(
		self, "HarnessBadge", Vector3(0, 0.73, -0.603), Vector3(0.14, 0.14, 0.025), Color("dcab6e")
	)
	Toy.oval(self, "PawBadge", Vector3(0, 0.715, -0.62), Vector3(0.055, 0.055, 0.015), INK)
	for toe in 3:
		Toy.oval(
			self,
			"BadgeToe",
			Vector3(-0.04 + toe * 0.04, 0.76, -0.62),
			Vector3(0.025, 0.03, 0.015),
			INK
		)
	_build_head()
	tail = Node3D.new()
	tail.name = "WaggingTail"
	tail.position = Vector3(0, 0.94, 0.63)
	add_child(tail)
	var stalk := Toy.cylinder(tail, "Tail", Vector3(0, 0.17, 0.16), 0.07, 0.45, BROWN, 0.035)
	stalk.rotation.x = 0.72
	Toy.oval(tail, "WhiteTailTip", Vector3(0, 0.35, 0.31), Vector3(0.1, 0.16, 0.12), WHITE)
	for spot in 8:
		var side := -1.0 if spot % 2 == 0 else 1.0
		Toy.oval(
			self,
			"CoatSpeckle%d" % spot,
			Vector3(side * 0.31, 0.65 + float(spot % 3) * 0.08, -0.05 + float(spot / 2) * 0.12),
			Vector3(0.035, 0.055, 0.065),
			Color("8c8375")
		)


func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.01, -0.36)
	add_child(head)
	Toy.oval(head, "DarkHead", Vector3(0, 0.18, -0.2), Vector3(0.65, 0.62, 0.65), BROWN)
	Toy.oval(head, "WhiteMuzzle", Vector3(0, -0.015, -0.52), Vector3(0.48, 0.32, 0.47), WHITE)
	Toy.oval(head, "Nose", Vector3(0, 0.025, -0.755), Vector3(0.22, 0.15, 0.14), INK)
	Toy.box(head, "Smile", Vector3(0, -0.11, -0.68), Vector3(0.19, 0.018, 0.025), BROWN)
	for side in [-1, 1]:
		Toy.oval(
			head,
			"EyeRim",
			Vector3(side * 0.238, 0.19, -0.423),
			Vector3(0.16, 0.18, 0.09),
			Color("c5a47a")
		)
		Toy.oval(
			head,
			"AmberEye",
			Vector3(side * 0.235, 0.19, -0.462),
			Vector3(0.115, 0.14, 0.055),
			Color("996336")
		)
		Toy.oval(
			head, "Pupil", Vector3(side * 0.23, 0.195, -0.486), Vector3(0.067, 0.09, 0.035), INK
		)
		Toy.oval(
			head,
			"EyeGlint",
			Vector3(side * 0.23 - 0.014, 0.22, -0.506),
			Vector3(0.028, 0.032, 0.02),
			Color.WHITE
		)
		var ear := PackedVector3Array(
			[
				Vector3(side * 0.11, 0.37, -0.22),
				Vector3(side * 0.35, 0.36, -0.12),
				Vector3(side * 0.37, 0.93 if side > 0 else 0.82, -0.04),
			]
		)
		Toy.polygon(head, "UprightEar", ear, BROWN)
		(
			Toy
			. polygon(
				head,
				"InnerEar",
				PackedVector3Array(
					[
						Vector3(side * 0.16, 0.42, -0.23),
						Vector3(side * 0.3, 0.42, -0.17),
						Vector3(side * 0.335, 0.8 if side > 0 else 0.71, -0.085),
					]
				),
				Color("a8706a")
			)
		)
		if side < 0:
			(
				Toy
				. polygon(
					head,
					"BentEarTip",
					PackedVector3Array(
						[
							ear[2],
							Vector3(-0.27, 0.72, -0.26),
							Vector3(-0.52, 0.69, -0.16),
						]
					),
					Color("69564b")
				)
			)
	(
		Toy
		. polygon(
			head,
			"WhiteBlaze",
			PackedVector3Array(
				[
					Vector3(-0.035, 0.48, -0.38),
					Vector3(0.025, 0.46, -0.39),
					Vector3(0.075, 0.25, -0.51),
					Vector3(0.045, 0.07, -0.57),
					Vector3(-0.08, 0.035, -0.57),
					Vector3(-0.025, 0.26, -0.52),
				]
			),
			WHITE
		)
	)
	for spot in 6:
		Toy.oval(
			head,
			"MuzzleFreckle",
			Vector3(-0.15 + float(spot % 3) * 0.15, -0.04 - float(spot / 3) * 0.045, -0.707),
			Vector3(0.018, 0.018, 0.015),
			Color("8c8375")
		)


func pose(time: float, running: bool, sniffing: bool, reduced_motion: bool) -> void:
	for index in legs.size():
		var offset := 0.0 if index in [0, 3] else PI
		legs[index].rotation.x = sin(time * 17.0 + offset) * 0.55 if running else 0.0
	tail.rotation.z = sin(time * (12.0 if running else 6.0)) * (0.15 if reduced_motion else 0.4)
	head.rotation.x = -0.5 if sniffing else 0.0
	head.position.y = 0.77 if sniffing else 1.01
