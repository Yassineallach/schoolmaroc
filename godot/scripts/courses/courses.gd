class_name Courses
## Registry of every round.

const RACES := ["whirly", "teeter", "hammer"]
const SURVIVALS := ["honeycomb", "spinzone"]
const FINALS := ["summit", "finalfall"]

const INFO := {
	"whirly": {"name": "Whirly Way", "type": "race", "desc": "Hop the spinning bars, ride the bouncers and dodge the swinging wrecking balls.", "tip": "Jump just before a bar reaches you."},
	"teeter": {"name": "Teeter Trouble", "type": "race", "desc": "Balance on the seesaws, time your hops and squeeze through the sliding walls.", "tip": "Wait for a platform to line up before you jump."},
	"hammer": {"name": "Hammer Heights", "type": "race", "desc": "Pick a bridge, keep your footing on the rolling logs and dodge the punchers.", "tip": "Run against the spin when you are on a log."},
	"honeycomb": {"name": "Honeycomb Havoc", "type": "survival", "desc": "Every tile you touch crumbles. Keep moving and do not fall to the slime.", "tip": "Walk, do not run: slow feet save tiles."},
	"spinzone": {"name": "Spin Zone", "type": "survival", "desc": "Jump the low bar, stay grounded under the high bar. They keep speeding up!", "tip": "Never jump when the high bar is coming."},
	"summit": {"name": "Summit Scramble", "type": "final", "mode": "race", "desc": "First Wobbler to stand on the golden pad at the top wins the show!", "tip": "Only one can win. Grab rivals near the top!"},
	"finalfall": {"name": "Final Fall", "type": "final", "mode": "survival", "desc": "Three floors, one winner. The floors start crumbling on their own.", "tip": "Drop down on purpose before your floor runs out."},
}

static func all() -> Array:
	return RACES + SURVIVALS + FINALS

static func info(id: String) -> Dictionary:
	return INFO[id]

static func create(id: String) -> Course:
	var script: GDScript = load("res://scripts/courses/%s.gd" % id)
	var c: Course = script.new()
	c.id = id
	return c
