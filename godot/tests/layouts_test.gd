extends Node3D
## 32 computer players try every layout of every round that has some. Races: enough of them have to get home in time, and no single place
## may throw so many into the water that the race turns into waiting. Survival rounds: they must end well before the clock does, and not in a rush at the start.
## Logic, rhythm and tag rounds throw racers out too, so the same holds for them.
## Points, chases, bosses and teams: places are won by reaching the goal, and the game between two teams is close.
##   godot --headless --fixed-fps 60 --path . res://tests/layouts_test.tscn -- [round[:layout] ...] [v]
## With "v" it also prints where they fell, ten metres at a time.
const PLACES := 20
const LATEST := 80.0            # seconds until the last place is taken
const FALLS := 4.0              # falls for each racer on average
const SIZES := [[32, 20], [20, 12], [12, 6]]          # survival rounds: racers and places

const FINALISTS := [10, 6]
const CROWN := [16.0, 110.0]    # a final decides itself between these two moments

var fails := 0

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	var verbose := ids.has("v")
	ids.erase("v")
	if ids.is_empty() or ids.has("pick"):
		await picks()
		ids.erase("pick")
	if ids.is_empty() and fails == 0 and not OS.get_cmdline_user_args().has("pick"):
		ids = Courses.LAYOUTS.keys()
	add_child(Fx.new())
	for id: String in ids:
		for one in ([id] if ":" in id else range(Courses.LAYOUTS[id].size()).map(func(i): return "%s:%d" % [id, i])):
			if Courses.base(one) in Courses.SURVIVALS + Courses.LOGIC + Courses.RHYTHMS + Courses.TAGS:
				for n in SIZES:
					await last(one, n[0], n[1], verbose)
			elif Courses.base(one) in Courses.FINALS:
				for n in FINALISTS:
					await crown(one, n, verbose)
			elif Courses.base(one) in Courses.RACES + Courses.GLIDES:
				await race(one, verbose)
			else:
				for n in SIZES:
					await gather(one, n[0], n[1], verbose)
	print("LAYOUTS ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)

func check(what: String, good: bool, note := "") -> void:
	print("%s %s %s" % ["ok  " if good else "FAIL", what, note])
	fails += 0 if good else 1

## Which layout comes, and whether its name fits on the card before the round.
func picks() -> void:
	var kept: Dictionary = G.data.duplicate(true)
	G.data.layouts = {}
	var fair := true
	var twice := false
	var turns := {}
	for id in Courses.LAYOUTS:
		var got := []
		for i in 12:
			got.append(G.next_layout(id))
			twice = twice or i > 0 and got[i] == got[i - 1]
		fair = fair and got[0] == 0 and range(got.size()).all(func(i): return got[i] < Courses.LAYOUTS[id].size()) and [0, 1, 2].all(func(x): return got.slice(0, 3).has(x) and got.count(x) >= 3)
		turns[str(got)] = true
	check("everybody starts with the first layout and sees all three in the first three turns", fair)
	check("never the same layout twice running, and not the same order for every round", not twice and turns.size() > 1)
	check("every round of the game has three layouts", Courses.all().all(func(x): return Courses.LAYOUTS.has(x) and Courses.LAYOUTS[x].size() == 3))
	G.write_save()
	var before: Dictionary = G.data.layouts.duplicate(true)
	G.data.layouts = {}
	G.load_save()
	check("the game remembers after a restart", G.data.layouts.size() == before.size() and before.keys().all(func(k): return Array(G.data.layouts[k]).map(func(x): return int(x)) == Array(before[k])) and G.next_layout("whirly") != int(before.whirly[-1]))
	G.data = kept
	G.write_save()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.state != "menu":
		await get_tree().process_frame
	var wide := 0.0
	var names := {}
	for id in Courses.LAYOUTS:
		for i in Courses.LAYOUTS[id].size():
			main.start_practice("%s:%d" % [id, i])
			for f in 4:
				await get_tree().process_frame
			var card: Dictionary = main.ui.screens.intro.get_meta("parts")
			var panel: Control = card.panel
			var pill: Control = card.place
			wide = maxf(wide, pill.get_global_rect().end.x - panel.get_global_rect().end.x + 12.0)
			names[pill.get_node("L").text] = true
			main.to_menu()
			await get_tree().process_frame
	check("the 111 names fit on the card", wide <= 0.0 and names.size() == 111, "%d names, %.0f too wide" % [names.size(), wide])
	main.queue_free()
	await get_tree().process_frame

func racers(n: int) -> Array:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 8)
	var l := []
	for i in n:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	return l

## A survival round has to throw out enough racers before the clock runs out, but not all of them at once.
func last(id: String, n: int, places: int, verbose: bool) -> void:
	var l := racers(n)
	var r := Round.new()
	r.setup(id, l, places, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var out := []
	while r.phase != "over" and r.play_time < r.course.duration + 5.0:
		await get_tree().physics_frame
		while out.size() < r.eliminated.size():
			out.append(r.play_time)
	var knocks := 0
	for c in l:
		knocks += c.stats.knocks
	var ok: bool = out.size() == n - places and r.play_time < r.course.duration - 5.0 and r.play_time > 14.0 and out[0] > 2.0
	fails += 0 if ok else 1
	print("%s %-13s %-15s %2d to %2d: first out %5.1f s, half %5.1f s, over %5.1f s of %d, knocks %.1f" % ["ok  " if ok else "FAIL", id, Courses.layout_name(id, r.course.layout), n, places, out[0] if out.size() else -1.0, out[(n - places) / 2] if out.size() > (n - places) / 2 else -1.0, r.play_time, r.course.duration, knocks / float(n)])
	if verbose:
		print("     out at %s" % str(out.map(func(x): return snappedf(x, 0.1))))
	r.queue_free()
	await get_tree().process_frame

## Points and chases: most places have to go to racers who reached the goal, not to whoever leads when the clock runs out. Teams: a close
## game with a clear result.
func gather(id: String, n: int, places: int, verbose: bool) -> void:
	var l := racers(n)
	var r := Round.new()
	r.setup(id, l, places, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var clock: float = r.course.duration
	var team: bool = r.course.mode == "team"
	var home := []
	var lead := []
	while r.phase != "over" and r.play_time < clock + 20.0:
		await get_tree().physics_frame
		while r.phase == "play" and home.size() < r.qualified.size():
			home.append(snappedf(r.play_time, 0.1))
		if team and verbose and r.play_time > 10.0 * (lead.size() + 1):
			lead.append("%d:%d" % r.course.counts)
	var falls := 0
	var knocks := 0
	for c in l:
		falls += c.stats.falls
		knocks += c.stats.knocks
	var ok := false
	var tale := ""
	var points := l.map(func(c): return c.score)
	points.sort()
	points.reverse()
	if team:
		var a: int = r.course.counts[0]
		var b: int = r.course.counts[1]
		ok = a != b and mini(a, b) >= maxi(a, b) * 0.35 and mini(a, b) > 5 and r.play_time > 25.0
		tale = "%d : %d" % [a, b]
	else:
		ok = home.size() >= places * 0.6 and r.play_time > 25.0 and home[0] > 9.0
		tale = "first %.1f s, %d reached the goal" % [home[0] if home.size() else -1.0, home.size()]
	fails += 0 if ok else 1
	print("%s %-10s %-15s %2d to %2d: over %5.1f s of %d, %s, falls %.1f, knocks %.1f, points %s" % ["ok  " if ok else "FAIL", id, Courses.layout_name(id, r.course.layout), n, places, r.play_time, clock, tale, falls / float(n), knocks / float(n), str(points.slice(0, 3) + points.slice(-3))])
	if verbose:
		print("     out at %s" % str(lead if team else home))
	r.queue_free()
	await get_tree().process_frame

## A final needs a winner before the clock decides, and nobody may win while the others are still at the start.
func crown(id: String, n: int, verbose: bool) -> void:
	var l := racers(n)
	var r := Round.new()
	r.setup(id, l, 1, true, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var kind: String = r.course.mode
	var clock: float = r.course.time_limit if kind == "race" else r.course.duration
	var out := []
	var last := {}
	var count := {}
	var where := {}
	while r.phase != "over" and r.play_time < clock + (21.0 if kind == "points" else 5.0):
		await get_tree().physics_frame
		while kind == "survival" and out.size() < r.eliminated.size():
			out.append(snappedf(r.play_time, 0.1))
		for c in l:
			if c.grounded:
				last[c] = c.global_position.z
			if c.stats.falls > count.get(c, 0):
				count[c] = c.stats.falls
				var bin := int(last.get(c, 0.0) / -10.0)
				where[bin] = where.get(bin, 0) + 1
	var falls := 0
	var knocks := 0
	for c in l:
		falls += c.stats.falls
		knocks += c.stats.knocks
	var ok: bool = r.play_time > CROWN[0] and r.play_time < minf(CROWN[1], clock - 5.0) and (kind != "race" or falls / float(n) <= FALLS) and (out.is_empty() or out[0] > 2.0)
	if kind == "points":
		# here the clock may decide, as long as somebody is clearly ahead
		var best := l.map(func(c): return c.score)
		best.sort()
		ok = r.play_time > CROWN[0] and r.qualified.size() == 1 and best[-1] >= r.course.points_goal * 0.6 and best[-1] > best[-2]
	fails += 0 if ok else 1
	var tale := ""
	match kind:
		"race":
			tale = "falls %.1f" % (falls / float(n))
		"survival":
			tale = "first out %.1f s, half %.1f s" % [out[0] if out.size() else -1.0, out[out.size() / 2] if out.size() else -1.0]
		"points":
			var points := l.map(func(c): return c.score)
			points.sort()
			points.reverse()
			tale = "points %s" % str(points.slice(0, 5))
	print("%s %-11s %-15s %2d racers: over %5.1f s of %d, %s, knocks %.1f" % ["ok  " if ok else "FAIL", id, Courses.layout_name(id, r.course.layout), n, r.play_time, clock, tale, knocks / float(n)])
	if verbose:
		if kind == "race":
			var bins := where.keys()
			bins.sort()
			print("     falls at " + ", ".join(bins.map(func(b): return "%d m: %d" % [b * 10, where[b]])) + "; at the end " + str(l.map(func(c): return snappedi(int(-c.global_position.z), 5))))
		elif out.size():
			print("     out at %s" % str(out))
	r.queue_free()
	await get_tree().process_frame

func race(id: String, verbose: bool) -> void:
	var l := racers(32)
	var r := Round.new()
	r.setup(id, l, PLACES, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var last := {}
	var count := {}
	var where := {}
	var first := 0.0
	while r.phase != "over" and r.play_time < LATEST + 10.0:
		await get_tree().physics_frame
		if first == 0.0 and not r.qualified.is_empty():
			first = r.play_time
		for c in l:
			if c.grounded:
				last[c] = c.global_position.z
			if c.stats.falls > count.get(c, 0):
				count[c] = c.stats.falls
				var bin := int(last.get(c, 0.0) / -10.0)
				where[bin] = where.get(bin, 0) + 1
	var falls := 0
	var knocks := 0
	for c in l:
		falls += c.stats.falls
		knocks += c.stats.knocks
	var ok: bool = r.qualified.size() >= PLACES and r.play_time <= LATEST and falls / 32.0 <= FALLS
	if not ok:
		fails += 1
	var bins := where.keys()
	bins.sort()
	print("%s %-13s %-15s home %2d, first %4.1f s, last %4.1f s, falls %.1f, knocks %.1f, %d m" % ["ok  " if ok else "FAIL", id, Courses.layout_name(id, r.course.layout), r.qualified.size(), first, r.play_time, falls / 32.0, knocks / 32.0, -r.course.finish_z])
	if verbose:
		print("     falls at " + ", ".join(bins.map(func(b): return "%d m: %d" % [b * 10, where[b]])))
		var rest := l.filter(func(c): return c.status != "qualified").map(func(c): return snappedi(int(-c.global_position.z), 5))
		rest.sort()
		print("     the others at %s m" % str(rest))
	r.queue_free()
	await get_tree().process_frame
