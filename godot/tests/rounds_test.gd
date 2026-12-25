extends Node3D
## Rules of the newer rounds, and of the show plans that use them.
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
	_glide()
	_crab()
	_drums()
	_bumper()
	_clam()
	_splash()
	_cannons()
	_flume()
	_tide()
	_sunbeam()
	_parcels()
	_pumps()
	_whale()
	_conch()
	_wheels()
	_merry()
	_pinata()
	_marmots()
	_hothead()
	_other_whales()
	_other_clocks()
	_other_falls()
	_two_hills()
	_other_teams()
	_other_skies()
	_other_pinatas()
	_other_ducks()
	_other_marmots()
	print("ROUNDS TEST ", "PASS" if bad == 0 else "FAILED: %d" % bad)
	get_tree().quit(1 if bad else 0)

func _plans() -> void:
	var gaps := []
	for id in Courses.all():
		var info := Courses.info(id)
		for key in ["name", "type", "desc", "tip", "mood"]:
			if not info.has(key):
				gaps.append(id + "." + key)
	check("every round has a name, a text and a mood", gaps.is_empty() and Courses.all().size() == 37, str(gaps) + " %d rounds" % Courses.all().size())
	var broken := Courses.all().filter(func(id):
		var course = Courses.create(id)
		return course == null or course.id != id or not course.sights().all(func(shot): return shot.size() == 4))
	check("every round loads", broken.is_empty(), str(broken))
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

func _glide() -> void:
	var l := make("glide", 4, 2)
	var c = rnd.course
	check("glide: air rises in the columns and nowhere else", c.lift_at(Vector3(0, 10, -89)) > 5.0 and c.lift_at(Vector3(0, 10, -70)) == 0.0 and c.lift_at(Vector3(0, 28, -89)) == 0.0)
	# every flight must be possible for somebody who jumps and simply floats, without hoops or trampolines
	var fall: float = (absf(Contestant.GLIDE_SINK) + 0.5) / (Contestant.GLIDE_SPEED * 0.93)
	var worst := INF
	for f in [[-9.0, 26.0, -26.8, 20.6], [-35.2, 20.0, -61.0, c.DECK1], [-89.0, 23.0, -117.0, 12.0], [-127.0, 12.0, -159.0, c.DECK2], [-190.0, 19.0, -247.0, c.LAST]]:
		worst = minf(worst, f[1] + (1.7 if f[1] != 23.0 and f[1] != 19.0 else 0.0) - (f[0] - f[2]) * fall - f[3])
	check("glide: every landing can be reached by floating", worst > 0.5, "%.1f m to spare" % worst)
	var hoop: Vector3 = c.hoops[0].p
	l[1].global_position = hoop + Vector3(0.5, 0, 0)
	l[1].grounded = false
	run(0.02)
	check("glide: a hoop gives speed", c.hoops[0].pulse > 0.0 and l[1].linear_velocity.z < -15.0)
	l[2].global_position = c.cloud_at(0, clock)
	l[2].grounded = false
	run(0.02)
	check("glide: a rain cloud shuts the umbrella for a moment", l[2].soaked > 0.5)

func _crab() -> void:
	var l := make("crab", 8, 4)
	var c = rnd.course
	c.next_t = 99.0
	l[1].global_position = Vector3(4, 0.85, 2)
	l[2].global_position = Vector3(11, 0.85, 6)
	var claw: Dictionary = c.claws[1]
	claw.state = "aim"
	claw.t = c._aim_time() - 0.05
	claw.goal = Vector3(4, 0, 2)
	claw.who = null
	run(0.3)
	check("crab: the claw hits who stands in the circle and nobody else", l[1].state == "tumble" and l[2].state == "normal" and claw.state == "stuck")
	l[3].global_position = Vector3(5.6, 0.85, 2)
	l[4].global_position = Vector3(2.4, 0.85, 2)
	l[4].state = "dive"
	run(1.0)
	check("crab: one bop each for a stuck claw, a dive counts double", l[3].score == 1 and l[4].score == 2, "%d %d" % [l[3].score, l[4].score])
	c.hits = 999.0
	run(0.1)
	var was: bool = c.dizzy > 0.0
	l[5].global_position = Vector3(0, 0.85, -10.5)
	run(1.2)
	check("crab: enough bops make him dizzy, and his face counts two", was and l[5].score == 2, str(l[5].score))
	for x in l:
		x.global_position = Vector3(0, 40, 60)
	run(8.0)
	check("crab: he gets up again, angrier", c.dizzy <= 0.0 and c.anger == 1 and c.hits == 0.0)

func _drums() -> void:
	var l := make("drums", 6, 3)
	var c = rnd.course
	for x in l:
		x.global_position = Vector3(x.cid * 1.5 - 4, 0.85, 0)
		x.grounded = true
	var beat := func(kind: String) -> void:
		c.bar = "answer"
		c.round_no = 0
		c.dark = false
		c.tune = kind + "......."
		c.shown = "........"
		c.clock = 0.0
		c.last_step = -1
		run(0.3)
	l[1].grounded = false
	l[1].global_position.y = 2.0
	beat.call("L")
	check("drums: a low beat costs a heart on the ground and nothing in the air", c.hearts[l[1]] == 3 and c.hearts[l[2]] == 2)
	run(1.0)
	rnd.play_time += 3.0
	beat.call("H")
	check("drums: a high beat costs a heart in the air and nothing on the ground", c.hearts[l[1]] == 2 and c.hearts[l[2]] == 2)
	for i in 6:
		rnd.play_time += 3.0
		for x in l:
			if not x.hidden_out:
				x.grounded = true
				x.global_position.y = 0.85
		beat.call("L")
	check("drums: no hearts means out, but never more than the round allows", rnd.alive_count() == 3, str(rnd.alive_count()))
	var fits := true
	for t in c.EASY + c.MIXED + c.HARD:
		fits = fits and t.length() == 8 and not t.contains("LLL")
		for i in 7:
			# a jump lasts about two steps, so no high beat straight after a low one unless a long jump is over
			if t[i] == "L" and t[i + 1] == "H":
				fits = false
	check("drums: every bar can be played", fits)

func _bumper() -> void:
	var l := make("bumper", 6, 3)
	var c = rnd.course
	run(0.05)
	c.lit_t = 99.0
	for f in c.flips:
		f.next = 99.0
	var on: Dictionary = c.pads[c.lit]
	var off: Dictionary = c.pads[(c.lit + 1) % c.pads.size()]
	l[1].global_position = Vector3(on.p.x, 0.85, on.p.y + on.r + 0.4)
	l[2].global_position = Vector3(off.p.x, 0.85, off.p.y + off.r + 0.4)
	run(0.1)
	check("bumper: the glowing one gives three, the others one", l[1].score == 3 and l[2].score == 1, "%d %d" % [l[1].score, l[2].score])
	l[1].global_position = Vector3(0, 40, 60)
	l[2].global_position = Vector3(0, 40, 60)
	c.on_ring_bump(l[3], l[4], 9.0)
	l[4].fall_t = 0.01
	run(0.02)
	l[4].fall_t = 0.0
	var got: int = l[3].score
	c.on_ring_bump(l[3], l[5], 9.0)
	run(4.0)
	l[5].fall_t = 0.01
	run(0.02)
	check("bumper: a knock-out counts for the last one who bumped, but not much later", got == c.KO and l[3].score == c.KO, "%d %d" % [got, l[3].score])

func _clam() -> void:
	var l := make("clam", 12, 9)
	var c = rnd.course
	for x in l:
		x.global_position = Vector3(-13 + x.cid * 2.3, 0.85, 4.2)
	run(3.0)
	var who := []
	for cl in c.clams:
		if cl.who:
			who.append(cl.who)
	check("clam: never more clams than racers who may go out", who.size() >= 1 and who.size() <= 3, str(who.size()))
	var a: Contestant = who[0]
	var free: Array = l.filter(func(x): return c.holder(x).is_empty())
	var b: Contestant = free[0]
	a.global_position = Vector3(0, 0.85, -14)
	b.global_position = Vector3(1.0, 0.85, -14)
	run(0.9)
	var passed: bool = c.holder(a).is_empty() and not c.holder(b).is_empty()
	b.state = "normal"
	run(0.4)
	check("clam: a touch passes it on, and it does not come straight back", passed and c.holder(a).is_empty() and a.speed_mul == 1.0 and b.speed_mul > 1.0)
	b.global_position = Vector3(12, 0.85, -14)
	var last := []
	for cl in c.clams:
		if cl.who:
			last.append(cl.who)
	c.fuse = 0.05
	run(0.1)
	check("clam: whoever wears one when it snaps is out, nobody else", rnd.eliminated.size() == last.size() and last.all(func(x): return x.status == "eliminated"), str(rnd.eliminated.size()))
	run(30.0)
	check("clam: it stops at the places that are left", rnd.alive_count() == 9, str(rnd.alive_count()))

func _splash() -> void:
	var l := make("splash", 5, 2)
	var c = rnd.course
	l[1].global_position = Vector3(13, 0.85, 10.4)
	run(2.5)
	check("splash: the tub hands out three and no more", c.ammo[l[1]] == 3, str(c.ammo[l[1]]))
	l[1].global_position = Vector3(3, 0.85, 3)
	l[2].global_position = Vector3(3, 0.85, 10)
	c.ammo[l[2]] = 2
	l[1].yaw = 0.0
	c.on_action(l[1])
	run(0.8)
	check("splash: a throw soaks the one in front and counts", l[1].score == 1 and c.ammo[l[1]] == 2 and c.ammo[l[2]] == 0, "%d %d %d" % [l[1].score, c.ammo[l[1]], c.ammo[l[2]]])
	c.on_action(l[1])
	run(0.8)
	check("splash: a soaked racer is left alone for a moment", l[1].score == 1, str(l[1].score))
	l[3].global_position = Vector3(0, 40, 90)
	c.ammo[l[3]] = 0
	c.on_action(l[3])
	check("splash: no balloon, no throw", c.shots.all(func(s): return s.by != l[3] or not s.on))

func _cannons() -> void:
	var l := make("cannons", 4, 2)
	var c = rnd.course
	run(0.05)
	var g: Dictionary = c.guns[5]
	l[1].global_position = g.p + Vector3(0.3, 0.85, 0.5)
	run(0.4)
	var sits: bool = l[1].seat != null
	c.on_seat_jump(l[1])
	run(0.1)
	var flies: bool = l[1].seat == null and l[1].ballistic
	l[1].global_position = Vector3(0, 40, 60)
	run(1.0)
	check("cannons: walk in to sit, jump to fly, solid again after it", sits and flies and l[1].collision_layer != 0)
	var worst := 0.0
	for q in c.guns:
		# the flight, step by step like the physics does it, against the spot the aim shows
		var a: float = c.heading(q, 3.0)
		var v := Vector3(sin(a) * q.flat, q.rise, -cos(a) * q.flat)
		var p: Vector3 = c._muzzle(q, a) - Vector3(0, 0.55, 0)
		while v.y > 0.0 or p.y > q.to + 0.85:
			v.y -= 0.5
			v *= 1.0 - c.DRAG / 60.0
			p += v / 60.0
		var at: Vector3 = c.landing(q, 3.0)
		worst = maxf(worst, Vector2(p.x - at.x, p.z - at.z).length())
	check("cannons: a shot lands where the aim says", worst < 0.7, "%.2f m off" % worst)
	l[2].global_position = c.guns[1].p + Vector3(0, 0.85, 0)
	run(7.3)
	check("cannons: nobody can stay in there", l[2].seat == null and not c.riding.has(l[2]))
	for way in 3:
		make("cannons:%d" % way, 4, 2)
		c = rnd.course
		var chance := []
		for q in c.guns:
			var ok := 0
			for i in 400:
				var t := i * 0.05
				if c.margin(c.landing(q, t), t + c.airtime(q)) > 0.5:
					ok += 1
			chance.append(ok / 4)
		check("cannons %d: every gun points at solid ground often enough" % way, chance.min() >= 20, str(chance))

func _flume() -> void:
	for way in 3:
		_flume_layout(way)

func _flume_layout(way: int) -> void:
	make("flume:%d" % way, 4, 2)
	var c = rnd.course
	var steep := 0.0
	var up := 0.0
	var sharp := 0.0
	for i in int(c.long / 2.0) - 2:
		var u := i * 2.0 + 2.0
		sharp = maxf(sharp, absf(c.ahead(u).signed_angle_to(c.ahead(u + 4.0), Vector3.UP)))
		if c.gaps.any(func(q): return u > q[0] - 9.0 and u < q[1] + 1.0):
			continue
		var d: float = (c.at(u).y - c.at(u + 1.0).y) / Vector2(c.at(u).x - c.at(u + 1.0).x, c.at(u).z - c.at(u + 1.0).z).length()
		steep = maxf(steep, d)
		up = minf(up, d)
	check("flume %d: downhill all the way, never too steep" % way, up > -0.02 and steep < 0.3, "%.2f to %.2f" % [up, steep])
	check("flume %d: no bend is too sharp to steer through" % way, sharp < 0.45, "%.2f in 4 m" % sharp)
	var back := true
	for i in 300:
		back = back and c.at(i * 2.0 + 2.0).z < c.at(i * 2.0).z
	check("flume %d: it always leads towards the finish" % way, back)

func _tide() -> void:
	var l := make("tide", 4, 2)
	var c = rnd.course
	l[1].global_position = Vector3(0, 0.85, -58)
	l[2].global_position = Vector3(6.5, c.ROCK_Y + 0.85, -42)
	run(c.T_LOW - 0.3)
	var calm: bool = not c.wet.get(l[1], false)
	run(c.T_MOVE + 1.0)
	check("tide: the water takes who is on the floor and leaves who is on a rock", calm and c.wet.get(l[1], false) and not c.wet.get(l[2], false), "level %.1f" % c.level)
	run(c.T_HIGH + 1.6)
	check("tide: and it goes out again", c.level < 0.0 and not c.wet.get(l[1], false), "level %.1f" % c.level)

func _sunbeam() -> void:
	var l := make("sunbeam", 12, 6)
	var c = rnd.course
	run(0.1)
	for b in c.beams:
		b.hold = 99.0
		b.goal = b.p
		b.r = 4.0
	var put := func(who: Contestant, b: Dictionary) -> void:
		who.global_position = Vector3(b.p.x + b.r * 0.6, 0.85, b.p.y)
	var on: Array = c.beams.filter(func(b): return b.on)
	for i in 60:
		for b in on:
			b.hold = 99.0
		put.call(l[1], on[0])
		for j in 8:
			put.call(l[2 + j], on[1])
		run(1.0 / 60.0)
	check("sunbeam: alone it warms, in a crowd it does not, outside it freezes", c.warmth[l[1]] > 90.0 and c.warmth[l[2]] < 72.0 and c.warmth[l[11]] < c.warmth[l[2]], "%d %d %d" % [c.warmth[l[1]], c.warmth[l[2]], c.warmth[l[11]]])
	for x in l:
		x.global_position = Vector3(0, 40, 60)
	run(25.0)
	check("sunbeam: no warmth means out, but only as many as may go", rnd.alive_count() == 6, str(rnd.alive_count()))

func _parcels() -> void:
	var l := make("parcels", 6, 3)
	var c = rnd.course
	run(4.0)
	var q: Dictionary = c.parcels.filter(func(x): return x.state == "ground")[0]
	q.gold = false
	q.kind = 2
	l[1].global_position = q.p + Vector3(0.3, 0.4, 0)
	run(0.05)
	var took: bool = c.holding.has(l[1])
	var wrong: Vector2 = c.door(1)
	var right: Vector2 = c.door(2)
	l[1].global_position = Vector3(wrong.x, 0.85, wrong.y)
	run(0.1)
	var kept: bool = c.holding.has(l[1]) and l[1].score == 0
	l[1].global_position = Vector3(right.x, 0.85, right.y)
	run(0.1)
	check("parcels: only the right house takes it", took and kept and l[1].score == 1 and not c.holding.has(l[1]) and l[1].speed_mul == 1.0, str(l[1].score))
	run(1.0)
	q = c.parcels.filter(func(x): return x.state == "ground")[0]
	l[2].global_position = q.p + Vector3(0, 0.4, 0)
	run(0.05)
	l[2].state = "tumble"
	run(0.05)
	check("parcels: a hit makes you drop it", not c.holding.has(l[2]) and q.state != "held" and l[2].speed_mul == 1.0)
	l[2].state = "normal"
	l[2].global_position = Vector3(0, 40, 60)
	var where: Array = c.houses.map(func(h): return h.slot)
	run(c.SWAP)
	var after: Array = c.houses.map(func(h): return h.slot)
	check("parcels: every house moves, and each to its own place", range(4).all(func(i): return where[i] != after[i] and after.count(after[i]) == 1), "%s %s" % [where, after])

func _pumps() -> void:
	var l := make("pumps", 12, 6)
	var c = rnd.course
	for x in l:
		x.team = x.cid % 2
	run(0.05)
	var mine: Dictionary = c.pumps.filter(func(q): return q.team == 0)[0]
	var theirs: Dictionary = c.pumps.filter(func(q): return q.team == 1)[0]
	var land := func(who: Contestant, q: Dictionary) -> void:
		who.grounded = false
		run(0.02)
		who.ground_collider = q.body
		who.grounded = true
		run(0.02)
	land.call(l[2], mine)
	var one: float = c.air[0]
	land.call(l[2], mine)
	check("pumps: a pump gives air once and has to come up again", one > 0.0 and c.air[0] == one, "%.2f" % one)
	land.call(l[2], theirs)
	check("pumps: the other side's pumps do nothing for you", c.air[0] == one and c.air[1] == 0.0)
	l[2].ground_collider = null
	c.air = [50.0, 50.0]
	l[3].global_position = c.valves[0].p + Vector3(0, 0.85, 0)
	run(2.0)
	check("pumps: standing on a valve lets that side's air out", c.air[0] < 49.0 and c.air[1] == 50.0, str(c.air))
	c.air = [30.0, 99.99]
	l[3].global_position = Vector3(0, 40, 60)
	var last: Dictionary = c.pumps.filter(func(q): return q.team == 1)[1]
	land.call(l[5], last)
	check("pumps: a full fish bursts and ends the round", c.burst == 1 and c.counts[1] > c.counts[0] and c.duration <= rnd.play_time + 0.1)

func _whale() -> void:
	var l := make("whale", 6, 1)
	var c = rnd.course
	c.act_t = 99.0
	l[1].global_position = Vector3(1.5, 0.85, 0)
	l[2].global_position = Vector3(7, 0.85, 0)
	c.start("spout")
	run(0.5)
	var warned: bool = l[1].state == "normal"
	run(1.2)
	check("whale: the spout warns first, then throws who stands in the middle", warned and l[1].state == "tumble" and l[2].state == "normal")
	c.phase_ = "rest"
	c.act_t = 99.0
	run(1.0)
	l[1].global_position = Vector3(0, 40, 60)
	l[3].global_position = Vector3(3, 0.85, 0)
	l[4].global_position = Vector3(5, 3.0, 0)
	c.start("tail")
	run(3.6)
	check("whale: the wave takes who stands, not who jumps", l[3].state == "tumble" and l[4].state == "normal")
	c.play = 0.0
	var soft: float = c.heat() + c.fury()
	c.play = 80.0
	check("whale: it gets worse and worse", soft == 0.0 and c.heat() == 1.0 and c.fury() == 1.0)

func _conch() -> void:
	var l := make("conch", 5, 1)
	var c = rnd.course
	run(0.1)
	l[1].global_position = Vector3(0, 3.85, 0)
	l[2].global_position = Vector3(2.5, 3.85, 0)
	run(0.1)
	check("conch: picking it up blows the others back", c.who == l[1] and l[2].stats.knocks == 1)
	l[2].global_position = Vector3(0, 40, 60)
	run(2.1)
	var top: int = l[1].score
	l[1].global_position = Vector3(14, 0.85, 0)
	run(2.0)
	check("conch: a point a second, two on the hill", top == 4 and l[1].score == 6, "%d %d" % [top, l[1].score])
	l[3].global_position = Vector3(14.8, 0.85, 0)
	run(0.1)
	var safe: bool = c.who == l[1]
	l[3].state = "dive"
	run(0.05)
	check("conch: only a dive takes it away", safe and c.who == l[3] and l[1].speed_mul == 1.0)
	l[1].global_position = Vector3(0, 40, 60)
	l[3].hit_immune = 0.0
	run(1.4)
	l[3].state = "tumble"
	run(0.05)
	check("conch: a tumble drops it", c.who == null and c.state == "fly")
	l[3].global_position = Vector3(0, 40, 60)
	l[4].global_position = Vector3(12, 0.85, 0)
	c.take(l[4], rnd)
	run(c.GRIP + 0.1)
	check("conch: it slips away by itself, so nobody wins with one grab", c.who == null and l[4].score == int(c.GRIP) and c.GRIP * 2.0 < c.points_goal, str(l[4].score))
	for i in 4:
		c.take(l[4], rnd)
		run(c.GRIP - 0.05)
	check("conch: the first to fill the bar wins the round", rnd.qualified.size() == 1 and rnd.qualified[0] == l[4], str(rnd.qualified.size()))

func _wheels() -> void:
	for lay in Courses.LAYOUTS.wheels.size():
		var l := make("wheels:%d" % lay, 3, 1)
		var c = rnd.course
		var wide := []
		for w in c.wheels.size():
			var q: Dictionary = c.wheels[w]
			# the gap between deck and gondola when both are level
			var near := INF
			var far := INF
			for i in 1200:
				var p: Vector3 = c.seat_at(w, 0, i * 0.03)
				if absf(p.y - q.from) < 0.4 and p.z > q.z:
					near = minf(near, q.near - (p.z + q.l))
				if absf(p.y - q.to) < 0.4 and p.z < q.z:
					far = minf(far, (p.z - q.l) - q.far)
			wide.append_array([snappedf(near, 0.1), snappedf(far, 0.1)])
		check("wheels: decks and gondolas come close, but never touch", wide.all(func(g): return g > 0.1 and g < 4.6), "%d %s" % [lay, wide])
		l[1].global_position = c.goal + Vector3(4.0, 0.85, 0)
		rnd._rules(1.0 / 60.0)
		var beside: bool = rnd.qualified.is_empty()
		l[1].global_position = c.goal + Vector3(0.5, 0.85, 0)
		rnd._rules(1.0 / 60.0)
		check("wheels: only the golden pad on the moon wins", beside and rnd.qualified == [l[1]], "%d %s %d" % [lay, beside, rnd.qualified.size()])

func _merry() -> void:
	var l := make("merry", 12, 6)
	var c = rnd.course
	c.part_t = 0.0
	run(0.05)
	check("merry: fewer seats than racers, never fewer than places", c.part_ == "stop" and c.seats.size() < 12 and c.seats.size() >= 6, str(c.seats.size()))
	run(1.0)
	var n: int = c.seats.size()
	for i in n:
		l[i].global_position = c.place_of(c.seats[i]) + Vector3(0, 0.9, 0)
		run(1.0 / 60.0)
	l[n].global_position = c.place_of(c.seats[0]) + Vector3(0.3, 0.9, 0)
	run(0.05)
	check("merry: one racer to a seat", c.saddled.size() == n and not c.saddled.has(l[n]))
	run(1.6)
	check("merry: whoever has no seat is out, and only they", rnd.eliminated.size() == 12 - n and rnd.eliminated.all(func(x): return not c.saddled.has(x)), str(rnd.eliminated.size()))
	run(1.0)
	check("merry: then the music goes on", c.part_ == "music" and c.stops == 1)
	Sfx.halt(false)

func _pinata() -> void:
	var l := make("pinata", 4, 1)
	var c = rnd.course
	run(0.1)
	var d: Dictionary = c.toys[0]
	var hits := 0
	while d.back == 0.0 and hits < 20:
		l[1].global_position = c._hang(0).origin + Vector3(0.8, -1.0, 0)
		run(0.05)
		l[1].global_position = Vector3(0, 40, 60)
		run(0.5)
		hits += 1
	check("pinata: it bursts after its hits and drops sweets", hits == d.full and c.sweets.size() >= 8, "%d hits, %d sweets" % [hits, c.sweets.size()])
	var was: int = d.body.collision_layer
	run(6.0)
	check("pinata: gone for a while, then it hangs there again", was == 0 and d.back == 0.0 and d.body.collision_layer != 0)
	c.sweets = [{"p": Vector3(12, 0.3, 0), "v": Vector3.ZERO, "gold": false, "t": 1.0, "tint": Color.RED, "turn": 0.0}, {"p": Vector3(12, 0.3, 4), "v": Vector3.ZERO, "gold": true, "t": 1.0, "tint": Color.RED, "turn": 0.0}]
	l[2].global_position = Vector3(12, 0.85, 0)
	l[3].global_position = Vector3(12, 0.85, 4)
	run(0.05)
	check("pinata: a sweet counts once, a golden one three times", l[2].score == 1 and l[3].score == 3 and c.sweets.is_empty())

func _marmots() -> void:
	var l := make("marmots", 6, 1)
	var c = rnd.course
	run(0.1)
	var d: Dictionary = c.pack[0]
	for o in c.pack:
		o.gold = false
	d.state = "up"
	d.t = 9.0
	d.rise = 0.2
	l[1].global_position = Vector3(d.p.x + 0.8, 0.85, d.p.y)
	run(1.0 / 60.0)
	var early: int = l[1].score
	run(0.3)
	check("marmots: only one that looks out can be caught", early == 0 and l[1].score == 1 and d.state == "gone", "%d %d" % [early, l[1].score])
	l[1].global_position = Vector3(0, 40, 60)
	var e: Dictionary = c.pack[1]
	e.state = "run"
	e.p = Vector2(0, 0)
	e.to = 0
	l[2].global_position = Vector3(0, 1.3, 0)
	l[2].linear_velocity = Vector3(0, -6, 0)
	run(1.0 / 60.0)
	check("marmots: a jump on the bump stuns it", e.state == "dizzy" and l[2].linear_velocity.y > 0.0)
	var free := true
	for h in c.holes:
		for r in c.ROCKS:
			free = free and h.distance_to(Vector2(r[0], r[1])) > r[2] + 1.0
	check("marmots: no rock on a burrow", free)

func _hothead() -> void:
	var l := make("hothead", 6, 1)
	var c = rnd.course
	run(0.05)
	c.act = "rest"
	c.act_t = 99.0
	var q: Dictionary = c.ice[0]
	q.t = 0.0
	l[1].global_position = q.p + Vector3(0, 0.3, 0)
	run(1.0 / 60.0)
	check("hothead: ice is picked up by walking over it", c.load.has(l[1]) and l[1].speed_mul < 1.0)
	var hot: float = c.heat
	l[1].global_position = Vector3(4.6, 0.85, 0)
	run(0.8)
	check("hothead: thrown in, it cools him and counts one", not c.load.has(l[1]) and l[1].score == 1 and c.heat < hot and l[1].speed_mul == 1.0, "%d" % l[1].score)
	# in the red
	c.load[l[2]] = true
	c.from_yaw = 0.0
	c.turn_dir = 1.0
	c.act = "aim"
	c.act_t = 0.3
	var side := Vector3(sin(0.5), 0, cos(0.5))
	l[2].global_position = side * 11.0 + Vector3(0, 0.85, 0)
	l[3].global_position = -side * 11.0 + Vector3(0, 0.85, 0)
	run(0.2)
	var warned: bool = l[2].state == "normal"
	run(2.3)
	check("hothead: the red warns first, then the cocoa takes the racer and the ice", warned and l[2].stats.knocks == 1 and l[3].stats.knocks == 0 and not c.load.has(l[2]))
	c.act = "boil"
	c.act_t = 0.05
	l[2].global_position = Vector3(0, 40, 60)
	l[3].global_position = Vector3(9, 0.85, 0)
	l[4].global_position = Vector3(-9, 2.6, 0)
	run(1.6)
	check("hothead: the steam takes who stands, not who jumps", l[3].stats.knocks == 1 and l[4].stats.knocks == 0)
	c.act = "rest"
	c.heat = 0.0
	run(0.05)
	var cold: bool = c.act == "frozen"
	l[5].global_position = Vector3(4.2, 0.85, 0)
	run(0.05)
	l[5].global_position = Vector3(0, 40, 60)
	l[1].score = 0
	l[1].state = "dive"
	l[1].global_position = Vector3(-4.2, 0.85, 0)
	run(1.0 / 60.0)
	check("hothead: frozen solid, a bop counts two and a dive three", cold and l[5].score == 2 and l[1].score == 3, "%d %d" % [l[5].score, l[1].score])
	l[1].global_position = Vector3(0, 40, 60)
	run(6.0)
	check("hothead: then he is angrier than before", c.act != "frozen" and c.anger == 1)

## Mother and Calf, and Barnacle Back.
func _other_whales() -> void:
	var l := make("whale:1", 6, 1)
	var c = rnd.course
	c.act_t = 999.0
	c.next_leap = 0.0
	run(0.03)
	c.next_leap = 99.0
	c.leap.to = Vector2(4, 0)
	l[1].global_position = Vector3(4, 0.85, 0)
	l[2].global_position = Vector3(0, 0.85, -8)
	run(1.0)
	var warned: bool = c.mark.visible and l[1].state == "normal"
	run(3.0)
	check("whale: the calf shows where it lands, and hits who stays there", warned and l[1].state == "tumble" and l[2].state == "normal")
	check("whale: and then it is gone", not c.calf.visible and not c.mark.visible)

	l = make("whale:2", 6, 1)
	c = rnd.course
	var many := []
	var safe := [true]
	var wet := [0]
	for i in 6:
		c.phase_ = "rest"
		c.act_t = 999.0
		run(0.6)
		c.start("dive")
		many.append(c.rocks.filter(func(o): return o.want > 0.0).size())
		run(8.2, func() -> void:
			if c.wet:
				wet[0] += 1
				var up: Array = c.rocks.filter(func(o): return o.up > 0.9 and not o.shape.disabled)
				if up.size() != many[-1] or c.deck.conveyor.z < 7.0:
					safe[0] = false)
	check("whale: fewer rocks with every dive, but always one", many == [4, 3, 2, 1, 1, 1], str(many))
	check("whale: under water the stream pulls, and the rocks are up", safe[0] and wet[0] > 300, str(wet[0]))
	c.play = c.LAST_ROCK + 1.0
	c.phase_ = "rest"
	c.act_t = 999.0
	c.start("dive")
	check("whale: in the end it dives without any rocks", c.rocks.all(func(o): return o.want < 0.5))
	run(8.2)
	check("whale: it comes up again", c.sink == 0.0 and not c.wet and c.rocks.all(func(o): return o.up < 0.1), str(c.sink))

## The Pendulum and Turning Rings.
func _other_clocks() -> void:
	for n in [1, 2]:
		make("clockout:%d" % n, 4, 1)
		var c = rnd.course
		var fewest := [24]
		run(28.0, func() -> void: fewest[0] = mini(fewest[0], c._alive_tiles().size()))
		var right := true
		for tile in c._alive_tiles():
			right = right and c.tile_at(c.place(tile, 0.0, 5.7 if tile.ring == 0 else 10.6)) == tile
		check("clock %d: enough floor in the first half minute, and everybody knows which piece is where" % n, fewest[0] >= 8 and right, str(fewest[0]))
		if n == 1:
			var low := 99.0
			for i in 600:
				low = minf(low, c.bob_at(i * 0.05).y - c.BOB)
			check("clock: the weight passes close over the floor", low > 0.02 and low < 0.5, "%.2f" % low)
		else:
			check("clock: the rings turn against each other", c.turn[0] * c.turn[1] < 0.0 and absf(c.turn[0]) > 2.0 and absf(c.turn[1]) > 2.0, str(c.turn))
		run(130.0)
		var left: int = c.tiles.reduce(func(sum, pair): return sum + pair.filter(func(t): return not t.last).size(), 0)
		check("clock %d: it cannot go on for ever" % n, left <= 4 and (n == 2 or c.core.state != "idle"), "%d pieces still come back" % left)

## Corkscrew and Closing In.
func _other_falls() -> void:
	make("finalfall:1", 8, 1)
	var c = rnd.course
	var bare: Array = c.spawns(32).filter(func(s): return c.arena.tile_at(c.arena.layer_at(s.pos.y), s.pos.x, s.pos.z) == null)
	check("corkscrew: everybody starts on a tile", bare.is_empty(), str(bare.size()))
	make("finalfall:2", 8, 1)
	c = rnd.course
	var order := []
	run(75.0, func() -> void:
		for tile in c.arena.tiles:
			var key := "%d:%d" % [tile.layer, tile.ring]
			if tile.state != "idle" and not order.has(key):
				order.append(key))
	check("closing in: upstairs from the outside in, then downstairs from the inside out", order == ["0:6", "0:5", "0:4", "0:3", "0:2", "0:1", "0:0", "1:0", "1:1", "1:2", "1:3", "1:4", "1:5", "1:6"], str(order))

## Two Hills: the light doubles the points, and it moves.
func _two_hills() -> void:
	var l := make("conch:2", 5, 1)
	var c = rnd.course
	c.p = c.hill(0) + Vector3(0, 4.0, 0)
	l[1].global_position = c.hill(0) + Vector3(0, 3.85, 0)
	run(2.2)
	var bright: int = l[1].score
	l[1].global_position = c.hill(1) + Vector3(0, 3.85, 0)
	run(2.0)
	check("two hills: two points a second in the light, one on the dark hill", c.lit == 0 and bright == 4 and l[1].score == 6, "%d %d" % [bright, l[1].score])
	run(8.5)
	check("two hills: the light goes over to the other hill", c.lit == 1 and c.lamp.position.x > 0.0)

const FAR := Vector3(0, 40, 60)

## Rollers, golden tiles, a flag on a ferry, flags on containers, pumps that change sides and bellows for many.
func _other_teams() -> void:
	var l := make("tussle:1", 8, 4)
	var c = rnd.course
	for x in l:
		x.team = x.cid % 2
	run(0.1)
	var idle: bool = c.drums.size() == 2 and c.drums[0].team == -1 and c.counts == [0, 0]
	l[2].global_position = c.drums[0].at.origin + Vector3(0, 0.6, 0)
	run(0.05)
	l[2].global_position = FAR
	run(4.0)
	var first: int = c.counts[0]
	check("tussle, rollers: it paints for whoever touches it", idle and c.drums[0].team == 0 and c.drums[1].team == -1 and first > 6 and l[2].score == first, "%s score %d" % [c.counts, l[2].score])
	l[3].global_position = c.drums[0].at.origin + Vector3(0, 0.6, 0)
	run(0.05)
	l[3].global_position = FAR
	run(3.0)
	check("tussle, rollers: the other side can take it over", c.drums[0].team == 1 and c.counts[1] > 4, str(c.counts))
	l = make("tussle:2", 8, 4)
	c = rnd.course
	l[0].team = 0
	var gold := -1
	for i in c.worth.size():
		if c.worth[i] == c.GOLD_WORTH:
			gold = i
	l[0].global_position = c.tile_pos(gold) + Vector3(0, 0.85, 0)
	l[0].grounded = true
	run(0.05)
	check("tussle, isles: a golden tile counts three times, and there is none in the gaps", c.counts == [3, 0] and l[0].score == 3 and c.tile_at(Vector3(-5.2, 0, 13)) == -1, str(c.counts))

	l = make("harbour:1", 8, 4)
	c = rnd.course
	for x in l:
		x.team = x.cid % 2
	run(0.1)
	var quay: Vector3 = c.spots[1].pos
	run(12.0, func() -> void: l[0].global_position = c.spots[1].pos + Vector3(1.5, 0.85, 0))
	check("harbour, ferry: the flag sails with whoever is on board", c.spots[1].owner == 0 and c.sum[0] > 10.0 and c.spots[1].pos.distance_to(quay) > 8.0 and not c.inside(c.spots[1], quay + Vector3(0, 0.85, 0)), "%s, %.1f m away" % [c.counts, c.spots[1].pos.distance_to(quay)])
	l = make("harbour:2", 8, 4)
	c = rnd.course
	var tops := true
	for s in c.spots:
		tops = tops and not c.inside(s, Vector3(s.pos.x, 0.85, s.pos.z)) and c.inside(s, s.pos + Vector3(1, 0.85, 0)) and absf(c.top_at(s.pos.x + 1.0, s.pos.z) - s.pos.y) < 0.05
	check("harbour, yard: a flag counts on top of the containers, not below", tops)

	l = make("pumps:1", 8, 4)
	c = rnd.course
	var swaps := [0, 0]
	var sides := {}
	run(25.0, func() -> void:
		for i in c.pumps.size():
			var q: Dictionary = c.pumps[i]
			if q.team >= 0:
				if q.team != (0 if q.p.x < 0.0 else 1):
					swaps[1] += 1
				if sides.get(i, q.team) != q.team:
					swaps[0] += 1
				sides[i] = q.team)
	check("pumps, carousel: a pump works for the side it is on", swaps[0] >= 6 and swaps[1] == 0, "%d changes, %d wrong" % swaps)
	l = make("pumps:2", 8, 4)
	c = rnd.course
	for x in l:
		x.team = x.cid % 2
	run(2.5)
	var big: Dictionary = c.pumps.filter(func(q): return q.team == 0)[0]
	c.press(big, l[0], rnd)
	run(0.6)
	var one: float = c.air[0]
	run(2.6)
	for i in [0, 2, 4]:
		c.press(big, l[i], rnd)
		run(0.08)
	run(0.6)
	var three: float = c.air[0] - one
	c.press(big, l[6], rnd)
	run(0.6)
	check("pumps, bellows: three together do more than three alone, and it has to rise again", one > 0.0 and three > one * 3.3 and absf(c.air[0] - one - three) < 0.001 and l[2].score == 3, "%.2f alone, %.2f together" % [one, three])

## Stars from a comet, and stars up in the air.
func _other_skies() -> void:
	var l := make("starfall:1", 8, 4)
	var c = rnd.course
	var far := [0.0, 0, 0]
	var seen := {}
	run(30.0, func() -> void:
		for s in c.stars:
			if seen.has(s.pos):
				continue
			seen[s.pos] = true
			far[1] += 1
			far[2] += 1 if s.gold else 0
			var d := INF
			for i in 2:
				d = minf(d, Vector2(s.pos.x, s.pos.z).distance_to(Vector2(c.orbit(i, clock - 0.62).x, c.orbit(i, clock - 0.62).z)))
			far[0] = maxf(far[0], d))
	check("starfall, comets: they lose their stars on their way, some of them golden", far[1] > 30 and far[0] < 2.2 and far[2] >= 2, "%d stars, %d golden, at most %.1f m beside the way" % [far[1], far[2], far[0]])
	l = make("starfall:2", 4, 2)
	c = rnd.course
	c._drop_star(false)
	var s: Dictionary = c.stars[0]
	s.pos = Vector3(4, 3.6, 0)
	s.t = 3.0
	c.next_star = 99.0
	l[1].global_position = Vector3(4, 0.85, 0)
	run(0.1)
	var low: int = l[1].score
	l[2].global_position = Vector3(4.6, 4.4, 0)
	run(0.05)
	check("starfall, trampolines: only who flies up gets the star", low == 0 and l[1].score == 0 and l[2].score == 1, "%d %d" % [low, l[2].score])

## Piñatas on a rail, and sweets on belts.
func _other_pinatas() -> void:
	var l := make("pinata:1", 4, 1)
	var c = rnd.course
	run(6.0)
	var from: float = c.round_a
	var way: float = c.round_way
	var off := [0.0]
	run(3.0, func() -> void:
		for d in c.toys:
			off[0] = maxf(off[0], absf(Vector2(d.hook.x, d.hook.z).length() - c.RAIL)))
	check("piñata parade: they ride round on the rail", c.toys.size() == 8 and c.toys.filter(func(d): return d.gold).size() == 1 and absf(c.round_a - from) > 0.4 and off[0] < 0.05, "%.2f turned" % (c.round_a - from))
	c.turn_in = 0.0
	run(4.0)
	check("piñata parade: at the whistle it turns round", c.round_way == -way and signf(c.round_v) == -signf(way), "%.2f" % c.round_v)
	l = make("pinata:2", 6, 1)
	c = rnd.course
	c.spit_in = 99.0
	var sweet := func(p: Vector3) -> Dictionary: return {"p": p, "v": Vector3.ZERO, "gold": false, "t": 1.0, "tint": Color.RED, "turn": 0.0}
	c.sweets = [sweet.call(Vector3(0, 0.3, 6)), sweet.call(Vector3(9, 0.3, 9))]
	run(2.0)
	var moved: float = c.sweets[0].p.z - 6.0
	check("sweet factory: a belt takes the sweets along, beside it they stay", absf(moved - 6.8) < 0.7 and Vector2(c.sweets[1].p.x - 9.0, c.sweets[1].p.z - 9.0).length() < 0.1, "%.1f m" % moved)
	run(6.0)
	check("sweet factory: at the edge they are gone", c.sweets.size() == 1, str(c.sweets.size()))
	c.spit_in = 0.0
	run(0.05)
	var many: int = c.sweets.size()
	check("sweet factory: the machine spits onto all four belts", many == 9 and c.sweets.filter(func(q): return q.gold).size() == 2, str(many))

## The mother goose, and ducks under tables.
func _other_ducks() -> void:
	var l := make("ducks:1", 6, 3)
	run(0.5)
	var c = rnd.course
	var calm: bool = c.goose.state == "walk"
	c.goose.p = Vector2(0, 0)
	c._rouse(l[1], rnd)
	var far: bool = c.goose.state == "walk"
	l[1].global_position = Vector3(0, 0.85, 11.5)
	c._rouse(l[1], rnd)
	var cross: bool = c.goose.state == "cross" and c.goose.prey == l[1]
	var near := [INF]
	run(c.SPRING + 0.2, func() -> void: near[0] = minf(near[0], c.goose.p.distance_to(Vector2(0, 11.5))))
	check("ducks, goose: she runs after whoever takes a duckling near her, and only then", calm and far and cross and near[0] < 2.5, "%.1f m" % near[0])
	var tired: bool = c.goose.state == "still" and c.goose.body.hit_power == 0.0
	var at: Vector2 = c.goose.p
	c._rouse(l[1], rnd)
	run(1.5)
	var rests: bool = c.goose.state == "still" and at.distance_to(c.goose.p) < 1.2
	run(2.0)
	check("ducks, goose: then her spring has run down and she has to wind up", tired and rests and c.goose.state == "walk")
	l = make("ducks:2", 6, 3)
	run(0.5)
	c = rnd.course
	var t: Array = c.TABLES[0]
	var d: Dictionary = c.ducks[0]
	for o in c.ducks:
		o.gold = false
	d.p = Vector2(t[0], t[1])
	d.away = 0.0
	d.hid = 0.0
	d.fright = 0.0
	l[1].global_position = Vector3(t[0] + 0.3, 2.2, t[1])
	l[1].grounded = true
	c.landed[l[1]] = false
	run(0.5)
	var safe: bool = l[1].score == 0 and c.table_at(d.p) == 0
	l[1].grounded = false
	run(0.05)
	l[1].grounded = true
	run(0.05)
	var scared: bool = d.fright > 2.0
	l[1].global_position = FAR
	run(1.5)
	check("ducks, picnic: safe under the table until somebody jumps on it", safe and scared and c.table_at(d.p) == -1, "%s %s" % [safe, scared])

## Marmots on sledges, and marmots made of snow.
func _other_marmots() -> void:
	var l := make("marmots:1", 12, 6)
	var c = rnd.course
	var seen := [0, 0.0]
	run(12.0, func() -> void:
		for d in c.sleds:
			if d.gone:
				continue
			seen[0] += 1
			var at: Vector2 = c.sled_at(d, d.s)
			for r in c.rocks:
				if at.y < c.HILL:
					seen[1] = maxf(seen[1], r[2] + 0.5 - at.distance_to(Vector2(r[0], r[1]))))
	check("marmots, sledges: they come down the hill and round the rocks", seen[0] > 500 and seen[1] <= 0.0, "%.2f m into a rock" % seen[1])
	var some: Array = c.sleds.filter(func(q): return not q.gone and q.s > 6.0 and c.sled_at(q, q.s).y < 14.0)
	var e: Dictionary = some[0]
	e.gold = true
	var to: Vector2 = c.sled_at(e, e.s + e.v / 60.0)
	l[1].global_position = Vector3(to.x, c.ground(to.y) + 0.85, to.y)
	run(1.0 / 60.0)
	l[1].global_position = FAR
	check("marmots, sledges: caught on the way, a golden helmet counts three", l[1].score == 3 and e.gone, str(l[1].score))
	l = make("marmots:2", 6, 1)
	c = rnd.course
	run(0.1)
	var d: Dictionary = c.pack[0]
	d.state = "up"
	d.t = 9.0
	d.snow = true
	d.gold = false
	d.rise = 1.0
	l[1].global_position = Vector3(d.p.x + 0.8, 0.85, d.p.y)
	run(1.0 / 60.0)
	check("marmots, snow doubles: whoever grabs one falls over and gets nothing", l[1].score == 0 and l[1].state == "tumble" and d.state == "gone")
	l[1].global_position = FAR
	var q: Dictionary = c.pack[1]
	q.state = "run"
	q.snow = true
	q.p = Vector2(0, 0)
	q.to = 0
	l[2].global_position = Vector3(0, 1.3, 0)
	l[2].linear_velocity = Vector3(0, -6, 0)
	run(1.0 / 60.0)
	check("marmots, snow doubles: a jump on one breaks it and does no harm", q.state == "gone" and l[2].state != "tumble" and l[2].linear_velocity.y > 0.0)
	var free := true
	for h in c.holes:
		for r in c.rocks:
			free = free and h.distance_to(Vector2(r[0], r[1])) > r[2] + 1.0
	check("marmots, snow doubles: no rock on a burrow", free and c.holes.size() == 17)
