extends Course
## Boss: King Crab against everybody. His claws slam down where the red circles are, and then they are stuck in the
## sand for a moment: that is when they can be bopped. Enough bops make him dizzy, and then his face is worth more.
## Layout 1: he does not stay where he is, but walks round the beach.
## Layout 2: little crabs run about and pinch. A claw that comes down near them throws them on their backs.

const R := 15.0
const HOME := Vector3(0, -1.2, -21.5)
const REST := Vector3(0, -1.6, -17.0)          # dizzy, chin on the beach
const BLAST := 3.0
const WAVE := 8.6
const ARM := 25.0
const SWEEP_T := 2.5
## Round the Beach: how far to either side he walks (rad), how fast.
const FAR := 1.75
const STEP := 0.62
## Little Crabs: how many there are, how fast, how close they pinch, how long they lie on their backs.
const LITTLE := 7
const SCUTTLE := 4.6
const PINCH := 1.35
const BELLY_UP := 5.5

## { "side", "state", "t", "p", "from", "goal", "yaw", "node", "body", "arm": [], "bopped": {}, "who" }
var claws: Array = []
var waves: Array = []             # { "p", "t", "hit": {}, "node" }
var warn: Array = []              # [ring, disc] for each claw
var boom := {"on": false, "t0": 0.0, "dir": 1.0, "node": null, "wind": 0.0}
var now := 0.0
var next_t := 1.6
var anger := 0
var hits := 0.0
var need := 30.0
var dizzy := 0.0
var lean := 0.0                   # 0 upright, 1 lying on the beach
var flinch := 0.0
var cool := {}                    # racer -> when it can bop the face again
var body: Node3D
var eyes: Array = []
var stars: Node3D
var look := Vector3.ZERO
var slipping := {}                # racer under a claw -> { how much longer nothing holds it, which way it goes }
var limbs: Array = []             # everything solid on claws and arms
var probe := PhysicsShapeQueryParameters3D.new()
var turn := 0.0                   # where on the edge of the beach he stands
var turn_to := 0.0
var walk_t := 7.0
var little: Array = []            # { "p", "dir", "state": gone, dig, run, back, "t", "node", "roll" }
var ouch := {}                    # racer -> when it can be pinched again

func _init() -> void:
	mode = "points"
	points_goal = 20
	points_name = "BOPS"
	probe.shape = CapsuleShape3D.new()
	probe.shape.radius = 0.28
	probe.shape.height = 1.05
	probe.collision_mask = Kit.L_OBST
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 22, 34), Vector3(22, 9, 4), Vector3(0, 5, -4), Vector3(-20, 8, 2), Vector3(0, 11, 24)]
	finish_area = {"x": [-7.0, 7.0], "z": [4.0, 11.0]}

## From the King's own place, as if he stood at the far end, to where he really is.
func _here(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, turn)

func build(k: Kit, _round) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), R, 1.0, Color("ffe9bd"), Color("fff3d4"), Mats.ORANGE, 56)
	k.floor_ring(Vector3(0, 0.01, 0), 5.0, 0.5, Color("ffd18a"))
	k.floor_ring(Vector3(0, 0.01, 0), 11.0, 0.5, Color("ffd18a"))
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.ORANGE)
	for s in [-1, 1]:
		if layout == 1:
			# out of his way
			k.bleachers(Vector3(s * 14.0, -2, R + 9.5), PI - s * 0.45, 20)
		else:
			k.bleachers(Vector3(s * (R + 7), -2, 3), -PI / 2 * s, 22)
		k.balloon(Vector3(s * 19, 9 if layout != 1 else 16, -8), [Mats.YELLOW, Mats.EDGE][(s + 1) / 2])
		k.balloon(Vector3(s * 22, 7, 14), [Mats.BLUE, Mats.MINT][(s + 1) / 2])
	_king(k)
	for s in [-1.0, 1.0]:
		_claw(k, s)
	_boom(k)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 8
	for i in 3:
		var n := k._mesh(tm, Mats.glow(Color(1.0, 0.9, 0.6, 0.8)))
		n.visible = false
		waves.append({"p": Vector3.ZERO, "t": 99.0, "hit": {}, "node": n})
	for i in 2:
		var ring := k._mesh(tm, _flat(Color(1.0, 0.16, 0.25, 0.95)))
		var disc := k._mesh(Mats.tube(1.0, 1.0, 0.02, 40), _flat(Color(1.0, 0.2, 0.3, 0.42)))
		warn.append([ring, disc])
	if layout == 2:
		for i in LITTLE:
			var n := World.prop("tricks", "crabling", [Color("ff8c33"), Color("57c7ff"), Color("ff6fae"), Color("36d6a8")][i % 4])
			k.root.add_child(n)
			k.soft(n)
			n.visible = false
			little.append({"p": Vector2.ZERO, "dir": 0.0, "state": "gone", "t": 1.0 + i * 0.8, "node": n, "roll": 0.0, "hop": 0.0})

static func _flat(c: Color) -> StandardMaterial3D:
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m

func _king(k: Kit) -> void:
	var red := Color("ff5648")
	var dark := Color("e23a45")
	var cream := Color("ffe2c2")
	var parts := [[Mats.ball(6.0, 36), Transform3D(Basis.from_scale(Vector3(1.12, 0.74, 0.8)), Vector3(0, 3.4, 0)), red],
		[Mats.ball(5.4, 30), Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 0.8)), Vector3(0, 1.7, 0.95)), cream]]
	for b in [[-4.2, 5.6, 1.5, 0.62], [4.0, 5.9, 1.4, 0.5], [-2.6, 6.9, 1.3, 0.42], [2.9, 7.0, 1.0, 0.55], [5.0, 4.4, 2.2, 0.4], [-5.2, 4.0, 2.1, 0.46]]:
		parts.append([Mats.ball(b[3], 12), Transform3D(Basis(), Vector3(b[0], b[1], b[2])), Color("ff8a6b")])
	# cheeks, mouth and a seaweed moustache
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.75, 14), Transform3D(Basis.from_scale(Vector3(1, 0.7, 0.4)), Vector3(s * 3.5, 3.6, 4.05)), Color("ff9aa8")])
		for i in 4:
			parts.append([Mats.ball(0.72 - i * 0.12, 12), Transform3D(Basis.from_scale(Vector3(1.35, 0.8, 0.7)), Vector3(s * (0.55 + i * 0.72), 3.15 - 0.12 * i + 0.09 * i * i, 4.72 - i * 0.2)), Color("2fb868") if i % 2 == 0 else Color("55d68c")])
		for i in 3:
			var a: float = -0.35 + i * 0.5
			parts.append([Mats.tube(0.34, 0.6, 5.2, 10), Transform3D(Basis(Vector3.BACK, s * (0.75 + i * 0.1)) * Basis(Vector3.RIGHT, a - 0.3), Vector3(s * 7.0, 0.4, -1.6 + i * 1.8)), dark])
		parts.append([Mats.tube(0.32, 0.4, 2.2, 12), Transform3D(Basis(Vector3.BACK, -s * 0.14), Vector3(s * 1.75, 8.0, 1.7)), dark])
	parts.append([Mats.ball(0.75, 14), Transform3D(Basis.from_scale(Vector3(1.5, 0.55, 0.5)), Vector3(0, 2.1, 4.75)), Color("7a1f3d")])
	# the crown: a sand castle dipped in gold
	parts.append([Mats.tube(1.75, 1.9, 0.9, 24), Transform3D(Basis(), Vector3(0, 8.1, -0.6)), Mats.YELLOW])
	for i in 7:
		var a := TAU * i / 7.0
		parts.append([Mats.tube(0.42, 0.0, 1.35, 10), Transform3D(Basis(), Vector3(cos(a) * 1.55, 9.15, sin(a) * 1.55 - 0.6)), Mats.YELLOW])
		parts.append([Mats.ball(0.24, 10), Transform3D(Basis(), Vector3(cos(a) * 1.55, 9.85, sin(a) * 1.55 - 0.6)), [Mats.EDGE, Mats.BLUE, Mats.MINT][i % 3]])
	var g := Node3D.new()
	k.toy("crab", Vector3.ZERO, Color.WHITE, g)
	for s in [-1.0, 1.0]:
		var e := k.toy("crab_eye", Vector3(s * 1.95, 9.5, 1.8), Color.WHITE, g)
		# the heavy lid does not turn with the eye
		k.toy("crab_lid", Vector3(s * 1.95, 9.5, 1.8), Color.WHITE, g).rotation = Vector3(-0.12, 0, -s * 0.30)
		eyes.append(e)
	body = k.mover(g, k.fit(parts, Transform3D.IDENTITY, 1.4), func(t: float) -> Transform3D: return _king_at(t))
	body.set_meta("fence", true)          # nobody walks on the King
	k.soft(g)
	stars = Node3D.new()
	k.root.add_child(stars)
	for i in 5:
		var a := TAU * i / 5.0
		k._mesh(Mats.toy_mesh([[Mats.ball(0.5, 10), Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3.ZERO), Mats.YELLOW], [Mats.ball(0.24, 8), Transform3D(Basis(), Vector3(0, 0, 0.18)), Color.WHITE]]), Mats.paint(), Transform3D(Basis(), Vector3(cos(a) * 3.6, 0.3 * sin(a * 2.0), sin(a) * 3.6)), stars)

func _king_at(t: float) -> Transform3D:
	var bob := sin(t * 1.7) * 0.22 * (1.0 - lean)
	var roll := 0.0
	if turn != turn_to and dizzy <= 0.0:
		# from one row of legs to the other
		bob = absf(sin(t * 7.0)) * 0.55
		roll = sin(t * 7.0) * 0.07
	var p := HOME.lerp(REST, lean) + Vector3(sin(t * 0.8) * 0.8 * (1.0 - lean), bob - flinch * 0.5, 0)
	return Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.from_euler(Vector3(0.62 * lean, sin(t * 0.8) * 0.06, sin(t * 6.0) * 0.05 * lean + sin(t * 1.1) * 0.025 + roll)), p)

static func _claw_parts() -> Array:
	var red := Color("ff5648")
	var lite := Color("ff8a6b")
	var parts := [[Mats.ball(1.5, 22), Transform3D(Basis.from_scale(Vector3(1.15, 0.72, 1.1)), Vector3(0, 0.9, -1.4)), red], [Mats.ball(0.8, 14), Transform3D(Basis(), Vector3(0, 0.9, -2.9)), Color("e23a45")]]
	# a big finger and a small one, with soft white teeth
	for f in [[-1.0, 1.0], [1.0, 0.72]]:
		for i in 6:
			var u := i / 5.0
			var r: float = lerpf(1.0, 0.34, u) * lerpf(1.0, f[1], 0.6)
			var x: float = f[0] * (0.75 + sin(u * PI) * 0.95 * f[1] - u * 0.45)
			parts.append([Mats.ball(r, 16), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1.15)), Vector3(x, 0.85, -0.7 + u * 3.2 * lerpf(1.0, f[1], 0.5))), red if i % 2 == 0 else lite])
			if i > 0 and i < 5:
				parts.append([Mats.ball(0.2, 8), Transform3D(Basis(), Vector3(x - f[0] * r * 0.86, 0.95, -0.7 + u * 3.2 * lerpf(1.0, f[1], 0.5))), Color.WHITE])
	return parts

func _claw(k: Kit, s: float) -> void:
	var c := {"side": s, "state": "idle", "t": randf(), "p": _idle_at(s, 0.0), "from": Vector3.ZERO, "goal": Vector3.ZERO, "yaw": 0.0, "arm": [], "bopped": {}, "who": null, "shake": 0.0}
	var g := Node3D.new()
	c.node = k.toy("crab_claw", Vector3.ZERO, Color.WHITE, g)
	c.body = k.mover(g, k.fit(_claw_parts()), func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, c.yaw), c.p))
	c.body.collision_layer = 0
	limbs.append(c.body)
	for i in 6:
		var joint := Node3D.new()
		k.root.add_child(joint)
		var bone := StaticBody3D.new()
		bone.collision_layer = 0
		bone.collision_mask = 0
		joint.add_child(bone)
		limbs.append(bone)
		var bs := SphereShape3D.new()
		bs.radius = 0.86 - i * 0.05
		k._add_shape(bone, bs, Transform3D.IDENTITY)
		k.toy("crab_joint", Vector3.ZERO, Color("e23a45") if i % 2 else Color("ff5648"), joint).scale = Vector3.ONE * bs.radius / 0.98
		c.arm.append(joint)
	claws.append(c)

## The long arm that sweeps over the beach.
func _boom(k: Kit) -> void:
	var g := Node3D.new()
	k._mesh(Kit._bar((ARM - 5.0) / 2.0, 0.5, Color("ff5648")), Mats.puff(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.55, (ARM + 5.0) / 2)), g)
	k.toy("crab_claw", Vector3(0, 0, ARM - 0.5), Color.WHITE, g).scale = Vector3.ONE * 0.62
	var cap := CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = ARM - 5.0
	var motion := func(t: float) -> Transform3D: return _boom_at(t)
	boom.node = k.mover(g, [{"shape": cap, "xf": Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.55, (ARM + 5.0) / 2))}], motion, {"power": 8.0, "up": 0.6})
	for f in k.fit(_claw_parts(), Transform3D(Basis.from_scale(Vector3(0.62, 0.62, 0.62)), Vector3(0, 0, ARM - 0.5))):
		k._add_shape(boom.node, f.shape, f.xf)
	k.add_hazard(motion, [{"c": Vector3(0, 0.55, (ARM + 5.0) / 2), "h": Vector3(0.5, 0.5, (ARM - 5.0) / 2)}], Vector3.ZERO, R + 4, true)

func _boom_at(t: float) -> Transform3D:
	if not boom.on:
		return Transform3D(Basis(), Vector3(0, -40, -21.5))
	var u: float = t - boom.t0
	var a: float = boom.dir * lerpf(-1.32, 1.32, clampf(u / SWEEP_T, 0.0, 1.0))
	# held up high first, so everybody can see from which side it comes
	var y := 4.6 * (1.0 - smoothstep(-0.35, 0.0, u)) if u < 0.0 else 5.0 * smoothstep(SWEEP_T, SWEEP_T + 0.4, u)
	return Transform3D(Basis(Vector3.UP, turn + a), _here(Vector3(0, y, HOME.z)))

func _idle_at(s: float, t: float) -> Vector3:
	return _here(Vector3(s * (12.0 + sin(t * 1.3 + s) * 0.7), 4.2 + sin(t * 2.1 + s * 2.0) * 0.6, -14.5 + cos(t * 1.1) * 0.6))

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := PI * (0.06 + 0.88 * float(i % 16) / 15.0)
		var r := 8.0 if i < 16 else 11.5
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r - 1.0), "yaw": PI})
	out.shuffle()
	return out

## The claws move fast, and the physics would pass all of that on to whoever touches them. The knock is enough.
func _soften(rnd) -> void:
	for c in rnd.contestants:
		if c.hidden_out or c.global_position.y < 0.2:
			continue
		var v: Vector3 = c.linear_velocity
		var flat := Vector2(v.x, v.z).limit_length(15.0)
		if v.y > 11.5 or flat.length() > 14.9:
			c.linear_velocity = Vector3(flat.x, minf(v.y, 11.5), flat.y)

func update(t: float, dt: float, rnd) -> void:
	_soften(rnd)
	now = t
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active")
	var live: bool = rnd.phase == "play"
	need = (16.0 + racers.size() * 1.9) * (1.0 + 0.1 * anger)
	flinch = move_toward(flinch, 0.0, dt * 4.0)
	if live:
		_direct(dt, racers, rnd)
		if layout == 1:
			_walk(dt, rnd)
	if layout == 2:
		_run_about(dt, racers, rnd)
	lean = move_toward(lean, 1.0 if dizzy > 0.4 else 0.0, dt * 2.2)
	for i in 2:
		_move_claw(claws[i], i, dt, racers, rnd)
	_unpin(dt, racers)
	for w in waves:
		_ripple(w, dt, racers, rnd)
	if live and dizzy > 0.0:
		_face(racers, rnd)
	_show(dt, rnd)

## Round the edge of the beach. Not while he sweeps, and never behind the camera.
func _walk(dt: float, rnd) -> void:
	if turn != turn_to:
		if dizzy <= 0.0 and not boom.on:
			turn = move_toward(turn, turn_to, dt * (STEP + 0.07 * anger))
			walk_t = randf_range(7.0, 11.0) - anger
			if randf() < dt * 5.0:
				Sfx.play("stamp", _here(HOME), 0.45, 0.15, 1.3)
				Fx.dust(null, _here(Vector3(randf_range(-6.0, 6.0), 0.2, -R + 0.6)))
		return
	walk_t -= dt
	if walk_t <= 0.0 and dizzy <= 0.0 and not boom.on:
		var to := randf_range(0.7, FAR)
		turn_to = to if turn < -0.3 or turn < 0.3 and randf() < 0.5 else -to
		Sfx.play("growl", _here(HOME), 0.7, 0.05, 1.25)
		rnd.announce.emit("+HE IS COMING ROUND!", Mats.ORANGE)

## The little ones dig themselves out, run sideways across the beach and pinch whoever stands in the way.
func _run_about(dt: float, racers: Array, rnd) -> void:
	var live: bool = rnd.phase == "play"
	for q in little:
		q.t -= dt
		match q.state:
			"gone":
				if q.t <= 0.0 and live:
					for tries in 12:
						q.p = Vector2.from_angle(randf() * TAU) * randf_range(3.0, R - 2.5)
						if racers.all(func(c): return Vector2(c.global_position.x, c.global_position.z).distance_to(q.p) > 3.0):
							break
					q.state = "dig"
					q.t = 0.8
					q.dir = randf() * TAU
					Fx.dust(null, Vector3(q.p.x, 0.1, q.p.y))
					Sfx.play("pop", Vector3(q.p.x, 0.5, q.p.y), 0.4, 0.15, 1.5)
			"dig":
				if q.t <= 0.0:
					q.state = "run"
					q.t = randf_range(0.8, 2.0)
			"run":
				var way := Vector2.from_angle(q.dir)
				q.p += way * SCUTTLE * (1.0 + 0.06 * anger) * dt
				if q.t <= 0.0 or q.p.length() > R - 1.6 and q.p.dot(way) > 0.0:
					# the other way, a little to one side
					q.dir = (-q.p).angle() + randf_range(-0.9, 0.9) if q.p.length() > R - 2.0 else q.dir + PI + randf_range(-0.8, 0.8)
					q.t = randf_range(0.8, 2.2)
				for c in racers:
					var off := Vector2(c.global_position.x, c.global_position.z) - q.p as Vector2
					if off.length() > PINCH or c.global_position.y > 1.75 or ouch.get(c, 0.0) > now or c.state == "tumble":
						continue
					ouch[c] = now + 1.6
					var d := off.normalized() if off.length() > 0.05 else way
					c.knock(Vector3(d.x * 5.5, 6.5, d.y * 5.5), false)
					Sfx.play("bonk", c.global_position, 0.7 if c == rnd.watch else 0.25, 0.1, 1.7)
					q.hop = 1.0
					if c == rnd.watch:
						rnd.jolt("hit", 0.4)
				for w in waves:
					# the thump runs through the sand
					if w.t < 0.5 and q.p.distance_to(Vector2(w.p.x, w.p.z)) < lerpf(BLAST, WAVE, w.t / 0.55):
						q.state = "back"
						q.t = BELLY_UP
						q.hop = 1.6
						break
			"back":
				if q.t <= 0.0:
					q.state = "run"
					q.t = 1.2
					q.hop = 1.0
				elif live and q.t < BELLY_UP - 0.35:
					for c in racers:
						var off := Vector2(c.global_position.x, c.global_position.z) - q.p as Vector2
						if off.length() < (1.7 if c.state == "dive" else 1.25) and c.global_position.y < 2.4 and c.state != "tumble":
							q.state = "gone"
							q.t = randf_range(2.0, 4.0)
							rnd.add_points(c, 2)
							c.model.kick(4.0)
							c.linear_velocity.y = 6.5
							Sfx.play("bonk", c.global_position, 0.9 if c == rnd.watch else 0.35, 0.08, 1.4)
							Fx.puff(Vector3(q.p.x, 0.6, q.p.y), 5)
							break
		q.hop = move_toward(q.hop, 0.0, dt * 2.6)
		q.roll = move_toward(q.roll, 1.0 if q.state == "back" else 0.0, dt * 5.0)
		var n: Node3D = q.node
		n.visible = q.state != "gone"
		var up: float = sin(minf(q.hop, 1.0) * PI) * 0.8 + (0.85 * q.roll if q.state == "back" else 0.0)
		if q.state == "dig":
			up = -1.0 * q.t / 0.8
		elif q.state == "run":
			up += absf(sin(now * 17.0 + q.dir)) * 0.09
		# sideways: its face looks across the way it runs. On its back it kicks.
		var kick: float = sin(now * 19.0) * 0.12 * q.roll
		n.transform = Transform3D(Basis(Vector3.UP, -q.dir) * Basis(Vector3.BACK, PI * q.roll + kick + (sin(now * 17.0) * 0.08 if q.state == "run" else 0.0)), Vector3(q.p.x, up, q.p.y))

func _direct(dt: float, racers: Array, rnd) -> void:
	if dizzy > 0.0:
		dizzy -= dt
		if dizzy <= 0.0:
			hits = 0.0
			anger = mini(anger + 1, 4)
			next_t = 1.2
			Sfx.play("growl", _here(HOME), 1.0)
			rnd.announce.emit("NOW HE IS ANGRY!", Mats.RED)
		return
	if hits >= need and not boom.on:
		dizzy = 6.5
		for c in claws:
			c.state = "limp"
			c.t = 0.0
			c.from = c.p
			c.body.collision_layer = 0
		Sfx.play("ooh", null, 0.9)
		Sfx.play("star", null, 0.9, 0.0, 0.6)
		rnd.announce.emit("HE IS DIZZY!\nBOP HIS FACE!", Mats.YELLOW)
		return
	next_t -= dt
	if turn != turn_to:
		next_t = maxf(next_t, 0.5)
	if next_t > 0.0 or racers.is_empty() or boom.on:
		return
	var idle: Array = claws.filter(func(c): return c.state == "idle")
	if idle.size() == 2 and now - boom.t0 > 11.0 and rnd.play_time > 9.0 and randf() < 0.42:
		boom.on = true
		boom.t0 = now + 1.35 - 0.1 * anger
		boom.dir = [-1.0, 1.0].pick_random()
		next_t = 4.4 - 0.2 * anger
		Sfx.play("growl", _here(HOME), 0.9)
		rnd.announce.emit("JUMP!", Mats.ORANGE)
		return
	if idle.is_empty():
		next_t = 0.2
		return
	var c: Dictionary = idle.pick_random()
	# goes for somebody on its own side if it can
	var near: Array = racers.filter(func(x): return (x.global_position as Vector3).rotated(Vector3.UP, -turn).x * c.side > -4.0)
	c.who = near.pick_random() if not near.is_empty() else racers.pick_random()
	c.state = "aim"
	c.t = 0.0
	c.from = c.p
	c.goal = _reach(c.who.global_position)
	next_t = maxf(0.85, 2.3 - 0.35 * anger) * randf_range(0.8, 1.2)
	Sfx.play("whoosh", c.p, 0.6)

func _reach(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z).limit_length(R - 3.2)
	return Vector3(q.x, 0, q.y)

func _aim_time() -> float:
	return 1.45 - 0.13 * anger

func _move_claw(c: Dictionary, i: int, dt: float, racers: Array, rnd) -> void:
	c.t += dt
	c.shake = move_toward(c.shake, 0.0, dt * 4.0)
	var ring: MeshInstance3D = warn[i][0]
	var disc: MeshInstance3D = warn[i][1]
	ring.visible = c.state == "aim" or c.state == "slam"
	disc.visible = ring.visible
	var king := _here(HOME)
	var away := Vector2(c.p.x - king.x, c.p.z - king.z)
	c.yaw = lerp_angle(c.yaw, atan2(away.x, away.y), minf(1.0, dt * 8.0))
	match c.state:
		"idle":
			var mine: Vector3 = _idle_at(c.side, now)
			if boom.on and signf(boom.dir) == -c.side:
				mine = _here(Vector3(c.side * 9.0, -6.0, -21.0))         # that arm is busy sweeping
			c.p = c.p.lerp(mine, minf(1.0, dt * 4.0))
		"aim":
			var k: float = clampf(c.t / _aim_time(), 0.0, 1.0)
			if k < 0.62 and is_instance_valid(c.who) and not c.who.hidden_out:
				c.goal = c.goal.lerp(_reach(c.who.global_position + c.who.linear_velocity * 0.25), minf(1.0, dt * 6.0))
			c.p = c.from.lerp(c.goal + Vector3(0, 7.5 + sin(k * PI) * 1.5, 0), smoothstep(0.0, 0.7, k))
			ring.position = c.goal + Vector3(0, 0.06, 0)
			ring.scale = Vector3(BLAST, 0.5, BLAST)
			disc.position = c.goal + Vector3(0, 0.04, 0)
			disc.scale = Vector3(BLAST * k, 1, BLAST * k)
			if k >= 1.0:
				c.state = "slam"
				c.t = 0.0
				c.from = c.p
		"slam":
			var k: float = clampf(c.t / 0.13, 0.0, 1.0)
			c.p = c.from.lerp(c.goal, k * k)
			if k >= 1.0:
				_land(c, racers, rnd)
		"stuck":
			var left: float = _stuck_time() - c.t
			c.shake = maxf(c.shake, 0.5 if left < 0.7 else 0.12)
			c.p = c.goal + Vector3(sin(now * 47.0) * 0.09, absf(sin(now * 31.0)) * 0.1, 0) * c.shake * 2.0
			if rnd.phase == "play":
				_bops(c, racers, rnd)
			if left <= 0.0:
				c.state = "free"
				c.t = 0.0
				c.from = c.p
				c.body.collision_layer = 0
				Sfx.play("pop", c.p, 0.7, 0.05, 0.7)
				Fx.dust(null, c.p)
		"free":
			c.p = c.from.lerp(_idle_at(c.side, now), smoothstep(0.0, 0.7, c.t))
			if c.t > 0.7:
				c.state = "idle"
		"limp":
			c.p = c.from.lerp(_here(Vector3(c.side * 9.5, 0, -10.5)), smoothstep(0.0, 0.6, c.t))
			if dizzy <= 0.0:
				c.state = "free"
				c.t = 0.0
				c.from = c.p
	# the arm hangs in a bow between shoulder and claw
	var base: Vector3 = body.global_transform * Vector3(c.side * 5.6, 3.6, 1.2) if body.is_inside_tree() else king
	var hand: Vector3 = c.p + Vector3(0, 0.9, 0) - Vector3(sin(c.yaw), 0, cos(c.yaw)) * 2.9
	var up := (base + hand) / 2.0 + _here(Vector3(c.side * 1.5, 3.2, 0))
	for j in c.arm.size():
		var u: float = (j + 0.4) / c.arm.size()
		c.arm[j].position = base.lerp(up, u).lerp(up.lerp(hand, u), u)
		c.arm[j].get_child(0).collision_layer = c.body.collision_layer          # solid while the claw is
	c.node.scale = Vector3(1.0, 1.0 + 0.2 * c.shake, 1.0)          # swells upwards only: its sides stay where it is solid

## A claw turns solid the moment it lands. Whoever is under it or under an arm slips out sideways instead of being
## pinned inside: one way, and nothing of the crab in the way until the racer is free.
func _unpin(dt: float, racers: Array) -> void:
	for r in slipping.keys():
		slipping[r].t -= dt
		if not is_instance_valid(r) or slipping[r].t <= 0.0:
			if is_instance_valid(r):
				for b in limbs:
					r.remove_collision_exception_with(b)
			slipping.erase(r)
	if not claws.any(func(c): return c.body.collision_layer != 0):
		return
	var space := body.get_world_3d().direct_space_state
	for r in racers:
		var p: Vector3 = r.global_position
		for c in claws:
			var off := p - c.p as Vector3
			if c.body.collision_layer == 0 or (Vector2(off.x, off.z).length() > 4.6 and not c.arm.any(func(j): return p.distance_to(j.position) < 2.0)):
				continue
			probe.transform = Transform3D(r.global_transform.basis.orthonormalized(), p)
			if not space.intersect_shape(probe, 4).any(func(hit): return hit.collider in limbs):
				continue
			if not slipping.has(r):
				slipping[r] = {"t": 0.0, "out": Vector3.ZERO, "ask": 0.0}
				for b in limbs:
					r.add_collision_exception_with(b)
			slipping[r].t = 0.12
			slipping[r].ask -= dt
			if slipping[r].ask <= 0.0:                 # asked again now and then: the claw may just have come down
				slipping[r].ask = 0.03 if slipping[r].out == Vector3.ZERO else 0.1
				slipping[r].out = _shortest_way(space, p) * 8.5
			r.linear_velocity = Vector3(slipping[r].out.x, clampf(r.linear_velocity.y, 0.0, 6.0), slipping[r].out.z)
			break

## The direction in which a racer at p is out of claws and arms first, and still on the beach. Claws have gaps
## between their fingers: only a way that stays free for a metre counts.
func _shortest_way(space: PhysicsDirectSpaceState3D, p: Vector3) -> Vector3:
	var turn := probe.transform.basis
	var best := Vector3(-p.x, 0, -p.z).normalized()
	var least := 16
	for i in 8:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
		var free := 0
		for step in range(1, 17):
			if step - free >= least:
				break
			var at := p + dir * step * 0.3
			if Vector2(at.x, at.z).length() > R - 0.8:
				break
			probe.transform = Transform3D(turn, at)
			free = free + 1 if space.intersect_shape(probe, 1).is_empty() else 0
			if free == 3:
				least = step - 3
				best = dir
				break
	return best

func _stuck_time() -> float:
	return 3.0 - 0.2 * anger

func _land(c: Dictionary, racers: Array, rnd) -> void:
	c.state = "stuck"
	c.t = 0.0
	c.p = c.goal
	c.bopped = {}
	Sfx.play("stamp", c.goal, 1.0, 0.05, 0.9)
	Fx.dust(null, c.goal)
	Fx.crumbs(c.goal, Color("ffdc9a"))
	for w in waves:
		if w.t > 1.0:
			w.t = 0.0
			w.p = c.goal
			w.hit = {}
			break
	for r in racers:
		var off: Vector3 = r.global_position - c.goal
		off.y = 0.0
		if off.length() < BLAST and r.global_position.y < 3.6:
			var dir := off.normalized() if off.length() > 0.1 else Vector3.BACK
			r.knock(dir * 9.0 + Vector3(0, 9.0, 0), true)
	c.body.collision_layer = Kit.L_OBST
	if rnd.watch:
		var far: float = rnd.watch.global_position.distance_to(c.goal)
		if far < 14.0:
			rnd.jolt("land", clampf(1.2 - far / 14.0, 0.35, 1.0))

func _ripple(w: Dictionary, dt: float, racers: Array, rnd) -> void:
	w.t += dt
	var k: float = w.t / 0.55
	w.node.visible = k < 1.0
	if k >= 1.0:
		return
	var r := lerpf(BLAST - 0.4, WAVE, k)
	w.node.position = w.p + Vector3(0, 0.15, 0)
	w.node.scale = Vector3(r, 3.0 * (1.0 - k) + 0.3, r)
	for c in racers:
		if c.grounded and not w.hit.has(c) and c.ground_y < 0.4:
			var off := Vector2(c.global_position.x - w.p.x, c.global_position.z - w.p.z)
			if absf(off.length() - r) < 0.55:
				w.hit[c] = true
				var d := off.normalized()
				c.knock(Vector3(d.x * 4.5, 4.0, d.y * 4.5), false)
				if c == rnd.watch:
					rnd.jolt("hit", 0.4)

func _bops(c: Dictionary, racers: Array, rnd) -> void:
	if c.t < 0.18:
		return
	var into: Transform3D = Transform3D(Basis(Vector3.UP, c.yaw), c.p).affine_inverse()
	for r in racers:
		if c.bopped.has(r) or r.state == "tumble" or r.state == "stun":
			continue
		var q: Vector3 = into * r.global_position
		var more := 0.45 if r.state == "dive" else 0.0
		if absf(q.x) < 1.75 + more and absf(q.z) < 3.0 + more and q.y < 3.4:
			c.bopped[r] = true
			var n := 2 if r.state == "dive" else 1
			_bop(r, n, r.global_position - c.p, rnd)
			c.shake = 1.0

func _face(racers: Array, rnd) -> void:
	if lean < 0.8:
		return
	for r in racers:
		if r.state == "tumble" or r.state == "stun" or cool.get(r, 0.0) > now:
			continue
		var off: Vector3 = (r.global_position as Vector3).rotated(Vector3.UP, -turn) - (REST + Vector3(0, 2.4, 1.6))
		off.y *= 0.8
		if off.length() < (6.4 if r.state == "dive" else 5.9):
			cool[r] = now + 1.5
			_bop(r, 3 if r.state == "dive" else 2, _here(Vector3(off.x, 0, maxf(off.z, 1.0))), rnd)

func _bop(r: Contestant, n: int, away: Vector3, rnd) -> void:
	away.y = 0.0
	var d := away.normalized() if away.length() > 0.1 else Vector3.BACK
	r.linear_velocity = d * 7.5 + Vector3(0, 6.0, 0)
	r.model.kick(4.0)
	if dizzy <= 0.0:
		hits += n
	flinch = 1.0
	rnd.add_points(r, n)
	Sfx.play("bonk", r.global_position, 0.9 if r == rnd.watch else 0.45, 0.08, 1.0 if n == 1 else 1.2)
	Fx.impact(r.global_position - d * 0.8, 0.5 + 0.2 * n)

func _show(dt: float, rnd) -> void:
	# he keeps an eye on whoever you are watching
	if rnd.watch:
		look = look.lerp(rnd.watch.global_position, minf(1.0, dt * 3.0))
	for i in 2:
		var e: MeshInstance3D = eyes[i]
		if dizzy > 0.0:
			e.rotation = Vector3(sin(now * 9.0 + i * 2.0) * 0.6, cos(now * 9.0 + i * 2.0) * 0.6, 0)
		elif body.is_inside_tree():
			var to: Vector3 = body.global_transform.affine_inverse() * look - e.position
			e.rotation = Vector3(clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.2, 0.7), clampf(atan2(to.x, to.z), -0.8, 0.8), 0)
	stars.visible = dizzy > 0.0
	stars.position = _here(REST + Vector3(0, 11.0, 3.6))
	stars.rotation.y = now * 3.0
	var k := clampf(hits / need, 0.02, 1.0) if dizzy <= 0.0 else clampf(dizzy / 6.5, 0.02, 1.0)
	if rnd.watch and rnd.phase == "play":
		hud_text = "BOPS  %s   ·   %s   ·   %s" % [rnd.tally(), "DIZZY!" if dizzy > 0.0 else "KING  %d%% DIZZY" % int(k * 100.0), rnd.through_text()]
	if boom.on and now > boom.t0 + SWEEP_T + 0.45:
		boom.on = false

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	# get out of the red circles, sooner or later depending on how alert this one is
	for cl in claws:
		if cl.state == "aim" and cl.t > 0.3 + 0.75 * (1.0 - b.p.skill) * _aim_time():
			var off := me - Vector2(cl.goal.x, cl.goal.z)
			if off.length() < BLAST + 1.3:
				var out := off.normalized() if off.length() > 0.2 else Vector2.from_angle(c.cid)
				if (me + out * 3.0).length() > R - 1.5:
					out = (out - me / R * 1.3).normalized()
				return out
	if think and c.grounded:
		for w in waves:
			if w.t < 0.5:
				var far := me.distance_to(Vector2(w.p.x, w.p.z))
				var eta: float = (far - (BLAST - 0.4)) / (WAVE - BLAST + 0.4) * 0.55 - w.t
				if eta > 0.0 and eta < 0.2 and randf() < 0.25 + 0.75 * b.p.skill:
					b.jump()
	var goal = null
	if dizzy > 0.6:
		if cool.get(c, 0.0) < t + 0.3:
			var side := clampf(p.rotated(Vector3.UP, -turn).x, -4.0, 4.0)
			var at := _here(Vector3(side, 0, -11.5))
			goal = Vector2(at.x, at.z)
	else:
		var near := INF
		for cl in claws:
			if cl.state == "stuck" and not cl.bopped.has(c) and _stuck_time() - cl.t > 0.3:
				var g := Vector2(cl.goal.x, cl.goal.z)
				if me.distance_to(g) < near and me.distance_to(g) < 7.0 + 9.0 * b.p.speed:
					near = me.distance_to(g)
					goal = g
		for q in little:
			# two points for one bop: worth a detour
			if q.state == "back" and q.t > 0.5 and me.distance_to(q.p) - 2.0 < minf(near, 5.0 + 7.0 * b.p.skill):
				near = me.distance_to(q.p) - 2.0
				goal = q.p
	if goal == null:
		b.retarget_t -= dt
		if not (b.target is Vector2) or b.retarget_t <= 0.0 or me.distance_to(b.target) < 1.0:
			b.target = Vector2.from_angle(randf() * TAU) * randf_range(2.0, 9.5)
			b.retarget_t = randf_range(1.2, 3.0)
		goal = b.target
	elif think and c.grounded and me.distance_to(goal) < 4.6 and me.distance_to(goal) > 2.2 and randf() < 0.3 * b.p.dive:
		c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	for q in little:
		# round the ones that can still pinch, or over them
		var off: Vector2 = me - q.p
		if q.state in ["run", "dig"] and off.length() < 3.4 and off.dot(Vector2.from_angle(q.dir) * SCUTTLE - m * 8.0) > 0.0 and b.p.skill > 0.2:
			if off.length() < 2.2 and c.grounded and think and randf() < b.p.skill * 0.6:
				b.jump()
			m = (m + off.normalized() * (3.6 - off.length()) * 0.6 * b.p.skill).limit_length(1.0)
	if think:
		b.hop(m, t)
	return m
