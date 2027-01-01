extends Node3D
## Tries to break the rules: photo finishes, falls in the same moment, ties, empty rounds, skipping ahead.
## godot --headless --fixed-fps 60 --path . res://tests/rules_test.tscn

var bad := 0
var rnd: Round

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func make(id: String, n: int, target: int, final := false) -> Array:
	if rnd:
		rnd.release()
		rnd.queue_free()
	var list := []
	for i in n:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		list.append(c)
	rnd = Round.new()
	rnd.setup(id, list, target, final, null, true)
	add_child(rnd)
	rnd.build()
	rnd.watch = list[0]
	rnd.set_physics_process(false)          # the test moves everything by hand
	for c in list:
		c.freeze = true
		c.brain = null
	rnd.phase = "play"
	return list

func at(c: Contestant, p: Vector3) -> void:
	c.global_position = p

func home(c: Contestant, extra := 0.0) -> void:
	at(c, Vector3(0, rnd.course.finish_min_y + 2.0, rnd.course.finish_z - 0.1 - extra))

func ids(list: Array) -> Array:
	return list.map(func(c): return c.cid)

func _ready() -> void:
	add_child(Fx.new())
	await get_tree().physics_frame

	# ---- races
	var l := make("whirly", 8, 3)
	for i in 5:
		home(l[i], i * 0.1)
	rnd._rules(0.016)
	check("photo finish: only the promised places", rnd.qualified.size() == 3, str(rnd.qualified.size()))
	check("photo finish: the furthest are in", ids(rnd.qualified) == [4, 3, 2], str(ids(rnd.qualified)))
	check("round ends when it is full", rnd.phase == "over" and rnd.eliminated.size() == 5)
	check("nobody is both in and out", rnd.contestants.all(func(c): return rnd.qualified.has(c) != rnd.eliminated.has(c)))

	l = make("summit", 6, 1, true)
	for c in l:
		at(c, Vector3(0, 0, -100))
	var pad := Vector3(0, 0, 0)
	for y in range(4, 60):
		for z in range(int(rnd.course.finish_z) - 6, int(rnd.course.finish_z) + 6):
			if pad == Vector3.ZERO and rnd.course.finish_test(Vector3(0, y, z)):
				pad = Vector3(0, y, z)
	at(l[1], pad)
	at(l[2], pad)
	rnd._rules(0.016)
	check("a final has exactly one winner", rnd.qualified.size() == 1 and rnd.eliminated.size() == 5, str(rnd.qualified.size()))

	l = make("whirly", 10, 6)
	for i in 10:
		at(l[i], Vector3(0, 1, -10.0 * i))
	home(l[0])
	rnd._rules(0.016)
	check("a qualified racer blocks nobody", l[0].collision_layer == 0 and l[0].collision_mask & Kit.L_CHAR == 0 and l[0].collision_mask & Kit.L_WORLD != 0)
	rnd.play_time = rnd.course.time_limit + 1.0
	rnd._rules(0.016)
	check("time up, too few home: leaders fill up to half", ids(rnd.qualified) == [0, 9, 8], str(ids(rnd.qualified)))

	l = make("whirly", 10, 6)
	for i in 10:
		at(l[i], Vector3(0, 1, -10.0 * i))
	home(l[0])
	rnd._rules(0.016)
	rnd.finish_early()
	check("skipping ahead fills every place", rnd.qualified.size() == 6 and ids(rnd.qualified) == [0, 9, 8, 7, 6, 5], str(ids(rnd.qualified)))

	l = make("whirly", 4, 2)
	at(l[0], Vector3(0, -30, -170))
	at(l[1], Vector3(0, 1, -40))
	at(l[2], Vector3(0, 1, -30))
	at(l[3], Vector3(0, 1, -20))
	rnd.finish_early()
	check("falling next to the finish is not leading", ids(rnd.qualified) == [1, 2], str(ids(rnd.qualified)))

	l = make("whirly", 4, 2)
	var cp: Dictionary = rnd.course.checkpoints[0]
	var spot: Dictionary = Course.in_region(cp.spawn)
	at(l[0], spot.pos)
	l[0].grounded = false
	at(l[1], spot.pos + Vector3(1.5, 0, 0))
	l[1].grounded = true
	rnd._rules(0.016)
	check("checkpoint needs feet on the ground", l[0].cp == -1 and l[1].cp >= 0, "%d %d" % [l[0].cp, l[1].cp])

	l = make("whirly", 4, 2)
	at(l[0], Vector3(60, rnd.course.finish_min_y + 2, rnd.course.finish_z - 1))
	rnd._rules(0.016)
	check("flying past beside the finish does not count", rnd.qualified.is_empty())

	# ---- survival
	l = make("spinzone", 8, 5)
	for i in 6:
		at(l[i], Vector3(0, rnd.course.kill_y - 1.0 - i * 0.3, 0))
	rnd._rules(0.016)
	check("falling together: lowest out first, places kept", rnd.qualified.size() == 5 and ids(rnd.eliminated) == [5, 4, 3], str(ids(rnd.eliminated)))

	l = make("finalfall", 2, 1, true)
	at(l[0], Vector3(0, rnd.course.kill_y - 0.2, 0))
	at(l[1], Vector3(0, rnd.course.kill_y - 0.6, 0))
	rnd._rules(0.016)
	check("last two fall together: one winner, the higher one", ids(rnd.qualified) == [0], str(ids(rnd.qualified)))

	l = make("finalfall", 3, 1, true)
	at(l[0], Vector3(0, -13, 0))
	at(l[1], Vector3(0, 1.0, 0))
	at(l[2], Vector3(3, 1.1, 0))
	l[2].stats.knocks = 3
	rnd.play_time = rnd.course.duration + 1.0
	rnd._rules(0.016)
	check("final time up: highest floor, then fewest knocks", ids(rnd.qualified) == [1], str(ids(rnd.qualified)))

	# ---- points
	l = make("starfall", 6, 2)
	for i in 4:
		rnd.add_points(l[i], rnd.course.points_goal)
	check("points: goal reached by many, places kept", rnd.qualified.size() == 2, str(rnd.qualified.size()))
	l = make("starfall", 6, 2)
	rnd.play_time = 10.0
	rnd.add_points(l[3], 5)
	rnd.play_time = 20.0
	rnd.add_points(l[1], 5)
	rnd.play_time = 25.0
	rnd.add_points(l[0], 5)
	rnd.play_time = rnd.course.duration + 1.0
	rnd._rules(0.016)
	check("points: a tie goes to whoever got there first", ids(rnd.qualified) == [3, 1], str(ids(rnd.qualified)))
	l = make("conch", 4, 1, true)
	rnd.play_time = 30.0
	rnd.add_points(l[2], 7)
	rnd.add_points(l[1], 7)
	rnd.play_time = rnd.course.duration + 1.0
	rnd._rules(0.016)
	var on: bool = rnd.phase == "play"
	rnd.add_points(l[1], 1)
	rnd._rules(0.016)
	check("points final: level at the end plays on, the next point wins", on and rnd.phase == "over" and ids(rnd.qualified) == [1], "%s %s" % [on, ids(rnd.qualified)])
	l = make("conch", 4, 1, true)
	rnd.play_time = rnd.course.duration + 21.0
	rnd._rules(0.016)
	check("points final: but not for ever", rnd.phase == "over" and rnd.qualified.size() == 1)
	l = make("starfall", 3, 2)
	at(l[0], Vector3(0.9, 0.95, 0))
	at(l[1], Vector3(0.2, 0.95, 0))
	at(l[2], Vector3(30, 5, 30))
	rnd.course._drop_star(false)
	rnd.course.stars[0].pos = Vector3.ZERO
	rnd.course.stars[0].t = 3.0
	rnd.course.next_star = 99.0
	rnd.course.update(0.0, 0.016, rnd)
	check("a star goes to the closest", l[1].score == 1 and l[0].score == 0, "%d %d" % [l[0].score, l[1].score])

	# ---- teams
	l = make("tussle", 9, 3)
	var sizes := [0, 0]
	for c in l:
		sizes[c.team] += 1
	check("teams are even", absi(sizes[0] - sizes[1]) <= 1, str(sizes))
	for c in l:
		at(c, Vector3(0, 30, 0))
	var a: Contestant = l.filter(func(c): return c.team == 0)[0]
	var b: Contestant = l.filter(func(c): return c.team == 1)[0]
	for c in [a, b]:
		at(c, rnd.course.tile_pos(40) + Vector3(0, 0.9, 0))
		c.grounded = true
	for i in 60:
		rnd.course.update(0.0, 0.016, rnd)
	check("two rivals on one tile do not farm points", a.score + b.score <= 2, "%d %d" % [a.score, b.score])
	rnd.course.counts = [10, 30]
	rnd.play_time = rnd.course.duration + 1.0
	rnd._rules(0.016)
	check("the whole winning team goes on, the losers are out", rnd.qualified.size() == sizes[1] and rnd.qualified.all(func(c): return c.team == 1), "%d of %s" % [rnd.qualified.size(), sizes])
	l = make("tussle", 8, 4)
	rnd.course.counts = [20, 20]
	rnd.play_time = rnd.course.duration + 1.0
	rnd._rules(0.016)
	check("a draw plays on", rnd.phase == "play")

	# ---- respawn
	l = make("whirly", 32, 20)
	var close := 0
	for k in 30:
		var s := rnd.respawn_spot(l[0])
		for c in l.slice(1):
			if c.global_position.distance_to(s.pos) < 0.9:
				close += 1
	check("nobody comes back on top of somebody", close == 0, str(close))
	l[1].grab_target = l[0]
	l[0].grabbed_by = l[1]
	l[0].respawn(Vector3(0, 1.2, 0), 0.0)
	check("safe for a moment after coming back", l[0].grabbed_by == null and l[0].hit_immune > 1.0 and l[0].grab_guard > 1.0)

	# ---- show director
	var wrong := 0
	for k in 400:
		var kind: String = G.SHOWS.keys().pick_random()
		var plan := G.plan_show(kind)
		var players := 32
		for i in plan.size():
			var r := G.fit_round(plan, i, players)
			if not r.final and (r.target >= players or r.target < 1 or players < Courses.info(r.id).get("min_players", 2)):
				wrong += 1
			# worst cases: half the places, or everybody survives
			players = [maxi(1, ceili(r.target / 2.0)), r.target, players].pick_random()
	check("400 shows with odd turnouts: every round sends somebody home", wrong == 0, str(wrong))

	print("RULES TEST ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	get_tree().quit(0 if bad == 0 else 1)
