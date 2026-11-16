extends RefCounted

const Options = preload("res://games/baloos_chase/options.gd")


static func manifest() -> GameManifest:
	var game := GameManifest.new()
	game.id = "baloos_chase"
	game.title = "Baloo's Chase"
	game.tagline = "He gets the ball. You do the fetching."
	game.gameplay_scene_path = "res://games/baloos_chase/gameplay.tscn"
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
		}
	]
	game.copy = {
		"single_player_description": "Throw, chase, retrieve. A short backyard adventure.",
		"solo_confirm_title": "A very good dog. A very bad fetch partner.",
		"solo_confirm_description":
		(
			"Aim for the open lawn. Baloo fetches the real bouncing ball, then plays "
			+ "keep-away. Run him down before he reaches the garden gate."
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
			+ "striped hurdles, and go around crates. Mud slows grounded runners.\n"
			+ "Baloo stops to sniff at the flower signs. Close the gap and press "
			+ "Retrieve when the prompt appears. Get the ball back before the gate!"
		),
		"instructions_demo_prompt": "THROW. CHASE. GOOD DOG!",
		"instructions_solo_summary":
		(
			"One throw and one chase. Recovery time excludes aiming and pauses. "
			+ "Retries are unlimited; your fastest successful recovery is saved."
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
			"title": "Backyard best time",
			"description": "Fastest successful ball recovery, excluding aiming and pauses.",
		}
	]
	game.achievements = {
		"baloo_first_fetch":
		{
			"title": "Who's Fetching Now?",
			"description": "Retrieve the ball from Baloo.",
			"badge": "BALL",
		},
		"baloo_clean_fetch":
		{
			"title": "Pawsitively Smooth",
			"description": "Retrieve the ball without stumbling over a garden obstacle.",
			"badge": "CLEAN",
		},
	}
	game.theme = _theme()
	game.credits = [
		{"heading": "Game", "lines": ["DeskCanSaw - Baloo's Chase"]},
		{
			"heading": "Original models and sound",
			"lines":
			[
				"Procedural low-poly backyard, characters and synthesized gameplay cues.",
				"Baloo's markings, upright ears and red harness reference the supplied baloo.jpeg.",
			]
		},
	]
	return game


static func _theme() -> GameTheme:
	var theme := GameTheme.new()
	theme.logo_texture_path = "res://games/baloos_chase/assets/icon.svg"
	theme.accent = Color("ffc866")
	theme.light = Color("fff3cf")
	theme.plaque_color = Color("317964")
	theme.background_top = Color("18372f")
	theme.background_bottom = Color("091b19")
	theme.style_share_card = true
	return theme
