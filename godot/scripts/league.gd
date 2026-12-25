class_name League
extends RefCounted
## The league and the weekly cup, all on this device.
##   League: a good show brings stars, four stars make a step, three steps a league. A reached league is never lost.
##   Cup: open from Friday to Sunday, three shows with one theme, points for the place in each of them. The player and the
##   seven rivals are in the table; the best three get medals. The week decides on the theme, the rounds and their layouts.

const TIERS := ["BRONZE", "SILVER", "GOLD", "PEARL"]
const COLORS := ["e39a5c", "b9c6de", "ffc83d", "ff9fd0"]
const STARS := 4                  # stars in a step
const STEPS := 3                  # steps in a league
const TIER := STARS * STEPS       # stars in a league
const PEARL := TIER * 3           # from here on the stars are only counted

## How much better the computer players get with every league: speed, skill, mistakes.
const EDGE := [[0.0, 0.0, 1.0], [0.01, 0.04, 0.9], [0.02, 0.08, 0.8], [0.03, 0.12, 0.7]]

## They are there every week and climb the same ladder: `from` stars at the start, `pace` stars a day, never above `top`.
const RIVALS := [
	{"id": "quill", "name": "Quill", "line": "Has won it all before, and will tell you so.", "from": 9, "pace": 0.9, "top": 47,
		"look": {"skin": "peacock", "suit": "teal", "cheer": "Twirl"},
		"persona": {"type": "speedy", "speed": 0.99, "skill": 0.93, "caution": 0.6, "aggression": 0.1, "mistake": 0.02, "wobble": 0.12, "dive": 0.6}},
	{"id": "tansy", "name": "Turbo Tansy", "line": "Never looks back. Never looks ahead either.", "from": 6, "pace": 0.8, "top": 42,
		"look": {"upper": "yellow", "lower": "hotpink", "pattern": "stripes", "pattern_color": "white", "hat": "propeller", "accessory": "scarf", "cheer": "Backflip"},
		"persona": {"type": "speedy", "speed": 1.01, "skill": 0.80, "caution": 0.25, "aggression": 0.1, "mistake": 0.05, "wobble": 0.25, "dive": 0.8}},
	{"id": "barnacle", "name": "Old Barnacle", "line": "Slow? Maybe. But always there.", "from": 7, "pace": 0.6, "top": 38,
		"look": {"skin": "diver", "cheer": "Flex"},
		"persona": {"type": "steady", "speed": 0.92, "skill": 0.96, "caution": 0.95, "aggression": 0.0, "mistake": 0.01, "wobble": 0.05, "dive": 0.2}},
	{"id": "plum", "name": "Countess Plum", "line": "Never in a hurry, never late.", "from": 4, "pace": 0.55, "top": 34,
		"look": {"upper": "plum", "lower": "plum", "pattern": "argyle", "pattern_color": "lilac", "hat": "tophat", "accessory": "sash", "cheer": "Wave"},
		"persona": {"type": "steady", "speed": 0.93, "skill": 0.92, "caution": 0.85, "aggression": 0.05, "mistake": 0.02, "wobble": 0.08, "dive": 0.3}},
	{"id": "ruckus", "name": "Ruckus", "line": "Better stand somewhere else.", "from": 5, "pace": 0.5, "top": 30,
		"look": {"skin": "shark", "suit": "red", "cheer": "Drums"},
		"persona": {"type": "bully", "speed": 0.97, "skill": 0.78, "caution": 0.3, "aggression": 0.9, "mistake": 0.06, "wobble": 0.2, "dive": 0.6}},
	{"id": "fizz", "name": "Professor Fizz", "line": "Has a plan for everything, except the plan going wrong.", "from": 3, "pace": 0.45, "top": 26,
		"look": {"upper": "ice", "lower": "navy", "pattern": "sparkle", "pattern_color": "white", "hat": "wizard", "accessory": "glasses", "cheer": "Giggle"},
		"persona": {"type": "chaotic", "speed": 0.91, "skill": 0.88, "caution": 0.7, "aggression": 0.05, "mistake": 0.05, "wobble": 0.3, "dive": 0.4}},
	{"id": "noodles", "name": "Noodles Jr", "line": "Here for the snacks.", "from": 1, "pace": 0.35, "top": 21,
		"look": {"upper": "turquoise", "lower": "coral", "pattern": "confetti", "pattern_color": "white", "hat": "pancakes", "accessory": "swimring", "cheer": "Dance"},
		"persona": {"type": "chaotic", "speed": 0.90, "skill": 0.70, "caution": 0.3, "aggression": 0.2, "mistake": 0.1, "wobble": 0.6, "dive": 0.9}},
]

## One theme a week, in turn. `from`: the rounds it draws from, no round comes twice in a cup. `ends`: its finals.
const THEMES := [
	{"id": "shell", "name": "SEASHELL CUP", "desc": "Three shows in the Sunny Lagoon.", "color": "5fd8e8",
		"from": ["lighthouse", "puffer", "cannons", "tide", "raft", "shells", "harbour", "pumps", "crab", "clam"], "ends": ["whale", "conch"]},
	{"id": "flipper", "name": "FLYING FLIPPER CUP", "desc": "Races, and nothing but races.", "color": "ff9f5a",
		"from": ["whirly", "teeter", "hammer", "gates", "lighthouse", "puffer", "cannons", "flume", "tide", "glide"], "ends": ["summit", "wheels"]},
	{"id": "lantern", "name": "LANTERN CUP", "desc": "Three shows at the Moonlight Funfair.", "color": "c79bff",
		"from": ["whirly", "gates", "honeycomb", "spinzone", "memory", "starfall", "ducks", "drums", "pinata", "merry", "bumper", "splash"], "ends": ["clockout", "wheels"]},
	{"id": "anchor", "name": "ANCHOR CUP", "desc": "Hold on tight: the last ones standing go on.", "color": "7fb0ff",
		"from": ["honeycomb", "spinzone", "raft", "sunbeam", "memory", "shells", "drums", "merry", "clam"], "ends": ["finalfall", "clockout", "whale"]},
	{"id": "flake", "name": "SNOWFLAKE CUP", "desc": "Three shows up in the Frosty Peaks.", "color": "b9dcff",
		"from": ["teeter", "hammer", "flume", "tussle", "glide", "hothead", "marmots", "sunbeam", "parcels"], "ends": ["summit", "finalfall"]},
	{"id": "treasure", "name": "TREASURE CUP", "desc": "Whoever collects the most gets the furthest.", "color": "ffd23f",
		"from": ["starfall", "pinata", "ducks", "marmots", "splash", "parcels", "crab", "hothead", "bumper"], "ends": ["conch"]},
]
const SHOWS := 3
const OPEN_DAYS := 3              # Friday, Saturday, Sunday

## Points for the place among all racers of a cup show.
const PAY := [20, 16, 14, 12, 10, 9, 8, 7]
const MEDALS := ["gold", "silver", "bronze"]
const MEDAL_XP := [700, 450, 300]
const MEDAL_STARS := [3, 2, 1]

# ------------------------------------------------------------------ what is saved
## The saved numbers; whatever is missing or damaged starts afresh.
static func state() -> Dictionary:
	var l: Dictionary = G.data.league
	for k in ["stars", "best", "cups", "places"]:
		l[k] = maxi(0, int(l[k])) if typeof(l.get(k)) in [TYPE_INT, TYPE_FLOAT] else 0
	l.best = maxi(l.best, l.stars)
	if not typeof(l.get("since")) in [TYPE_INT, TYPE_FLOAT] or int(l.since) > Goals.today():
		l.since = Goals.today()
	l.since = int(l.since)
	if typeof(l.get("cabinet")) != TYPE_DICTIONARY:
		l.cabinet = {}
	for t in THEMES:
		var row = l.cabinet.get(t.id)
		if typeof(row) != TYPE_ARRAY or row.size() != 3 or not row.all(func(x): return typeof(x) in [TYPE_INT, TYPE_FLOAT]):
			l.cabinet[t.id] = [0, 0, 0]
		else:
			l.cabinet[t.id] = row.map(func(x): return maxi(0, int(x)))
	if typeof(l.get("last")) != TYPE_DICTIONARY or not ["theme", "place", "seen"].all(func(k): return l.last.has(k)) or theme_by(str(l.last.theme)).is_empty():
		l.last = {}
	if not _cup_fits(l.get("cup")):
		l.cup = {"week": -1, "points": {}}
	return l

static func _cup_fits(cup) -> bool:
	if typeof(cup) != TYPE_DICTIONARY or not cup.has("week") or not typeof(cup.week) in [TYPE_INT, TYPE_FLOAT] or typeof(cup.get("points")) != TYPE_DICTIONARY:
		return false
	cup.week = int(cup.week)
	if cup.points.is_empty():
		return true
	var n := -1
	for id in ids():
		var row = cup.points.get(id)
		if typeof(row) != TYPE_ARRAY or row.size() > SHOWS or not row.all(func(x): return typeof(x) in [TYPE_INT, TYPE_FLOAT]):
			return false
		if n < 0:
			n = row.size()
		if row.size() != n:
			return false
		cup.points[id] = row.map(func(x): return int(x))
	return true

# ------------------------------------------------------------------ the ladder
static func tier(stars: int) -> int:
	return mini(3, stars / TIER)

## Number of the step from the bottom: 0 is Bronze 1, 9 is Pearl.
static func step(stars: int) -> int:
	return mini(TIERS.size() * STEPS - STEPS, stars / STARS)

static func step_name(s: int) -> String:
	return "PEARL" if s >= STEPS * 3 else "%s %d" % [TIERS[s / STEPS], s % STEPS + 1]

static func title(stars: int) -> String:
	return step_name(step(stars))

static func color(stars: int) -> Color:
	return Color(COLORS[tier(stars)])

## Stars on the step now; in Pearl all that were collected there.
static func on_step(stars: int) -> int:
	return stars - PEARL if stars >= PEARL else stars % STARS

## What a show is worth. through: rounds the player got through, of: rounds before the final.
static func worth(stars: int, through: int, of: int, final: bool, won: bool) -> int:
	if won:
		return 3
	if final:
		return 2
	if through * 2 >= of:
		return 1
	if tier(stars) == 0:
		return 1 if through > 0 else 0
	return 0 if through > 0 else -1

## Moves the player on the ladder. Returns { "from", "to", "delta", "up", "down", "passed": names of rivals left behind }.
static func move(delta: int) -> Dictionary:
	var l := state()
	var from: int = l.stars
	var to := maxi(tier(from) * TIER, from + delta)
	l.stars = to
	l.best = maxi(l.best, to)
	var passed: Array = RIVALS.filter(func(r): var s := rival_stars(r); return s >= from and s < to).map(func(r): return r.name)
	return {"from": from, "to": to, "delta": to - from, "up": step(to) > step(from), "down": step(to) < step(from), "passed": passed}

## Where a rival stands today.
static func rival_stars(r: Dictionary) -> int:
	var days := maxi(0, Goals.today() - state_since())
	return mini(r.top, r.from + int(days * r.pace + 0.8 * sin(days * 1.7 + r.from)) if days > 0 else r.from)

static func state_since() -> int:
	var s = G.data.league.get("since")
	return int(s) if typeof(s) in [TYPE_INT, TYPE_FLOAT] else Goals.today()

static func rival(id: String) -> Dictionary:
	for r in RIVALS:
		if r.id == id:
			return r
	return {}

## Makes a computer player as good as the league asks for.
static func sharpen(p: Dictionary, stars: int) -> Dictionary:
	var e: Array = EDGE[tier(stars)]
	p.speed = minf(1.03, p.speed + e[0])
	p.skill = minf(1.0, p.skill + e[1])
	p.mistake *= e[2]
	return p

static func persona(r: Dictionary) -> Dictionary:
	var p: Dictionary = r.persona.duplicate()
	var d: Array = G.DIFFICULTY.get(G.data.settings.difficulty, G.DIFFICULTY.normal)
	p.speed = minf(1.03, p.speed * d[0])
	p.skill = clampf(p.skill + d[1], 0.15, 1.0)
	p.mistake *= d[2]
	return p

static func look(r: Dictionary) -> Dictionary:
	return G.DEFAULT_LOOK.merged(r.look, true)

# ------------------------------------------------------------------ the cup
## Everybody in the table: the player first, then the rivals.
static func ids() -> Array:
	return ["you"] + RIVALS.map(func(r): return r.id)

static func name_of(id: String) -> String:
	return G.data.name if id == "you" else rival(id).get("name", "?")

static func theme_by(id: String) -> Dictionary:
	for t in THEMES:
		if t.id == id:
			return t
	return {}

static func theme_of(week: int) -> Dictionary:
	return THEMES[posmod(week, THEMES.size())]

static func theme() -> Dictionary:
	return theme_of(Goals.week_of(Goals.today()))

static func open() -> bool:
	return Goals.days_left() <= OPEN_DAYS

static func days_to_open() -> int:
	return maxi(0, Goals.days_left() - OPEN_DAYS)

## The cup of this week. One from an earlier week that was started is finished without the player first, see last().
static func cup() -> Dictionary:
	var l := state()
	var week := Goals.week_of(Goals.today())
	settle()                                                  # the game was closed before the podium
	if l.cup.week != week:
		var n := _done()
		if n > 0 and n < SHOWS:
			for i in range(n, SHOWS):
				count(32, _drawn(32), true)
			settle()
		l.cup = {"week": week, "points": {}}
	return l.cup

static func _done() -> int:
	var c: Dictionary = G.data.league.cup
	return c.points.you.size() if c.points.has("you") else 0

## Shows of this week's cup the player has finished.
static func shows_done() -> int:
	cup()
	return _done()

## Rounds of one show of this week's cup: [{ id with layout, target, final }].
static func plan(show_no: int) -> Array:
	var week := Goals.week_of(Goals.today())
	var t := theme_of(week)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cup %d" % week)
	var ends := _shuffled(t.ends, rng)
	var targets: Array = G.show_targets("quick")
	var need: int = SHOWS * targets.size()
	# an order for the whole cup in which neighbours differ in kind and, where they can, in place
	var pool := _shuffled(t.from, rng)
	var order: Array = []
	while order.size() < need:
		var i := order.size() % targets.size()
		var players: int = 32 if i == 0 else targets[i - 1]
		var ok := pool.filter(func(id): return G.fits(id, players))
		var last: Dictionary = Courses.info(order[-1]) if i > 0 else {}
		var best := ok.filter(func(id): return i == 0 or Courses.info(id).type != last.type)
		if best.is_empty():
			best = ok
		var away := best.filter(func(id): return i == 0 or Courses.info(id).mood != last.mood)
		var id: String = (away if not away.is_empty() else best)[0]
		order.append(id)
		pool.erase(id)
	var laid := {}
	var lay := func(id: String) -> String:
		laid[id] = laid.get(id, rng.randi() % 3) + 1
		return "%s:%d" % [id, laid[id] % Courses.LAYOUTS[id].size()]
	var all := []
	for s in SHOWS:
		var out := []
		for i in targets.size():
			out.append({"id": lay.call(order[s * targets.size() + i]), "target": targets[i], "final": false})
		out.append({"id": lay.call(ends[s % ends.size()]), "target": 1, "final": true})
		all.append(out)
	return all[clampi(show_no, 0, SHOWS - 1)]

static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var a := list.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var x = a[i]
		a[i] = a[k]
		a[k] = x
	return a

static func pay(place: int) -> int:
	if place >= 1 and place <= PAY.size():
		return PAY[place - 1]
	return 5 if place <= 12 else (4 if place <= 16 else (2 if place <= 24 else 1))

## Places of the rivals in a show that nobody saw: the better one is, the more likely it is far ahead.
static func _drawn(field: int) -> Dictionary:
	var out := {}
	var luck := {}
	for r in RIVALS:
		luck[r.id] = strength(persona(r)) + randf_range(-0.35, 0.35)
	var all: Array = luck.values()
	for i in field - RIVALS.size():
		all.append(randf_range(0.45, 0.95) + randf_range(-0.35, 0.35))
	all.sort()
	all.reverse()
	for id in luck:
		out[id] = all.find(luck[id]) + 1
	return out

static func strength(p: Dictionary) -> float:
	return p.skill * 0.55 + (p.speed - 0.8) * 2.0 - p.mistake

## Enters one show. places: rival -> place. Without the player a show brings them nothing.
static func count(my_place: int, places: Dictionary, absent := false) -> void:
	var c: Dictionary = G.data.league.cup
	if c.points.is_empty():
		for id in ids():
			c.points[id] = []
	for id in ids():
		var at: int = my_place if id == "you" else places.get(id, 32)
		c.points[id].append(0 if id == "you" and absent else pay(at))

## Best first: [{ id, name, points: [per show], sum, place }]. The same sum: whoever did better in the latest show.
static func table() -> Array:
	var c: Dictionary = G.data.league.cup
	var out := []
	for id in ids():
		var row: Array = c.points.get(id, [])
		out.append({"id": id, "name": name_of(id), "points": row, "sum": row.reduce(func(a, x): return a + x, 0)})
	out.sort_custom(func(a, b):
		if a.sum != b.sum:
			return a.sum > b.sum
		for i in range(a.points.size() - 1, -1, -1):
			if a.points[i] != b.points[i]:
				return a.points[i] > b.points[i]
		return a.id == "you" and b.id != "you")
	for i in out.size():
		out[i].place = i + 1
	return out

static func finished() -> bool:
	return _done() >= SHOWS

## The cup is over: the medal goes into the cabinet. Returns { theme, place, sum }, only once for each cup.
static func settle() -> Dictionary:
	var l: Dictionary = G.data.league
	if not finished() or l.cup.get("paid", false):
		return {}
	l.cup.paid = true
	var me: Dictionary = table().filter(func(r): return r.id == "you")[0]
	var t := theme_of(l.cup.week)
	l.last = {"theme": t.id, "place": me.place, "sum": me.sum, "seen": false}
	if me.place <= 3:
		l.cabinet[t.id][me.place - 1] += 1
		l.places += 1
		if me.place == 1:
			l.cups += 1
	return l.last

## The best medal for a theme: 0 gold, 1 silver, 2 bronze, -1 none.
static func best_medal(id: String) -> int:
	var row: Array = state().cabinet[id]
	for i in 3:
		if row[i] > 0:
			return i
	return -1
