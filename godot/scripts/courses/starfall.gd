extends Course
## Points: stars rain on a stepped garden. A ring marks each landing spot. Gold stars land on the high decks.
## Layouts: three decks, two comets that fly round a planet and leave their stars behind them, and stars that hang in the sky over a
## field of trampolines.

const LIFE := 9.0
const FALL := 1.6
const HALF := 17.0
const GOLD_FROM := 12.0           # no golden stars before this time: right at the start they would only be luck

## Raised decks: centre x, z and top height. Two bounce pads lead up to each.
const DECKS := [[-10.0, 0.0, 3.2], [10.0, 0.0, 3.2], [0.0, 0.0, 5.2]]

## Comet Chase: ellipses around the planet [half length, half width, laps a second, turn of the ellipse a second, start]
const ORBITS := [[12.2, 8.6, 0.062, 0.035, 0.0], [11.4, 9.6, -0.055, -0.05, 0.45]]
const PLANET := 4.0
const COMET_R := 1.15
## Trampoline Sky: x, z, size, how fast it throws
const TRAMPS := [[0.0, 0.0, 1.45, 19.5], [-9.0, -5.2, 1.0, 16.5], [9.0, -5.2, 1.0, 16.5], [-9.0, 5.2, 1.0, 16.5], [9.0, 5.2, 1.0, 16.5], [0.0, -10.4, 1.0, 16.5], [0.0, 10.4, 1.0, 16.5],
	[-13.8, 0.0, 0.8, 18.0], [13.8, 0.0, 0.8, 18.0], [-12.6, -12.6, 0.8, 18.0], [12.6, -12.6, 0.8, 18.0], [-12.6, 12.6, 0.8, 18.0], [12.6, 12.6, 0.8, 18.0]]
var comets: Array = []      # { "at": Vector3, "way": Vector3, "wait" (until the next star), "no" (stars so far) }

var stars: Array = []       # { "pos", "gold", "t", "node", "ring", "live" }
var next_star := 0.0
var star_mesh: ArrayMesh
var time := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 10
	points_name = "STARS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 26, 38), Vector3(26, 16, 6), Vector3(0, 13, -26), Vector3(-22, 11, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-7.0, 7.0], "z": [8.0, 14.0]}

func arrange() -> void:
	freeze_until_go = layout == 1
	points_goal = [12, 18, 12][layout]

func build(k: Kit, _round) -> void:
	star_mesh = _make_star()
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 25, 9 + i % 2, sin(a) * 25), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 22)
	match layout:
		0: _garden(k)
		1: _sky(k)
		2: _field(k)

func _garden(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("cfeedd"), Color("b4e3ca"), Mats.MINT)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.MINT)
	for d in DECKS:
		var col: Color = Mats.YELLOW if d[2] > 4.0 else Mats.PURPLE
		k.cyl_plat(Vector3(d[0], d[2] / 2, d[1]), 3.6, d[2], Color("ffe08a") if d[2] > 4.0 else Color("d4c6ff"), Color("fff5c9") if d[2] > 4.0 else Color("e9e1ff"), col, 36)
	for s in [-1, 1]:
		k.bounce_pad(Vector3(-10, 0.1, s * 6.6), Vector2(3.4, 3.4), 15.5, Vector2(0, -s * 3.0))
		k.bounce_pad(Vector3(10, 0.1, s * 6.6), Vector2(3.4, 3.4), 15.5, Vector2(0, -s * 3.0))
		k.bounce_pad(Vector3(0, 0.1, s * 6.6), Vector2(3.4, 3.4), 18.5, Vector2(0, -s * 2.6), Mats.YELLOW)
		k.sweeper(Vector3(s * 12.0, 0, 12.0), 4.4, 0.55, Callable(), 1.1 * s, 0.0, 2, 0.32, Mats.RED, 8.0)
		k.sweeper(Vector3(s * 12.0, 0, -12.0), 4.4, 0.55, Callable(), -1.1 * s, 1.0, 2, 0.32, Mats.RED, 8.0)

## A planet in the middle of a dark floor, and two comets that fly round it, quicker the closer they come.
func _sky(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("8f86e6"), Color("a79cf2"), Mats.PURPLE, "grip")
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.PURPLE)
	for r in [7.2, 11.0, 14.8]:
		k.floor_ring(Vector3(0, 0.02, 0), r, 0.22, Color("d9d2ff"))
	k.root.add_child(World.prop("games", "planet"))
	k.solid([[Mats.ball(2.6, 24), Transform3D(Basis(), Vector3(0, 1.9, 0))], [Mats.tube(PLANET, PLANET, 0.26, 32), Transform3D(Basis(), Vector3(0, 1.95, 0))], [Mats.tube(2.4, 2.0, 0.42, 24), Transform3D(Basis(), Vector3(0, 0.21, 0))]], Transform3D.IDENTITY, true)
	for i in ORBITS.size():
		var g := Node3D.new()
		g.add_child(World.prop("games", "comet"))
		var tail := World.prop("games", "comet_tail")
		k.soft(tail)
		g.add_child(tail)
		var head := SphereShape3D.new()
		head.radius = COMET_R
		var motion := func(t: float) -> Transform3D:
			var at := orbit(i, t)
			var way := (orbit(i, t + 0.05) - at).normalized()
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, 0.22 * sin(t * 4.0 + i)), at)
		k.mover(g, [{"shape": head}], motion, {"power": 8.5, "up": 0.5})
		k.add_hazard(func(t: float) -> Transform3D: return Transform3D(Basis(), orbit(i, t)), [{"c": Vector3.ZERO, "h": Vector3.ONE * COMET_R}], Vector3.ZERO, 16.0)
		comets.append({"at": orbit(i, 0.0), "wait": 0.0, "no": 0})

## Where comet i flies after t seconds. It takes longer over the far end of its way than over the near one.
static func orbit(i: int, t: float) -> Vector3:
	var o: Array = ORBITS[i]
	var a: float = TAU * (o[2] * t * (1.0 + 0.0022 * t) + o[4])
	a -= 0.42 * sin(a)
	# the planet is not in the middle of the ellipse
	var p := Vector2(cos(a) * o[0] + 2.4, sin(a) * o[1]).rotated(o[3] * t)
	if p.length() < PLANET + 1.9:
		p = p.normalized() * (PLANET + 1.9)
	return Vector3(p.x, 1.3 + 0.25 * sin(t * 2.3 + i * 2.0), p.y)

## Trampolines everywhere. The stars hang in the air above them.
func _field(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("cfeedd"), Color("b4e3ca"), Mats.MINT)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.MINT)
	for i in TRAMPS.size():
		var d: Array = TRAMPS[i]
		var at := Vector3(d[0], 0, d[1])
		var toy := World.prop("games", "tramp", Mats.YELLOW if d[2] > 1.2 else [Mats.HOT, Mats.PURPLE, Mats.BLUE][i % 3])
		toy.position = at
		toy.scale = Vector3(d[2], 0.55, d[2])          # low enough to run onto it
		k.root.add_child(toy)
		var cloth := CylinderShape3D.new()
		cloth.radius = 2.36 * d[2]
		cloth.height = 0.2
		k._add_shape(k._surface_body({"bounce": d[3], "push": Vector2.ZERO}), cloth, Transform3D(Basis(), at + Vector3(0, 0.1, 0)))

static func _make_star() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for i in 10:
		var a := PI / 2 + TAU * i / 10.0
		var r := 0.62 if i % 2 == 0 else 0.34
		rim.append(Vector3(cos(a) * r, sin(a) * r, 0))
	for side in [1.0, -1.0]:
		for i in 10:
			var tri := [Vector3(0, 0, 0.24 * side), rim[(i + 1) % 10], rim[i]]
			if side < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		if layout == 2:          # all round the edge, where there is no trampoline
			var side := i % 4
			var along := (i / 4 - (ceili(n / 4.0) - 1) / 2.0) * 3.9
			var at := Vector2(along, 16.1).rotated(side * PI / 2.0)
			out.append({"pos": Vector3(at.x, 1.2, at.y), "yaw": atan2(-at.x, -at.y)})
			continue
		out.append({"pos": Vector3((i % 8 - 3.5) * 2.4, 1.2, 15.0 - (i / 8) * 1.7), "yaw": PI})
	out.shuffle()
	return out

func _drop_star(gold: bool, from := Vector3.ZERO) -> void:
	var p := Vector3(randf_range(-15.5, 15.5), 0.0, randf_range(-15.5, 15.5))
	if layout == 1:
		p = Vector3(clampf(from.x, -HALF + 1.2, HALF - 1.2), 0.0, clampf(from.z, -HALF + 1.2, HALF - 1.2))
	elif layout == 2:
		# above a trampoline or a jump away from it, the golden ones as high as the big one throws
		var d: Array = TRAMPS[0] if gold else TRAMPS[randi() % TRAMPS.size()]
		var off := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 2.6 if gold else 4.2)
		p = Vector3(clampf(d[0] + off.x, -15.5, 15.5), randf_range(4.6, 5.6) if gold else randf_range(2.6, 4.3), clampf(d[1] + off.y, -15.5, 15.5))
	elif gold:
		var d: Array = DECKS[2] if randf() < 0.5 else DECKS[randi() % 2]
		p = Vector3(d[0] + randf_range(-2.0, 2.0), d[2], d[1] + randf_range(-2.0, 2.0))
	else:
		for d in DECKS:
			var off := Vector2(p.x - d[0], p.z - d[1])
			if off.length() < 4.6:
				off = (off.normalized() if off.length() > 0.1 else Vector2(1, 0)) * 5.2
				p = Vector3(d[0] + off.x, 0, d[1] + off.y)
	var col := Color("ffc21a") if gold else Color("ff5fa2")
	var node := kit._mesh(star_mesh, Mats.mat(col, 0.3, 0.0, col, 0.45), Transform3D(Basis(), p + Vector3(0, 18, 0)))
	node.scale = Vector3.ONE * (1.5 if gold else 1.0)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.75
	tm.outer_radius = 0.95
	tm.rings = 28
	kit.soft(node)
	var ring := kit._mesh(tm, Mats.mat(col, 0.6, 0.0, col, 0.5), Transform3D(Basis(), Vector3(p.x, ground(p.x, p.z), p.z) if layout == 2 else p + Vector3(0, 0.08, 0)))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.soft(ring)
	stars.append({"pos": p, "gold": gold, "t": 0.0 if layout != 1 else FALL * 0.7, "node": node, "ring": ring, "after": 0})

## Height of the floor or of the trampoline at this place.
static func ground(x: float, z: float) -> float:
	for d in TRAMPS:
		if Vector2(x - d[0], z - d[1]).length() < 2.36 * d[2]:
			return 0.23
	return 0.08

## The comets sow stars behind them, more of them the more racers there are. Every ninth is a golden one.
func _sow(t: float, dt: float, active: int, gold: bool) -> void:
	for i in comets.size():
		var q: Dictionary = comets[i]
		q.at = orbit(i, t)
		q.wait -= dt
		if q.wait <= 0.0:
			q.wait = clampf(8.0 / maxf(4.0, active), 0.26, 0.8)
			q.no += 1
			_drop_star(q.no % 9 == 0 and gold, orbit(i, t - 0.62) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))

func update(t: float, dt: float, rnd) -> void:
	time += dt
	if rnd.phase == "play" and layout == 1:
		_sow(t, dt, rnd.alive_count(), rnd.play_time > GOLD_FROM)
	elif rnd.phase == "play":
		var active: int = rnd.alive_count()
		next_star -= dt
		if next_star <= 0.0 and stars.size() < 10 + active:
			next_star = clampf(5.0 / maxf(4.0, active), 0.14, 0.9)
			_drop_star(randf() < 0.15 and rnd.play_time > GOLD_FROM)
	var keep := []
	for s in stars:
		s.t += dt
		var k := clampf(s.t / FALL, 0.0, 1.0)
		s.node.position = s.pos + Vector3(0, 1.0 + (17.0 if layout != 1 else 2.0) * (1.0 - k * k) + (sin(time * 3.0 + s.pos.x) * 0.12 if k >= 1.0 else 0.0), 0)
		s.node.rotation.y = time * 2.4 + s.pos.z
		s.ring.scale = Vector3.ONE * lerpf(2.2, 1.0, k)
		var left: float = LIFE + FALL - s.t
		s.node.visible = left > 2.0 or fmod(left, 0.3) > 0.12          # blink before it goes
		var gone: bool = left <= 0.0 or rnd.phase == "over"
		if not gone and k > 0.75:
			# the closest one gets it
			var who: Contestant = null
			var near := 1.35 if layout != 2 else 1.6          # in the air it is harder to aim
			for c in rnd.contestants:
				if c.hidden_out or c.status != "active" or c.state == "tumble":
					continue
				var d: float = c.global_position.distance_to(s.pos + Vector3(0, 0.95, 0))
				if d < near:
					near = d
					who = c
			if who:
				rnd.add_points(who, 3 if s.gold else 1)
				Fx.confetti(s.pos + Vector3(0, 1, 0), 12 if s.gold else 5, 1.5)
				gone = true
		if gone:
			s.node.queue_free()
			s.ring.queue_free()
		else:
			keep.append(s)
	stars = keep

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and (b.memo.hold <= 0.0 or not stars.has(b.memo.get("star"))):
		var best = null
		var best_cost := INF
		if b.memo.get("star") != null:
			b.memo.star.after -= 1
		for s in stars:
			var d := Vector2(s.pos.x - p.x, s.pos.z - p.z).length()
			var cost: float = d + randf() * 6.0 * (1.2 - b.p.skill)
			if layout > 0:
				cost *= 0.65 if s.gold else 1.0
			elif s.gold:
				cost = cost * 0.7 + (0.0 if absf(p.y - 0.85 - s.pos.y) < 1.5 else 9.0)
			cost += 1.7 * s.after          # others are after that one already
			if FALL + LIFE - s.t < d / 7.5:
				continue
			if cost < best_cost:
				best_cost = cost
				best = s
		if best != null:
			best.after += 1
		b.memo.star = best
		b.memo.hold = randf_range(0.5, 1.4)
	var star = b.memo.get("star")
	if star == null:
		return b.idle_around(dt, {"x": [-13.0, 13.0], "z": [-13.0, 13.0]})
	var goal := Vector2(star.pos.x, star.pos.z)
	if layout == 1:
		return _chase(b, p, goal, t, think)
	if layout == 2:
		return _bounce(b, p, star, think)
	if star.pos.y > 1.0 and p.y - 0.85 < star.pos.y - 1.0 and b.c.grounded:
		# take the nearer bounce pad up to the deck
		for d in DECKS:
			if Vector2(d[0], d[1]).distance_to(goal) < 3.7:
				goal = Vector2(d[0], 6.6 if p.z > 0 else -6.6)
	elif star.pos.y < 1.0 and p.y < 2.0:
		goal = _around_decks(Vector2(p.x, p.z), goal)
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and m.length() > 0.2:
		var hz: Dictionary = b.hazard_check(p, m.normalized(), 8.0, t)
		if hz.t >= 0.0 and hz.t < 0.3:
			b.jump()
	if think and b.c.grounded and Vector2(b.c.linear_velocity.x, b.c.linear_velocity.z).length() < 1.0 and m.length() > 0.5:
		b.stuck_t += 0.1
		if b.stuck_t > 0.8:
			b.stuck_t = 0.0
			b.memo.hold = 0.0
			b.jump()
	return m

## Steps to the side when a deck stands between a bot and its goal.
func _around_decks(p: Vector2, goal: Vector2) -> Vector2:
	var way := goal - p
	for d in DECKS:
		var c := Vector2(d[0], d[1])
		var k := clampf((c - p).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := p + way * k
		if k > 0.0 and k < 1.0 and near.distance_to(c) < 4.3:
			var side := (near - c).normalized() if near.distance_to(c) > 0.05 else way.orthogonal().normalized()
			return c + side * 5.4
	return goal

## Comet Chase: straight to the star, round the planet and out of the way of a comet.
func _chase(b, p: Vector3, goal: Vector2, t: float, think: bool) -> Vector2:
	var me := Vector2(p.x, p.z)
	var way := goal - me
	var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
	var near := me + way * k
	if k > 0.0 and k < 1.0 and near.length() < PLANET + 0.8:
		goal = (near.normalized() if near.length() > 0.05 else way.orthogonal().normalized()) * (PLANET + 2.0)
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	for i in comets.size():
		var c3 := orbit(i, t + 0.35)
		var off := me + m * 2.5 - Vector2(c3.x, c3.z)
		var fly := orbit(i, t + 0.4) - c3
		if off.length() < 2.9 and b.p.skill > randf() * 0.4 and off.dot(Vector2(fly.x, fly.z)) > -0.02:
			# a step to the side it is not flying to
			var side := Vector2(fly.x, fly.z).orthogonal().normalized()
			return side * signf(side.dot(me - Vector2(c3.x, c3.z)) + 0.001)
	if think:
		b.hop(m, t)
	return m

## Trampoline Sky: run onto the trampoline below the star, and steer to it in the air.
func _bounce(b, p: Vector3, star: Dictionary, think: bool) -> Vector2:
	var me := Vector2(p.x, p.z)
	var goal := Vector2(star.pos.x, star.pos.z)
	if not b.c.grounded and p.y > 1.7 or star.pos.y < 1.2:
		return b.seek(goal.x, goal.y, 1.0)
	var best := goal
	var cost := INF
	for d in TRAMPS:
		var at := Vector2(d[0], d[1])
		var high: float = d[3] * d[3] / 53.0
		var far := at.distance_to(goal)
		var k := me.distance_to(at) * 0.6 + maxf(0.0, far - 1.5) * 2.0 + (30.0 if high < star.pos.y - 0.4 else 0.0)
		if k < cost:
			cost = k
			best = at + (goal - at).limit_length(1.2 * d[2])
	if think and b.c.grounded and me.distance_to(best) < 0.5:
		b.memo.hold = 0.0
	return b.seek(best.x, best.y, b.p.speed)
