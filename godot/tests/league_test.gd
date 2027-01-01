extends Node
## The league and the weekly cup.
##   godot --headless --fixed-fps 60 --path . res://tests/league_test.tscn                rules, screens and a cup from Friday to the podium
##   godot --path . res://tests/league_test.tscn -- podium <out.png> <place> 0.5,2,4      pictures of the podium with the player at a place
##   godot --path . res://tests/league_test.tscn -- round <out.png> <show> 0.5,2,4        pictures of the first round of a cup show, from its card on

var main
var bad := 0

func check(what: String, good: bool, note := "") -> void:
	bad += 0 if good else 1
	print("%s  %s  %s" % ["ok  " if good else "FAIL", what, note])

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(5)
	var kept: Dictionary = G.data.duplicate(true)
	G.data.settings.difficulty = "normal"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.state == "boot":
		await get_tree().process_frame
	await get_tree().process_frame
	main.autoplay = true
	if a.size() > 0:
		await _pictures(a)
	else:
		_things()
		_ladder()
		_plans()
		_counting()
		await _cup()
		await _stars()
	Goals.day_is = -1
	G.data = kept
	G.write_save()
	print("LEAGUE %s" % ("PASS" if bad == 0 else "%d FAIL" % bad))
	get_tree().quit(bad)

## The day `n` days after the Monday of a week.
func _day(week: int, n: int) -> int:
	for d in range(week * 7 - 10, week * 7 + 17):
		if Goals.week_of(d) == week:
			return d + n
	return -1

func _fresh(stars := 0) -> void:
	G.data.league = {"stars": stars, "best": stars}
	League.state()

# ---------------------------------------------------------------- the rules
## Everything the league shows exists: pictures, models, and what the rivals wear.
func _things() -> void:
	var gone := []
	for i in League.TIERS.size():
		if UIKit.portrait("badge_%d" % i) == null:
			gone.append("badge %d" % i)
	for t in League.THEMES:
		for m in 3:
			if UIKit.portrait("cup_%s_%d" % [t.id, m]) == null or Prizes.cup(t.id, m).get_child_count() + (1 if Prizes.cup(t.id, m) is MeshInstance3D else 0) == 0:
				gone.append("cup %s %d" % [t.id, m])
		for id in t.from + t.ends:
			if not id in Courses.all():
				gone.append("round " + id)
	for r in League.RIVALS:
		if UIKit.portrait("rival_" + r.id) == null:
			gone.append("picture of " + r.id)
		var l: Dictionary = League.look(r)
		for k in ["skin", "hat", "accessory", "pattern", "upper", "lower", "pattern_color"]:
			var from: Array = {"skin": G.SKINS, "hat": G.HATS, "accessory": G.ACCESSORIES, "pattern": G.PATTERNS}.get(k, G.COLOR_ITEMS)
			if not from.any(func(x): return x.id == l[k]):
				gone.append("%s wears %s %s" % [r.id, k, l[k]])
	check("every badge, cup, rival and round is there", gone.is_empty(), str(gone))

func _ladder() -> void:
	check("the ladder has ten steps", League.step_name(0) == "BRONZE 1" and League.step_name(3) == "SILVER 1" and League.step_name(8) == "GOLD 3" and League.step_name(9) == "PEARL" and League.step(1000) == 9)
	check("a show in Bronze costs nothing", League.worth(5, 0, 3, false, false) == 0 and League.worth(5, 1, 3, false, false) == 1)
	check("a show in Silver: 3, 2, 1, 0, -1", [League.worth(12, 3, 3, true, true), League.worth(12, 3, 3, true, false), League.worth(12, 2, 3, false, false), League.worth(12, 1, 3, false, false), League.worth(12, 0, 3, false, false)] == [3, 2, 1, 0, -1])
	_fresh(11)
	var m := League.move(3)
	check("over the edge into Silver", m.up and not m.down and m.to == 14 and League.title(m.to) == "SILVER 1", str(m))
	check("rivals left behind are named", m.passed.is_empty() or m.passed.all(func(n): return League.RIVALS.any(func(r): return r.name == n)), str(m.passed))
	m = League.move(-3)
	check("a reached league stays", m.to == 12 and m.delta == -2, str(m))
	_fresh(7)
	m = League.move(3)
	check("passing rivals", m.passed.size() > 0, str(m.passed))
	_fresh(34)
	m = League.move(3)
	check("into Pearl, and further", League.tier(m.to) == 3 and League.on_step(m.to) == 1 and League.move(3).to == 40)
	# damaged saves
	for l in [{"stars": "x"}, {"stars": -4, "cabinet": [1], "cup": 3, "last": 7}, {"cup": {"week": 2, "points": {"you": [1, 2, 3, 4]}}}, {"cabinet": {"shell": [1, "a", 0]}, "last": {"theme": "gone", "place": 1, "seen": false}}]:
		G.data.league = l
		var s := League.state()
		check("a damaged save is repaired", s.stars >= 0 and s.cabinet.size() == League.THEMES.size() and s.cup.points.is_empty() and s.last.is_empty(), str(l.keys()))
	# the rivals climb slowly and stay below their top
	_fresh()
	var t0 := Goals.today()
	var ok := true
	var spread := []
	for d in [0, 7, 30, 90, 400]:
		Goals.day_is = t0 + d
		var now: Array = League.RIVALS.map(func(r): return League.rival_stars(r))
		ok = ok and range(now.size()).all(func(i): return now[i] >= 0 and now[i] <= League.RIVALS[i].top)
		spread.append(now)
	check("the rivals climb", ok and spread[2].reduce(func(a, b): return a + b) > spread[0].reduce(func(a, b): return a + b), str(spread))
	Goals.day_is = -1
	var weak := League.sharpen({"speed": 0.95, "skill": 0.8, "mistake": 0.05}, 0)
	var hard := League.sharpen({"speed": 0.95, "skill": 0.8, "mistake": 0.05}, 40)
	check("tougher company higher up", hard.speed > weak.speed and hard.skill > weak.skill and hard.mistake < weak.mistake)

func _plans() -> void:
	var weeks := 60
	var bad_plan := []
	var kinds := {}
	for w in weeks:
		Goals.day_is = _day(2900 + w, 4)
		var t := League.theme()
		var seen := []
		for s in League.SHOWS:
			var plan := League.plan(s)
			if str(plan) != str(League.plan(s)):
				bad_plan.append("week %d: another plan on the second look" % w)
			if plan.size() != 3 or not plan[2].final or plan[2].target != 1:
				bad_plan.append("week %d: %s" % [w, plan])
			var n := 32
			for i in plan.size():
				var id: String = plan[i].id.get_slice(":", 0)
				var lay := int(plan[i].id.get_slice(":", 1))
				if lay >= Courses.LAYOUTS[id].size() or not id in (t.ends if plan[i].final else t.from) or (not plan[i].final and (id in seen or not G.fits(id, n))):
					bad_plan.append("week %d: %s" % [w, plan[i].id])
				if not plan[i].final:
					seen.append(id)
					kinds[id] = true
				n = plan[i].target
	check("60 weeks of cups: every plan fits its theme and is the same every time", bad_plan.is_empty(), str(bad_plan.slice(0, 5)))
	var all := {}
	for t in League.THEMES:
		for id in t.from:
			all[id] = true
	check("every round of the themes comes up", kinds.size() == all.size(), "%d of %d" % [kinds.size(), all.size()])
	var open := []
	for d in 7:
		Goals.day_is = _day(2900, d)
		open.append(League.open())
	check("open on Friday, Saturday and Sunday", open == [false, false, false, false, true, true, true], str(open))
	Goals.day_is = _day(2900, 1)
	check("on Tuesday it is three days to go", League.days_to_open() == 3, str(League.days_to_open()))
	Goals.day_is = -1

func _counting() -> void:
	_fresh()
	Goals.day_is = _day(2901, 4)
	League.cup()
	var others := {"quill": 1, "tansy": 2, "barnacle": 3, "plum": 4, "ruckus": 5, "fizz": 32, "noodles": 31}
	League.count(6, others)
	check("points for places", League.table().map(func(r): return r.sum) == [20, 16, 14, 12, 10, 9, 1, 1], str(League.table().map(func(r): return "%s %d" % [r.id, r.sum])))
	League.count(1, others)
	var t := League.table()
	check("the sums decide", t[0].id == "quill" and t[2].id == "you" or t[1].id == "you", str(t.map(func(r): return "%s %d" % [r.id, r.sum])))
	League.count(1, {"quill": 20, "tansy": 32, "barnacle": 2, "plum": 3, "ruckus": 4, "fizz": 5, "noodles": 6})
	check("three shows and it is over", League.finished() and League.table()[0].id == "you")
	var end := League.settle()
	check("the cup goes into the cabinet, once", end.place == 1 and League.settle().is_empty() and League.state().cups == 1 and League.best_medal(League.theme().id) == 0, str(end))
	check("the cup brings its rewards", G.is_unlocked(G.SKINS.filter(func(x): return x.id == "peacock")[0]) and G.is_unlocked(G.ACCESSORIES.filter(func(x): return x.id == "rosette")[0]))
	# a cup that was only started ends with the week
	_fresh()
	Goals.day_is = _day(2902, 5)
	League.cup()
	League.count(1, others)
	Goals.day_is = _day(2903, 0)
	check("a new week, a new cup", League.shows_done() == 0 and League.table()[0].sum == 0)
	var last: Dictionary = League.state().last
	check("the old one was finished without the player", last.sum == 20 and last.seen == false and last.theme == League.theme_of(2902).id, str(last))
	# closed right before the podium
	_fresh()
	League.cup()
	for i in 3:
		League.count(1, others)
	G.data.league = JSON.parse_string(JSON.stringify(G.data.league))
	League.shows_done()
	check("closed before the podium: the medal is there after all", League.state().last.place == 1 and League.state().cups == 1 and League.finished())
	var xp: int = G.data.progress.xp + G.data.progress.level * 100000
	main.ui.show_screen("league")
	check("and it is told", main.ui.current == "confirm" and League.state().last.seen and G.data.progress.xp + G.data.progress.level * 100000 > xp and League.state().stars == 3, main.ui.screens.confirm.get_meta("d").text)
	main.ui.show_screen("league")
	check("only once", main.ui.current == "league")
	Goals.day_is = -1

# ---------------------------------------------------------------- playing
## Ends the running round: the player and `on` others go through.
func _end_round(through: bool) -> void:
	var r: Round = main.rnd
	r.phase = "play"
	main._begin_play()
	await get_tree().physics_frame
	var list: Array = r.contestants.filter(func(c): return c != main.player)
	list.shuffle()
	if through:
		list.push_front(main.player)
	else:
		list.push_back(main.player)
	for c in list:
		if r.qualified.size() < r.target:
			r.qualify(c)
		elif c.status == "active":
			r.eliminate(c, true)
	r.phase = "over"
	main._on_round_end()
	await get_tree().process_frame

func _until(state: String, most := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while main.state != state and Time.get_ticks_msec() - t0 < most * 1000.0:
		await get_tree().process_frame
	return main.state == state

func _cup() -> void:
	_fresh()
	Goals.day_is = _day(2904, 1)
	main.ui.show_screen("league")
	main.start_cup()
	check("closed on Tuesday", main.state == "menu" and main.ui.current == "league")
	Goals.day_is = _day(2904, 5)
	for s in League.SHOWS:
		main.start_cup()
		var ids: Array = main.show.all.filter(func(c): return c.rival != "").map(func(c): return c.rival)
		check("show %d: all the rivals are there" % (s + 1), ids.size() == League.RIVALS.size() and main.show.cup_show == s and main.show.all.size() == 32, "%s" % [main.show.plan.map(func(p): return p.id)])
		check("a different show from the last one", main.rnd.course.id == League.plan(s)[0].id.get_slice(":", 0) and main.rnd.course.layout == int(League.plan(s)[0].id.get_slice(":", 1)))
		if s == 1:
			# out in the second round
			await _end_round(true)
			main.results_continue()
			await _end_round(false)
			main.results_continue()
		elif s == 2:
			# walks out of the first round while it is running
			main.rnd.phase = "play"
			main._begin_play()
			await get_tree().physics_frame
			main.quit_show()
		else:
			for i in 3:
				await _end_round(true)
				if i < 2:
					main.results_continue()
			check("the player won: the winner's scene", main.state == "victory", main.state)
			main.to_rewards()
		check("show %d: the table" % (s + 1), main.state == "table" and main.ui.current == "standings", main.state)
		var places: Array = main.show.places.values()
		places.sort()
		check("show %d: everybody has a place of their own" % (s + 1), places == range(1, 33) , str(main.show.places[main.player]))
		check("show %d: counted" % (s + 1), League.shows_done() == s + 1 and G.data.league.cup.points.you[-1] == League.pay(main.show.places[main.player]))
		await get_tree().create_timer(0.3).timeout
		if s == 2:
			for c in main.show.all:                  # as after a round with two sides
				c.model.set_team("team_a")
		main.table_continue()
		if s < 2:
			check("show %d: on to the rewards" % (s + 1), main.state == "rewards" and main.scene == null and main.ui.screens.rewards.get_meta("parts").again.text == "SHOW %d OF 3" % (s + 2), main.ui.screens.rewards.get_meta("parts").again.text)
			check("a cup show brings no stars of its own", League.state().stars == 0)
	check("after the third: the podium", main.state == "podium" and main.ui.current == "podium" and main.scene.kind == "podium", main.state)
	var sc: Interlude = main.scene
	check("eight racers around it", sc.cast.size() == 8)
	check("in their own colours", sc.cast.all(func(a): return a.m.team == null and a.m.badge == null))
	var told := []
	sc.stepped.connect(func(p): told.append(p))
	var in_air := true
	while sc.t < Interlude.CALLS[0] + Interlude.LEAP + Interlude.HAND + 0.4:
		await get_tree().process_frame
	check("called in order: third, second, first", told == [3, 2, 1], str(told))
	var t := League.table()
	for i in 3:
		var a: Dictionary = sc.cast[i]
		check("place %d stands on its step with the cup" % (i + 1), (t[i].id == "you") == a.c.is_player and a.m.position.distance_to(Interlude.TOPS[i] - Vector3(0, MascotModel.FEET, 0)) < 0.05 and a.cup.visible and a.cup.global_position.distance_to(a.m.global_position) < 2.2, a.c.display_name)
	var medal: Dictionary = main.show.medal
	main.to_rewards()
	check("then the rewards", main.state == "rewards" and main.scene == null and main.show.all.all(func(c): return c.model.get_parent() == c), main.state)
	check("the medal counts", League.state().stars == (League.MEDAL_STARS[medal.place - 1] if medal.place <= 3 else 0), "%d. place, %d stars" % [medal.place, League.state().stars])
	main.play_again()
	check("no fourth show", main.state == "menu" and main.ui.current == "league")
	for screen in ["cabinet", "standings", "league"]:
		main.ui.show_screen(screen)
		await get_tree().process_frame
		check("screen " + screen, main.ui.current == screen)
	main.ui.show_screen("cabinet")
	main._back()
	check("back from the cabinet", main.ui.current == "league")
	main._back()
	check("back from the league", main.ui.current == "menu")

func _stars() -> void:
	_fresh(14)
	main.start_show("quick")
	check("some rivals drop in on a usual show", main.show.all.filter(func(c): return c.rival != "").size() == 3)
	await _end_round(false)
	main.results_continue()
	check("out in the first round of Silver: one star", League.state().stars == 13 and main.ui.screens.rewards.get_meta("parts").card.visible, str(League.state().stars))
	main.play_again()
	for i in main.show.plan.size():
		await _end_round(true)
		if i < main.show.plan.size() - 1:
			main.results_continue()
	main.to_rewards()
	check("a win: three stars, step up", League.state().stars == 16 and League.title(16) == "SILVER 2", str(League.state().stars))
	await get_tree().create_timer(3.5).timeout
	check("the card shows it", main.ui.screens.rewards.get_meta("parts").card.get_meta("parts").name.text == "SILVER 2")
	main.to_menu()
	main.start_practice("whirly")
	check("no rivals in practice", main.show.all.all(func(c): return c.rival == ""))
	main.quit_show()
	check("practice changes nothing", League.state().stars == 16)

# ---------------------------------------------------------------- pictures
func _pictures(a: PackedStringArray) -> void:
	_fresh()
	Goals.day_is = _day(2900 + (int(a[4]) if a.size() > 4 else 0), 5)
	var place := int(a[2])
	var others := {}
	if a[0] == "round":
		League.cup()
		for i in place - 1:
			League.count(3, {"quill": 1, "tansy": 2})
		main.start_cup()
		await _shots(a, func() -> float: return main.clock)
		return
	main.start_cup()
	var k := 0
	for r in League.RIVALS:
		k += 1
		others[r.id] = k if k < place else k + 1
	League.count(place, others)
	League.count(place, others)
	League.count(place, others)
	main.show.cup_show = 2
	main.show.tabled = true
	main._finish_places()
	main.state = "table"
	main.rnd.process_mode = Node.PROCESS_MODE_DISABLED
	main.ui.set_hud(false)
	main.table_continue()
	await _shots(a, func() -> float: return main.scene.t)

func _shots(a: PackedStringArray, now: Callable) -> void:
	var times := a[3].split(",")
	var sheet: Image
	var t0: float = now.call()
	for i in times.size():
		RenderingServer.render_loop_enabled = false              # only what is saved gets drawn
		while now.call() - t0 < float(times[i]):
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if times.size() > 1:
			im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		var cols := mini(3, times.size())
		if sheet == null:
			sheet = Image.create(im.get_width() * cols, im.get_height() * ceili(times.size() / float(cols)), false, Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i % cols * im.get_width(), i / cols * im.get_height()))
	sheet.save_png(a[1])
	print("pictures %s, %d draw calls, %d thousand triangles" % [a[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
