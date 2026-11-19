extends RefCounted

const Options = preload("res://games/baloos_chase/options.gd")


static func manifest() -> GameManifest:
	var game := GameManifest.new()
	game.id = "baloos_chase"
	game.title = "Baloo's Chase"
	game.tagline = "He gets the ball. You do the fetching."
	game.gameplay_scene_path = "res://games/baloos_chase/gameplay.tscn"
	game.tutorial_video_path = "res://games/baloos_chase/assets/video/tutorial.ogv"
	game.tutorial_poster_path = "res://games/baloos_chase/assets/video/tutorial_poster.webp"
	game.menu_order = 19
	game.supports_multiplayer = false
	game.supports_cpu_opponent = false
	game.max_local_players = 1
	game.uses_shell_round_rules = false
	game.control_style = GameManifest.CONTROL_STYLE_CUSTOM_KEYS
	game.control_bindings = Options.bindings()
	game.tunables = Options.TUNABLES
	game.levels = [
		{
			"id": "backyard",
			"title": "The Backyard",
			"description": "One sunny lawn, one mischievous dog, one ball to get back.",
		},
		{
			"id": "park",
			"title": "The Park",
			"description": "A meadow fork, a paved loop, and a dog with his own ideas.",
			"requires_achievement": "baloo_first_fetch",
			"locked_description": "Retrieve the ball in The Backyard to open The Park.",
		},
		{
			"id": "woodland",
			"title": "The Woodland Trail",
			"description": "Rolling hills, fallen logs, and plenty of interesting pinecones.",
			"requires_achievement": "baloo_park_fetch",
			"locked_description": "Retrieve the ball in The Park to open The Woodland Trail.",
		},
	]
	game.copy = {
		"level_label": "Course",
		"single_player_description": "Throw, chase, retrieve. Three short outdoor adventures.",
		"solo_confirm_title": "A very good dog. A very bad fetch partner.",
		"solo_confirm_description":
		(
			"Aim for the open lawn. Baloo fetches the real bouncing ball, then plays "
			+ "keep-away. Run him down before he reaches the gate. "
			+ "Recover the ball to open the park, then the woodland trail."
		),
		"player_one_control_description": "Aim and throw, then steer, jump and retrieve.",
		"instructions_headline": "The dog gets the ball. You do the fetching.",
		"instructions_rules":
		(
			"Aim on the lawn. Hold Throw to charge; release to launch. "
			+ "The dotted arc predicts the first impact, not the final resting place.\n"
			+ "Grass slows the ball; the stone path lets it roll farther. "
			+ "A gentle throw gives Baloo a smaller head start.\n"
			+ "After the countdown you run automatically. Steer freely, jump the "
			+ "striped hurdles or logs, and go around tall props. Mud slows grounded runners.\n"
			+ "Baloo stops at the sniff signs. Close the gap and press "
			+ "Retrieve when the prompt appears. Get the ball back before the gate!\n"
			+ "The Park unlocks after a backyard recovery. A left-lawn pickup sends "
			+ "Baloo through the meadow; a right-lawn pickup takes the paved fork. "
			+ "Follow his side of the hedge, jump the rails and dodge the benches.\n"
			+ "The Woodland Trail opens after a park recovery. Hills redirect the ball: "
			+ "stone lets it roll downhill, while soft ground grips. Jump marked logs "
			+ "and steer around timber stacks and muddy stretches.\n"
			+ "Each course awards Bronze for a recovery, Silver for zero stumbles, "
			+ "and Gold for a clean recovery within its time target. "
			+ "The optional Gold target appears before your throw."
		),
		"instructions_demo_prompt": "THROW. CHASE. GOOD DOG!",
		"instructions_solo_summary":
		(
			"One throw and one chase. Recovery time excludes aiming and pauses. "
			+ "Retries are unlimited; each course saves its fastest recovery and highest medal "
			+ "independently. Any recovery unlocks the next course; medals are optional. "
			+ "Throw again replays the same course; Choose course returns to setup."
		),
		"instructions_player_one_controls":
		(
			"Mouse: move to aim; hold/release left click to throw.\n"
			+ "Keyboard: use the bindings below. Arrow keys also aim/steer.\n"
			+ "Gamepad: right stick aims, RT charges/throws, left stick steers, "
			+ "south/A jumps, west/X retrieves, north/Y retries. Menu pauses.\n"
			+ "Touch: drag the lawn to aim, hold/release Throw, then use the "
			+ "separate steering, Jump and Retrieve buttons with multiple fingers.\n"
			+ "Settings includes rebindable keys, two-press throwing, on-screen "
			+ "controls and the host's reduced-motion and UI-size options."
		),
	}
	game.save_files = [
		{
			"path": "user://baloos_chase.cfg",
			"title": "Course records and medals",
			"description": "Fastest recoveries and highest medals for all three courses.",
		}
	]
	game.achievements = {
		"baloo_first_fetch":
		{
			"title": "Who's Fetching Now?",
			"description": "Retrieve the ball in The Backyard and unlock The Park.",
			"badge": "BALL",
		},
		"baloo_clean_fetch":
		{
			"title": "Pawsitively Smooth",
			"description": "Retrieve the ball without stumbling over an obstacle.",
			"badge": "CLEAN",
		},
		"baloo_park_fetch":
		{
			"title": "A Walk in the Park",
			"description": "Retrieve the ball in The Park and unlock The Woodland Trail.",
			"badge": "PARK",
		},
		"baloo_woodland_fetch":
		{
			"title": "Into the Woods",
			"description": "Retrieve the ball from Baloo on The Woodland Trail.",
			"badge": "TRAIL",
		},
	}
	game.theme = _theme()
	game.credits = [
		{"heading": "Game", "lines": ["DeskCanSaw - Baloo's Chase"]},
		{
			"heading": "Original models and sound",
			"lines":
			[
				"Procedural low-poly courses, characters and synthesized gameplay cues.",
				"Baloo's markings, upright ears and red harness reference the supplied baloo.jpeg.",
			]
		},
	]
	return game


static func _theme() -> GameTheme:
	var theme := GameTheme.new()
	theme.logo_texture_path = "res://games/baloos_chase/assets/icon.svg"
	theme.cover_texture_path = "res://games/baloos_chase/assets/cover.png"
	theme.accent = Color("ffc866")
	theme.light = Color("fff3cf")
	theme.plaque_color = Color("317964")
	theme.background_top = Color("18372f")
	theme.background_bottom = Color("091b19")
	theme.style_share_card = true
	return theme
