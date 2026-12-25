extends Course
## Rhythm: musical chairs on a carousel. While the organ plays the floor turns and two long arms sweep over it.
## When the music stops, seahorses pop up. One racer each, and there are always fewer than racers.
## Layout 1: two rings that turn against each other. Layout 2: the seahorses run off when the music stops.

const R := 13.2
const CORE := 1.7
const STAGES := 5                 # after this many stops only the promised number of racers is left
const LOW := 0.62
const HIGH := 7.1
const SADDLE := 1.62
const SEAM := 7.0                 # layout 1: here the inner ring ends and the outer one begins
const LANES := [4.6, 7.0, 9.4, 11.8]          # layout 2: the herd runs in four lanes, every other one the other way round

var now := 0.0
var turn := 0.0
var spin := 0.12
var turn_in := 0.0                # the inner ring, if it has a turn of its own
var arm := 0.0
var arm_spin := 0.0
var arm_y := HIGH
var part_ := "music"              # music, stop (find a seat), out (whoever has none leaves)
var part_t := 7.0
var stops := 0
## { "a", "r" (place on the turning floor), "yaw", "who", "up" (0..1), "bob" }
var seats: Array = []
var saddled := {}                 # racer -> seat
var losers := {}                  # racer -> seconds since it was thrown off
var herd: MultiMesh
var spots: MultiMesh
var notes: MultiMesh
var lamps: Array = []
var glow := 0.0
var roof: Node3D

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 115.0
	custom_ai = true
	own_music = "play_fair"
	flyover = [Vector3(0, 17, 33), Vector3(23, 8, 8), Vector3(9, 5, -19), Vector3(-20, 7, -6), Vector3(0, 11, 23)]
	finish_area = {"x": [-7.0, 7.0], "z": [5.0, 9.0]}

func build(k: Kit, _round) -> void:
	_floor(k)
	_core(k)
	_arms(k)
	k.pillar(Vector3.ZERO, 3.4, -2.6, -20, Mats.PURPLE)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (R + 8), -2, 2), -PI / 2 * s, 20)
		k.balloon(Vector3(s * 18, 9, -9), [Mats.YELLOW, Mats.EDGE][(s + 1) / 2])
		k.balloon(Vector3(s * 20, 7, 12), [Mats.BLUE, Mats.MINT][(s + 1) / 2])
	herd = _crowd(k, _seahorse(), 32, true)
	spots = _crowd(k, Mats.toy_mesh([[Mats.tube(1.25, 1.25, 0.05, 28), Transform3D(), Color("ffe27a")], [Mats.tube(0.95, 0.95, 0.07, 26), Transform3D(), Color("fffbe6")]]), 32, false)
	notes = _crowd(k, _note(), 14, true)

func _crowd(k: Kit, mesh: Mesh, n: int, tinted: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
		mm.set_instance_color(i, [Color("ff9ccb"), Color("8cc8ff"), Color("ffdf6b"), Color("86efc0"), Color("c3a8ff"), Color("ffb27d")][i % 6] if tinted else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Mats.paint()
	mi.custom_aabb = AABB(Vector3(-R - 2, -2, -R - 2), Vector3(R + 2, 7, R + 2) * 2.0)
	k.root.add_child(mi)
	k.soft(mi)                        # whoever touches a free seahorse sits on it
	return mm

## A slice of a flat ring, for the painted floor.
static func _slice(r0: float, r1: float, a0: float, a1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := 5
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		st.add_vertex(Vector3(cos(a) * r0, 0, sin(a) * r0))
		st.add_vertex(Vector3(cos(a) * r1, 0, sin(a) * r1))
	for i in n:
		for v in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + v)
	return st.commit()

func _floor(k: Kit) -> void:
	if layout == 1:
		_two_rings(k)
		return
	var g := Node3D.new()
	var parts := []
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		parts.append([_slice(0.0, 6.4, a, b), Transform3D(), Color("fff1d8") if i % 2 else Color("ffcfe4")])
		parts.append([_slice(6.4, 7.0, a, b), Transform3D(), Color("ffd45e")])
		parts.append([_slice(7.0, R, a, b), Transform3D(), Color("d9ccff") if i % 2 else Color("fff1d8")])
	parts.append([Mats.tube(R * 0.55, R * 0.96, 1.9, 48), Transform3D(Basis(), Vector3(0, -1.5, 0)), Color("8a5be8")])
	parts.append([Mats.tube(R, R, 0.52, 64), Transform3D(Basis(), Vector3(0, -0.265, 0)), Color("ffc93d")])
	for i in 32:
		var a := TAU * i / 32.0
		parts.append([Mats.ball(0.62, 12), Transform3D(Basis.from_scale(Vector3(1, 1.25, 0.35)).rotated(Vector3.UP, -a + PI / 2.0), Vector3(cos(a), 0, sin(a)) * (R * 0.985) + Vector3(0, -0.72, 0)), Mats.EDGE if i % 2 else Color("fffaf0")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	_bulbs(k, g)
	var disc := CylinderShape3D.new()
	disc.radius = R
	disc.height = 1.0
	k.mover(g, [{"shape": disc, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn + spin * (t - now)), Vector3.ZERO))

func _bulbs(k: Kit, g: Node3D) -> void:
	for half in 2:
		var bulbs := []
		for i in range(half, 48, 2):
			var a := TAU * i / 48.0
			bulbs.append([Mats.ball(0.17, 8), Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (R + 0.02) + Vector3(0, -0.24, 0)), Color.WHITE])
		var m: StandardMaterial3D = Mats.mat(Color("fff2c0"), 0.4, 0.0, Color("ffd98a"), 1.0).duplicate()
		k._mesh(Mats.toy_mesh(bulbs), m, Transform3D.IDENTITY, g)
		lamps.append(m)

## The inner ring a little lower at its rim than the outer one is high: no edge to stumble over, only a groove.
func _two_rings(k: Kit) -> void:
	for ring in 2:
		var g := Node3D.new()
		var parts := []
		var n := 12 if ring == 0 else 20
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			if ring == 0:
				parts.append([_slice(0.0, SEAM - 0.45, a, b), Transform3D(), Color("fff1d8") if i % 2 else Color("8fe6c8")])
				parts.append([_slice(SEAM - 0.45, SEAM - 0.05, a, b), Transform3D(), Color("ffd45e")])
			else:
				parts.append([_slice(SEAM + 0.05, SEAM + 0.45, a, b), Transform3D(), Mats.EDGE])
				parts.append([_slice(SEAM + 0.45, R, a, b), Transform3D(), Color("d9ccff") if i % 2 else Color("fff1d8")])
				# arrows show which way it runs
				if i % 5 == 0:
					for s in [-1.0, 1.0]:
						parts.append([Mats.rbox(Vector3(1.5, 0.04, 0.4), 0.02), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.UP, s * 0.7 + PI / 2), Vector3(cos(a + 0.05), 0, sin(a + 0.05)) * (10.2 + s * 0.48) + Vector3(0, 0.0, 0)), Mats.YELLOW])
		if ring == 0:
			parts.append([Mats.tube(SEAM - 0.05, SEAM - 0.05, 0.5, 48), Transform3D(Basis(), Vector3(0, -0.26, 0)), Color("36c79a")])
		else:
			parts.append([Mats.tube(R * 0.55, R * 0.96, 1.9, 48), Transform3D(Basis(), Vector3(0, -1.5, 0)), Color("8a5be8")])
			parts.append([Mats.tube(R, R, 0.52, 64), Transform3D(Basis(), Vector3(0, -0.29, 0)), Color("ffc93d")])
			for i in 32:
				var a := TAU * i / 32.0
				parts.append([Mats.ball(0.62, 12), Transform3D(Basis.from_scale(Vector3(1, 1.25, 0.35)).rotated(Vector3.UP, -a + PI / 2.0), Vector3(cos(a), 0, sin(a)) * (R * 0.985) + Vector3(0, -0.72, 0)), Mats.EDGE if i % 2 else Color("fffaf0")])
			_bulbs(k, g)
		k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
		var cols := []
		if ring == 0:
			var disc := CylinderShape3D.new()
			disc.radius = SEAM
			disc.height = 1.0
			cols.append({"shape": disc, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))})
		else:
			for i in 24:
				var hull := ConvexPolygonShape3D.new()
				var pts := PackedVector3Array()
				for y in [-1.0, 0.0]:
					for e: float in [0.0, 0.5, 1.0]:
						var a := TAU * (i + e) / 24.0
						pts.append(Vector3(cos(a) * R, y, sin(a) * R))
						pts.append(Vector3(cos(a) * SEAM, y, sin(a) * SEAM))
				hull.points = pts
				cols.append({"shape": hull, "xf": Transform3D.IDENTITY})
		var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, (turn if ring else turn_in) + (spin if ring else -spin * 1.35) * (t - now)), Vector3.ZERO)
		k.mover(g, cols, motion)

## The column in the middle is an organ with a striped roof on top, high above everybody.
func _core(k: Kit) -> void:
	var gold := Color("ffc93d")
	var parts := [[Mats.tube(CORE, CORE, 1.5, 28), Transform3D(Basis(), Vector3(0, 0.75, 0)), Color("8a5be8")], [Mats.tube(CORE + 0.12, CORE + 0.12, 0.26, 28), Transform3D(Basis(), Vector3(0, 1.5, 0)), gold], [Mats.tube(0.62, 0.62, 8.2, 18), Transform3D(Basis(), Vector3(0, 5.2, 0)), Color("fffaf0")]]
	for i in 14:
		var a := TAU * i / 14.0
		var h := 1.7 + 0.85 * absf(sin(a * 1.5))
		parts.append([Mats.tube(0.2, 0.24, h, 12), Transform3D(Basis(), Vector3(cos(a) * 1.18, 1.6 + h / 2.0, sin(a) * 1.18)), gold if i % 2 else Color("ffe9a8")])
	var body := parts
	k.overhead.append(k.toy("organ"))
	k.solid(body)
	roof = Node3D.new()
	roof.position = Vector3(0, 8.2, 0)
	k.root.add_child(roof)
	k.overhead.append(k.toy("tent", Vector3.ZERO, Color.WHITE, roof))
	k._post(Vector3(0, 9.5, 0), 6.5, 2.6)

## Two padded arms that sweep the floor while the music plays and swing up out of the way when it stops.
func _arms(k: Kit) -> void:
	var g := Node3D.new()
	var parts := []
	var cols := []
	var boxes := []
	for s in [-1.0, 1.0]:
		k._mesh(Kit._bar(5.6, 0.36, Mats.RED), Mats.puff(), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (CORE + 5.4), 0, 0)), g)
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 11.2
		cols.append({"shape": cap, "xf": Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (CORE + 5.4), 0, 0))})
		boxes.append({"c": Vector3(s * (CORE + 5.4), 0, 0), "h": Vector3(5.7, 0.36, 0.36)})
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, arm + arm_spin * (t - now)), Vector3(0, arm_y, 0))
	k.mover(g, cols, motion, {"power": 4.6, "up": 0.65})
	k.add_hazard(motion, boxes, Vector3.ZERO, R + 4.0, true)

static func _seahorse() -> ArrayMesh:
	var skin := Color("ffffff")
	var fin := Color("ff8fc0")
	var parts := []
	# an S from the curled tail to the neck
	for i in 13:
		var u := i / 12.0
		var a := lerpf(-2.6, 1.05, u)
		var at := Vector3(0, 0.34 + u * 1.25, 0.1 + sin(a) * 0.34) if u > 0.25 else Vector3(0, 0.3 + 0.1 * sin(u * 12.0), 0.28 - u * 1.9)
		parts.append([Mats.ball(lerpf(0.16, 0.46, minf(1.0, u * 1.6)) if u < 0.75 else lerpf(0.46, 0.3, (u - 0.75) * 4.0), 14), Transform3D(Basis(), at), skin])
	parts.append([Mats.ball(0.4, 16), Transform3D(Basis.from_scale(Vector3(0.9, 0.95, 1.1)), Vector3(0, 1.95, 0.5)), skin])
	parts.append([Mats.tube(0.19, 0.13, 0.5, 12), Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.15), Vector3(0, 1.86, 1.0)), skin])
	parts.append([Mats.ball(0.18, 10), Transform3D(Basis(), Vector3(0, 1.82, 1.24)), skin])
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.1, 10), Transform3D(Basis.from_scale(Vector3(0.6, 1.3, 1)), Vector3(s * 0.33, 2.05, 0.68)), Color("2a1f4d")])
		parts.append([Mats.ball(0.36, 12), Transform3D(Basis(Vector3.BACK, -s * 0.5) * Basis.from_scale(Vector3(0.25, 0.7, 1.0)), Vector3(s * 0.46, 1.1, -0.05)), fin])
	for i in 3:
		parts.append([Mats.tube(0.12, 0.02, 0.36, 8), Transform3D(Basis(Vector3.RIGHT, -0.35 + i * 0.35), Vector3(0, 2.38 - absf(i - 1.0) * 0.05, 0.34 + i * 0.16)), Color("ffc93d")])
	# saddle and the candy pole
	parts.append([Mats.ball(0.5, 16), Transform3D(Basis.from_scale(Vector3(1.05, 0.34, 1.0)), Vector3(0, 0.94, -0.42)), Color("ff4d6d")])
	parts.append([Mats.ball(0.2, 10), Transform3D(Basis.from_scale(Vector3(2.0, 0.9, 0.7)), Vector3(0, 1.1, -0.86)), Color("ffc93d")])
	for i in 5:
		parts.append([Mats.tube(0.09, 0.09, 0.62, 8), Transform3D(Basis(), Vector3(0, 0.31 + i * 0.62, -0.02)), Color("fffaf0") if i % 2 else Color("ffc93d")])
	return Mats.toy_mesh(parts)

static func _note() -> ArrayMesh:
	return Mats.toy_mesh([[Mats.ball(0.24, 12), Transform3D(Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3(1.25, 0.9, 0.7)), Vector3(-0.2, 0, 0)), Color.WHITE], [Mats.tube(0.05, 0.05, 0.95, 8), Transform3D(Basis(), Vector3(0.04, 0.5, 0)), Color.WHITE],
		[Mats.ball(0.2, 10), Transform3D(Basis(Vector3.BACK, -0.7) * Basis.from_scale(Vector3(1.4, 0.5, 0.5)), Vector3(0.22, 0.86, 0)), Color.WHITE]])

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var ring := i % 2
		var a := TAU * i / n + 0.2
		var r := 6.0 if ring else 10.2
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func place_of(s: Dictionary, t := now) -> Vector3:
	var a: float = s.a - (turn + spin * (t - now)) if layout != 1 or s.r > SEAM else s.a - (turn_in - spin * 1.35 * (t - now))
	return Vector3(cos(a) * s.r, 0, sin(a) * s.r)

func update(t: float, dt: float, rnd) -> void:
	now = t + dt
	turn += spin * dt
	turn_in -= spin * 1.35 * dt
	arm += arm_spin * dt
	var playing: bool = part_ == "music" and rnd.phase in ["play", "countdown"]
	var pace := 1.0 + 0.16 * stops
	spin = move_toward(spin, (0.34 * pace * (1.0 if stops % 2 == 0 else -1.0)) if playing and rnd.phase == "play" else 0.0, dt * 1.1)
	arm_spin = move_toward(arm_spin, (-0.52 * pace * minf(1.0, stops) * (1.0 if stops % 2 == 0 else -1.0)) if playing and rnd.phase == "play" else 0.0, dt * 2.2)
	# down slowly, so there is time to get out from under them; up fast
	arm_y = move_toward(arm_y, LOW if playing and rnd.phase == "play" and stops > 0 else HIGH, dt * (2.6 if playing else 11.0))
	if rnd.phase == "play":
		_direct(dt, rnd)
	elif rnd.phase == "over" and part_ != "music":
		part_ = "music"
		Sfx.halt(false)
	_show(t, dt, rnd)

func _direct(dt: float, rnd) -> void:
	part_t -= dt
	match part_:
		"music":
			if part_t <= 0.0:
				_stop(rnd)
		"stop":
			_mount(rnd)
			if seats.all(func(s): return s.who != null):
				part_t = minf(part_t, 0.7)
			if part_t <= 0.0:
				_throw_off(rnd)
		"out":
			for c in losers:
				losers[c] += dt
				if losers[c] > 0.7 and not c.hidden_out and c.status == "active" and rnd.alive_count() > rnd.target:
					Fx.poof(null, c.global_position)
					Fx.confetti(c.global_position, 12, 2.0)
					Sfx.play("pop", c.global_position, 0.8)
					rnd.eliminate(c)
			if part_t <= 0.0:
				_go_on()

func _stop(rnd) -> void:
	part_ = "stop"
	part_t = 7.5 - 0.4 * stops
	Sfx.halt(true)
	Sfx.play("scratch", null, 1.0, 0.0)
	rnd.announce.emit("FIND A SEAT!", Mats.YELLOW)
	var alive: int = rnd.alive_count()
	var go := ceili((alive - rnd.target) / float(maxi(1, STAGES - stops)))
	seats = []
	saddled = {}
	if layout == 2:
		_let_loose(clampi(alive - go, mini(rnd.target, alive), 32))
		return
	for i in clampi(alive - go, mini(rnd.target, alive), 32):
		var best := {}
		var room := -1.0
		for tries in 30:
			var s := {"a": randf() * TAU, "r": sqrt(randf_range(16.0, 136.0))}
			if layout == 1 and absf(s.r - SEAM) < 1.0:
				continue             # not across the groove
			var near := 99.0
			for o in seats:
				near = minf(near, (Vector2.from_angle(s.a) * s.r).distance_to(Vector2.from_angle(o.a) * o.r))
			if near > room:
				room = near
				best = s
			if near > 3.4:
				break
		best.merge({"yaw": randf() * TAU, "who": null, "up": -randf() * 0.25, "bob": randf() * TAU})
		seats.append(best)

## The herd in its lanes: the more of them, the more lanes. Neighbours run the other way round.
func _let_loose(n: int) -> void:
	var lanes := LANES if n > 14 else [LANES[0], LANES[1], LANES[2]]
	var room := lanes.map(func(r): return int(TAU * r / 3.4))
	var all: int = room.reduce(func(x, y): return x + y)
	var left := n
	for i in lanes.size():
		var some := left if i == lanes.size() - 1 else mini(left, roundi(float(n) * room[i] / all))
		var from := randf() * TAU
		var way := (1.0 if i % 2 else -1.0) * (1.0 if stops % 2 else -1.0)
		for j in some:
			seats.append({"a": from + TAU * j / some, "r": lanes[i], "v": way * (2.9 + 0.35 * stops + 0.3 * i), "yaw": 0.0, "who": null, "up": -randf() * 0.25, "bob": randf() * TAU})
		left -= some

func _mount(rnd) -> void:
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or saddled.has(c) or c.state == "tumble" or c.fall_t > 0.0:
			continue
		var p: Vector3 = c.global_position
		var reach := 1.5 if c.state == "dive" else 1.2
		var pick := -1
		for i in seats.size():
			if seats[i].who != null or seats[i].up < 0.5 or p.y > 2.9:
				continue
			var at := place_of(seats[i])
			var far := Vector2(at.x - p.x, at.z - p.z).length()
			if far < reach:
				reach = far
				pick = i
		if pick < 0:
			continue
		seats[pick].who = c
		seats[pick].bob = 0.0
		saddled[c] = pick
		if c.grabbed_by:
			c.grabbed_by.release_grab()
		c.release_grab()
		c.state = "normal"
		c.model.kick(4.0)
		var at := place_of(seats[pick])
		Fx.ring(at + Vector3(0, 0.1, 0), Mats.YELLOW, 2.6, 0.35)
		Sfx.play("hop_on", at, 0.9 if c == rnd.watch else 0.5, 0.1)
		if c == rnd.watch:
			rnd.jolt("land", 0.6)
			rnd.announce.emit("+SAFE!", Mats.MINT)
			Sfx.play("qualify", null, 0.5, 0.0, 1.3)

func _throw_off(rnd) -> void:
	part_ = "out"
	part_t = 1.7
	losers = {}
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or saddled.has(c) or c.fall_t > 0.0:
			continue
		losers[c] = 0.0
		var p: Vector3 = c.global_position
		var away := Vector3(p.x, 0, p.z).normalized() * 9.0
		c.hit_immune = 0.0
		c.knock(away + Vector3(0, 13.5, 0), true)
		if c == rnd.watch:
			rnd.jolt("hit", 1.0)
	if not losers.is_empty():
		Sfx.play("bounce", null, 1.0, 0.05, 0.7)
		Sfx.play("ooh", null, 0.8)

func _go_on() -> void:
	part_ = "music"
	stops += 1
	part_t = randf_range(5.0, 8.5) - 0.3 * stops
	for c in saddled:
		if c.seat != null:
			c.seat = null
			c.linear_velocity = Vector3(randf_range(-2, 2), 6.0, randf_range(-2, 2))
	saddled = {}
	for s in seats:
		s.who = null
	Sfx.halt(false)
	Sfx.want_tempo = 1.0 + 0.045 * stops

func _show(t: float, dt: float, rnd) -> void:
	var beat := t * (2.2 + 0.2 * stops)
	var on := part_ == "music"
	glow = move_toward(glow, 1.0 if on else 0.0, dt * 6.0)
	for i in 2:
		lamps[i].emission_energy_multiplier = lerpf(0.05, 1.6 if G.calm() or (int(beat) + i) % 2 == 0 else 0.3, glow)
	roof.rotation.y = -turn
	for i in 32:
		var s: Dictionary = seats[i] if i < seats.size() else {}
		if s.is_empty():
			herd.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
			spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
			continue
		s.up = clampf(s.up + dt * (4.0 if not on else -4.0), -0.3, 1.0)
		var size := maxf(0.001, s.up)
		size *= 1.0 + 0.5 * sin(size * PI) * (1.0 if not on else 0.0)
		if s.has("v"):
			# they tire after a while, and a rider slows them down at once
			var pace: float = s.v * (0.55 if s.who != null else clampf(part_t / 3.5, 0.35, 1.0)) * maxf(0.0, s.up)
			s.a += pace / s.r * dt
			s.yaw = turn + atan2(-sin(s.a - turn) * signf(s.v), cos(s.a - turn) * signf(s.v))
		var at := place_of(s, now)
		s.bob += dt * 5.0
		var lift := 0.0 if not s.has("v") or s.who != null or on else 0.32 * absf(sin(s.bob * 1.7))
		if s.who != null:
			lift = 0.3 + 0.28 * sin(s.bob - PI / 2.0)
		var yaw: float = s.yaw - (turn if layout != 1 or s.r > SEAM else turn_in)
		herd.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(size, size, size)), at + Vector3(0, lift, 0)))
		spots.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (maxf(0.001, s.up) if s.who == null else 0.001)), at + Vector3(0, 0.03, 0)))
		if s.who != null and saddled.has(s.who):
			s.who.seat = at + Vector3(0, SADDLE + lift, 0) - Vector3(sin(yaw), 0, cos(yaw)) * 0.36
			s.who.yaw = yaw
	for i in 14:
		var u := fposmod(t * 0.28 + i / 14.0, 1.0)
		var a := i * 2.4 + t * 0.5
		var z := sin(u * PI) * glow * 0.9
		notes.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(t + i) * 0.6).scaled(Vector3.ONE * maxf(0.001, z)), Vector3(cos(a) * (2.0 + u * 2.4), 2.6 + u * 4.6, sin(a) * (2.0 + u * 2.4))))
	if rnd.watch and rnd.phase == "play":
		var free := seats.filter(func(s): return s.who == null).size()
		if part_ == "stop":
			hud_text = "YOU HAVE A SEAT!" if saddled.has(rnd.watch) else "FREE SEATS  %d   ·   %d s" % [free, ceili(maxf(part_t, 0.0))]
		else:
			hud_text = rnd.alive_text()
	elif rnd.phase == "over":
		hud_text = ""

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	if c.seat != null:
		return Vector2.ZERO
	var p := c.global_position
	if part_ == "stop":
		if b.memo.get("stop", -1) != stops:
			b.memo.stop = stops
			b.memo.late = randf_range(0.12, 0.3) + (1.05 - b.p.skill) * randf_range(0.1, 1.0)
			b.memo.erase("seat")
		b.memo.late -= dt
		if b.memo.late > 0.0:
			return Vector2.ZERO
		var mine: int = b.memo.get("seat", -1)
		if think and (mine < 0 or mine >= seats.size() or seats[mine].who != null or randf() < 0.05):
			mine = -1
			var cost := INF
			for i in seats.size():
				if seats[i].who != null:
					continue
				var at := place_of(seats[i])
				var far := Vector2(at.x - p.x, at.z - p.z).length() * randf_range(1.0, 1.5 - 0.4 * b.p.skill)
				# somebody else is nearer: better look for another one
				for o in b.round_ref.contestants:
					if o != c and not o.hidden_out and not saddled.has(o) and o.status == "active" and Vector2(at.x - o.global_position.x, at.z - o.global_position.z).length() < far - 0.6:
						far += 2.2 * b.p.skill
				if far < cost:
					cost = far
					mine = i
			b.memo.seat = mine
		if mine < 0 or mine >= seats.size():
			return b.idle_around(dt, finish_area)
		var at := place_of(seats[mine])
		if seats[mine].has("v"):
			# head it off: aim at where it will be
			var s: Dictionary = seats[mine]
			var a: float = s.a - turn + s.v / s.r * minf(1.1, Vector2(at.x - p.x, at.z - p.z).length() / 9.0) * (0.35 + 0.75 * b.p.skill)
			at = Vector3(cos(a) * s.r, 0, sin(a) * s.r)
		var off := Vector2(at.x - p.x, at.z - p.z)
		if think and off.length() < 3.2 and off.length() > 1.6 and c.grounded and randf() < 0.16 * b.p.dive:
			c.input.dive = true
		return _past_core(p, off.normalized() * b.p.speed, off.length())
	# music: stroll about on the turning floor and hop over the arms
	b.memo.walk = b.memo.get("walk", 0.0) - dt
	if b.memo.walk <= 0.0 or not b.memo.has("to"):
		b.memo.walk = randf_range(1.2, 3.0)
		b.memo.to = {"a": randf() * TAU, "r": randf_range(3.6, 8.6)}
	var goal := place_of(b.memo.to)
	var m: Vector2 = _past_core(p, b.seek(goal.x, goal.z, 0.62), 99.0)
	if think:
		b.hop(m, t)
	return m

## Around the organ in the middle, not into it.
func _past_core(p: Vector3, m: Vector2, far: float) -> Vector2:
	var me := Vector2(p.x, p.z)
	if me.length() < CORE + 1.6 and far > 1.0 and m.dot(me) < 0.0:
		var side := me.orthogonal().normalized()
		return side * signf(side.dot(m) + 0.001) * m.length()
	return m
