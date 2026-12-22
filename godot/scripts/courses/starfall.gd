extends Course
## Points: stars rain on a stepped garden. A ring marks each landing spot. Gold stars land on the high decks.

const LIFE := 9.0
const FALL := 1.6
const HALF := 17.0

## Raised decks: centre x, z and top height. Two bounce pads lead up to each.
const DECKS := [[-10.0, 0.0, 3.2], [10.0, 0.0, 3.2], [0.0, 0.0, 5.2]]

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

func build(k: Kit, _round) -> void:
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
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 22)
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 25, 9 + i % 2, sin(a) * 25), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3])
	star_mesh = _make_star()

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
		out.append({"pos": Vector3((i % 8 - 3.5) * 2.4, 1.2, 15.0 - (i / 8) * 1.7), "yaw": PI})
	out.shuffle()
	return out

func _drop_star(gold: bool) -> void:
	var p := Vector3(randf_range(-15.5, 15.5), 0.0, randf_range(-15.5, 15.5))
	if gold:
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
	var ring := kit._mesh(tm, Mats.mat(col, 0.6, 0.0, col, 0.5), Transform3D(Basis(), p + Vector3(0, 0.08, 0)))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.append({"pos": p, "gold": gold, "t": 0.0, "node": node, "ring": ring})

func update(_t: float, dt: float, rnd) -> void:
	time += dt
	if rnd.phase == "play":
		var active: int = rnd.alive_count()
		next_star -= dt
		if next_star <= 0.0 and stars.size() < 10 + active:
			next_star = clampf(5.0 / maxf(4.0, active), 0.14, 0.9)
			_drop_star(randf() < 0.14)
	var keep := []
	for s in stars:
		s.t += dt
		var k := clampf(s.t / FALL, 0.0, 1.0)
		s.node.position = s.pos + Vector3(0, 1.0 + 17.0 * (1.0 - k * k) + (sin(time * 3.0 + s.pos.x) * 0.12 if k >= 1.0 else 0.0), 0)
		s.node.rotation.y = time * 2.4 + s.pos.z
		s.ring.scale = Vector3.ONE * lerpf(2.2, 1.0, k)
		var left: float = LIFE + FALL - s.t
		s.node.visible = left > 2.0 or fmod(left, 0.3) > 0.12          # blink before it goes
		var gone: bool = left <= 0.0 or rnd.phase == "over"
		if not gone and k > 0.75:
			# the closest one gets it
			var who: Contestant = null
			var near := 1.35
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
		for s in stars:
			var d := Vector2(s.pos.x - p.x, s.pos.z - p.z).length()
			var cost: float = d + randf() * 6.0 * (1.2 - b.p.skill)
			if s.gold:
				cost = cost * 0.7 + (0.0 if absf(p.y - 0.85 - s.pos.y) < 1.5 else 9.0)
			if FALL + LIFE - s.t < d / 7.5:
				continue
			if cost < best_cost:
				best_cost = cost
				best = s
		b.memo.star = best
		b.memo.hold = randf_range(0.5, 1.4)
	var star = b.memo.get("star")
	if star == null:
		return b.idle_around(dt, {"x": [-13.0, 13.0], "z": [-13.0, 13.0]})
	var goal := Vector2(star.pos.x, star.pos.z)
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
