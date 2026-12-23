extends Course
## Race: racers climb into cannons that swing by themselves and fire themselves from island to island.
## A cannon takes any number of racers at once, so nobody waits. Where a shot would land is always shown.

const GRAV := 30.0
const DRAG := 0.1
const DOTS := 14
const RISE := 21.0                # upward speed of every shot
const DECK_Y := 4.0
const ISLES := [[-11.0, -44.0, 4.8], [0.0, -47.0, 4.8], [11.0, -44.0, 4.8]]
const FLOATS := [[-5.5, -50.0], [5.5, -50.0], [-16.0, -48.0], [16.0, -48.0]]
const FERRIES := [[-11.0, 0.0, 0.55], [0.0, 2.1, -0.7], [11.0, 4.2, 0.6]]
const FERRY_Z := -86.0
const FERRY_R := 5.4
const DECK := [-92.6, -107.0]
const WHEEL := -191.0             # the turning island
const WHEEL_R := 10.0
const GIANT := -221.0
const EYE := -278.0               # the bullseye before the finish
const EYE_R := 9.0

var guns: Array = []              # { "p", "amp", "speed", "phase", "reach", "to", "barrel", "kick" }
var riding := {}                  # racer -> [cannon, seconds inside]
var cool := {}
var flying: Array = []
var now := 0.0
var marker: MeshInstance3D
var beacon: MeshInstance3D        # arrow over the landing place: the ring alone cannot be seen from below
var dots: MultiMeshInstance3D      # the way through the air
var good: StandardMaterial3D
var poor: StandardMaterial3D

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -294.0
	finish_min_y = 1.0
	time_limit = 170.0
	custom_ai = true
	flyover = [Vector3(0, 20, -305), Vector3(-20, 18, -240), Vector3(18, 18, -190), Vector3(16, 18, -120), Vector3(-14, 18, -82), Vector3(12, 14, -46), Vector3(0, 9, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -39 and p.y > -1, "spawn": {"x": [-2.5, 2.5], "y": 1.2, "z": [-43.5, -46]}},
		{"test": func(p: Vector3) -> bool: return p.z < DECK[0] and p.y > 3, "spawn": {"x": [-8, 8], "y": 5.2, "z": [-94, -96.5]}},
		{"test": func(p: Vector3) -> bool: return p.z < -134 and p.y > 1, "spawn": {"x": [-8, 8], "y": 3.2, "z": [-138, -141]}},
		{"test": func(p: Vector3) -> bool: return p.z < WHEEL + 8.0 and p.y > 3, "spawn": {"x": [-3, 3], "y": 5.2, "z": [-188, -193]}},
		{"test": func(p: Vector3) -> bool: return p.z < -213 and p.y > 3, "spawn": {"x": [-8, 8], "y": 5.2, "z": [-214.5, -216.5]}},
	]

func sights() -> Array:
	return [
		[Vector3(0, 9, -4), Vector3(0, 7, -13), Vector3(0, 0, -17), Vector3(0, -1, -36)],
		[Vector3(0, 18, -76), Vector3(0, 13, -88), Vector3(0, 4, -94), Vector3(0, 4, -102)],
		[Vector3(-4, 17, -176), Vector3(0, 15, -200), Vector3(0, 4, -192), Vector3(0, 4, -217)],
		[Vector3(0, 15, -258), Vector3(0, 11, -270), Vector3(0, 1, -277), Vector3(0, 2, -290)]]

func build(k: Kit, _round) -> void:
	start_area(k, 26, 18, 0)
	k.plat(Vector3(0, -0.5, -13.5), Vector3(26, 1, 9.4), Color("ffe3c4"), Color("ffcf9c"), Mats.ORANGE)
	for x in [-7.8, -2.6, 2.6, 7.8]:
		_gun(k, Vector3(x, 0, -14.6), 0.52, 1.15 if x < 0 else -1.15, absf(x) * 0.26, 31.5, 0.0, Mats.HOT)
	for i in ISLES.size():
		var d: Array = ISLES[i]
		k.cyl_plat(Vector3(d[0], -0.6, d[1]), d[2], 1.2, Color("fff0c4"), Color("ffe08a"), [Mats.EDGE, Mats.BLUE, Mats.MINT][i], 40)
		k.pillar(Vector3(d[0], 0, d[1]), 1.6, -1.2, -22, [Mats.EDGE, Mats.BLUE, Mats.MINT][i])
		k.floor_ring(Vector3(d[0], 0.02, d[1]), 2.6, 0.4, Color.WHITE)
		_gun(k, Vector3(d[0], 0, d[1] - 2.7), 0.42, 1.05 if i % 2 else -1.05, i * 1.9, d[1] - 2.7 - FERRY_Z - 0.6, DECK_Y, Mats.BLUE)
	# a second chance for a shot that falls short or wide
	for f in FLOATS:
		k.bounce_pad(Vector3(f[0], -2.2, f[1]), Vector2(4.4, 4.4), 17.5, Vector2(0, 2.0))
		k.pillar(Vector3(f[0], 0, f[1]), 0.7, -2.6, -20, Mats.MINT)
	for i in FERRIES.size():
		_ferry(k, i)
	var mid: float = (DECK[0] + DECK[1]) / 2.0
	k.plat(Vector3(0, DECK_Y - 0.6, mid), Vector3(26, 1.2, DECK[0] - DECK[1]), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 9, 0, mid), 1.5, DECK_Y - 1.2, -22, Mats.MINT)
		k.bleachers(Vector3(s * 17, DECK_Y - 2, mid), -PI / 2 * s, 14)
	k.sweeper(Vector3(0, DECK_Y, mid + 1.5), 11.5, 0.6, Callable(), 1.45, 0.0, 2, 0.38, Mats.RED, 8.5)
	for i in 4:
		_gun(k, Vector3(-9.0 + i * 6.0, DECK_Y, DECK[1] + 1.9), 0.4, 1.2 if i % 2 else -1.2, i * 1.4, 37.0, 2.0, Mats.PURPLE)
	# two heavy balls swing through the last flight path
	for s in [-1.0, 1.0]:
		k.pendulum(Vector3(s * 6.5, 24.0, -125.0), 12.5, 2.0, 0.75, 1.35, 0.0 if s < 0 else 1.7, "z", Mats.ORANGE, 12.0)
	k.plat(Vector3(0, 1.4, -140), Vector3(26, 1.2, 14), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE)
	for x in [-6.5, 6.5]:
		k.sweeper(Vector3(x, 2.0, -146.5), 5.4, 0.55, Callable(), 1.7 * signf(x), 0.0, 1, 0.34, Mats.ORANGE, 8.0)
	k.plat(Vector3(0, 1.4, -150.5), Vector3(26, 1.2, 7.4), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE)
	k.pillar(Vector3(-9, 0, -143), 1.4, 0.8, -22, Mats.EDGE)
	k.pillar(Vector3(9, 0, -143), 1.4, 0.8, -22, Mats.EDGE)
	for x in [-7.0, 0.0, 7.0]:
		_gun(k, Vector3(x, 2.0, -151.8), 0.46, 1.3 if x < 0 else -1.1, 1.0 + x * 0.3, -151.8 - WHEEL, DECK_Y, Mats.BLUE)
	_wheel(k)
	for f in [[-7.0, -177.5], [7.0, -177.5], [-13.5, -188.0], [13.5, -188.0], [0.0, -265.0], [-9.0, -266.5], [9.0, -266.5], [-13.0, -276.0], [13.0, -276.0]]:
		var inwards: float = -signf(f[0]) * 5.0 if absf(f[0]) > 12.0 else 0.0
		k.bounce_pad(Vector3(f[0], -1.4, f[1]), Vector2(4.4, 4.4), 19.0, Vector2(inwards, 0.0 if inwards else -4.5))
		k.pillar(Vector3(f[0], 0, f[1]), 0.7, -1.8, -20, Mats.MINT)
	# two bridges under one big ball
	for s in [-1.0, 1.0]:
		k.plat(Vector3(s * 4.4, DECK_Y - 0.5, -206.1), Vector3(5.2, 1.0, 14.8), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	k.pendulum(Vector3(0, 17.3, -206.5), 12.0, 1.7, 0.85, 1.7, 0.0, "z", Mats.PURPLE, 12.0)
	k.plat(Vector3(0, DECK_Y - 0.6, -219.6), Vector3(24, 1.2, 13.2), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 8, 0, -219), 1.5, DECK_Y - 1.2, -22, Mats.MINT)
		k.bleachers(Vector3(s * 17, DECK_Y - 2, -219), -PI / 2 * s, 14)
		k.bleachers(Vector3(s * 19, 0, EYE), -PI / 2 * s, 16)
	_gun(k, Vector3(0, DECK_Y, GIANT), 0.27, 1.0, 0.0, GIANT - EYE, 2.0, Mats.RED, 25.5, 1.9)
	# the bullseye, and right behind it the finish
	k.cyl_plat(Vector3(0, 1.4, EYE), EYE_R, 1.2, Color.WHITE, Color("ffe3e8"), Mats.RED, 48)
	k._mesh(Mats.toy_mesh([[Mats.tube(EYE_R * 0.78, EYE_R * 0.78, 0.02, 44), Transform3D(Basis(), Vector3(0, 2.01, EYE)), Mats.RED], [Mats.tube(EYE_R * 0.52, EYE_R * 0.52, 0.02, 36), Transform3D(Basis(), Vector3(0, 2.02, EYE)), Color.WHITE], [Mats.tube(EYE_R * 0.26, EYE_R * 0.26, 0.02, 28), Transform3D(Basis(), Vector3(0, 2.03, EYE)), Mats.YELLOW]]), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.pillar(Vector3(0, 0, EYE), 2.4, 0.8, -22, Mats.RED)
	finish_zone(k, EYE - EYE_R + 0.4, 2, 26, 20, -294)
	good = _flat(Color(0.2, 0.95, 0.45, 1.0))
	poor = _flat(Color(1.0, 0.22, 0.32, 1.0))
	var tm := TorusMesh.new()
	tm.inner_radius = 1.15
	tm.outer_radius = 1.6
	tm.rings = 30
	tm.ring_segments = 6
	marker = k._mesh(tm, poor)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	beacon = k._mesh(Mats.toy_mesh([[Mats.tube(0.02, 1.3, 1.7, 20), Transform3D(), Color.WHITE], [Mats.tube(0.5, 0.5, 1.5, 14), Transform3D(Basis(), Vector3(0, 1.5, 0)), Color.WHITE]]), poor)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.visible = false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mats.ball(0.46, 12)
	mm.instance_count = DOTS
	dots = MultiMeshInstance3D.new()
	dots.multimesh = mm
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.visible = false
	k.root.add_child(dots)
	# the course is 300 m long: what is lost in the haze anyway need not be drawn
	for n in k.root.find_children("*", "GeometryInstance3D", true, false):
		n.visibility_range_end = 165.0

static func _flat(c: Color) -> StandardMaterial3D:
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m

func _ferry(k: Kit, i: int) -> void:
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh([[Mats.tube(FERRY_R * 0.96, FERRY_R, 0.5, 36), Transform3D(Basis(), Vector3(0, -0.25, 0)), Color("fffaf0")], [Mats.tube(FERRY_R * 0.62, FERRY_R * 0.62, 0.04, 32), Transform3D(Basis(), Vector3(0, 0.01, 0)), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i].lightened(0.35)],
		[Mats.tube(FERRY_R * 0.55, FERRY_R * 0.94, 1.0, 32), Transform3D(Basis(), Vector3(0, -0.98, 0)), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i]]]), Mats.paint(), Transform3D.IDENTITY, g)
	var cs := CylinderShape3D.new()
	cs.radius = FERRY_R
	cs.height = 1.2
	k.mover(g, [{"shape": cs, "xf": Transform3D(Basis(), Vector3(0, -0.6, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(), ferry_at(i, t)))

## A round island that turns, with soft domes on it.
func _wheel(k: Kit) -> void:
	var g := Node3D.new()
	var parts := [[Mats.tube(WHEEL_R, WHEEL_R, 0.5, 48), Transform3D(Basis(), Vector3(0, -0.25, 0)), Color("fffaf0")], [Mats.tube(WHEEL_R * 0.6, WHEEL_R * 0.96, 1.3, 40), Transform3D(Basis(), Vector3(0, -1.12, 0)), Mats.PURPLE]]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append([Mats.rbox(Vector3(WHEEL_R - 2.6, 0.03, 1.5), 0.01), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (WHEEL_R * 0.5 + 0.9) + Vector3(0, 0.005, 0)), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4].lightened(0.3)])
	var cyl := CylinderShape3D.new()
	cyl.radius = WHEEL_R
	cyl.height = 1.0
	var cols := [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}]
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var q := Vector3(cos(a), 0, sin(a)) * 6.4
		parts.append([Mats.ball(1.35, 20), Transform3D(Basis(), q + Vector3(0, 0.1, 0)), [Mats.RED, Mats.BLUE][i % 2]])
		parts.append([Mats.ball(0.3, 10), Transform3D(Basis(), q + Vector3(0, 1.45, 0)), Mats.YELLOW])
		var sh := SphereShape3D.new()
		sh.radius = 1.35
		cols.append({"shape": sh, "xf": Transform3D(Basis(), q + Vector3(0, 0.1, 0))})
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.5), Vector3(0, DECK_Y, WHEEL)))
	k.pillar(Vector3(0, 0, WHEEL), 2.0, DECK_Y - 1.7, -22, Mats.PURPLE)

func ferry_at(i: int, t: float) -> Vector3:
	return Vector3(FERRIES[i][0] + sin(t * FERRIES[i][2] + FERRIES[i][1]) * 2.6, DECK_Y, FERRY_Z)

func _gun(k: Kit, p: Vector3, amp: float, speed: float, phase: float, reach: float, to: float, col: Color, rise := RISE, size := 1.0) -> void:
	var g := Node3D.new()
	k.soft(g)                          # whoever touches it is inside
	g.position = p
	g.scale = Vector3(size, size, size)
	k.root.add_child(g)
	k._mesh(Mats.toy_mesh([[Mats.tube(1.5, 1.25, 0.45, 28), Transform3D(Basis(), Vector3(0, 0.22, 0)), Color("fffaf0")], [Mats.tube(0.9, 0.7, 0.5, 20), Transform3D(Basis(), Vector3(0, 0.6, 0)), col.darkened(0.15)]]), Mats.paint(), Transform3D.IDENTITY, g)
	var turn := Node3D.new()
	turn.position = Vector3(0, 1.0, 0)
	g.add_child(turn)
	var parts := [[Mats.ball(1.05, 22), Transform3D(Basis(), Vector3(0, -0.25, 0)), col], [Mats.tube(0.98, 0.86, 1.7, 26), Transform3D(Basis(), Vector3(0, 0.6, 0)), col], [Mats.tube(1.04, 1.04, 0.32, 26), Transform3D(Basis(), Vector3(0, 0.35, 0)), Color.WHITE],
		[Mats.tube(1.08, 1.16, 0.42, 26), Transform3D(Basis(), Vector3(0, 1.45, 0)), Mats.YELLOW], [Mats.tube(0.84, 0.84, 0.05, 22), Transform3D(Basis(), Vector3(0, 1.66, 0)), Color("35255e")]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.tube(0.72, 0.72, 0.3, 22), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 1.15, -0.3, 0)), Mats.YELLOW])
		parts.append([Mats.ball(0.28, 12), Transform3D(Basis(), Vector3(s * 1.3, -0.3, 0)), Color.WHITE])
	var barrel := k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, turn)
	k.floor_ring(p + Vector3(0, 0.03, 0), 2.0 * size, 0.28, col.lightened(0.3))
	# fly the shot once in thought, step by step like the physics does it (with its bit of drag)
	var vy := rise
	var y := p.y + 2.1 * size - 0.55
	var time := 0.0
	var way := 0.0
	var keep := 1.0
	var path := []
	while vy > 0.0 or y > to + 0.85:
		vy = (vy - GRAV / 60.0) * (1.0 - DRAG / 60.0)
		keep *= 1.0 - DRAG / 60.0
		y += vy / 60.0
		way += keep / 60.0
		path.append(Vector2(way, y))
		time += 1.0 / 60.0
	guns.append({"p": p, "amp": amp, "speed": speed, "phase": phase, "reach": reach, "to": to, "turn": turn, "barrel": barrel, "kick": 0.0, "time": time, "path": path, "flat": (reach - 0.9 * size) / way, "rise": rise, "size": size})

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 6.0, 20.0)

func heading(g: Dictionary, t: float) -> float:
	return sin(t * g.speed + g.phase) * g.amp

func _muzzle(g: Dictionary, a: float) -> Vector3:
	return g.p + Vector3(sin(a) * 0.9, 2.1, -cos(a) * 0.9) * g.size

func airtime(g: Dictionary) -> float:
	return g.time

## Where a shot fired at this moment comes down.
func landing(g: Dictionary, t: float) -> Vector3:
	var a := heading(g, t)
	return Vector3(g.p.x + sin(a) * g.reach, g.to, g.p.z - cos(a) * g.reach)

## How far inside a landing place this point is (negative: into the water).
func margin(p: Vector3, t: float) -> float:
	var best := -99.0
	if p.z < -60.0 and p.z > DECK[0]:
		for i in FERRIES.size():
			var f := ferry_at(i, t)
			best = maxf(best, FERRY_R - Vector2(p.x - f.x, p.z - f.z).length())
	elif p.z < EYE - EYE_R + 2.0:
		best = 13.0 - absf(p.x)
	elif p.z < -240.0:
		best = EYE_R - Vector2(p.x, p.z - EYE).length()
	elif p.z < -160.0:
		best = WHEEL_R - Vector2(p.x, p.z - WHEEL).length()
	elif p.z < -110.0:
		best = minf(13.0 - absf(p.x), minf(-133.0 - p.z, p.z + 154.0))
	else:
		for d in ISLES:
			best = maxf(best, d[2] - Vector2(p.x - d[0], p.z - d[1]).length())
	return best

func on_seat_jump(c) -> void:
	if not riding.has(c) or riding[c][1] < 0.3:
		return
	var g: Dictionary = riding[c][0]
	_leave(c)
	var a := heading(g, now)
	var flat: float = g.flat
	c.linear_velocity = Vector3(sin(a) * flat, g.rise, -cos(a) * flat)
	c.launched = true
	c.ballistic = true
	c.shot_t = 0.2
	c.state = "normal"
	c.yaw = PI - a
	c.model.kick(6.0)
	cool[c] = now + 0.9
	g.kick = 1.0
	var mine: bool = c.round_ref and c == c.round_ref.watch
	Sfx.play("boom", g.p, 1.0 if mine else 0.45, 0.08)
	Sfx.voice("yay", c, 0.5)
	Fx.poof(null, _muzzle(g, a) + Vector3(0, 0.6, 0))
	if mine:
		c.round_ref.jolt("bounce", 1.0)
		Fx.confetti(_muzzle(g, a), 12, 2.0)

func _leave(c: Contestant) -> void:
	riding.erase(c)
	c.seat = null
	c.model.visible = true
	if c.status == "active":
		# friends fired at the same moment must not knock each other off course
		c.collision_mask = Kit.L_WORLD | Kit.L_OBST
		flying.append(c)

func update(t: float, dt: float, rnd) -> void:
	now = t
	for g in guns:
		var a := heading(g, t)
		g.kick = move_toward(g.kick, 0.0, dt * 4.0)
		g.turn.rotation = Vector3(-0.62, -a, 0)
		g.barrel.scale = Vector3(1.0 + g.kick * 0.18, 1.0 - g.kick * 0.28, 1.0 + g.kick * 0.18)
	for c in riding.keys():
		var g: Dictionary = riding[c][0]
		if c.hidden_out or c.status != "active":
			_leave(c)
			continue
		riding[c][1] += dt
		c.seat = _muzzle(g, heading(g, t)) - Vector3(0, 0.55, 0)
		c.yaw = PI - heading(g, t)
		if riding[c][1] > 7.0:
			on_seat_jump(c)                       # nobody can camp in there
	for c in flying.duplicate():
		if c.hidden_out or c.status != "active" or cool.get(c, 0.0) <= t:
			flying.erase(c)
			if c.status == "active":
				c.collision_layer = Kit.L_CHAR
				c.collision_mask = Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	if rnd.phase == "play":
		for c in rnd.contestants:
			if c.hidden_out or c.status != "active" or c.seat != null or c.state == "tumble" or c.fall_t > 0.0 or cool.get(c, 0.0) > t:
				continue
			for g in guns:
				var d: Vector3 = c.global_position - g.p
				if absf(d.y - 0.85) < 1.5 and Vector2(d.x, d.z).length() < 1.75 * g.size:
					riding[c] = [g, 0.0]
					c.release_grab()
					c.seat = _muzzle(g, heading(g, t)) - Vector3(0, 0.55, 0)
					c.collision_layer = 0
					c.collision_mask = 0
					c.model.visible = c == rnd.watch
					Sfx.play("pop", g.p, 0.7 if c == rnd.watch else 0.3)
					break
	var w: Contestant = rnd.watch
	hud_text = ""
	marker.visible = w != null and riding.has(w)
	beacon.visible = marker.visible
	dots.visible = marker.visible
	if marker.visible:
		var g: Dictionary = riding[w][0]
		var at := landing(g, t)
		var ok := margin(at, t + airtime(g)) > 0.5
		marker.position = at + Vector3(0, 0.1, 0)
		var paint := good if ok else poor
		marker.material_override = paint
		beacon.material_override = paint
		beacon.position = at + Vector3(0, 3.0 + 0.4 * sin(t * 6.0), 0)
		dots.material_override = paint
		var a := heading(g, t)
		for i in DOTS:
			var q: Vector2 = g.path[int((i + 1.5 + fmod(t * 2.0, 1.0)) / (DOTS + 2.0) * g.path.size())]
			var far: float = 0.9 * g.size + q.x * g.flat
			var s: float = 0.7 + 0.9 * far / g.reach
			dots.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(g.p.x + sin(a) * far, q.y, g.p.z - cos(a) * far)))
		hud_text = "JUMP WHEN THE LINE IS GREEN   ·   QUALIFIED  %d / %d" % [rnd.qualified.size(), rnd.target]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	if c.seat != null:
		if not riding.has(c):
			return Vector2.ZERO
		var g: Dictionary = riding[c][0]
		if not b.memo.has("need"):
			b.memo.need = lerpf(-0.4, 2.0, b.p.skill) + b.gauss() * 0.5
			b.memo.slow = randf_range(0.35, 1.4 - 0.6 * b.p.skill)
		if riding[c][1] > b.memo.slow and margin(landing(g, t), t + airtime(g)) > b.memo.need - maxf(0.0, riding[c][1] - 3.0):
			c.input.jump = true
			b.memo.erase("need")
			b.memo.erase("gun")
		return Vector2.ZERO
	if not c.grounded and (c.ballistic or c.launched):
		return _steer(b, p, t)
	var m := Vector2(0, -1)
	if p.z > -38.0:
		m = _to_gun(b, p, 0, 4)
	elif p.z > -56.0:
		m = _to_gun(b, p, 4, 7)
	elif p.z > DECK[0] + 0.4:
		m = Vector2(clampf(-p.x * 0.02, -0.3, 0.3), -1.0) * b.p.speed
	elif p.z > DECK[1] - 1.0:
		m = _to_gun(b, p, 7, 11)
	elif p.z > -156.0:
		m = _to_gun(b, p, 11, 14)
	elif p.z > -201.0:
		# over the wheel to one of the two bridges, around the domes
		var side := 4.4 * (1.0 if c.cid % 2 else -1.0)
		m = b.seek(side, -204.0, b.p.speed)
		if p.z < WHEEL - 4.0 and absf(p.x - side) > 1.6:
			# line up first; the wheel keeps pulling sideways
			m = Vector2(signf(side - p.x), 0.25 if p.z < WHEEL - 7.0 else -0.1).normalized() * b.p.speed
		for i in 4:
			var a: float = TAU * i / 4.0 + 0.4 - t * 0.5
			var off := Vector2(p.x, p.z) - Vector2(cos(a) * 6.4, WHEEL + sin(a) * 6.4)
			if off.length() < 2.7 and m.dot(off) < 0.0:
				var by := off.orthogonal().normalized()
				m = by * signf(by.dot(m) + 0.001) * m.length()
	elif p.z > -213.4:
		m = Vector2(clampf((4.4 * signf(p.x) - p.x) * 0.5, -0.8, 0.8), -1.0).normalized() * b.p.speed
		# let the ball swing past before crossing its line
		var ball := 12.0 * sin(0.85 * sin(t * 1.7))
		if p.z > -204.6 and p.z < -202.4 and absf(ball - p.x) < 5.0 and b.p.skill > 0.25:
			m = Vector2(m.x, 0.0)
	elif p.z > GIANT - 6.0:
		m = _to_gun(b, p, 14, 15)
	else:
		if not b.memo.has("lane"):
			b.memo.lane = randf_range(-9.0, 9.0)
		m = Vector2(clampf((b.memo.lane - p.x) * 0.2, -0.6, 0.6), -1.0).normalized() * b.p.speed
	if think:
		b.hop(m, t)
	return m

func _to_gun(b, p: Vector3, first: int, last: int) -> Vector2:
	if not b.memo.has("gun") or b.memo.gun < first or b.memo.gun >= last:
		var best := first
		var cost := INF
		for i in range(first, last):
			var k: float = Vector2(guns[i].p.x - p.x, guns[i].p.z - p.z).length() + randf() * (5.0 if last - first == 4 else 0.5)
			if k < cost:
				cost = k
				best = i
		b.memo.gun = best
	var g: Dictionary = guns[b.memo.gun]
	return b.seek(g.p.x, g.p.z, b.p.speed)

## In the air: a nudge towards the nearest landing place, judged from where the flight would end.
func _steer(b, p: Vector3, t: float) -> Vector2:
	var v: Vector3 = b.c.linear_velocity
	var up: float = _ground(p.z) + 0.85 - p.y
	var left: float = maxf(0.0, (v.y + sqrt(maxf(0.0, v.y * v.y - 2.0 * GRAV * up))) / GRAV)
	var end := Vector2(p.x + v.x * left, p.z + v.z * left)
	var goal := end
	var near := INF
	if end.y > -62.0:
		for d in ISLES:
			var o := Vector2(d[0], d[1])
			if o.distance_to(end) < near:
				near = o.distance_to(end)
				goal = o
	elif end.y > DECK[0] - 6.0:
		for i in FERRIES.size():
			var f := ferry_at(i, t + left)
			var o := Vector2(f.x, f.z)
			if o.distance_to(end) < near:
				near = o.distance_to(end)
				goal = o
	elif end.y < -165.0 and end.y > -204.0:
		goal = Vector2(0, WHEEL)
	elif end.y < -240.0 and end.y > EYE - EYE_R:
		goal = Vector2(0, EYE)
	else:
		return Vector2(0, -0.6)
	return ((goal - end) * 0.4).limit_length(1.0) * (0.3 + 0.7 * b.p.skill)

## Height of the next landing place.
func _ground(z: float) -> float:
	if z > -58.0:
		return 0.0
	return DECK_Y if z > DECK[0] or (z < -156.0 and z > -228.0) else 2.0
