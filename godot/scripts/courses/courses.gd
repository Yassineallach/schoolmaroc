class_name Courses
## Registry of every round.

const RACES := ["whirly", "teeter", "hammer", "gates"]
const SURVIVALS := ["honeycomb", "spinzone"]
const LOGIC := ["memory"]
const POINTS := ["starfall"]
const TEAMS := ["tussle"]
const FINALS := ["summit", "finalfall"]

const INFO := {
	"whirly": {"mood": "day", "name": "Whirly Way", "type": "race", "desc": "Hop the spinning bars, ride the bouncers and dodge the swinging wrecking balls.", "tip": "Jump just before a bar reaches you."},
	"teeter": {"mood": "candy", "name": "Teeter Trouble", "type": "race", "desc": "Balance on the seesaws, time your hops and squeeze through the sliding walls.", "tip": "Wait for a platform to line up before you jump."},
	"hammer": {"mood": "sunset", "name": "Hammer Heights", "type": "race", "desc": "Pick a bridge, keep your footing on the rolling logs and dodge the punchers.", "tip": "Run against the spin when you are on a log."},
	"honeycomb": {"mood": "candy", "name": "Honeycomb Havoc", "type": "survival", "desc": "Every tile you touch crumbles. Keep moving and do not fall into the lagoon.", "tip": "Walk, do not run: slow feet save tiles."},
	"spinzone": {"mood": "night", "name": "Spin Zone", "type": "survival", "desc": "Jump the low bar, stay grounded under the high bar. They keep speeding up!", "tip": "Never jump when the high bar is coming."},
	"gates": {"mood": "day", "name": "Rattle Doors", "type": "race", "desc": "Five walls of doors, but only some of them open. Then cross the windy bridge and climb past the rolling balls.", "tip": "Real doors rattle for a moment. Watch them before you run."},
	"memory": {"mood": "sunset", "name": "Picture Panic", "type": "logic", "desc": "Remember which tile shows which picture. When one is called, find it before the other floors drop.", "tip": "Look out for the red bar: it means keep OFF that picture."},
	"starfall": {"mood": "night", "name": "Starfall Garden", "type": "points", "desc": "Catch falling stars. Rings show where they land. Gold stars on the high decks count three times.", "tip": "The yellow bounce pads throw you up to the top deck."},
	"tussle": {"mood": "day", "name": "Tile Tussle", "type": "team", "min_players": 8, "desc": "Two teams. Every tile you step on takes your team's sign. The team with more tiles qualifies.", "tip": "Ring a bell to flip the whole patch around it."},
	"summit": {"mood": "sunset", "name": "Summit Scramble", "type": "final", "mode": "race", "desc": "First racer to stand on the golden pad at the top wins the show!", "tip": "Only one can win. Grab rivals near the top!"},
	"finalfall": {"mood": "night", "name": "Final Fall", "type": "final", "mode": "survival", "desc": "Three floors, one winner. The floors start crumbling on their own.", "tip": "Drop down on purpose before your floor runs out."},
}

static func all() -> Array:
	return RACES + SURVIVALS + LOGIC + POINTS + TEAMS + FINALS

static func info(id: String) -> Dictionary:
	return INFO[id]

static func create(id: String) -> Course:
	var script: GDScript = load("res://scripts/courses/%s.gd" % id)
	var c: Course = script.new()
	c.id = id
	return c
