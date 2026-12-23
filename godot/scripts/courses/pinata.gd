extends Course
## Points: paper piñatas swing from candy canes. Run, jump or dive into them until they burst and collect the sweets.

const HALF := 17.0
const TIERS := [[4.6, 2.4], [7.4, 1.2]]          # the stage in the middle: radius, height
const LIFE := 10.0
const MOST := 150
const ROPE := 3.4

## { "hook": Vector3, "len", "drop" (0..1, let down from the hook), "o", "v" (swing), "r", "hp", "full", "gold", "node", "rope", "back", "hits": {}, "hurt" }
var toys: Array = []
## { "p", "v", "gold", "t", "tint", "turn" }
var sweets: Array = []
var pile: MultiMesh
var now := 0.0
var next_puff := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 22
	points_name = "SWEETS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 24, 38), Vector3(26, 12, 8), Vector3(8, 7, -22), Vector3(-22, 9, -4), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [9.0, 14.0]}

static func floor_y(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	for t in TIERS:
		if r < t[0]:
			return t[1]
	return 0.0

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("ffd9b0"), Color("ffc48c"), Mats.ORANGE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.ORANGE)
	k.cyl_plat(Vector3(0, 0.6, 0), TIERS[1][0], 1.2, Color("ffc9e3"), Color("ffe3f1"), Mats.EDGE, 48)
	k.cyl_plat(Vector3(0, 1.2, 0), TIERS[0][0], 2.4, Color("ffe08a"), Color("fff5c9"), Mats.YELLOW, 40)
	for i in 6:
		var a := TAU * i / 6.0 + TAU / 12.0
		_cane(k, Vector3(cos(a), 0, sin(a)) * 15.6, a, [Mats.RED, Mats.MINT, Mats.PURPLE][i % 3])
		var hook := Vector3(cos(a), 0, sin(a)) * 11.6 + Vector3(0, 6.5 + 0.3 * (i % 2), 0)
		_toy(k, hook, 1.0, i % 3, false)
	# the golden one hangs from a tall arch over the stage
	var arch := []
	for i in 45:
		var a := PI * i / 44.0
		arch.append([Mats.ball(0.66, 14), Transform3D(Basis(), Vector3(cos(a) * 16.0, 0.3 + sin(a) * 9.4, 0)), Mats.EDGE if i % 2 else Color("fffaf0")])
	k.overhead.append(k._mesh(Mats.toy_mesh(arch), Mats.paint()))
	k.solid(arch)
	_toy(k, Vector3(0, 9.0, 0), 1.55, 0, true)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		k.bunting(Vector3(s * 16.6, 8.6, -16.0), Vector3(s * 16.6, 8.6, 16.0), 2.2)
		k.balloon(Vector3(s * 24, 9, -8), [Mats.YELLOW, Mats.MINT][(s + 1) / 2])
		k.balloon(Vector3(s * 25, 8, 10), [Mats.BLUE, Mats.EDGE][(s + 1) / 2])
	pile = MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.use_colors = true
	pile.mesh = _sweet()
	pile.instance_count = MOST
	for i in MOST:
		_hide(i)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = pile
	mi.material_override = Mats.paint()
	mi.custom_aabb = AABB(Vector3(-HALF - 6, -8, -HALF - 6), Vector3(HALF + 6, 12, HALF + 6) * 2.0)
	k.root.add_child(mi)
	k.soft(mi)

func _hide(i: int) -> void:
	pile.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
	pile.set_instance_color(i, Color.WHITE)

## A lamp post in the shape of a candy cane that leans over the square.
func _cane(k: Kit, foot: Vector3, a: float, c: Color) -> void:
	var back := Vector3(cos(a), 0, sin(a))
	var parts := [[Mats.tube(0.85, 0.7, 0.4, 20), Transform3D(Basis(), foot + Vector3(0, 0.2, 0)), Mats.YELLOW]]
	for i in 11:
		parts.append([Mats.tube(0.3, 0.3, 0.56, 14), Transform3D(Basis(), foot + Vector3(0, 0.6 + i * 0.56, 0)), c if i % 2 else Color("fffaf0")])
	for i in 11:
		var b := PI * i / 10.0
		var at := foot - back * (2.0 - cos(b) * 2.0) + Vector3(0, 6.7 + sin(b) * 1.5, 0)
		parts.append([Mats.ball(0.32, 12), Transform3D(Basis(), at), c if i % 2 else Color("fffaf0")])
	parts.append([Mats.ball(0.4, 12), Transform3D(Basis(), foot - back * 4.0 + Vector3(0, 6.6, 0)), Mats.YELLOW])
	k.overhead.append(k._mesh(Mats.toy_mesh(parts), Mats.paint()))
	k.solid(parts, Transform3D.IDENTITY, false, 0.6)

func _toy(k: Kit, hook: Vector3, r: float, kind: int, gold: bool) -> void:
	var g := Node3D.new()
	k._mesh(_paper(kind, r, gold, false), Mats.paint(), Transform3D.IDENTITY, g)
	k.soft(k._mesh(_paper(kind, r, gold, true), Mats.paint(), Transform3D.IDENTITY, g))          # fringes are only paper
	var rope := k._mesh(Mats.tube(0.045, 0.045, 1.0, 6), Mats.mat(Color("fffaf0"), 0.8))
	k.soft(rope)
	var no := toys.size()
	var full := 16 if gold else 6
	var d := {"hook": hook, "len": ROPE, "drop": 1.0, "o": Vector2.ZERO, "v": Vector2(randf_range(-2, 2), randf_range(-2, 2)), "r": r, "hp": full, "full": full, "gold": gold, "node": g, "rope": rope, "back": 0.0, "hits": {}, "hurt": 0.0, "turn": randf() * TAU}
	toys.append(d)
	var ball := SphereShape3D.new()
	ball.radius = r
	d.top = {"bounce": 9.0, "push": Vector2.ZERO, "off": hook, "climb": false}          # nobody stands on a piñata
	d.body = k.mover(g, [{"shape": ball}], func(_t: float) -> Transform3D: return _hang(no), {}, d.top)

## Where a piñata hangs right now.
func _hang(no: int) -> Transform3D:
	var d: Dictionary = toys[no]
	if d.back > 0.0:
		return Transform3D(Basis(), Vector3(0, -40, 0))
	var long: float = lerpf(0.4, d.len, d.drop)
	var o: Vector2 = d.o * long
	var at: Vector3 = d.hook + Vector3(o.x, -sqrt(maxf(0.05, long * long - o.length_squared())), o.y)
	var lean := Basis(Quaternion(Vector3.UP, (d.hook - at).normalized()))
	return Transform3D(lean * Basis(Vector3.UP, d.turn), at)

## Rings of paper around a ball; the loose parts are cones and tassels (0), fins (1) or the rays of a sun (2).
static func _paper(kind: int, r: float, gold: bool, loose: bool) -> ArrayMesh:
	var cols: Array = [[Color("ff4d8d"), Color("ffd23f"), Color("3ec8ff"), Color("fffaf0")], [Color("35c98f"), Color("ffd23f"), Color("ff7ab8"), Color("fffaf0")], [Color("ff8c42"), Color("ffe14d"), Color("ff4d6d"), Color("fffaf0")]][kind]
	if gold:
		cols = [Color("ffc21f"), Color("fff1b0"), Color("ff9d1f"), Color("fffaf0")]
	var parts := []
	var bands := 9
	for i in bands:
		var y0 := cos(PI * (i + 1) / bands) * r
		var y1 := cos(PI * i / bands) * r
		var q0 := sqrt(maxf(0.0, r * r - y0 * y0))
		var q1 := sqrt(maxf(0.0, r * r - y1 * y1))
		parts.append([Mats.tube(maxf(q0, 0.05) * 1.02 + 0.07, maxf(q1, 0.02), y1 - y0 + 0.05, 26), Transform3D(Basis(), Vector3(0, (y0 + y1) / 2.0, 0)), cols[i % cols.size()]])
	if not loose:
		return Mats.toy_mesh(parts)
	parts = []
	var cones := []
	match kind:
		0:
			for i in 5:
				var a := TAU * i / 5.0
				cones.append(Vector3(cos(a), 0.1, sin(a)))
			cones.append(Vector3(0, -1, 0))
		1:
			for s in [-1.0, 1.0]:
				parts.append([Mats.ball(r * 0.62, 14), Transform3D(Basis(Vector3.RIGHT, s * 0.75) * Basis.from_scale(Vector3(0.16, 0.5, 1.0)), Vector3(0, s * r * 0.38, -r * 1.32)), cols[2]])
				parts.append([Mats.ball(r * 0.17, 12), Transform3D(Basis(), Vector3(s * r * 0.66, r * 0.28, r * 0.72)), Color("2a1f4d")])
				parts.append([Mats.ball(r * 0.4, 12), Transform3D(Basis(Vector3.BACK, s * 0.5) * Basis.from_scale(Vector3(0.9, 0.16, 0.6)), Vector3(s * r * 1.12, -r * 0.15, 0)), cols[2]])
			parts.append([Mats.ball(r * 0.3, 12), Transform3D(Basis.from_scale(Vector3(1.2, 0.6, 0.6)), Vector3(0, -r * 0.18, r * 0.98)), cols[2]])
		2:
			for i in 8:
				var a := TAU * i / 8.0
				cones.append(Vector3(cos(a), sin(a) * 0.98, 0.0))
			for s in [-1.0, 1.0]:
				parts.append([Mats.ball(r * 0.14, 10), Transform3D(Basis.from_scale(Vector3(0.7, 1.3, 0.6)), Vector3(s * r * 0.3, r * 0.16, r * 0.96)), Color("2a1f4d")])
	for i in cones.size():
		var dir: Vector3 = cones[i].normalized()
		var rot := Basis(Quaternion(Vector3.UP, dir)) if dir.y > -0.99 else Basis(Vector3.RIGHT, PI)
		var long := r * (0.95 if kind == 0 else 0.5)
		parts.append([Mats.tube(r * 0.36, 0.03, long, 14), Transform3D(rot, dir * (r * 0.86 + long / 2.0)), cols[(i + 1) % 3]])
		if kind == 0:
			for j in 5:
				var b := TAU * j / 5.0
				var tip := dir * (r * 0.9 + long)
				parts.append([Mats.tube(0.03, 0.05, r * 0.42, 6), Transform3D(Basis(Vector3(cos(b), 0, sin(b)), 0.35), tip + Vector3(cos(b) * 0.05, -r * 0.2, sin(b) * 0.05)), cols[j % 4]])
	return Mats.toy_mesh(parts)

static func _sweet() -> ArrayMesh:
	var parts := [[Mats.ball(0.24, 12), Transform3D(Basis.from_scale(Vector3(1.2, 1, 1)), Vector3.ZERO), Color.WHITE]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.tube(0.03, 0.2, 0.24, 8), Transform3D(Basis(Vector3.BACK, -s * PI / 2.0), Vector3(s * 0.36, 0, 0)), Color("fff3fa")])
	return Mats.toy_mesh(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 14.2, 1.2, sin(a) * 14.2), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func update(_t: float, dt: float, rnd) -> void:
	now += dt
	for i in toys.size():
		_swing(toys[i], i, dt, rnd)
	_fly(dt, rnd)

func _swing(d: Dictionary, no: int, dt: float, rnd) -> void:
	if d.back > 0.0:
		d.back -= dt
		if d.back <= 0.0:
			d.back = 0.0
			d.drop = 0.0
			d.hp = d.full
			d.o = Vector2.ZERO
			d.v = Vector2(randf_range(-1, 1), randf_range(-1, 1))
			Sfx.play("pop", d.hook, 0.4, 0.05, 1.5)
		else:
			d.node.visible = false
			d.rope.visible = false
			return
	d.node.visible = true
	d.rope.visible = true
	d.drop = minf(1.0, d.drop + dt * 1.1)
	d.body.collision_layer = Kit.L_OBST if d.drop > 0.1 else 0
	# a pendulum: pulled back to the middle, and a breath of wind so it never hangs still
	var wind := Vector2(sin(now * 1.3 + no * 2.1), cos(now * 1.1 + no * 1.7)) * 0.35
	d.v += (-d.o * 7.0 - d.v * 0.75 + wind) * dt
	d.o = (d.o + d.v * dt).limit_length(0.86)
	d.turn += dt * (0.5 + d.v.length() * 0.7)
	d.hurt = maxf(0.0, d.hurt - dt * 5.0)
	var xf := _hang(no)
	var at := xf.origin
	d.top.off = at
	var puff: float = 1.0 + 0.16 * d.hurt
	d.node.scale = Vector3(puff, 2.0 - puff, puff)
	var line: Vector3 = d.hook - at
	d.rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, line.normalized())) * Basis.from_scale(Vector3(1, line.length(), 1)), (d.hook + at) / 2.0)
	if rnd.phase != "play" or d.drop < 0.95:
		return
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or c.state == "tumble" or now < d.hits.get(c, 0.0):
			continue
		var off: Vector3 = at - c.global_position
		# measured from the head to the feet, not from the middle of the racer only
		off.y -= clampf(off.y, -0.45, 0.45)
		if off.length() > d.r + 0.62:
			continue
		d.hits[c] = now + 0.45
		_hit(d, at, c, rnd)
		if d.back > 0.0:
			return

func _hit(d: Dictionary, at: Vector3, c: Contestant, rnd) -> void:
	var push := Vector2(at.x - c.global_position.x, at.z - c.global_position.z)
	push = push.normalized() if push.length() > 0.1 else Vector2.from_angle(randf() * TAU)
	var dive: bool = c.state == "dive"
	d.v += push * (3.4 if dive else 2.2) / (1.6 if d.gold else 1.0)
	d.hurt = 1.0
	d.hp -= 2 if dive else 1
	c.linear_velocity = Vector3(-push.x * 4.5, maxf(c.linear_velocity.y, 3.0), -push.y * 4.5)
	c.model.kick(-3.0)
	Fx.crumbs(at - Vector3(push.x, 0.2, push.y) * d.r, [Mats.EDGE, Mats.YELLOW, Mats.BLUE].pick_random())
	Sfx.play("paper", at, 1.0 if c == rnd.watch else 0.45, 0.1, 0.8 if d.gold else 1.0)
	if c == rnd.watch:
		rnd.jolt("hit", 0.55 if dive else 0.35)
	if d.hp > 0:
		# every hit shakes something loose
		_toss(at, 1, 0)
		return
	_toss(at, 24 if d.gold else 10, 4 if d.gold else 1)
	Fx.confetti(at, 50 if d.gold else 26, 5.0)
	Fx.ring(at, Color("fff4fb"), 5.0, 0.3)
	Sfx.play("burst", at, 1.0, 0.08, 0.8 if d.gold else 1.0)
	if rnd.watch and rnd.watch.global_position.distance_to(at) < 9.0:
		rnd.jolt("land", 0.8)
	if d.gold:
		rnd.announce.emit("SWEETS!", Mats.YELLOW)
	d.back = 9.0 if d.gold else 4.5
	d.body.collision_layer = 0          # it is taken away in one step and must not drag anybody along
	d.hits = {}

func _toss(at: Vector3, n: int, gold: int) -> void:
	for i in n:
		if sweets.size() >= MOST:
			sweets.pop_front()
		var a := randf() * TAU
		var far := randf_range(1.5, 6.0) if n > 1 else randf_range(1.0, 2.5)
		sweets.append({"p": at, "v": Vector3(cos(a) * far, randf_range(3.0, 9.0), sin(a) * far), "gold": i < gold, "t": 0.0, "tint": [Color("ff5c9a"), Color("56b8ff"), Color("5be3a4"), Color("b48cff"), Color("ff9550")].pick_random(), "turn": randf() * TAU})

func _fly(dt: float, rnd) -> void:
	var live: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active" and c.fall_t == 0.0)
	var keep := []
	for s in sweets:
		s.t += dt
		var rest: float = floor_y(s.p.x, s.p.z) + 0.3
		if absf(s.p.x) > HALF or absf(s.p.z) > HALF:
			rest = -20.0
		if s.v != Vector3.ZERO:
			s.v.y -= 24.0 * dt
			s.p += s.v * dt
			if s.p.y < rest and s.v.y < 0.0:
				if s.p.y < rest - 1.0 and rest > 0.0 and s.p.y > -0.5:
					s.v = Vector3(-s.v.x, s.v.y, -s.v.z) * 0.5          # ran into the side of the stage
				else:
					s.p.y = rest
					s.v = Vector3(s.v.x * 0.55, -s.v.y * 0.42, s.v.z * 0.55) if s.v.y < -2.0 else Vector3.ZERO
		if s.t > LIFE or s.p.y < -9.0:
			continue
		var taken := false
		if s.t > 0.35 and rnd.phase == "play":
			for c in live:
				var off: Vector3 = c.global_position - s.p
				if absf(off.y) < 1.5 and Vector2(off.x, off.z).length() < 0.95:
					rnd.add_points(c, 3 if s.gold else 1)
					Sfx.play("chime" if s.gold else "sweet", s.p, 0.8 if c == rnd.watch else 0.25, 0.08)
					Fx.ring(s.p, Color("ffd23f") if s.gold else s.tint, 1.2, 0.2)
					taken = true
					break
		if not taken:
			keep.append(s)
	sweets = keep
	for i in MOST:
		if i >= sweets.size():
			_hide(i)
			continue
		var s: Dictionary = sweets[i]
		var size := (1.5 if s.gold else 1.12) * (1.0 if s.t < LIFE - 2.0 or int(s.t * 8.0) % 2 == 0 else 0.55)
		pile.set_instance_transform(i, Transform3D(Basis(Vector3.UP, s.turn + s.t * 1.6).rotated(Vector3.RIGHT, 0.0 if s.v == Vector3.ZERO else s.t * 9.0).scaled(Vector3.ONE * size), s.p + Vector3(0, 0.08 * sin(s.t * 4.0 + s.turn), 0)))
		pile.set_instance_color(i, Color("ffd02e") if s.gold else s.tint)

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and b.memo.hold <= 0.0 or not b.memo.has("goal"):
		b.memo.hold = randf_range(0.35, 0.8)
		var best := INF
		b.memo.goal = Vector3.ZERO
		b.memo.toy = -1
		for s in sweets:
			if s.t < 0.25 or s.p.y < 0.0:
				continue
			var far: float = p.distance_to(s.p) * (0.6 if s.gold else 1.0) + randf() * 5.0 * (1.1 - b.p.skill) + absf(s.p.y - p.y) * 1.2
			if far < best:
				best = far
				b.memo.goal = s.p
		for i in toys.size():
			var d: Dictionary = toys[i]
			if d.back > 0.0:
				continue
			var at := _hang(i).origin
			var far: float = Vector2(at.x - p.x, at.z - p.z).length() + 3.0 + 3.0 * d.hp / d.full + (2.0 if d.gold else 0.0) + randf() * 3.0
			if far < best:
				best = far
				b.memo.goal = at
				b.memo.toy = i
	var goal: Vector3 = b.memo.goal
	if b.memo.toy >= 0:
		goal = _hang(b.memo.toy).origin
	var off := Vector2(goal.x - p.x, goal.z - p.z)
	var m: Vector2 = off.normalized() * b.p.speed if off.length() > 0.4 else Vector2.ZERO
	var dir := off.normalized()
	if b.memo.toy >= 0 and goal.y > -5.0:
		if off.length() < 2.9 and c.grounded and think and randf() < 0.55:
			b.jump()
		elif not c.grounded and off.length() < 2.6 and c.linear_velocity.y < 6.0 and think and randf() < 0.2 + b.p.dive * 0.4:
			c.input.dive = true
	# up the steps of the stage
	var ahead := p + Vector3(dir.x, 0, dir.y) * 1.1
	if c.grounded and floor_y(ahead.x, ahead.z) > p.y - 0.85 + 0.4 and off.length() > 1.0:
		b.jump()
	# around the posts
	for i in 6:
		var a := TAU * i / 6.0 + TAU / 12.0
		var post := Vector2(cos(a), sin(a)) * 15.6 - Vector2(p.x, p.z)
		if post.length() < 1.7 and post.dot(m) > 0.0:
			m = post.orthogonal().normalized() * signf(post.orthogonal().dot(m) + 0.001) * m.length()
	if think:
		b.hop(m, t)
	return m
