extends Course
## Survival: a big round raft tips towards wherever the crowd stands, and the swell grows. Beach balls roll about on it.

const R := 13.0
const MAX_TILT := 0.42
const BALL_R := 1.5

var tilt := Vector2.ZERO          # points downhill, length in radians
var tilt_v := Vector2.ZERO
var crowd := Vector2.ZERO
var deck := {"conveyor": Vector3.ZERO, "slip": 0.6}
var balls: Array = []             # { "p", "v", "state", "t", "y", "spin", "body" }
var now := 0.0
var play := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -7.0
	duration = 90.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(26, 13, 0), Vector3(0, 9, -26), Vector3(-22, 8, 0), Vector3(0, 10, 22)]
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func basis() -> Basis:
	var a := tilt.length()
	if a < 0.0005:
		return Basis()
	return Basis(Vector3(tilt.y, 0, -tilt.x) / a, a)

func build(k: Kit, _round) -> void:
	var g := Node3D.new()
	k._mesh(Mats.tube(R - 0.1, R, 0.6, 56), Mats.mat(Color("ffdca6"), 0.6), Transform3D(Basis(), Vector3(0, -0.3, 0)), g)
	var ring := TorusMesh.new()
	ring.inner_radius = R - 0.9
	ring.outer_radius = R + 0.55
	ring.rings = 56
	ring.ring_segments = 14
	k._mesh(ring, Mats.tex_mat(Mats.stripe_tex(Mats.RED, Color.WHITE, 8, true), 0.35, Color.WHITE, true), Transform3D(Basis(), Vector3(0, -0.78, 0)), g)
	var parts := [[Mats.tube(0.5, 0.35, 7.0, 16), Transform3D(Basis(), Vector3(0, 3.5, 0)), Color("fffaf0")], [Mats.ball(0.55), Transform3D(Basis(), Vector3(0, 7.2, 0)), Mats.YELLOW],
		[Mats.tube(1.1, 0.8, 0.7, 24), Transform3D(Basis(), Vector3(0, 0.3, 0)), Mats.BLUE]]
	# a little striped pennant, wide at the mast
	for i in 5:
		var tall := 1.7 - i * 0.32
		parts.append([Mats.rbox(Vector3(0.62, tall, 0.12), 0.05), Transform3D(Basis(), Vector3(0.6 + i * 0.56, 6.0, 0)), Mats.EDGE if i % 2 == 0 else Color.WHITE])
	# seams between the planks, and a ring that shows how far the middle is
	for i in 11:
		var x := (i - 5) * 2.3
		parts.append([Mats.rbox(Vector3(0.12, 0.03, 2.0 * sqrt((R - 0.9) * (R - 0.9) - x * x)), 0.01), Transform3D(Basis(), Vector3(x, 0.005, 0)), Color("e0a660")])
	for i in 28:
		var a := TAU * i / 28.0
		parts.append([Mats.rbox(Vector3(1.0, 0.04, 0.4), 0.02), Transform3D(Basis(Vector3.UP, -a - PI / 2), Vector3(cos(a), 0, sin(a)) * 7.0 + Vector3(0, 0.02, 0)), Mats.RED if i % 2 else Color.WHITE])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var floor_s := CylinderShape3D.new()
	floor_s.radius = R
	floor_s.height = 1.0
	var mast := CylinderShape3D.new()
	mast.radius = 0.7
	mast.height = 7.0
	k.mover(g, [{"shape": floor_s, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}, {"shape": mast, "xf": Transform3D(Basis(), Vector3(0, 3.5, 0))}],
		func(_t: float) -> Transform3D: return Transform3D(basis(), Vector3.ZERO), {}, deck)
	k._mesh(Mats.ball(5.0, 28), Mats.tex_mat(Mats.stripe_tex(Mats.BLUE, Color.WHITE, 6), 0.35), Transform3D(Basis(), Vector3(0, -6.2, 0)))
	for i in 5:
		_ball(k, i)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -3, s * (R + 9)), 0.0 if s < 0 else PI, 22)
	for i in 8:
		var a := TAU * i / 8.0
		k.balloon(Vector3(cos(a) * 21, 7 + i % 2, sin(a) * 21), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4])

func _ball(k: Kit, i: int) -> void:
	var b := {"p": Vector2.ZERO, "v": Vector2.ZERO, "state": "wait", "t": -6.0 - 14.0 * i, "y": -30.0, "spin": Basis()}
	var g := Node3D.new()
	k._mesh(Mats.ball(BALL_R, 26), Mats.tex_mat(Mats.stripe_tex([Mats.HOT, Mats.ORANGE, Mats.RED][i % 3], Color.WHITE, 6), 0.35, Color.WHITE, true), Transform3D.IDENTITY, g)
	var sh := SphereShape3D.new()
	sh.radius = BALL_R
	b.body = k.mover(g, [{"shape": sh}], func(_t: float) -> Transform3D: return Transform3D(b.spin, _ball_at(b, 0.0)), {"power": 10.0, "up": 0.5})
	k.add_hazard(func(t: float) -> Transform3D: return Transform3D(Basis(), _ball_at(b, clampf(t - now, 0.0, 0.8))), [{"c": Vector3.ZERO, "h": Vector3(BALL_R, BALL_R, BALL_R)}], Vector3.ZERO, R)
	balls.append(b)

func _ball_at(b: Dictionary, ahead: float) -> Vector3:
	var p: Vector2 = b.p + b.v * ahead
	return basis() * Vector3(p.x, BALL_R + b.y, p.y)

func spawns(n: int) -> Array:
	return Course.ring_spawns(n, 1.2, 10.0)

func update(t: float, dt: float, rnd) -> void:
	now = t
	var sum := Vector2.ZERO
	var n := 0
	for c in rnd.contestants:
		if not c.hidden_out and c.grounded and c.global_position.y > -5.0:
			sum += Vector2(c.global_position.x, c.global_position.z)
			n += 1
	crowd = crowd.lerp(sum / (R * maxf(n, 1.0)) * n / (n + 5.0), minf(1.0, dt * 3.0))
	if rnd.phase == "play":
		play += dt
	# fewer racers have more room, so their waves grow faster
	var ease_in := clampf(2.1 - n / 22.0, 1.0, 1.8)
	# the swell goes round slowly and gets stronger
	var power := minf(0.42, 0.05 + 0.0044 * play * ease_in) if rnd.phase == "play" else 0.03
	var swell := Vector2.from_angle(play * 0.42 + sin(play * 0.31) * 2.0) * power * (0.72 + 0.28 * sin(play * 1.7))
	var want := (crowd * 0.5 + swell).limit_length(MAX_TILT)
	tilt_v += ((want - tilt) * 7.0 - tilt_v * 3.2) * dt
	tilt = (tilt + tilt_v * dt).limit_length(MAX_TILT)
	var down := tilt.normalized()
	var slide := maxf(0.0, tilt.length() - 0.06) * 14.5
	deck.conveyor = Vector3(down.x, 0, down.y) * slide
	for b in balls:
		_roll(b, dt, rnd.phase == "play")

func _roll(b: Dictionary, dt: float, live: bool) -> void:
	b.t += dt if live else 0.0
	match b.state:
		"wait":
			b.y = -40.0
			if b.t > 0.0:
				b.state = "drop"
				b.t = 0.0
				b.p = Vector2.from_angle(randf() * TAU) * randf_range(2.5, 5.0)
				b.v = Vector2.ZERO
				b.y = 16.0
				Sfx.play("whistle", Vector3(b.p.x, 4, b.p.y), 0.35)
		"drop":
			b.y = maxf(0.0, 16.0 - 11.0 * b.t * b.t)
			if b.y <= 0.0:
				b.state = "roll"
				Sfx.play("bounce", Vector3(b.p.x, 0, b.p.y), 0.8, 0.05, 0.8)
				Fx.dust(null, Vector3(b.p.x, 0.1, b.p.y))
		"roll":
			b.v = (b.v + tilt * 17.0 * dt).limit_length(9.5)
			b.v -= b.v * 0.12 * dt
			var off: float = b.p.length()
			if off < BALL_R + 0.75 and b.v.dot(b.p) < 0.0:
				b.v = b.v.bounce(b.p / maxf(off, 0.01)) * 0.8        # off the mast
			b.p += b.v * dt
			b.spin = (Basis(Vector3(b.v.y, 0, -b.v.x).normalized(), b.v.length() * dt / BALL_R) * b.spin).orthonormalized() if b.v.length() > 0.05 else b.spin
			if off > R + 0.4:
				b.state = "off"
				b.t = 0.0
		"off":
			b.p += b.v * dt
			b.y = -13.0 * b.t * b.t
			if b.t > 1.3:
				Fx.splash(Vector3(b.p.x, sea_y + 0.4, b.p.y))
				b.state = "wait"
				b.t = -randf_range(1.0, 3.0)

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	var me := Vector2(p.x, p.z)
	if think:
		b.memo.lag = b.memo.get("lag", Vector2.ZERO).lerp(tilt, 0.12 + 0.3 * b.p.skill)
		b.retarget_t -= 0.1
		if not (b.target is Vector2) or b.retarget_t <= 0.0:
			b.target = Vector2.from_angle(randf() * TAU) * randf_range(1.5, 8.0 - 3.0 * b.p.caution)
			b.retarget_t = randf_range(1.5, 4.0)
	if not (b.target is Vector2):
		return Vector2.ZERO
	# lean uphill, but not all the way to the other edge
	var goal: Vector2 = (b.target - b.memo.get("lag", Vector2.ZERO) * (9.0 + 14.0 * b.p.skill)).limit_length(9.5)
	var far := goal - me
	var m: Vector2 = far.normalized() * minf(1.0, far.length() * 0.45) * (0.45 + 0.5 * minf(1.0, tilt.length() * 5.0)) if far.length() > 0.7 else Vector2.ZERO
	var slide := Vector2(deck.conveyor.x, deck.conveyor.z) / 8.2
	m = (m - slide * (0.35 + 0.65 * b.p.skill)).limit_length(1.0)
	if think:
		b.memo.erase("dodge")
		var v := Vector2(b.c.linear_velocity.x, b.c.linear_velocity.z)
		var hz: Dictionary = b.hazard_check(p, v.normalized() if v.length() > 0.3 else Vector2.ZERO, v.length(), t)
		if hz.t >= 0.0 and randf() > b.p.mistake * 2.0:
			var near: Dictionary = balls[0]
			for ball in balls:
				if ball.p.distance_to(me) < near.p.distance_to(me):
					near = ball
			var side: Vector2 = near.v.orthogonal().normalized() if near.v.length() > 0.5 else (me - near.p).normalized()
			if side.dot(me - near.p) < 0.0:
				side = -side
			b.memo.dodge = (side - me / R * 0.4).normalized()
	if b.memo.has("dodge"):
		return b.memo.dodge
	return m
