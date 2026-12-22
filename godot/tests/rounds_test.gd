extends Node3D
## Rules of the chase, light, puffer, raft, shell, flag and clock rounds, and of the show plans that use them.
## godot --headless --fixed-fps 60 --path . res://tests/rounds_test.tscn

var bad := 0
var rnd: Round
var clock := 0.0

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func make(id: String, n: int, target: int) -> Array:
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
	rnd.setup(id, list, target, false, null, true)
	add_child(rnd)
	rnd.build()
	rnd.watch = list[0]
	rnd.set_physics_process(false)          # the test moves everything by hand
	for c in list:
		c.freeze = true
		c.brain = null
		c.global_position = Vector3(0, 40, 60 + c.cid)
	rnd.phase = "play"
	clock = 0.0
	return list

func run(sec: float, each := Callable()) -> void:
	for i in int(sec * 60.0):
		clock += 1.0 / 60.0
		rnd.play_time += 1.0 / 60.0
		rnd.kit.update(clock, 1.0 / 60.0)
		rnd.course.update(clock, 1.0 / 60.0, rnd)
		if each.is_valid():
			each.call()

func _ready() -> void:
	seed(5)
	add_child(Fx.new())
	await get_tree().physics_frame
	_plans()
	_ducks()
	_lighthouse()
	_puffer()
	_raft()
	_shells()
	_harbour()
	_clock()
	print("ROUNDS TEST ", "PASS" if bad == 0 else "FAILED: %d" % bad)
	get_tree().quit(1 if bad else 0)

func _plans() -> void:
	var gaps := []
	for id in Courses.all():
		var info := Courses.info(id)
		for key in ["name", "type", "desc", "tip", "mood"]:
			if not info.has(key):
				gaps.append(id + "." + key)
	check("every round has a name, a text and a mood", gaps.is_empty() and Courses.all().size() == 18, str(gaps) + " %d rounds" % Courses.all().size())
	var seen := {}
	var twice := 0
	var wrong := 0
	for i in 600:
		var kind: String = G.SHOWS.keys()[i % G.SHOWS.size()]
		var plan := G.plan_show(kind)
		var ids := plan.map(func(r): return r.id)
		for j in ids.size():
			seen[ids[j]] = true
			if ids.count(ids[j]) > 1:
				twice += 1
			if (Courses.info(ids[j]).type == "final") != (j == ids.size() - 1):
				wrong += 1
	check("no show plays a round twice", twice == 0, str(twice))
	check("a show ends with a final and only there", wrong == 0, str(wrong))
	check("every round turns up in some show", seen.size() == Courses.all().size(), str(Courses.all().filter(func(id): return not seen.has(id))))

func _ducks() -> void:
	var l := make("ducks", 6, 3)
	run(0.5)
	var course = rnd.course
	var d: Dictionary = course.ducks[0]
	d.gold = false
	d.p = Vector2(4, 13)
	d.away = 0.0
	l[1].global_position = Vector3(4.9, 0.85, 13)
	l[2].global_position = Vector3(4.4, 0.85, 13)
	run(0.02)
	check("ducks: the closest racer gets it, nobody else", l[2].score == 1 and l[1].score == 0 and d.away > 0.0, "%d %d" % [l[2].score, l[1].score])
	d = course.ducks[1]
	d.gold = true
	d.away = 0.0
	d.p = Vector2(-4, 13)
	l[2].global_position = Vector3(0, 40, 60)
	l[3].global_position = Vector3(-4.3, 0.85, 13)
	l[3].state = "tumble"
	run(0.02)
	var none: int = l[3].score
	l[3].state = "normal"
	d.p = Vector2(-4.3, 13)
	run(0.02)
	check("ducks: not while tumbling, and gold counts three", none == 0 and l[3].score == 3, "%d %d" % [none, l[3].score])
	for c in l:
		c.global_position = Vector3(randf_range(-9, 9), 0.85, randf_range(-9, 9))
		c.state = "tumble"
	var out := [0]
	run(20.0, func() -> void:
		for x in course.ducks:
			if x.away <= 0.0 and (absf(x.p.x) > 17.01 or absf(x.p.y) > 17.01 or course.BUSHES.any(func(b): return x.p.distance_to(Vector2(b[0], b[1])) < b[2] + 0.4)):
				out[0] += 1)
	check("ducks: they stay on the island and out of the bushes", out[0] == 0, str(out[0]))

func _lighthouse() -> void:
	var l := make("lighthouse", 5, 2)
	var course = rnd.course
	l[0].global_position = Vector3(3.6, 0.85, -26)          # in the open
	l[1].global_position = Vector3(0, 0.85, -18)            # behind the middle shell of the first row
	l[2].global_position = Vector3(5, 0.85, 2)              # still on the start
	run(12.0)
	check("lighthouse: the open is dangerous", l[0].stats.knocks >= 1, str(l[0].stats.knocks))
	check("lighthouse: behind a shell is safe", l[1].stats.knocks == 0)
	check("lighthouse: the start is safe", l[2].stats.knocks == 0)
	var late := 0
	for i in 400:
		var t := i * 0.05
		var z := -80.0
		var s: float = course.meets(z, 0.0, t)
		var near := 99.0
		for j in course.COUNT:
			near = minf(near, absf(course.light_z(j, t + s) - z))
		if near > 0.75 and s > 0.0:
			late += 1
	check("lighthouse: bots know when the light comes", late == 0, str(late))

func _puffer() -> void:
	make("puffer", 4, 2)
	var f: Dictionary = rnd.course.fish[0][0]
	run(1.0)
	var idle: float = f.sink
	f.sink = 2.6
	f.state = "up"
	var low := [0.0]
	run(1.0)
	check("puffer: nobody on it, it stays up and fills again", idle == 0.0 and f.sink < 1.4, "%.2f" % f.sink)
	f.state = "dive"
	f.t = 0.0
	run(5.0, func() -> void: low[0] = maxf(low[0], f.sink))
	check("puffer: an empty fish dives and comes back", low[0] > 8.0 and f.state == "up" and f.sink == 0.0, "%.1f %s" % [low[0], f.state])

func _raft() -> void:
	var l := make("raft", 12, 5)
	var course = rnd.course
	for c in l:
		c.global_position = Vector3(8, 0.85, 0)
		c.grounded = true
	run(3.0)
	check("raft: it tips towards the crowd", course.tilt.x > 0.05 and absf(course.tilt.y) < course.tilt.x, str(course.tilt))
	check("raft: the crowd side is the low side", (course.basis() * Vector3(10, 0, 0)).y < -0.3)
	var top := [0.0]
	run(100.0, func() -> void: top[0] = maxf(top[0], course.tilt.length()))
	check("raft: never steeper than you can stand on", top[0] <= course.MAX_TILT + 0.001 and top[0] > 0.2, "%.2f rad" % top[0])

func _shells() -> void:
	var l := make("shells", 20, 5)
	var course = rnd.course
	for c in l:
		c.global_position = Vector3(0, 0.85, 3)
	var broken := [0, 0, 0]
	var calls := [0]
	var before := [""]
	run(110.0, func() -> void:
		var slots := {}
		for s in course.shells:
			slots[s.slot] = true
			# only reachable while it is time to stand on them
			if course.step in ["show", "cover", "swap"] and s.pos.y > -4.0 and s.pos.z > -11.0:
				broken[1] += 1
		if slots.size() != course.SLOTS:
			broken[0] += 1
		if course.step == "drop" and before[0] != "drop":
			calls[0] += 1
		if course.step == "drop" and course.left < 0.5:
			for s in course.shells:
				if s.pearl != (s.pos.y > -1.0):
					broken[2] += 1
		before[0] = course.step)
	check("shells: two shells never share a place", broken[0] == 0)
	check("shells: nobody can ride one through the shuffle", broken[1] == 0, str(broken[1]))
	check("shells: exactly the ones with a pearl stay up", broken[2] == 0 and calls[0] >= 4, "%d waves" % calls[0])
	check("shells: two pearls for many racers", course.shells.filter(func(s): return s.pearl).size() == 2)

func _harbour() -> void:
	var l := make("harbour", 10, 5)
	var course = rnd.course
	for i in 10:
		l[i].team = i % 2
	l[0].global_position = Vector3(1, 2.05, 0)
	l[1].global_position = Vector3(-1, 2.05, 1)
	run(3.0)
	check("harbour: as many on both sides, nothing moves", course.spots[1].hold == 0.0 and course.counts == [0, 0])
	l[2].global_position = Vector3(1, 2.05, 2)
	run(6.0)
	check("harbour: more racers take the flag", course.spots[1].owner == 0 and course.counts[0] > 0 and course.counts[1] == 0, str(course.counts))
	var was: float = course.sum[0]
	run(2.0)
	check("harbour: the middle counts double", absf(course.sum[0] - was - 4.0) < 0.2, "%.2f" % (course.sum[0] - was))
	check("harbour: only those who hold it score", l[0].score > 0 and l[2].score > 0 and l[4].score == 0 and l[1].score == 0)
	l = make("harbour", 10, 5)
	check("harbour: a new round starts from zero", rnd.course.counts == [0, 0] and l.all(func(c): return c.score == 0))

func _clock() -> void:
	make("clockout", 4, 1)
	var course = rnd.course
	var fewest := [24]
	run(28.0, func() -> void: fewest[0] = mini(fewest[0], course._alive_tiles().size()))
	check("clock: there is always floor in the first half minute", fewest[0] >= 8, str(fewest[0]))
	run(130.0)
	var left: int = course.tiles.reduce(func(n, pair): return n + pair.filter(func(t): return not t.last).size(), 0)
	check("clock: it cannot go on for ever", left <= 4, "%d pieces still come back" % left)
