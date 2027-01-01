extends Node
## Global state: save data, settings, progression, cosmetics catalogue, bot personas, show planning.

const SAVE_PATH := "user://save.json"
const NAME_LENGTH := 14

const COLORS := {
	"pink": Color("ff6fae"), "hotpink": Color("ff3d8b"), "red": Color("ff4d5e"), "orange": Color("fa7903"),
	"peach": Color("ffb38a"), "yellow": Color("ffd23f"), "lime": Color("a6e22e"), "green": Color("3ccf7a"),
	"mint": Color("8ef0c8"), "teal": Color("22c3b5"), "sky": Color("4cc9f0"), "blue": Color("4f6bff"),
	"navy": Color("3a3f8f"), "purple": Color("8b5cf6"), "lilac": Color("c9a2ff"), "white": Color("f7f7ff"),
	"black": Color("2b2d42"), "brown": Color("a8673f"), "gold": Color("ffc83d"),
	"coral": Color("ff7d66"), "turquoise": Color("2fe0d6"), "ice": Color("bfe9ff"), "plum": Color("8a3b9e"), "forest": Color("1f7f56"), "silver": Color("b4bfd6"),
	"rosegold": Color("eaa48e"), "suit_green": Color("55aa2b"), "team_a": Color("ff7a1a"), "team_b": Color("3d7dff"),
}

# unlock: {} available from the start, {"level": n}, {"wins": n}, {"league": step on the ladder, see League.step},
# {"places": medals won in weekly cups} or {"cups": cups won}
var COLOR_ITEMS := [
	{"id": "orange", "name": "Original"}, {"id": "pink", "name": "Magenta"}, {"id": "sky", "name": "Sky"}, {"id": "yellow", "name": "Lemon"},
	{"id": "green", "name": "Apple"}, {"id": "purple", "name": "Grape"},
	{"id": "white", "name": "Snow"}, {"id": "red", "name": "Cherry", "level": 2}, {"id": "teal", "name": "Lagoon", "level": 2},
	{"id": "lime", "name": "Lime", "level": 3}, {"id": "blue", "name": "Cobalt", "level": 3}, {"id": "peach", "name": "Peach", "level": 4},
	{"id": "lilac", "name": "Lilac", "level": 4}, {"id": "mint", "name": "Mint", "level": 5}, {"id": "hotpink", "name": "Neon Pink", "level": 6},
	{"id": "navy", "name": "Midnight", "level": 7}, {"id": "black", "name": "Carbon", "level": 8}, {"id": "brown", "name": "Espresso", "level": 9},
	{"id": "coral", "name": "Coral", "level": 12}, {"id": "turquoise", "name": "Turquoise", "level": 17}, {"id": "ice", "name": "Ice", "level": 23},
	{"id": "plum", "name": "Plum", "level": 27}, {"id": "forest", "name": "Forest", "level": 33}, {"id": "silver", "name": "Silver", "level": 37},
	{"id": "gold", "name": "Gold", "wins": 1}, {"id": "rosegold", "name": "Rose Gold", "cups": 2},
]
var PATTERNS := [
	{"id": "solid", "name": "Plain"}, {"id": "stripes", "name": "Stripes"}, {"id": "dots", "name": "Polka Dots"},
	{"id": "racing", "name": "Racing Stripes"}, {"id": "panels", "name": "Side Panels"},
	{"id": "chevron", "name": "Chevrons", "level": 7}, {"id": "bolts", "name": "Lightning", "level": 11}, {"id": "hex", "name": "Honeycomb", "level": 18},
	{"id": "zigzag", "name": "Zigzag", "level": 2}, {"id": "checker", "name": "Checkers", "level": 3}, {"id": "belly", "name": "Belly Patch", "level": 3},
	{"id": "stars", "name": "Stars", "level": 4}, {"id": "hearts", "name": "Hearts", "level": 5}, {"id": "split", "name": "Two-Tone", "level": 6},
	{"id": "waves", "name": "Waves", "level": 13}, {"id": "patches", "name": "Patches", "level": 16}, {"id": "candy", "name": "Barber Pole", "level": 21},
	{"id": "confetti", "name": "Confetti", "level": 26}, {"id": "scales", "name": "Scales", "level": 31}, {"id": "marble", "name": "Marble", "level": 36},
	{"id": "sunrise", "name": "Sunrise", "level": 39},
	{"id": "sparkle", "name": "Sparkles", "wins": 2}, {"id": "argyle", "name": "Argyle", "league": 1},
]
var HATS := [
	{"id": "none", "name": "No Hat"}, {"id": "backcap", "name": "Backwards Cap"}, {"id": "sweatband", "name": "Sweatband"},
	{"id": "visor", "name": "Sun Visor", "level": 3}, {"id": "skigoggles", "name": "Ski Goggles", "level": 5}, {"id": "cyclist", "name": "Cycling Helmet", "level": 9},
	{"id": "rally", "name": "Rally Helmet", "level": 14}, {"id": "beanie", "name": "Pom Beanie"}, {"id": "propeller", "name": "Propeller Cap"},
	{"id": "cone", "name": "Road Cone", "level": 2}, {"id": "party", "name": "Party Hat", "level": 2}, {"id": "cat", "name": "Cat Ears", "level": 3},
	{"id": "bunny", "name": "Bunny Ears", "level": 4}, {"id": "tophat", "name": "Top Hat", "level": 5}, {"id": "chef", "name": "Chef Hat", "level": 6},
	{"id": "sprout", "name": "Sprout", "level": 7}, {"id": "antenna", "name": "Antennae", "level": 8}, {"id": "viking", "name": "Horned Helm", "level": 10},
	{"id": "bucket", "name": "Bucket Hat", "level": 11}, {"id": "flowers", "name": "Flower Wreath", "level": 15}, {"id": "pancakes", "name": "Pancake Stack", "level": 19},
	{"id": "snail", "name": "Snail", "level": 22}, {"id": "ufo", "name": "Saucer", "level": 25}, {"id": "sandcastle", "name": "Sandcastle", "level": 29},
	{"id": "cake", "name": "Birthday Cake", "level": 32}, {"id": "wizard", "name": "Wizard Hat", "level": 35}, {"id": "volcano", "name": "Volcano", "level": 38},
	{"id": "halo", "name": "Halo", "wins": 2}, {"id": "crown", "name": "Champion Crown", "wins": 1}, {"id": "trophy", "name": "Trophy Topper", "wins": 5},
	{"id": "laurel", "name": "Laurel Wreath", "league": 5}, {"id": "tiara", "name": "Pearl Tiara", "league": 9}, {"id": "beacon", "name": "Lighthouse", "places": 3},
]
var ACCESSORIES := [
	{"id": "none", "name": "Nothing"}, {"id": "bib", "name": "Start Number"}, {"id": "towel", "name": "Towel"},
	{"id": "whistle", "name": "Whistle", "level": 4}, {"id": "sportshades", "name": "Sport Shades", "level": 6}, {"id": "skis", "name": "Racing Skis", "level": 16},
	{"id": "titlebelt", "name": "Title Belt", "wins": 4}, {"id": "scarf", "name": "Scarf"}, {"id": "bowtie", "name": "Bow Tie"},
	{"id": "glasses", "name": "Round Glasses", "level": 2}, {"id": "mustache", "name": "Mustache", "level": 3},
	{"id": "backpack", "name": "Backpack", "level": 4}, {"id": "shades", "name": "Cool Shades", "level": 5},
	{"id": "headphones", "name": "Headphones", "level": 6}, {"id": "cape", "name": "Hero Cape", "level": 8},
	{"id": "swimring", "name": "Whale Ring", "level": 14}, {"id": "ukulele", "name": "Ukulele", "level": 18}, {"id": "snowboard", "name": "Snowboard", "level": 24},
	{"id": "wings", "name": "Butterfly Wings", "level": 28}, {"id": "jetpack", "name": "Jetpack", "level": 30}, {"id": "balloon", "name": "Balloon", "level": 34},
	{"id": "medal", "name": "Gold Medal", "wins": 3},
	{"id": "sash", "name": "Honour Sash", "league": 3}, {"id": "banner", "name": "Victory Banner", "league": 6}, {"id": "rosette", "name": "Prize Rosette", "places": 1},
]
## Whole-body costumes. A costume covers hats and extras, and only its suit colour can be changed.
var SKINS := [
	{"id": "classic", "name": "Original"}, {"id": "dino", "name": "Dinosaur"}, {"id": "racer", "name": "Racing Driver"},
	{"id": "boxer", "name": "Boxer"}, {"id": "dojo", "name": "Dojo Fighter"}, {"id": "downhill", "name": "Downhill Skier", "level": 6},
	{"id": "fencer", "name": "Fencer", "level": 9}, {"id": "keeper", "name": "Ice Keeper", "level": 13}, {"id": "mask", "name": "Masked Wrestler", "level": 17},
	{"id": "titan", "name": "Titan", "wins": 3}, {"id": "shark", "name": "Shark"},
	{"id": "bumble", "name": "Bumblebee"}, {"id": "toadstool", "name": "Toadstool"}, {"id": "octopus", "name": "Octopus", "level": 2},
	{"id": "axolotl", "name": "Axolotl", "level": 3}, {"id": "cactus", "name": "Potted Cactus", "level": 4},
	{"id": "toucan", "name": "Toucan", "level": 5}, {"id": "popcorn", "name": "Popcorn", "level": 20},
	{"id": "yeti", "name": "Yeti", "level": 40}, {"id": "diver", "name": "Deep-Sea Diver", "wins": 1},
	{"id": "peacock", "name": "Peacock", "cups": 1},
]
## Moves to show off with. Four are at hand during a round, and any one of them can be the way to celebrate.
var EMOTES := [
	{"id": "Wave", "name": "Wave"}, {"id": "Dance", "name": "Boogie"}, {"id": "Victory", "name": "Cheer"}, {"id": "Twirl", "name": "Twirl"},
	{"id": "Giggle", "name": "Giggle"}, {"id": "Drums", "name": "Air Drums", "level": 2}, {"id": "Flex", "name": "Muscles", "level": 3},
	{"id": "Nap", "name": "Power Nap", "level": 4}, {"id": "Backflip", "name": "Backflip", "level": 6}, {"id": "Rocket", "name": "Rocket", "wins": 1},
]

var SUIT_ITEMS: Array = [{"id": "suit_green", "name": "Usual"}] + COLOR_ITEMS

const DEFAULT_LOOK := {"skin": "classic", "suit": "suit_green", "upper": "orange", "lower": "orange", "pattern": "solid", "lower_pattern": "solid", "pattern_color": "white", "hat": "none", "accessory": "none",
	"emote1": "Wave", "emote2": "Dance", "emote3": "Twirl", "emote4": "Giggle", "cheer": "Victory"}

var data := {
	"name": "You",
	"look": DEFAULT_LOOK.duplicate(),
	"progress": {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0, "learned": false},        # learned: was offered the introduction
	"goals": {},                    # see Goals
	"league": {},                   # see League
	"layouts": {},                  # race -> the layouts seen in this turn, see next_layout()
	"fresh": [],                    # unlocked, but not looked at yet
	"wardrobe": 1,                  # 1: knows the sports line, see load_save()
	"settings": {"music": 0.6, "sfx": 0.8, "quality": "auto", "difficulty": "normal", "qualify": "normal",
		"sensitivity": 1.0, "auto_cam": true, "invert_cam": false, "control_size": 1.0, "left_handed": false, "show_fps": false,
		"reduce_motion": false, "large_text": false, "vibration": true, "menu_sfx": 0.8, "keys": {}},
}

## Keyboard actions and their usual keys. Arrow keys always move as well.
const ACTIONS := [["forward", "Forward", KEY_W], ["back", "Back", KEY_S], ["left", "Left", KEY_A], ["right", "Right", KEY_D],
	["jump", "Jump", KEY_SPACE], ["dive", "Dive", KEY_SHIFT], ["grab", "Grab", KEY_E]]

func key_for(action: String) -> int:
	if data.settings.keys.has(action):
		return int(data.settings.keys[action])
	for a in ACTIONS:
		if a[0] == action:
			return a[2]
	return KEY_NONE

## Gives a key to an action. If another action used it, that one takes the old key.
func set_key(action: String, code: int) -> void:
	var old := key_for(action)
	for a in ACTIONS:
		if a[0] != action and key_for(a[0]) == code:
			data.settings.keys[a[0]] = old
	data.settings.keys[action] = code
	write_save()
	settings_changed.emit()

func calm() -> bool:
	return bool(data.settings.reduce_motion)

signal settings_changed

func _ready() -> void:
	load_save()

func load_save() -> void:
	var parsed = _read(SAVE_PATH)
	if parsed == null:
		parsed = _read(SAVE_PATH + ".old")        # closed in the middle of saving: the one before is still there
	if parsed == null:
		return
	for k in ["look", "progress", "settings", "goals", "layouts", "league"]:
		if parsed.has(k) and typeof(parsed[k]) == TYPE_DICTIONARY:
			for kk in parsed[k]:
				var v = parsed[k][kk]
				if not _same_kind(v, data[k].get(kk)):
					continue          # damaged: the usual value stays
				# JSON has no int type: restore whole numbers where the default is an int
				if typeof(v) == TYPE_FLOAT and typeof(data[k].get(kk)) == TYPE_INT:
					v = int(v)
				data[k][kk] = v
	if typeof(parsed.get("look")) != TYPE_DICTIONARY or not parsed.look.has("skin"):
		data.look = DEFAULT_LOOK.duplicate()     # save from before the mascot was playable
	if typeof(parsed.get("fresh")) == TYPE_ARRAY:
		data.fresh = parsed.fresh.map(func(x): return str(x))
	if int(parsed.get("wardrobe", 0)) < 1 and int(data.progress.shows) > 0:      # played before the sports line came: show them what is new
		for it in SKINS + HATS + ACCESSORIES + PATTERNS:
			if (it.id in SPORTS or it.id in SPORTS_LINE) and is_unlocked(it) and not data.fresh.has(it.id):
				data.fresh.append(it.id)
	if typeof(parsed.get("name")) == TYPE_STRING and parsed.name.strip_edges() != "":
		data.name = parsed.name.left(NAME_LENGTH)
	_mend()

static func _same_kind(v, usual) -> bool:
	var numbers := [TYPE_INT, TYPE_FLOAT]
	return usual == null or typeof(v) == typeof(usual) or (typeof(v) in numbers and typeof(usual) in numbers)

## Nothing in a save may point to something that is not there, be it damaged or from a newer version of the game.
func _mend() -> void:
	var p: Dictionary = data.progress
	for k in ["xp", "level", "wins", "shows", "rounds_qualified"]:
		p[k] = clampi(int(p[k]), 1 if k == "level" else 0, 1_000_000)
	p.xp = mini(p.xp, xp_for_level(p.level) - 1)
	var known := {"skin": SKINS, "hat": HATS, "accessory": ACCESSORIES, "pattern": PATTERNS, "lower_pattern": PATTERNS, "emote1": EMOTES, "emote2": EMOTES, "emote3": EMOTES, "emote4": EMOTES, "cheer": EMOTES}
	for k in DEFAULT_LOOK:
		var ok: bool = COLORS.has(data.look[k]) if not known.has(k) else known[k].any(func(it): return it.id == data.look[k])
		if not ok:
			data.look[k] = DEFAULT_LOOK[k]
	for id in data.layouts.keys():
		if typeof(data.layouts[id]) != TYPE_ARRAY or not data.layouts[id].all(func(x): return typeof(x) in [TYPE_INT, TYPE_FLOAT]):
			data.layouts.erase(id)
	for g in data.goals.keys():
		if g in ["day", "week"] and not _same_kind(data.goals[g], 0):
			data.goals.erase(g)
	var s: Dictionary = data.settings
	if not s.quality in ["auto", "low", "medium", "high"]:
		s.quality = "auto"
	for a in s.keys.keys():
		if not _same_kind(s.keys[a], 0):
			s.keys.erase(a)
	data.fresh = data.fresh.filter(func(id): return all_items().any(func(it): return it.id == id))

func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	return json.data

## Writes a new file and then swaps it in, so that there is always a whole one.
func write_save() -> void:
	var f := FileAccess.open(SAVE_PATH + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if f.get_error() != OK and f.get_error() != ERR_FILE_CANT_OPEN:
		return
	if _read(SAVE_PATH) != null:
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".old")
	DirAccess.rename_absolute(SAVE_PATH + ".new", SAVE_PATH)

func setting(key: String):
	return data.settings[key]

func set_setting(key: String, value) -> void:
	data.settings[key] = value
	write_save()
	settings_changed.emit()

func xp_for_level(level: int) -> int:
	return mini(1600, 250 + (level - 1) * 150)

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
	data.progress = {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0, "learned": true}
	data.look = DEFAULT_LOOK.duplicate()
	data.goals = {}
	data.league = {}
	data.layouts = {}
	data.fresh = []
	write_save()

## Everything that can unlock an item, as it is now.
func earned() -> Dictionary:
	var l := League.state()
	return {"level": int(data.progress.level), "wins": int(data.progress.wins), "league": League.step(l.best), "places": l.places, "cups": l.cups}

func is_unlocked(item: Dictionary, with := {}) -> bool:
	if with.is_empty():
		with = earned()
	return UNLOCKS.all(func(k): return not item.has(k) or with.get(k, 0) >= item[k])

const UNLOCKS := ["level", "wins", "league", "places", "cups"]

func unlock_text(item: Dictionary) -> String:
	if item.has("level"):
		return "Lv %d" % item.level
	if item.has("wins"):
		return "%d win%s" % [item.wins, "s" if item.wins > 1 else ""]
	if item.has("league"):
		return League.step_name(item.league).capitalize()
	if item.has("places"):
		return "%d cup medal%s" % [item.places, "s" if item.places > 1 else ""]
	if item.has("cups"):
		return "%d cup%s won" % [item.cups, "s" if item.cups > 1 else ""]
	return ""

func all_items() -> Array:
	return COLOR_ITEMS + PATTERNS + HATS + ACCESSORIES + SKINS + EMOTES

## Everything there is to earn, in the order it comes: by level, then by wins, then in the league and the cups. Each with its `kind`.
func rewards() -> Array:
	var out := []
	for g in [["color", COLOR_ITEMS], ["pattern", PATTERNS], ["hat", HATS], ["extra", ACCESSORIES], ["skin", SKINS], ["emote", EMOTES]]:
		for it in g[1]:
			for i in UNLOCKS.size():
				if it.has(UNLOCKS[i]):
					out.append({"kind": g[0], "item": it, "at": i * 1000 + int(it[UNLOCKS[i]]), "by": UNLOCKS[i]})
	out.sort_custom(func(a, b): return a.at < b.at)
	return out

## The next thing the player gets by levelling up, or {}.
func next_reward() -> Dictionary:
	for r in rewards():
		if r.item.has("level") and not is_unlocked(r.item):
			return r
	return {}

func color(id: String) -> Color:
	return COLORS.get(id, COLORS.pink)

## Look for a computer player: mostly sports gear, now and then something from the fancy-dress box. They leave the original
## orange and the green dinosaur to the player.
const SPORTS := ["racer", "boxer", "dojo", "downhill", "fencer", "keeper", "mask", "titan"]
const SPORTS_LINE := ["racing", "panels", "chevron", "bolts", "hex", "backcap", "sweatband", "visor", "skigoggles", "cyclist", "rally", "bib", "towel", "whistle", "sportshades", "skis", "titlebelt"]
const FANCY := ["dino", "shark", "octopus", "axolotl", "bumble", "toadstool", "toucan", "diver", "cactus", "popcorn", "yeti", "peacock"]
const SPORT_WEAR := {
	"pattern": ["racing", "panels", "chevron", "bolts", "hex", "split", "stripes", "checker"],
	"hat": ["backcap", "sweatband", "visor", "skigoggles", "cyclist", "rally"],
	"accessory": ["bib", "towel", "whistle", "sportshades", "skis", "headphones", "snowboard", "backpack"]}
const FANCY_WEAR := {
	"pattern": ["dots", "zigzag", "stars", "hearts", "belly", "waves", "patches", "candy", "confetti", "scales", "marble", "sunrise"],
	"hat": ["beanie", "beanie", "tophat", "viking", "bucket", "antenna", "cat", "propeller", "cone", "party", "bunny", "chef", "sprout", "flowers", "pancakes", "snail", "ufo", "sandcastle", "cake", "wizard", "volcano"],
	"accessory": ["scarf", "scarf", "shades", "glasses", "cape", "jetpack", "bowtie", "mustache", "swimring", "ukulele", "wings", "balloon"]}

var _deck := []                 # dealt like cards, so that a field never has five of a kind

func random_look() -> Dictionary:
	var cols: Array = COLOR_ITEMS.map(func(c): return c.id).filter(func(c): return c not in ["orange", "gold", "black"])
	var look := DEFAULT_LOOK.duplicate()
	look.upper = cols.pick_random()
	look.lower = look.upper if randf() < 0.7 else cols.pick_random()
	look.pattern_color = "white" if randf() < 0.5 else cols.pick_random()
	if look.pattern_color == look.upper:
		look.pattern_color = "black" if look.upper == "white" else "white"
	look.cheer = ["Victory", "Victory", "Dance", "Twirl", "Flex", "Drums", "Giggle", "Backflip"].pick_random()
	if randf() < 0.62:
		if randf() < 0.85:
			if _deck.is_empty():
				_deck = SPORTS.duplicate()
				_deck.shuffle()
			look.skin = _deck.pop_back()
			if randf() < 0.7:
				look.suit = ["red", "yellow", "lime", "teal", "sky", "blue", "navy", "purple", "hotpink", "coral", "turquoise", "white", "black"].pick_random()
			return look
		look.skin = FANCY.pick_random()
		if look.skin == "dino" or randf() < 0.45:
			look.suit = ["pink", "sky", "yellow", "red", "teal", "blue", "purple", "lilac", "peach", "white"].pick_random()
		return look
	for what: String in SPORT_WEAR:
		if randf() < {"pattern": 0.95, "hat": 0.75, "accessory": 0.55}[what] or (what == "accessory" and look.hat == "none"):          # nobody turns up in nothing
			look[what] = (SPORT_WEAR if randf() < 0.88 else FANCY_WEAR)[what].pick_random()
	return look

const NAME_A := ["Rogue", "Echo", "Wobble", "Sir", "Captain", "Lil", "Big", "Mega", "Sneaky", "Bouncy", "Squishy", "Turbo", "Fuzzy", "Sunny", "Lucky", "Rapid", "Noodle", "Atlas", "Mochi", "Vector", "Zippy", "Dizzy", "Neon", "Static", "Comet", "Doodle", "Blaze", "Nacho", "Pepper", "Cosmic"]
const NAME_B := ["Bolt", "Bop", "Flip", "Drift", "Racer", "Volt", "Dash", "Ace", "Tumble", "Socks", "Storm", "Nugget", "Waffle", "Falcon", "Ranger", "Jumper", "Blitz", "Zoom", "Punch", "Ruckus", "Turbo", "McFly", "Jr", "Sprint", "Taco", "Wobbler", "Rocket"]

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

## Partners are picked among those one would pick: nobody who falls over their own feet all the time.
func make_persona(difficulty := "", partner := false) -> Dictionary:
	if difficulty == "":
		difficulty = data.settings.difficulty
	var r := randf()
	var type := "speedy" if r < 0.22 else ("steady" if r < 0.47 else ("bully" if r < 0.62 else ("chaotic" if r < 0.82 else "clumsy")))
	if partner:
		type = ["speedy", "steady", "steady", "chaotic"].pick_random()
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

# ---------------------------------------------------------------- show director
## Every show is data: how many go through each round, how often each family of rounds is picked,
## which families may open the show, and which finals it can end with. With "crew" the racers play in crews of that
## size, and the targets count crews.
const SHOWS := {
	"classic": {"name": "CLASSIC SHOW", "desc": "A bit of everything.", "color": "yellow",
		"targets": {"generous": [22, 14, 8], "normal": [20, 12, 6], "tight": [16, 9, 4]},
		"weights": {"race": 4, "survival": 2, "logic": 2, "points": 1.5, "chase": 1.5, "team": 2, "glide": 2, "boss": 1.5, "rhythm": 1.5, "bumper": 1.5, "tag": 1.5, "splash": 1.5, "delivery": 1.5}, "open": ["race", "points", "chase", "glide", "bumper", "boss", "delivery"], "finals": ["summit", "wheels", "finalfall", "clockout", "whale", "conch"]},
	"quick": {"name": "QUICK SHOW", "desc": "Short and sharp.", "color": "sky",
		"targets": {"generous": [18, 8], "normal": [16, 6], "tight": [12, 4]},
		"weights": {"race": 4, "survival": 2, "logic": 2, "points": 1.5, "chase": 1.5, "team": 2, "glide": 2, "boss": 1.5, "rhythm": 1.5, "bumper": 1.5, "tag": 1.5, "splash": 1.5, "delivery": 1.5}, "open": ["race", "points", "chase", "team", "glide", "bumper", "splash", "boss", "delivery"], "finals": ["summit", "wheels", "finalfall", "clockout", "whale", "conch"]},
	"raceday": {"name": "RACE DAY", "desc": "Races only, all the way up.", "color": "pink",
		"targets": {"generous": [22, 14, 8], "normal": [20, 12, 6], "tight": [16, 9, 4]},
		"weights": {"race": 1}, "open": ["race"], "finals": ["summit", "wheels"]},
	"mixup": {"name": "MIX-UP", "desc": "No races: bosses, beats, water bombs, flags and crumbling floors.", "color": "green",
		"targets": {"generous": [22, 14, 8], "normal": [20, 12, 6], "tight": [16, 9, 4]},
		"weights": {"survival": 2, "logic": 2, "points": 1.5, "chase": 1.5, "team": 2, "boss": 1.5, "rhythm": 1.5, "bumper": 1.5, "tag": 1.5, "splash": 1.5, "delivery": 1.5}, "open": ["points", "chase", "team", "bumper", "splash", "boss", "delivery"], "finals": ["finalfall", "clockout", "whale", "conch"]},
	"pairs": {"name": "PAIRS SHOW", "desc": "You and a partner against 15 other pairs.", "color": "lilac", "crew": 2,
		"targets": {"generous": [12, 8, 4], "normal": [10, 6, 3], "tight": [8, 4, 2]},
		"weights": {"race": 4, "survival": 2, "logic": 2, "points": 1.5, "chase": 1.5, "team": 2, "glide": 2, "boss": 1.5, "rhythm": 1.5, "bumper": 1.5, "tag": 1.5, "splash": 1.5, "delivery": 1.5}, "open": ["race", "points", "chase", "team", "glide", "bumper", "splash", "boss", "delivery"], "finals": ["summit", "wheels", "finalfall", "clockout", "whale", "conch"]},
	"crews": {"name": "CREW SHOW", "desc": "Four of you, eight crews. One for all!", "color": "orange", "crew": 4,
		"targets": {"generous": [6, 5, 3], "normal": [6, 4, 2], "tight": [5, 3, 2]},
		"weights": {"race": 4, "survival": 2, "logic": 2, "points": 1.5, "chase": 1.5, "team": 2, "glide": 2, "boss": 1.5, "rhythm": 1.5, "bumper": 1.5, "tag": 1.5, "splash": 1.5, "delivery": 1.5}, "open": ["race", "points", "chase", "team", "glide", "bumper", "splash", "boss", "delivery"], "finals": ["summit", "wheels", "finalfall", "clockout", "whale", "conch"]},
}

## How many racers form a crew in this show; 1 where everybody plays alone.
func crew_size(kind: String) -> int:
	return SHOWS.get(kind, {}).get("crew", 1)

func show_targets(kind: String) -> Array:
	var t: Dictionary = SHOWS[kind].targets
	return t.get(data.settings.qualify, t.normal)

## The plan is made before anybody has played. Just before a round starts it is fitted to the racers who are
## really left: every round has to send somebody home, and team rounds need enough people for two sides.
## In crew shows whole crews go home, and two sides need the same number of crews.
func fit_round(plan: Array, idx: int, players: int, size := 1) -> Dictionary:
	var r: Dictionary = plan[idx].duplicate()
	if r.final:
		return r
	var n := players / size
	r.target = clampi(r.target / size, 1, maxi(1, n - maxi(1, n / 5))) * size
	if not fits(r.id, players, size):
		var used: Array = plan.map(func(x): return x.id)
		var others: Array = (Courses.RACES + Courses.SURVIVALS).filter(func(id): return not used.has(id))
		if not others.is_empty():
			r.id = others.pick_random()
	return r

func fits(id: String, players: int, size := 1) -> bool:
	var info := Courses.info(id)
	return players >= info.get("min_players", 2) and (size == 1 or info.type != "team" or (players / size) % 2 == 0)

## The layout a race comes in this time: the first one for whoever has never played it, then all of them in turn in
## an order nobody knows, and never the same one twice running.
func next_layout(id: String) -> int:
	var n: int = Courses.LAYOUTS[id].size() if Courses.LAYOUTS.has(id) else 1
	if n < 2:
		return 0
	var seen: Array = Array(data.layouts.get(id, [])).map(func(x): return int(x))
	var left := range(n).filter(func(x): return not seen.has(x))
	if left.is_empty():
		seen = [seen[-1]]
		left = range(n).filter(func(x): return not seen.has(x))
	var pick: int = 0 if seen.is_empty() else left.pick_random()
	data.layouts[id] = seen + [pick]
	return pick

func plan_show(kind: String) -> Array:
	var show: Dictionary = SHOWS.get(kind, SHOWS.classic)
	var size := crew_size(kind)
	var targets: Array = show_targets(kind if SHOWS.has(kind) else "classic").map(func(x): return x * size)
	var rounds := []
	var used := {}
	var last := ""
	var place := ""
	for i in targets.size():
		var players: int = 32 if i == 0 else targets[i - 1]
		# rounds of each family that still fit: not played yet and enough players for them
		var pools := {}
		for id in Courses.all():
			var info := Courses.info(id)
			var fam: String = info.type
			if used.has(id) or not show.weights.has(fam) or not fits(id, players, size):
				continue
			if i == 0 and not show.open.has(fam):
				continue
			pools.get_or_add(fam, []).append(id)
		if pools.size() > 1:
			pools.erase(last)       # never the same kind of round twice in a row
		var total := 0.0
		for fam in pools:
			total += show.weights[fam]
		var r := randf() * total
		var pick: String = pools.keys()[-1]
		for fam in pools:
			r -= show.weights[fam]
			if r <= 0.0:
				pick = fam
				break
		# the show travels: somewhere else than the round before, if there is a choice
		var away: Array = pools[pick].filter(func(x): return Stage.world_of(Courses.info(x).mood) != place)
		var id: String = (away if not away.is_empty() else pools[pick]).pick_random()
		place = Stage.world_of(Courses.info(id).mood)
		used[id] = true
		last = pick
		rounds.append({"id": id, "target": targets[i], "final": false})
	var ends: Array = show.finals.filter(func(x): return Stage.world_of(Courses.info(x).mood) != place)
	rounds.append({"id": (ends if not ends.is_empty() else show.finals).pick_random(), "target": 1, "final": true})
	return rounds
