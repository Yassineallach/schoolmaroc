extends Node
## Global state: save data, settings, progression, cosmetics catalogue, bot personas, show planning.

const SAVE_PATH := "user://save.json"

const COLORS := {
	"pink": Color("ff6fae"), "hotpink": Color("ff3d8b"), "red": Color("ff4d5e"), "orange": Color("ff8c42"),
	"peach": Color("ffb38a"), "yellow": Color("ffd23f"), "lime": Color("a6e22e"), "green": Color("3ccf7a"),
	"mint": Color("8ef0c8"), "teal": Color("22c3b5"), "sky": Color("4cc9f0"), "blue": Color("4f6bff"),
	"navy": Color("3a3f8f"), "purple": Color("8b5cf6"), "lilac": Color("c9a2ff"), "white": Color("f7f7ff"),
	"black": Color("2b2d42"), "brown": Color("a8673f"), "gold": Color("ffc83d"),
}

# unlock: {} available from the start, {"level": n} or {"wins": n}
var COLOR_ITEMS := [
	{"id": "pink", "name": "Bubblegum"}, {"id": "sky", "name": "Sky"}, {"id": "yellow", "name": "Lemon"},
	{"id": "green", "name": "Apple"}, {"id": "orange", "name": "Tangerine"}, {"id": "purple", "name": "Grape"},
	{"id": "white", "name": "Marshmallow"}, {"id": "red", "name": "Cherry", "level": 2}, {"id": "teal", "name": "Lagoon", "level": 2},
	{"id": "lime", "name": "Lime", "level": 3}, {"id": "blue", "name": "Cobalt", "level": 3}, {"id": "peach", "name": "Peach", "level": 4},
	{"id": "lilac", "name": "Lilac", "level": 4}, {"id": "mint", "name": "Mint", "level": 5}, {"id": "hotpink", "name": "Neon Pink", "level": 6},
	{"id": "navy", "name": "Midnight", "level": 7}, {"id": "black", "name": "Liquorice", "level": 8}, {"id": "brown", "name": "Cocoa", "level": 9},
	{"id": "gold", "name": "Gold", "wins": 1},
]
var PATTERNS := [
	{"id": "solid", "name": "Plain"}, {"id": "stripes", "name": "Stripes"}, {"id": "dots", "name": "Polka Dots"},
	{"id": "zigzag", "name": "Zigzag", "level": 2}, {"id": "checker", "name": "Checkers", "level": 3}, {"id": "belly", "name": "Belly Patch", "level": 3},
	{"id": "stars", "name": "Stars", "level": 4}, {"id": "hearts", "name": "Hearts", "level": 5}, {"id": "split", "name": "Two-Tone", "level": 6},
	{"id": "sparkle", "name": "Sparkles", "wins": 2},
]
var HATS := [
	{"id": "none", "name": "No Hat"}, {"id": "beanie", "name": "Pom Beanie"}, {"id": "propeller", "name": "Propeller Cap"},
	{"id": "cone", "name": "Road Cone", "level": 2}, {"id": "party", "name": "Party Hat", "level": 2}, {"id": "cat", "name": "Cat Ears", "level": 3},
	{"id": "bunny", "name": "Bunny Ears", "level": 4}, {"id": "tophat", "name": "Top Hat", "level": 5}, {"id": "chef", "name": "Chef Hat", "level": 6},
	{"id": "sprout", "name": "Sprout", "level": 7}, {"id": "antenna", "name": "Antennae", "level": 8}, {"id": "viking", "name": "Horned Helm", "level": 10},
	{"id": "halo", "name": "Halo", "wins": 2}, {"id": "crown", "name": "Champion Crown", "wins": 1},
]
var ACCESSORIES := [
	{"id": "none", "name": "Nothing"}, {"id": "scarf", "name": "Scarf"}, {"id": "bowtie", "name": "Bow Tie"},
	{"id": "glasses", "name": "Round Glasses", "level": 2}, {"id": "mustache", "name": "Mustache", "level": 3},
	{"id": "backpack", "name": "Backpack", "level": 4}, {"id": "shades", "name": "Cool Shades", "level": 5},
	{"id": "headphones", "name": "Headphones", "level": 6}, {"id": "cape", "name": "Hero Cape", "level": 8},
	{"id": "medal", "name": "Gold Medal", "wins": 3},
]
var EYES := [
	{"id": "round", "name": "Bright"}, {"id": "happy", "name": "Happy"}, {"id": "sleepy", "name": "Sleepy", "level": 3},
	{"id": "fierce", "name": "Fierce", "level": 5}, {"id": "star", "name": "Starry", "wins": 1},
]

const DEFAULT_LOOK := {"upper": "pink", "lower": "sky", "pattern": "solid", "lower_pattern": "solid", "pattern_color": "white", "hat": "none", "accessory": "none", "eyes": "round"}

var data := {
	"name": "You",
	"look": DEFAULT_LOOK.duplicate(),
	"progress": {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0},
	"settings": {"music": 0.6, "sfx": 0.8, "quality": "auto", "difficulty": "normal", "qualify": "normal",
		"sensitivity": 1.0, "auto_cam": true, "control_size": 1.0, "left_handed": false, "show_fps": false},
}

signal settings_changed

func _ready() -> void:
	load_save()

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for k in ["look", "progress", "settings"]:
		if parsed.has(k) and typeof(parsed[k]) == TYPE_DICTIONARY:
			for kk in parsed[k]:
				var v = parsed[k][kk]
				# JSON has no int type: restore whole numbers where the default is an int
				if typeof(v) == TYPE_FLOAT and typeof(data[k].get(kk)) == TYPE_INT:
					v = int(v)
				data[k][kk] = v
	if parsed.has("name"):
		data.name = str(parsed.name)
	data.progress.level = int(data.progress.level)
	data.progress.wins = int(data.progress.wins)
	data.progress.xp = int(data.progress.xp)

func write_save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func setting(key: String):
	return data.settings[key]

func set_setting(key: String, value) -> void:
	data.settings[key] = value
	write_save()
	settings_changed.emit()

func xp_for_level(level: int) -> int:
	return 250 + (level - 1) * 150

## Adds XP; returns the number of levels gained.
func add_xp(amount: int) -> int:
	var p: Dictionary = data.progress
	p.xp += amount
	var gained := 0
	while p.xp >= xp_for_level(p.level):
		p.xp -= xp_for_level(p.level)
		p.level += 1
		gained += 1
	write_save()
	return gained

func reset_progress() -> void:
	data.progress = {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0}
	data.look = DEFAULT_LOOK.duplicate()
	write_save()

func is_unlocked(item: Dictionary, level := -1, wins := -1) -> bool:
	if level < 0:
		level = data.progress.level
	if wins < 0:
		wins = data.progress.wins
	if item.has("level") and level < item.level:
		return false
	if item.has("wins") and wins < item.wins:
		return false
	return true

func unlock_text(item: Dictionary) -> String:
	if item.has("level"):
		return "Lv %d" % item.level
	if item.has("wins"):
		return "%d win%s" % [item.wins, "s" if item.wins > 1 else ""]
	return ""

func all_items() -> Array:
	return COLOR_ITEMS + PATTERNS + HATS + ACCESSORIES + EYES

func color(id: String) -> Color:
	return COLORS.get(id, COLORS.pink)

func random_look() -> Dictionary:
	var cols: Array = []
	for c in COLOR_ITEMS:
		if c.id != "gold":
			cols.append(c.id)
	var look := {
		"upper": cols.pick_random(), "lower": cols.pick_random(),
		"pattern": "solid" if randf() < 0.45 else ["stripes", "dots", "zigzag", "checker", "stars", "hearts", "split", "belly"].pick_random(),
		"lower_pattern": "solid" if randf() < 0.6 else ["stripes", "dots", "checker", "zigzag"].pick_random(),
		"pattern_color": cols.pick_random(),
		"hat": "none" if randf() < 0.35 else ["beanie", "propeller", "cone", "party", "cat", "bunny", "tophat", "chef", "sprout", "antenna", "viking"].pick_random(),
		"accessory": "none" if randf() < 0.5 else ["scarf", "bowtie", "glasses", "mustache", "backpack", "shades", "headphones", "cape"].pick_random(),
		"eyes": ["round", "round", "happy", "sleepy", "fierce"].pick_random(),
	}
	if look.pattern_color == look.upper:
		look.pattern_color = "black" if look.upper == "white" else "white"
	return look

const NAME_A := ["Jelly", "Bloop", "Wobble", "Sir", "Captain", "Lil", "Big", "Mega", "Sneaky", "Bouncy", "Squishy", "Turbo", "Fuzzy", "Sunny", "Lucky", "Pudding", "Noodle", "Pickle", "Mochi", "Gummy", "Zippy", "Dizzy", "Tofu", "Sprinkle", "Bubbles", "Doodle", "Muffin", "Nacho", "Pepper", "Cosmic"]
const NAME_B := ["Bean", "Bop", "Flop", "Toes", "Wiggles", "Puff", "Dash", "Bun", "Tumble", "Socks", "Pants", "Nugget", "Waffle", "Sprout", "Biscuit", "Jumper", "Blob", "Zoom", "Pop", "Ruckus", "Splat", "McFly", "Jr", "Boing", "Taco", "Wobbler", "Rocket"]

func random_names(n: int) -> Array:
	var out := {}
	while out.size() < n:
		var a: String = NAME_A.pick_random()
		var b: String = NAME_B.pick_random()
		var r := randf()
		var s := a + b if r < 0.5 else (a + " " + b if r < 0.75 else a + b + str(randi() % 99))
		out[s] = true
	return out.keys()

# ---------------------------------------------------------------- bot personas
const PERSONAS := {
	"speedy": {"speed": [0.97, 1.01], "skill": [0.75, 0.95], "caution": [0.25, 0.55], "aggression": [0.05, 0.2], "mistake": [0.02, 0.07], "wobble": [0.1, 0.3], "dive": 0.6},
	"steady": {"speed": [0.86, 0.93], "skill": [0.82, 0.97], "caution": [0.75, 0.97], "aggression": [0.0, 0.08], "mistake": [0.01, 0.04], "wobble": [0.05, 0.15], "dive": 0.2},
	"bully": {"speed": [0.9, 0.97], "skill": [0.6, 0.85], "caution": [0.2, 0.5], "aggression": [0.55, 0.95], "mistake": [0.04, 0.1], "wobble": [0.15, 0.35], "dive": 0.5},
	"chaotic": {"speed": [0.84, 1.0], "skill": [0.4, 0.8], "caution": [0.0, 0.5], "aggression": [0.15, 0.5], "mistake": [0.08, 0.18], "wobble": [0.45, 0.85], "dive": 0.9},
	"clumsy": {"speed": [0.8, 0.9], "skill": [0.3, 0.6], "caution": [0.4, 0.8], "aggression": [0.0, 0.15], "mistake": [0.12, 0.25], "wobble": [0.3, 0.6], "dive": 0.3},
}
const DIFFICULTY := {"easy": [0.9, -0.2, 1.6], "normal": [0.97, 0.0, 1.0], "hard": [1.02, 0.12, 0.55]}

func make_persona(difficulty := "") -> Dictionary:
	if difficulty == "":
		difficulty = data.settings.difficulty
	var r := randf()
	var type := "speedy" if r < 0.22 else ("steady" if r < 0.47 else ("bully" if r < 0.62 else ("chaotic" if r < 0.82 else "clumsy")))
	var P: Dictionary = PERSONAS[type]
	var D: Array = DIFFICULTY.get(difficulty, DIFFICULTY.normal)
	var rr := func(k): return randf_range(P[k][0], P[k][1])
	return {
		"type": type,
		"speed": minf(1.03, rr.call("speed") * D[0]),
		"skill": clampf(rr.call("skill") + D[1], 0.15, 1.0),
		"caution": rr.call("caution"),
		"aggression": rr.call("aggression"),
		"mistake": rr.call("mistake") * D[2],
		"wobble": rr.call("wobble"),
		"dive": P.dive,
	}

# ---------------------------------------------------------------- show planning
const QUALIFY := {
	"classic": {"generous": [22, 14, 8], "normal": [20, 12, 6], "tight": [16, 9, 4]},
	"quick": {"generous": [18, 8], "normal": [16, 6], "tight": [12, 4]},
}

func plan_show(kind: String) -> Array:
	var targets: Array = QUALIFY.get(kind, QUALIFY.classic).get(data.settings.qualify, QUALIFY.classic.normal)
	var used := {}
	var rounds := []
	for i in targets.size():
		var pool: Array = Courses.RACES if i == 0 else Courses.RACES + Courses.SURVIVALS
		var options := pool.filter(func(c): return not used.has(c))
		if i > 0 and Courses.info(rounds[i - 1].id).type == "survival":
			options = options.filter(func(c): return Courses.info(c).type != "survival")
		if options.is_empty():
			options = pool
		var id: String = options.pick_random()
		used[id] = true
		rounds.append({"id": id, "target": targets[i], "final": false})
	rounds.append({"id": Courses.FINALS.pick_random(), "target": 1, "final": true})
	return rounds
