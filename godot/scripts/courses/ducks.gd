extends Course
## Chase: wind-up ducks waddle about and run from everybody. Touch one to catch it. Gold ducks are quicker and count three times.

const HALF := 18.0
const BUSHES := [[-9.5, -9.5, 2.1], [9.5, -9.5, 2.1], [-9.5, 9.5, 2.1], [9.5, 9.5, 2.1], [0.0, 0.0, 3.0]]
const SCARE := 6.0
const REACH := 1.35
const FLOCK := 14

## { "p": Vector2, "dir": Vector2, "gold", "wind" (0..1, how much spring is left), "away" (s until it is back), "wander", "node", "key", "bob" }
var ducks: Array = []
var meshes: Array = []
var time := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 7
	points_name = "DUCKS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 26, 38), Vector3(28, 14, 6), Vector3(0, 10, -28), Vector3(-24, 9, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [6.0, 14.0]}

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("fff0d2"), Color("ffe3b0"), Mats.ORANGE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.ORANGE)
	for b in BUSHES:
		_bush(k, Vector3(b[0], 0, b[1]), b[2])
	for s in [-1, 1]:
		k.sweeper(Vector3(s * 9.5, 0, 0), 4.6, 0.55, Callable(), 1.15 * s, 0.0, 1, 0.32, Mats.RED, 8.0)
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		k.cyl_plat(Vector3(0, -0.46, s * 11.0), 3.4, 1.0, Color("9fe6ff"), Color("c8f4ff"), Mats.BLUE, 32)      # paddling pools
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	meshes = [_duck(false), _duck(true)]
	var key := Mats.toy_mesh([
		[Mats.tube(0.05, 0.05, 0.3), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.12)), Color("e7e9f5")],
		[Mats.rbox(Vector3(0.62, 0.22, 0.09), 0.09), Transform3D(Basis(), Vector3(0, 0, -0.3)), Mats.RED]])
	for i in FLOCK:
		var node := k._mesh(meshes[0], Mats.paint())
		var kn := k._mesh(key, Mats.paint(), Transform3D(Basis(), Vector3(0, 0.72, -0.6)), node)
		ducks.append({"p": Vector2.ZERO, "dir": Vector2.from_angle(randf() * TAU), "gold": false, "wind": 1.0, "away": 0.0, "wander": randf() * TAU, "node": node, "key": kn, "bob": randf() * 9.0, "fast": 0.0})
		_place(ducks[i], [])

func _bush(k: Kit, p: Vector3, r: float) -> void:
	var parts := []
	var green := [Color("3ccf7a"), Color("5fe08f"), Color("2fb868")]
	parts.append([Mats.ball(r, 22), Transform3D(Basis.from_scale(Vector3(0.98, 0.62, 0.98)), p + Vector3(0, 0.35, 0)), green[0]])
	for i in 6:
		var a := TAU * i / 6.0
		parts.append([Mats.ball(r * 0.44, 14), Transform3D(Basis(), p + Vector3(cos(a) * r * 0.66, 0.45, sin(a) * r * 0.66)), green[1 + i % 2]])
		parts.append([Mats.ball(0.2, 10), Transform3D(Basis(), p + Vector3(cos(a + 0.5) * r * 0.62, r * 0.52 + 0.25, sin(a + 0.5) * r * 0.62)), [Mats.EDGE, Mats.YELLOW, Color.WHITE][i % 3]])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.98
	cyl.height = 2.6
	k._add_shape(k.statics, cyl, Transform3D(Basis(), p + Vector3(0, 1.0, 0)))

static func _duck(gold: bool) -> ArrayMesh:
	var body := Color("ffb300") if gold else Color("ffe14d")
	var wing := Color("ff8a00") if gold else Color("ffc928")
	var beak := Color("ff3d6e") if gold else Color("ff7a1a")
	var parts := [
		[Mats.ball(0.55, 18), Transform3D(Basis.from_scale(Vector3(0.95, 0.8, 1.2)), Vector3(0, 0.6, 0)), body],
		[Mats.ball(0.37, 16), Transform3D(Basis(), Vector3(0, 1.22, 0.34)), body],
		[Mats.ball(0.2, 12), Transform3D(Basis.from_scale(Vector3(1.15, 0.45, 1.3)), Vector3(0, 1.16, 0.74)), beak],
		[Mats.tube(0.24, 0.02, 0.5, 10), Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 0.86, -0.62)), body]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.07, 8), Transform3D(Basis(), Vector3(s * 0.17, 1.32, 0.64)), Color("2a1f4d")])
		parts.append([Mats.ball(0.34, 12), Transform3D(Basis.from_scale(Vector3(0.35, 0.7, 1.15)), Vector3(s * 0.5, 0.68, -0.06)), wing])
		parts.append([Mats.ball(0.17, 10), Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.5)), Vector3(s * 0.24, 0.09, 0.1)), beak])
	if gold:
		parts.append([Mats.tube(0.2, 0.26, 0.22, 8), Transform3D(Basis(), Vector3(0, 1.62, 0.3)), Color("fff3b8")])
	return Mats.toy_mesh(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 15.8, 1.2, sin(a) * 15.8), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

## Puts a duck back in play, as far from everybody as a few tries can find.
func _place(d: Dictionary, list: Array) -> void:
	var best := Vector2.ZERO
	var room := -1.0
	for i in 8:
		var p := Vector2(randf_range(-13, 13), randf_range(-13, 13))
		var near := 9.0
		for b in BUSHES:
			near = minf(near, p.distance_to(Vector2(b[0], b[1])) - b[2] - 0.6)
		for c in list:
			if not c.hidden_out and c.status == "active":
				near = minf(near, p.distance_to(Vector2(c.global_position.x, c.global_position.z)))
		if near > room:
			room = near
			best = p
	d.p = best
	d.gold = randf() < 0.14
	d.wind = 1.0
	d.bob = 0.0
	d.born = 0.0
	d.node.mesh = meshes[1 if d.gold else 0]

func update(_t: float, dt: float, rnd) -> void:
	time += dt
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active")
	var wanted := clampi(ceili(racers.size() * 0.45), 5, FLOCK)
	for i in ducks.size():
		var d: Dictionary = ducks[i]
		if d.away > 0.0:
			d.away -= dt
			d.node.visible = false
			if d.away <= 0.0:
				if i >= wanted:
					d.away = 0.5          # fewer racers, fewer ducks
				else:
					_place(d, racers)
			continue
		d.node.visible = true
		_run(d, racers, dt)
		if rnd.phase == "play":
			_catch(d, racers, rnd)

func _run(d: Dictionary, racers: Array, dt: float) -> void:
	var flee := Vector2.ZERO
	var close := SCARE
	for c in racers:
		var off: Vector2 = d.p - Vector2(c.global_position.x, c.global_position.z)
		var l := off.length()
		if l < SCARE and l > 0.01:
			flee += off / l * (SCARE - l) / SCARE
			close = minf(close, l)
	var scared := close < SCARE
	d.wander += randf_range(-3.0, 3.0) * dt
	var want := flee.normalized() if scared else Vector2.from_angle(d.wander)
	# keep off the edge and around the bushes
	for ax in 2:
		var over: float = absf(d.p[ax]) - (HALF - 3.6)
		if over > 0.0:
			want[ax] -= signf(d.p[ax]) * over * 0.9
	for b in BUSHES:
		var off: Vector2 = d.p - Vector2(b[0], b[1])
		var gap: float = off.length() - b[2] - 0.5
		if gap < 1.6:
			var out := off.normalized()
			want += out * (1.6 - gap) * 1.1 + out.orthogonal() * signf(out.orthogonal().dot(d.dir) + 0.001) * 0.5
	if want.length() > 0.05:
		d.dir = Vector2.from_angle(rotate_toward(d.dir.angle(), want.angle(), dt * (6.5 if d.gold else 5.0)))
	# the spring runs down while it flees, so nobody has to chase for ever
	d.wind = clampf(d.wind + (dt * 0.35 if not scared else -dt * (0.3 if d.gold else 0.42)), 0.0, 1.0)
	var speed := 1.5
	if scared:
		speed = (8.4 if d.gold else 7.0) if d.wind > 0.25 else 3.6
	d.fast = lerpf(d.fast, speed, minf(1.0, dt * 6.0))
	d.p += d.dir * d.fast * dt
	d.p = d.p.clamp(Vector2(-HALF + 1.0, -HALF + 1.0), Vector2(HALF - 1.0, HALF - 1.0))
	for b in BUSHES:
		var off: Vector2 = d.p - Vector2(b[0], b[1])
		if off.length() < b[2] + 0.5:
			d.p = Vector2(b[0], b[1]) + off.normalized() * (b[2] + 0.5)
	if scared and randf() < dt * 0.5:
		Sfx.play("quack", Vector3(d.p.x, 0.8, d.p.y), 0.4, 0.12)
	d.bob += dt * (4.0 + d.fast * 1.7)
	d.born = minf(1.0, d.get("born", 1.0) + dt * 3.0)
	var node: MeshInstance3D = d.node
	node.position = Vector3(d.p.x, absf(sin(d.bob)) * 0.05 * (1.0 + d.fast * 0.3), d.p.y)
	node.rotation = Vector3(0, atan2(d.dir.x, d.dir.y), sin(d.bob) * 0.16)
	var s: float = (1.2 if d.gold else 1.0) * (0.2 + 0.8 * ease(d.born, 0.4))
	node.scale = Vector3(s, s, s)
	d.key.rotation.z += dt * (1.0 + 9.0 * d.wind)

func _catch(d: Dictionary, racers: Array, rnd) -> void:
	var who: Contestant = null
	var near := INF
	for c in racers:
		if c.state == "tumble" or c.status != "active":
			continue
		var p: Vector3 = c.global_position
		var l: float = Vector2(p.x - d.p.x, p.z - d.p.y).length() - (0.5 if c.state == "dive" else 0.0)
		if p.y < 2.4 and l < REACH and l < near:
			near = l
			who = c
	if who:
		var at := Vector3(d.p.x, 0.9, d.p.y)
		rnd.add_points(who, 3 if d.gold else 1)
		Sfx.play("quack", at, 0.9, 0.1, 1.25)
		Fx.confetti(at, 14 if d.gold else 6, 1.6)
		d.away = randf_range(0.8, 1.8)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	var me := Vector2(p.x, p.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var mine = b.memo.get("duck")
	if think and (mine == null or ducks[mine].away > 0.0 or b.memo.hold <= 0.0):
		var best = null
		var cost := INF
		for i in ducks.size():
			var d: Dictionary = ducks[i]
			if d.away > 0.0:
				continue
			var k: float = me.distance_to(d.p) * (0.72 if d.gold else 1.0) + d.wind * 3.0 + randf() * 7.0 * (1.2 - b.p.skill)
			if k < cost:
				cost = k
				best = i
		b.memo.duck = best
		b.memo.hold = randf_range(0.8, 2.2)
		mine = best
	if mine == null:
		return b.idle_around(dt, finish_area)
	var d: Dictionary = ducks[mine]
	var far: float = me.distance_to(d.p)
	# aim ahead of it, the better ones a little further
	var goal: Vector2 = d.p + d.dir * d.fast * minf(0.7, far / 9.0) * b.p.skill
	goal = goal.clamp(Vector2(-HALF + 1.2, -HALF + 1.2), Vector2(HALF - 1.2, HALF - 1.2))
	goal = _around(me, goal)
	if think and far < 2.9 and b.c.grounded and randf() < 0.1 * b.p.dive and me.abs()[me.abs().max_axis_index()] < HALF - 5.0:
		b.c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think:
		b.hop(m, t)
	return m

func _around(me: Vector2, goal: Vector2) -> Vector2:
	var way := goal - me
	for b in BUSHES:
		var c := Vector2(b[0], b[1])
		var k := clampf((c - me).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := me + way * k
		if k > 0.0 and k < 1.0 and near.distance_to(c) < b[2] + 0.7:
			var side := (near - c).normalized() if near.distance_to(c) > 0.05 else way.orthogonal().normalized()
			return c + side * (b[2] + 1.6)
	return goal
