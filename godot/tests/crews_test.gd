extends Node3D
## The rules of the crew shows: whole crews go on or home, points, ties, two sides, finals, partners.
## godot --headless --fixed-fps 60 --path . res://tests/crews_test.tscn

var bad := 0
var rnd: Round
var news: Array = []

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func make(id: String, n: int, size: int, crews_on: int, final := false) -> Array:
	if rnd:
		rnd.release()
		rnd.queue_free()
	var list := []
	for i in n:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		list.append(c)
	Crew.split(list, size)
	rnd = Round.new()
	rnd.setup(id, list, 1 if final else crews_on * size, final, null, true)
	add_child(rnd)
	rnd.build()
	rnd.watch = list[0]
	news = []
	rnd.teamwork.connect(func(what, a, b) -> void: news.append([what, a.cid, b.cid]))
	rnd.set_physics_process(false)          # the test moves everything by hand
	for c in list:
		c.freeze = true
		c.brain = null
	rnd.phase = "play"
	return list

func home(c: Contestant, extra := 0.0) -> void:
	c.global_position = Vector3(0, rnd.course.finish_min_y + 2.0, rnd.course.finish_z - 0.1 - extra)

func put(c: Contestant, p: Vector3) -> void:
	c.respawn(p, PI)

func whole() -> bool:
	for q in rnd.crews:
		var on: int = q.members.filter(func(c): return rnd.qualified.has(c)).size()
		var off: int = q.members.filter(func(c): return rnd.eliminated.has(c)).size()
		if not ((on == q.members.size() and off == 0 and q.through) or (on == 0 and off == q.members.size() and not q.through)):
			return false
		for c in q.members:
			if c.status != ("qualified" if q.through else "eliminated"):
				return false
	return rnd.qualified.size() + rnd.eliminated.size() == rnd.contestants.size()

func through() -> Array:
	return rnd.crews.filter(func(q): return q.through)

func _ready() -> void:
	add_child(Fx.new())
	await get_tree().physics_frame

	# ---- plans
	for kind in ["pairs", "crews"]:
		var size: int = G.crew_size(kind)
		var fine := true
		for i in 300:
			G.data.settings.qualify = ["generous", "normal", "tight"][i % 3]
			var plan: Array = G.plan_show(kind)
			var n := 32
			for k in plan.size():
				var r: Dictionary = G.fit_round(plan, k, n, size)
				plan[k] = r
				if r.final:
					fine = fine and k == plan.size() - 1 and n >= size * 2
					break
				fine = fine and r.target % size == 0 and r.target < n and r.target >= size
				if Courses.info(r.id).type == "team":
					fine = fine and (n / size) % 2 == 0 and n >= 8
				n = r.target if Courses.info(r.id).type != "team" else n / 2
		check("%s: every plan sends whole crews home and keeps two for the final" % kind, fine)
	G.data.settings.qualify = "normal"

	# ---- a race
	var l := make("whirly", 16, 4, 2)
	check("partners start side by side", rnd.crews.all(func(q): return q.members.all(func(c): return c.position.distance_to(q.members[0].position) < 11.0)))
	for c in l:
		c.global_position = Vector3(0, 0, -5.0 - c.cid * 0.1)
	# crew 0 has the winner but nobody else gets far; crews 1 and 2 are good all round
	home(l[0], 2.0)
	for i in [4, 5, 6, 8, 9, 10, 11]:
		home(l[i], 1.0 - i * 0.05)
	rnd._rules(0.016)
	check("a race ends when the places are gone", rnd.phase == "over", str(rnd.qualified.size()))
	check("a race: whole crews", whole())
	check("a race: the best crews are through, not the one with the winner", through().size() == 2 and through().has(l[4].crew) and through().has(l[8].crew), str(rnd.crews.map(func(q): return q.points)))
	check("a race: points add up", rnd.crews.reduce(func(a, q): return a + q.points, 0) == 16 * 17 / 2)
	check("a race: the partner who did not finish is through", rnd.qualified.has(l[7]) and l[7].status == "qualified")

	l = make("whirly", 8, 2, 2)
	for c in l:
		c.global_position = Vector3(0, 0, -5.0 - c.cid)
	rnd.end()
	check("nobody finished: those who got furthest are through", whole() and through().has(l[7].crew) and through().has(l[5].crew) and through().size() == 2)

	l = make("whirly", 8, 2, 2)
	home(l[0])
	rnd._rules(0.016)
	var t := rnd.count_crews()
	check("places while the race is on", rnd.phase == "play" and l[0].worth == 8 and l[0].placement == 1 and t.size() == 4)
	rnd.finish_early()
	check("skipping ahead counts everybody where they are", rnd.phase == "over" and whole() and through().size() == 2)

	# ---- survival
	l = make("honeycomb", 16, 4, 2)
	for c in l:
		c.global_position = Vector3(c.cid, 5, 0)
	for i in [0, 1, 2, 4, 8, 12, 13]:
		rnd.eliminate(l[i])
	check("survival goes on while enough are standing", rnd.phase == "play" and l[0].status == "eliminated")
	rnd._rules(0.016)
	rnd.eliminate(l[14])
	rnd._rules(0.016)
	check("survival ends at the number of places", rnd.phase == "over" and whole())
	check("survival: crews that lost least go on, with those who fell", through().has(l[4].crew) and through().has(l[8].crew) and rnd.qualified.has(l[4]))
	l = make("honeycomb", 8, 2, 2)
	for c in l:
		c.global_position = Vector3(c.cid, 5, 0)
	rnd.eliminate(l[0])
	rnd.play_time = 999.0
	rnd._rules(0.016)
	check("survival, time up: the same points, the same luck", rnd.phase == "over" and whole() and through().size() == 3 and not l[0].crew.through)

	# ---- points
	l = make("starfall", 16, 4, 2)
	var goal := rnd.crew_goal()
	rnd.add_points(l[0], goal - 1)
	rnd._rules(0.016)
	check("one racer alone does not go home early", l[0].status == "active" and rnd.phase == "play" and goal == rnd.course.points_goal * 4)
	rnd.add_points(l[1], 1)
	rnd._rules(0.016)
	check("the crew reaches the goal together", l[0].crew.through and l[3].status == "qualified" and rnd.phase == "play" and rnd.qualified.size() == 4)
	rnd.add_points(l[5], 3)
	rnd.add_points(l[9], 2)
	rnd.play_time = 999.0
	rnd._rules(0.016)
	check("points, time up: the next best crew takes the last place", whole() and through().size() == 2 and l[4].crew.through and l[4].crew.place == 2)
	l = make("starfall", 8, 2, 2)
	for i in 4:
		rnd.play_time = 10.0 + i
		rnd.add_points(l[i * 2], 2)
	rnd.play_time = 999.0
	rnd._rules(0.016)
	check("points, a tie: whoever got there first", whole() and l[0].crew.through and l[2].crew.through)

	# ---- two sides
	for id in ["tussle", "pumps", "harbour"]:
		for size in [2, 4]:
			l = make(id, 16, size, 2)
			check("%s: a crew of %d is on one side, sides are equal" % [id, size], rnd.crews.all(func(q): return q.members.all(func(c): return c.team == q.members[0].team)) and l.filter(func(c): return c.team == 0).size() == 8)
		rnd.course.counts[1] = 5
		rnd.play_time = 999.0
		rnd.end()
		check("%s: the whole winning side goes on" % id, whole() and rnd.qualified.size() == 8 and rnd.qualified.all(func(c): return c.team == 1))

	# ---- finals
	l = make("summit", 8, 4, 1, true)
	for c in l:
		c.global_position = Vector3(0, 0, -10)
	var pad := Vector3.ZERO
	for y in range(4, 60):
		for z in range(int(rnd.course.finish_z) - 6, int(rnd.course.finish_z) + 6):
			if pad == Vector3.ZERO and rnd.course.finish_test(Vector3(0, y, z)):
				pad = Vector3(0, y, z)
	l[5].global_position = pad
	rnd._rules(0.016)
	check("race final: one at the top is enough", rnd.phase == "over" and whole() and l[4].crew.through and not l[0].crew.through, "%s %s" % [rnd.phase, rnd.qualified.size()])
	l = make("whale", 8, 4, 1, true)
	for i in [0, 1, 2]:
		rnd.eliminate(l[i])
	for i in [4, 5]:
		rnd.eliminate(l[i])
	rnd._rules(0.016)
	check("last crew standing: not over while two crews are in", rnd.phase == "play")
	rnd.eliminate(l[3])
	rnd._rules(0.016)
	check("last crew standing: over although two partners still stand", rnd.phase == "over" and whole() and l[4].crew.through and rnd.qualified.size() == 4)
	l = make("whale", 4, 2, 1, true)
	for c in l:
		c.global_position = Vector3(c.cid, 0.0, 0)
	l[2].global_position.y = 6.0
	rnd.play_time = 999.0
	rnd._rules(0.016)
	check("final, time up: exactly one crew", rnd.phase == "over" and whole() and through().size() == 1 and l[2].crew.through)
	l = make("conch", 8, 2, 1, true)
	l[2].score = rnd.course.points_goal - 4
	l[3].score = 4
	rnd._rules(0.016)
	check("conch: the seconds of partners count together", rnd.phase == "over" and whole() and l[2].crew.through)

	# ---- solo rounds are what they were
	l = make("whirly", 8, 2, 2)
	for c in l:
		c.crew = null
	rnd.crews = []
	home(l[3])
	l[2].global_position.z -= signf(rnd.course.finish_z - l[2].global_position.z) * 6.0
	rnd._rules(0.016)
	rnd.play_time = 999.0
	rnd._rules(0.016)
	check("without crews everybody plays alone", rnd.qualified.has(l[3]) and not rnd.qualified.has(l[2]))

	# ---- partners
	l = make("tussle", 8, 2, 2)
	rnd.phase = "over"
	for c in l:
		c.freeze = false
	for i in 40:
		await get_tree().physics_frame
	for c in l:
		put(c, Vector3(-8 + c.cid * 2.2, 1.0, -6 if c.cid > 1 else 4))
	put(l[0], Vector3(0, 1.0, 5))
	put(l[1], Vector3(0, 1.0, 3.6))
	put(l[2], Vector3(1.2, 1.0, 5))
	for i in 20:
		await get_tree().physics_frame
	l[0].yaw = PI
	l[0].input.grab = true
	for i in 3:
		await get_tree().physics_frame
	check("grab next to a partner is a high five", news.size() == 1 and news[0][0] == "five" and l[0].pep_t > 1.0 and l[1].pep_t > 1.0 and l[0].grab_target == null, str(news))
	for i in 20:
		await get_tree().physics_frame
	check("no second one straight away, and no holding on to partners", news.size() == 1 and l[1].grabbed_by == null)
	l[0].input.grab = false
	news = []
	rnd.char_bump(l[0], l[1])
	check("partners do not knock each other over", l[1].state != "tumble" and l[0].state != "tumble")
	for q in [[1, 3.6, "near a partner"], [6, -6.0, "alone"]]:
		var c: Contestant = l[q[0]]
		put(l[0], Vector3(0, 1.0, 5))
		put(c, Vector3(0, 1.0, 3.6) if q[0] == 1 else Vector3(-7, 1.0, 8))
		for i in 12:
			await get_tree().physics_frame
		c.hit_immune = 0.0
		c.knock(Vector3(0, 2.0, 0.5))
		var n := 0
		while n < 200 and (c.state != "normal" or n < 4):
			await get_tree().physics_frame
			n += 1
		q.append(n)
		check("knocked over %s: up again" % q[2], c.state == "normal", "%.2f s" % (n / 60.0))
	check("a partner has helped", news.any(func(x): return x[0] == "help" and x[2] == 1) and not news.any(func(x): return x[2] == 6), str(news))
	print("CREWS %s" % ("PASS" if bad == 0 else "FAIL %d" % bad))
	get_tree().quit(1 if bad else 0)
