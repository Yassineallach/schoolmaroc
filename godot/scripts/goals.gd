class_name Goals
extends RefCounted
## Three goals for today and three for the week. They need no connection: the date of the device picks them,
## so everybody has the same goals on the same day. Only shows count, practice does not.

## what: which number of a show counts (see tally in main.gd), n: how many are needed
const DAILY := [
	[["shows", 2, "Play 2 shows"], ["rounds", 4, "Play 4 rounds"], ["emotes", 6, "Show off 6 emotes in rounds"], ["jumps", 80, "Jump 80 times"], ["dives", 15, "Dive 15 times"], ["fives", 3, "Give your partners 3 high fives"]],
	[["through", 4, "Get through 4 rounds"], ["races", 2, "Get through 2 races"], ["others", 2, "Get through 2 rounds that are not races"], ["lagoon", 2, "Get through 2 rounds in the Sunny Lagoon"],
		["fair", 2, "Get through 2 rounds in the Moonlight Funfair"], ["alps", 2, "Get through 2 rounds in the Frosty Peaks"], ["crew", 2, "Get through 2 rounds with a crew"]],
	[["clean", 2, "Get through 2 rounds without a fall"], ["top", 2, "Be one of the first 8 through, twice"], ["finals", 1, "Reach a final"]],
]
const WEEKLY := [
	[["shows", 10, "Play 10 shows"], ["rounds", 25, "Play 25 rounds"], ["through", 18, "Get through 18 rounds"]],
	[["races", 8, "Get through 8 races"], ["others", 10, "Get through 10 rounds that are not races"], ["clean", 10, "Get through 10 rounds without a fall"], ["top", 8, "Be one of the first 8 through, 8 times"], ["crew", 8, "Get through 8 rounds with a crew"]],
	[["finals", 4, "Reach 4 finals"], ["wins", 1, "Win a show"]],
]
const DAILY_XP := [100, 150, 200]
const WEEKLY_XP := [400, 500, 700]
const ALL_XP := 150              # on top when all three of today are done

## For tests: the day to use instead of the date of the device.
static var day_is := -1

static func today() -> int:
	if day_is >= 0:
		return day_is
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 0, "minute": 0, "second": 0}) / 86400)

## Weeks start on Monday.
static func week_of(day: int) -> int:
	return (day + 3) / 7

static func hours_left() -> int:
	return 24 - int(Time.get_time_dict_from_system().hour)

static func days_left() -> int:
	return 7 - (today() + 3) % 7

static func _draw(pool: Array, seed_text: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	return pool.map(func(slot): return {"pick": rng.randi_range(0, slot.size() - 1), "have": 0})

## Puts up new goals when a new day or week has begun.
static func refresh() -> Dictionary:
	var g: Dictionary = G.data.goals
	var day := today()
	if int(g.get("day", -1)) != day or not _fits(g.get("daily"), DAILY):
		g.day = day
		g.daily = _draw(DAILY, "day %d" % day)
	if int(g.get("week", -1)) != week_of(day) or not _fits(g.get("weekly"), WEEKLY):
		g.week = week_of(day)
		g.weekly = _draw(WEEKLY, "week %d" % week_of(day))
	return g

static func _fits(list, pool: Array) -> bool:
	if typeof(list) != TYPE_ARRAY or list.size() != pool.size():
		return false
	for i in pool.size():
		var one = list[i]
		if typeof(one) != TYPE_DICTIONARY or not one.has("pick") or not one.has("have"):
			return false
		one.pick = int(one.pick)
		one.have = int(one.have)
		if one.pick < 0 or one.pick >= pool[i].size():
			return false
	return true

## For the screens: [{ text, have, need, xp, done }]
static func rows(kind: String) -> Array:
	var g := refresh()
	var pool: Array = DAILY if kind == "daily" else WEEKLY
	var pay: Array = DAILY_XP if kind == "daily" else WEEKLY_XP
	var out := []
	for i in pool.size():
		var one: Dictionary = g[kind][i]
		var goal: Array = pool[i][one.pick]
		out.append({"text": goal[2], "have": mini(one.have, goal[1]), "need": goal[1], "xp": pay[i], "done": one.have >= goal[1]})
	return out

static func all_done(kind := "daily") -> bool:
	return rows(kind).all(func(r): return r.done)

## Adds what happened in a show. Returns a line [text, XP] for every goal that was reached with it.
static func count(tally: Dictionary) -> Array:
	var g := refresh()
	var won := []
	var had_all := all_done()
	for kind in ["daily", "weekly"]:
		var pool: Array = DAILY if kind == "daily" else WEEKLY
		var pay: Array = DAILY_XP if kind == "daily" else WEEKLY_XP
		for i in pool.size():
			var one: Dictionary = g[kind][i]
			var goal: Array = pool[i][one.pick]
			if one.have >= goal[1]:
				continue
			one.have = mini(goal[1], one.have + int(tally.get(goal[0], 0)))
			if one.have >= goal[1]:
				won.append([goal[2], pay[i], kind])
	if not had_all and all_done():
		won.append(["All goals of today", ALL_XP, "daily"])
	return won
