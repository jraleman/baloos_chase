extends RefCounted

const AIM_SENSITIVITY := "game/baloo_aim_sensitivity"
const THROW_MODE := "game/baloo_throw_mode"
const TOUCH_MODE := "game/baloo_touch_controls"
const ACTIONS := {
	"left": &"baloo_left",
	"right": &"baloo_right",
	"up": &"baloo_aim_up",
	"down": &"baloo_aim_down",
	"throw": &"baloo_throw",
	"jump": &"baloo_jump",
	"retrieve": &"baloo_retrieve",
	"retry": &"baloo_retry",
}
const DEFAULT_KEYS := {
	"left": KEY_A,
	"right": KEY_D,
	"up": KEY_W,
	"down": KEY_S,
	"throw": KEY_F,
	"jump": KEY_SPACE,
	"retrieve": KEY_E,
	"retry": KEY_R,
}
const TUNABLES: Array[Dictionary] = [
	{
		"key": AIM_SENSITIVITY,
		"default": 1.0,
		"min": 0.4,
		"max": 2.0,
		"step": 0.1,
		"title": "Aim sensitivity",
		"heading": "Baloo's Chase",
		"description": "Mouse, right-stick and touch aiming speed.",
		"format": GameManifest.FORMAT_PERCENT,
	},
	{
		"key": THROW_MODE,
		"type": GameManifest.OPTION_CHOICE,
		"default": 0,
		"title": "Throw control",
		"heading": "Baloo's Chase",
		"description": "Two presses can replace holding the throw button.",
		"choices":
		[
			{"value": 0, "title": "Hold to charge, release to throw"},
			{"value": 1, "title": "Press to charge, press again to throw"},
		],
	},
	{
		"key": TOUCH_MODE,
		"type": GameManifest.OPTION_CHOICE,
		"default": 0,
		"title": "On-screen controls",
		"heading": "Baloo's Chase",
		"description": "Auto shows controls on touchscreens or after a touch.",
		"choices":
		[
			{"value": 0, "title": "Auto"},
			{"value": 1, "title": "Always show"},
			{"value": 2, "title": "Hide"},
		],
	},
]


static func bindings() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var titles := {
		"left": "Steer / aim left",
		"right": "Steer / aim right",
		"up": "Aim higher",
		"down": "Aim lower",
		"throw": "Charge / throw",
		"jump": "Jump",
		"retrieve": "Retrieve the ball",
		"retry": "Retry",
	}
	for action: String in ACTIONS:
		(
			result
			. append(
				{
					"key": "controls/" + String(ACTIONS[action]),
					"action": ACTIONS[action],
					"default": DEFAULT_KEYS[action],
					"title": titles[action],
					"player": 0,
					"heading": "Baloo's Chase",
					"movement": action in ["left", "right"],
				}
			)
		)
	return result
