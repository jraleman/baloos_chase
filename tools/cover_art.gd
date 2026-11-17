extends RefCounted

## Freeze the actual dog and striped fetch ball, without running a round or saving progress.
const Helpers = preload("res://tools/cover_art_helpers.gd")
const Backyard = preload("res://games/baloos_chase/chase/backyard_view.gd")
const Dog = preload("res://games/baloos_chase/chase/baloo_model.gd")


static func design() -> Dictionary:
	return {
		"paper": Color("fff3cf"),
		"ink": Color("18372f"),
		"accent": Color("ffc866"),
		"motif": "garden",
		"camera": Vector3(23, 13, -5),
		"photo": Rect2(0, 337, 1024, 592),
		"lettering":
		[
			{"text": "BALOO'S", "at": Vector2(54, 178), "size": 190},
			{"text": "CHASE", "at": Vector2(54, 345), "size": 205},
			{"text": "HE GETS THE BALL.", "at": Vector2(62, 942), "size": 29, "font": "round"},
			{"text": "YOU DO THE FETCHING.", "at": Vector2(62, 989), "size": 43, "font": "round"},
		],
	}


static func build(parent: Node) -> Node:
	var root := Helpers.group(parent)
	var baloo := Dog.new()
	Helpers.place(root, baloo, Vector3.ZERO, Vector3(0, 155, 0))
	baloo.pose(0.065, true, false, true)
	var ball := Backyard.create_ball()
	baloo.add_child(ball)
	ball.position = Vector3(0, 0.99, -1.2)
	ball.rotation_degrees.z = 30
	return root
