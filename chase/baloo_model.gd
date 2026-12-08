extends Node3D

const Toy = preload("res://games/baloos_chase/chase/toy_mesh.gd")
const Detail = preload("res://scripts/miniature_detail.gd")
const WHITE := Color("eee9d9")
const BROWN := Color("493747")
const INK := Color("212237")
const RED := Color("f04d49")

var head: Node3D
var tail: Node3D
var legs: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _jaw := Node3D.new()
var _gaze := Node3D.new()


func _init() -> void:
	name = "Baloo"
	Toy.molded_oval(self, "WhiteCoat", Vector3(0, 0.76, 0.13), Vector3(0.66, 0.73, 1.13), WHITE)
	Toy.molded_oval(self, "BackPatch", Vector3(0.1, 0.97, 0.25), Vector3(0.48, 0.36, 0.68), BROWN)
	Toy.molded_oval(self, "WhiteChest", Vector3(0, 0.79, -0.34), Vector3(0.52, 0.65, 0.46), WHITE)
	for side in [-1, 1]:
		for front in [true, false]:
			var leg := Node3D.new()
			leg.name = ("Front" if front else "Back") + ("Left" if side < 0 else "Right")
			leg.position = Vector3(side * 0.23, 0.63, -0.28 if front else 0.48)
			add_child(leg)
			legs.append(leg)
			Toy.molded_oval(leg, "Leg", Vector3(0, -0.22, 0), Vector3(0.17, 0.52, 0.22), WHITE)
			Toy.molded_oval(leg, "Paw", Vector3(0, -0.54, -0.05), Vector3(0.23, 0.16, 0.32), WHITE)
			var paw := Detail.new()
			paw.oval(Vector3(0, -0.077, 0.01), Vector3(0.224, 0.38, 0.29), WHITE)
			paw.oval(Vector3(0, -0.42, 0), Vector3(0.14, 0.21, 0.17), WHITE)
			for toe in [-1, 0, 1]:
				paw.oval(Vector3(toe * 0.061, -0.55, -0.16), Vector3(0.079, 0.091, 0.14), WHITE)
			paw.attach(leg, "HaunchAndPaw")
			for spot in 3:
				Toy.oval(
					leg,
					"Speckle%d" % spot,
					Vector3(side * 0.07, -0.1 - spot * 0.12, -0.06 + (spot % 2) * 0.07),
					Vector3(0.025, 0.04, 0.045),
					Color("81796b")
				)
	var harness := Detail.new()
	for i in 28:
		var a := _strap(i * TAU / 28)
		var b := _strap((i + 1) * TAU / 28)
		var outward := (a - Vector3(0, 0.77, -0.18)).normalized()
		var front := Vector3.FORWARD * 0.094
		var trim := Vector3.BACK * 0.027
		harness.panel(a + front, b, b + front, outward, RED)
		harness.panel(a + front, a, b, outward, RED)
		harness.panel(a, a + trim, b + trim, outward, INK)
		harness.panel(a, b + trim, b, outward, INK)
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var t := i / 8.0
			var next := (i + 1) / 8.0
			var a := _chest_strap(side, t, 0.0)
			var b := _chest_strap(side, t, 0.10)
			var c := _chest_strap(side, next, 0.10)
			var d := _chest_strap(side, next, 0.0)
			harness.panel(a, b, c, Vector3.FORWARD, RED)
			harness.panel(a, c, d, Vector3.FORWARD, RED)
	harness.attach(self, "RedHarness")
	Toy.oval(
		self, "HarnessBadge", Vector3(0, 0.73, -0.572), Vector3(0.14, 0.14, 0.034), Color("ffbd64")
	)
	Toy.oval(self, "PawBadge", Vector3(0, 0.715, -0.592), Vector3(0.055, 0.055, 0.015), INK)
	for toe in 3:
		Toy.oval(
			self,
			"BadgeToe",
			Vector3(-0.04 + toe * 0.04, 0.76, -0.59),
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
	Detail.ink_figure(self)


func _strap(angle: float) -> Vector3:
	return Vector3(sin(angle) * 0.322, 0.76 + cos(angle) * 0.351, -0.046 - cos(angle) * 0.12)


func _chest_strap(side: float, t: float, width: float) -> Vector3:
	var x := side * t * 0.249
	var y := 0.638 + t * 0.225 + width
	var depth := sqrt(maxf(0, 1.0 - pow(x / 0.26, 2) - pow((y - 0.79) / 0.325, 2)))
	return Vector3(x, y, -0.351 - 0.23 * depth)


func _build_head() -> void:
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.01, -0.36)
	add_child(head)
	Toy.molded_oval(head, "DarkHead", Vector3(0, 0.18, -0.2), Vector3(0.65, 0.62, 0.65), BROWN)
	Toy.molded_oval(head, "WhiteMuzzle", Vector3(0, -0.015, -0.52), Vector3(0.48, 0.32, 0.47), WHITE)
	Toy.molded_oval(head, "Nose", Vector3(0, 0.025, -0.755), Vector3(0.22, 0.15, 0.14), INK)
	_jaw.name = "Jaw"
	_jaw.position = Vector3(0, -0.082, -0.398)
	head.add_child(_jaw)
	var jaw := Detail.new()
	jaw.oval(Vector3(0, -0.048, -0.169), Vector3(0.337, 0.135, 0.379), WHITE)
	jaw.oval(Vector3(0, -0.023, -0.184), Vector3(0.335, 0.116, 0.351), Color("663c4a"))
	jaw.oval(Vector3(0.019, -0.037, -0.296), Vector3(0.160, 0.094, 0.207), Color("e88f8d"))
	jaw.attach(_jaw, "LowerMuzzle")
	_jaw.rotation.x = -0.18
	head.add_child(_gaze)
	var pupils := Detail.new()
	var face := Detail.new()
	for side: float in [-1.0, 1.0]:
		var axis := Vector3(side * 0.52, 0, -0.85)
		var turn := Vector3(0, -side * 0.55, 0)
		var eye := Vector3(side * 0.166, 0.223, -0.465)
		face.oval(eye, Vector3(0.235, 0.215, 0.081), WHITE, turn)
		pupils.oval(eye + axis * 0.033, Vector3(0.148, 0.176, 0.055), Color("bb7041"), turn)
		pupils.oval(eye + axis * 0.055, Vector3(0.101, 0.143, 0.029), INK, turn)
		pupils.oval(eye + axis * 0.064 + Vector3(-0.009, 0.027, 0),
			Vector3.ONE * 0.029, Color.WHITE)
		face.oval(Vector3(side * 0.105, -0.038, -0.644), Vector3(0.199, 0.161, 0.192), WHITE)
		face.oval(Vector3(side * 0.053, 0.039, -0.808), Vector3(0.047, 0.027, 0.021),
			Color("121627"), turn)
		face.sweep(Vector3(side * 0.267, 0.135, -0.286), Vector3(side * 0.37, 0.011, -0.199),
			Vector3(0, 0.103, 0.084), Vector3(side * 0.047, 0.014, -0.025), BROWN)
		face.oval(eye + Vector3(0, 0.113, 0.044), Vector3(0.171, 0.042, 0.065),
			Color("926957"), Vector3(0, turn.y, side * 0.22))
		for dot in 3:
			face.oval(Vector3(side * (0.104 + 0.039 * dot), -0.028 - 0.032 * (dot % 2),
				-0.733 + 0.026 * dot), Vector3.ONE * 0.019, Color("81796b"))
		_build_ear(side)
	pupils.attach(_gaze, "AmberEyes")
	var previous := PackedVector3Array()
	# The blaze follows the crown and runs down into the white muzzle.
	for mark: Vector3 in [Vector3(0.471, -0.031, 0.013), Vector3(0.449, -0.036, 0.021),
			Vector3(0.422, -0.043, 0.029), Vector3(0.38, -0.035, 0.036),
			Vector3(0.337, -0.026, 0.044), Vector3(0.284, -0.022, 0.052),
			Vector3(0.232, -0.020, 0.059), Vector3(0.176, -0.032, 0.063),
			Vector3(0.120, -0.044, 0.068), Vector3(0.052, -0.071, 0.079)]:
		var edge := PackedVector3Array()
		for x: float in [mark.y, mark.z]:
			var section := 1.0 - pow(x / 0.325, 2) - pow((mark.x - 0.18) / 0.31, 2)
			edge.append(Vector3(x, mark.x, -0.210 - 0.325 * sqrt(section)))
		if not previous.is_empty():
			face.panel(previous[0], previous[1], edge[1], Vector3.FORWARD, WHITE)
			face.panel(previous[0], edge[1], edge[0], Vector3.FORWARD, WHITE)
		previous = edge
	face.attach(head, "MaskEarsAndEyePaint")


func _build_ear(side: float) -> void:
	var ear := Node3D.new()
	ear.position = Vector3(side * 0.21, 0.35, -0.22)
	head.add_child(ear)
	_ears.append(ear)
	var face := Detail.new()
	var a := Vector3(side * 0.075, 0.355, -0.29) - ear.position
	var b := Vector3(side * 0.314, 0.329, -0.18) - ear.position
	var c := Vector3(side * 0.366, 0.72, -0.103) - ear.position
	var d := Vector3(side * 0.249, 0.705, -0.207) - ear.position
	var tip := (Vector3(side * 0.332, 0.925, -0.12) if side > 0.0 \
		else Vector3(side * 0.435, 0.625, -0.267)) - ear.position
	var back := (a + b + c + d) * 0.25 + Vector3.BACK * 0.12
	var rear := (c + d) * 0.5 + Vector3.BACK * 0.072
	face.panel(a, b, c, Vector3.FORWARD, BROWN)
	face.panel(a, c, d, Vector3.FORWARD, BROWN)
	face.panel(a, d, back, Vector3.LEFT * side, BROWN)
	face.panel(c, b, back, Vector3.RIGHT * side, BROWN)
	face.panel(d, rear, back, Vector3.LEFT * side, BROWN)
	face.panel(rear, c, back, Vector3.BACK, BROWN)
	face.panel(a, back, b, Vector3.DOWN, BROWN)
	face.panel(d, c, tip, Vector3.FORWARD if side > 0 else Vector3.UP, BROWN.lightened(0.08))
	face.panel(c, rear, tip, Vector3.RIGHT * side, BROWN)
	face.panel(rear, d, tip, Vector3.LEFT * side, BROWN)
	var inner := Color("ac7770")
	var lift := Vector3.FORWARD * 0.006
	var base := a.lerp(c, 0.23) + lift
	face.panel(base, b.lerp(d, 0.22) + lift, c.lerp(a, 0.19) + lift, Vector3.FORWARD, inner)
	face.panel(base, c.lerp(a, 0.19) + lift, d.lerp(b, 0.16) + lift, Vector3.FORWARD, inner)
	face.attach(ear, "FoldedLeather")


func pose(time: float, running: bool, sniffing: bool, reduced_motion: bool) -> void:
	for index in legs.size():
		var offset := 0.0 if index in [0, 3] else PI
		legs[index].rotation.x = sin(time * 17.0 + offset) * 0.55 if running else 0.0
	var stride := 0.0 if reduced_motion else sin(time * 17.0)
	tail.rotation.z = 0.0 if reduced_motion else sin(time * (12.0 if running else 6.0)) * 0.4
	head.rotation.x = -0.5 if sniffing else (0.075 if running else 0.0)
	head.rotation.z = 0.13 if sniffing else 0.0
	head.position.y = 0.77 if sniffing else 1.01
	_jaw.rotation.x = 0.09 if sniffing else (-0.49 - stride * 0.075 if running else -0.18)
	_gaze.position.y = -0.033 if sniffing else 0.009
	for index in _ears.size():
		var side := -1.0 if index == 0 else 1.0
		_ears[index].rotation.x = 0.38 + stride * 0.10 if running else (-0.13 if sniffing else 0.0)
		_ears[index].rotation.z = side * (-0.20 if running else (0.16 if sniffing else 0.0))
