extends RefCounted

# These numeric tiers are persisted in course saves.
enum { NONE, BRONZE, SILVER, GOLD }

# Accumulating fixed steps must not exclude a recovery exactly on the deadline.
const TIME_EPSILON := 0.000001
const NAMES := ["None", "Bronze", "Silver", "Gold"]
const COLORS := [Color("97aca3"), Color("e2a174"), Color("d6e4eb"), Color("ffc866")]


static func for_recovery(seconds: float, stumbles: int, gold_target: float) -> int:
	assert(is_finite(seconds) and seconds > 0.0 and stumbles >= -1)
	assert(is_finite(gold_target) and gold_target > 0.0)
	if stumbles != 0:
		return BRONZE
	return GOLD if seconds <= gold_target + TIME_EPSILON else SILVER


static func label(medal: int) -> String:
	assert(medal >= NONE and medal <= GOLD)
	return NAMES[medal]


static func color(medal: int) -> Color:
	assert(medal >= NONE and medal <= GOLD)
	return COLORS[medal]


static func next_goal(medal: int, gold_target: float) -> String:
	assert(medal >= NONE and medal <= GOLD)
	match medal:
		NONE:
			return "Recover the ball to earn Bronze."
		BRONZE:
			return "Silver goal: zero stumbles. Jump striped obstacles; dodge tall props."
		SILVER:
			return "Gold goal: clean in %.2f s or less. Try a gentler throw." % gold_target
		_:
			return "Gold earned! Try to improve your best time."
