extends Course
## Final race over the funfair: up a big wheel, across the spinning teacups, over a small wheel that turns against
## you, past the swing boat and up the giant wheel to the moon. First on the golden pad wins.

const HALF_W := 5.6
const DECK := 0.9                                # thickness of a gondola's floor
## "z", "y": the hub. "r": radius, "n": gondolas, "l": half their length, "w": turning speed (> 0 lifts the near side),
## "near": edge of the deck you come from, "far": edge of the deck you leave to, "to": its height
const WHEELS := [
	{"z": -36.05, "y": 4.0, "r": 10.0, "n": 12, "l": 1.75, "w": 0.34, "near": -24.0, "far": -48.1, "from": 0.0, "to": 8.0},
	{"z": -91.8, "y": 3.0, "r": 6.0, "n": 8, "l": 1.5, "w": -0.42, "near": -84.0, "far": -99.6, "from": 8.0, "to": 9.0},
	{"z": -130.3, "y": 14.0, "r": 15.0, "n": 16, "l": 1.9, "w": 0.27, "near": -113.0, "far": -147.6, "from": 9.0, "to": 22.0},
]
const CUPS := [-58.4, -66.0, -73.6]
const CUP_X := 3.7
const CUP_R := 3.1
const SWING := Vector3(0, 19.2, -106.3)
const SWING_L := 8.6
const GOAL := Vector3(0, 22.0, -151.6)

var riders := {}                  # gondola body -> [wheel, number]
var saucers := {}                # teacup body -> number
var bulbs: Array = []

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	time_limit = 180.0
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -48.0 and p.y > 7.0, "spawn": {"x": [-5, 5], "y": 9.2, "z": [-49.5, -52.5]}},
		{"test": func(p: Vector3) -> bool: return p.z < -78.0 and p.y > 7.0, "spawn": {"x": [-5, 5], "y": 9.2, "z": [-79.3, -81.8]}},
		{"test": func(p: Vector3) -> bool: return p.z < -99.6 and p.y > 8.0, "spawn": {"x": [-5, 5], "y": 10.2, "z": [-100.6, -102.0]}},
		{"test": func(p: Vector3) -> bool: return p.z < -109.4 and p.y > 8.0, "spawn": {"x": [-5, 5], "y": 10.2, "z": [-109.8, -111.2]}},
	]
	custom_ai = true
	_nav()

func finish_test(p: Vector3) -> bool:
	return Vector2(p.x - GOAL.x, p.z - GOAL.z).length() < 2.4 and p.y > GOAL.y + 0.4

func progress(c) -> float:
	var p: Vector3 = c.global_position
	return -p.z + p.y * 0.6 - (absf(p.x) * 0.4 if p.z < -147.0 else 0.0)

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 4.0, 12.0, 3.0, 1.2, 6)

func way() -> Array[Vector3]:
	return [Vector3(0, 0, 0), Vector3(0, 3, -16), Vector3(0, 16, -36), Vector3(0, 11, -52), Vector3(0, 9, -66), Vector3(0, 11, -91), Vector3(0, 12, -104), Vector3(0, 26, -124), Vector3(0, 30, -136), GOAL]

func sights() -> Array:
	return [
		[Vector3(27, 7, -6), Vector3(24, 13, -20), Vector3(0, 4, -36), Vector3(0, 7, -44)],
		[Vector3(-21, 15, -58), Vector3(-19, 13, -80), Vector3(0, 7, -72), Vector3(0, 6, -92)],
		[Vector3(31, 20, -104), Vector3(20, 30, -128), Vector3(0, 13, -130), Vector3(0, 22, -147)],
		[Vector3(7, 27, -139), Vector3(4, 25, -142), GOAL + Vector3(0, 0.8, 0), GOAL + Vector3(0, 0.6, 0)],
	]

# ---------------------------------------------------------------- the wheels

func angle(w: int, i: int, t: float) -> float:
	var q: Dictionary = WHEELS[w]
	return t * q.w + TAU * i / q.n

## Middle of a gondola's floor.
func seat_at(w: int, i: int, t: float) -> Vector3:
	var q: Dictionary = WHEELS[w]
	var a := angle(w, i, t)
	return Vector3(0, q.y + sin(a) * q.r, q.z + cos(a) * q.r)

func build(k: Kit, _round) -> void:
	start_area(k, 18, 18, 0)
	k.plat(Vector3(0, -0.5, -16.5), Vector3(15, 1, 15), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE)
	k.sweeper(Vector3(0, 0, -15.5), 7.0, 0.62, Callable(), 1.5, 0.0, 2, 0.38, Mats.RED, 8.0, true, false, true, 2.0)
	for w in WHEELS.size():
		_wheel(k, w)
	# the first landing, the teacups and the deck behind them
	k.plat(Vector3(0, 7.5, -51.1), Vector3(15, 1, 6.0), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	for i in CUPS.size():
		for s in [-1.0, 1.0]:
			_teacup(k, Vector3(s * CUP_X, 8.0, CUPS[i]), s * (1.0 if i % 2 == 0 else -1.0) * 0.62, i * 2 + int(s > 0), [Mats.EDGE, Mats.MINT, Mats.YELLOW, Mats.BLUE, Mats.PURPLE, Mats.ORANGE][i * 2 + int(s > 0)])
	k.plat(Vector3(0, 7.5, -81.0), Vector3(15, 1, 6.0), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.plat(Vector3(0, 8.5, -106.3), Vector3(15, 1, 13.4), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	_swing(k)
	for p in [Vector3(0, 0, -51.1), Vector3(0, 0, -81.0)]:
		k.pillar(p, 2.2, 7, -22, Mats.EDGE)
	k.pillar(Vector3(0, 0, -106.3), 2.6, 8, -22, Mats.PURPLE)
	k.pillar(Vector3(0, 0, -17), 1.8, -1, -22, Mats.EDGE)
	_moon(k)
	finish_area = {"x": [-1.5, 1.5], "z": [GOAL.z - 1.4, GOAL.z + 1.4], "y": GOAL.y + 1.4}

func _wheel(k: Kit, w: int) -> void:
	var q: Dictionary = WHEELS[w]
	var hub := Vector3(0, q.y, q.z)
	var tint: Array = [[Mats.EDGE, Mats.YELLOW, Mats.BLUE], [Mats.ORANGE, Mats.MINT, Mats.YELLOW], [Mats.PURPLE, Mats.EDGE, Mats.MINT]][w]
	# two rims with spokes, joined by the axle; the gondolas hang between them
	var side := HALF_W + 0.5          # close enough that nobody gets a foot between rim and gondola
	var frame := []
	for s in [-1.0, 1.0]:
		var steps: int = q.n * 2
		for i in steps:
			var a: float = TAU * (i + 0.5) / steps
			var long: float = TAU * (q.r + 0.1) / steps + 0.2
			frame.append([Mats.rbox(Vector3(0.5, 0.62, long), 0.16), Transform3D(Basis(Vector3.RIGHT, -a - PI / 2.0), Vector3(s * side, sin(a) * (q.r + 0.1), cos(a) * (q.r + 0.1))), tint[0] if i % 2 else Color("fffaf0")])
		for i in range(0, q.n, 2):
			var a: float = TAU * i / q.n
			frame.append([Mats.tube(0.17, 0.17, q.r, 8), Transform3D(Basis(Vector3.RIGHT, -a + PI / 2.0), Vector3(s * side, sin(a) * q.r * 0.5, cos(a) * q.r * 0.5)), Color("fffaf0")])
		frame.append([Mats.ball(1.35 + 0.05 * q.r, 20), Transform3D(Basis.from_scale(Vector3(0.45, 1, 1)), Vector3(s * (side + 0.1), 0, 0)), tint[1]])
	frame.append([Mats.tube(0.5, 0.5, side * 2.0, 16), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), tint[2]])
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh(frame), Mats.paint(), Transform3D.IDENTITY, g)
	# light bulbs that chase each other around the rim
	for half in 2:
		var lamps := []
		for s in [-1.0, 1.0]:
			for i in range(half, q.n * 3, 2):
				var a: float = TAU * i / (q.n * 3)
				lamps.append([Mats.ball(0.2, 8), Transform3D(Basis(), Vector3(s * (side + 0.3), sin(a) * (q.r + 0.1), cos(a) * (q.r + 0.1))), Color.WHITE])
		var m: StandardMaterial3D = Mats.mat(Color("fff2c0"), 0.4, 0.0, Color("ffd98a"), 1.0).duplicate()
		k._mesh(Mats.toy_mesh(lamps), m, Transform3D.IDENTITY, g)
		bulbs.append([m, half])
	k.mover(g, k.fit(frame, Transform3D.IDENTITY, 0.6), func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -t * q.w), hub))
	# legs outside the rims, two on each side
	var legs := []
	for s in [-1.0, 1.0]:
		for d in [-1.0, 1.0]:
			var top: Vector3 = hub + Vector3(s * (side + 1.25), 0, 0)
			var foot := Vector3(s * (side + 2.4), -22.0, q.z + d * (3.0 + q.r * 0.55))
			var along := foot - top
			var up := -along.normalized()
			var rot := Basis(Quaternion(Vector3.UP, up))
			legs.append([Mats.tube(0.42, 0.62, along.length(), 14), Transform3D(rot, (top + foot) / 2.0), tint[2]])
		legs.append([Mats.ball(0.95, 16), Transform3D(Basis(), hub + Vector3(s * (side + 1.25), 0, 0)), Color("fffaf0")])
	k.overhead.append(k._mesh(Mats.toy_mesh(legs), Mats.paint()))
	k.solid(legs)
	var size := Vector3(HALF_W * 2.0, DECK, q.l * 2.0)
	for i in q.n:
		var n := Node3D.new()
		var c: Color = tint[i % 3]
		k._mesh(Mats.rbox(size, 0.28), Mats.relief("studs", c, 0.45), Transform3D(Basis(), Vector3(0, -DECK / 2.0, 0)), n)
		# a scalloped skirt and the pins that hold it in the rims
		var trim := []
		for e in 9:
			var x: float = (e - 4.0) * size.x / 9.4
			trim.append([Mats.ball(0.5, 12), Transform3D(Basis.from_scale(Vector3(1.15, 0.8, q.l * 1.72)), Vector3(x, -DECK + 0.02, 0)), Color("fffaf0") if e % 2 else c.lightened(0.35)])
		for s in [-1.0, 1.0]:
			trim.append([Mats.tube(0.2, 0.2, 0.9, 10), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * (HALF_W + 0.4), -DECK / 2.0, 0)), Color("fffaf0")])
		k._mesh(Mats.toy_mesh(trim), Mats.paint(), Transform3D.IDENTITY, n)
		var no: int = i
		var body := k.mover(n, [{"shape": k._box(size + Vector3(0, 0.3, 0)), "xf": Transform3D(Basis(), Vector3(0, -DECK / 2.0 - 0.15, 0))}], func(t: float) -> Transform3D: return Transform3D(Basis(), seat_at(w, no, t)))
		riders[body] = [w, i]

func _teacup(k: Kit, p: Vector3, speed: float, no: int, c: Color) -> void:
	var cream := Color("fffaf0")
	var parts := [[Mats.tube(CUP_R, CUP_R, 0.4, 40), Transform3D(Basis(), Vector3(0, -0.2, 0)), cream], [Mats.tube(CUP_R * 0.5, CUP_R * 0.97, 0.7, 36), Transform3D(Basis(), Vector3(0, -0.72, 0)), c]]
	for i in 12:
		var a := TAU * i / 12.0
		parts.append([Mats.ball(0.26, 10), Transform3D(Basis.from_scale(Vector3(1, 0.09, 1)), Vector3(cos(a), 0, sin(a)) * (CUP_R - 0.45) + Vector3(0, 0.005, 0)), c])
	var cup := [[Mats.tube(0.62, 1.12, 1.15, 26), Transform3D(Basis(), Vector3(0, 0.57, 0)), c], [Mats.tube(1.2, 1.2, 0.2, 26), Transform3D(Basis(), Vector3(0, 1.2, 0)), cream], [Mats.tube(1.0, 1.0, 0.04, 24), Transform3D(Basis(), Vector3(0, 1.31, 0)), Color("c9763f")]]
	for i in 7:
		var a := -1.25 + 2.5 * i / 6.0
		cup.append([Mats.ball(0.17, 8), Transform3D(Basis(), Vector3(1.0 + cos(a) * 0.52, 0.72 + sin(a) * 0.42, 0)), cream])
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh(parts + cup), Mats.paint(), Transform3D.IDENTITY, g)
	var disc := CylinderShape3D.new()
	disc.radius = CUP_R
	disc.height = 1.0
	var body := k.mover(g, [{"shape": disc, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}] + k.fit(cup, Transform3D.IDENTITY, 0.3), func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * speed), p))
	saucers[body] = no
	k.pillar(p, 0.8, p.y - 1.0, -22, c)

func swing_angle(t: float) -> float:
	return 0.95 * sin(t * 1.55)

## A swing boat that sweeps across the last deck.
func _swing(k: Kit) -> void:
	var g := Node3D.new()
	var hull := []
	for i in 9:
		var u := (i - 4.0) / 4.0
		hull.append([Mats.ball(1.05 - 0.35 * u * u, 16), Transform3D(Basis.from_scale(Vector3(1.0, 0.85, 1.15)), Vector3(u * 3.0, -SWING_L + 0.9 * u * u, 0)), Mats.RED if i % 2 else Color("fffaf0")])
	for s in [-1.0, 1.0]:
		hull.append([Mats.ball(0.42, 12), Transform3D(Basis(), Vector3(s * 3.35, -SWING_L + 1.75, 0)), Mats.YELLOW])
	var rods := []
	for s in [-1.0, 1.0]:
		var foot := Vector3(s * 2.2, -SWING_L + 0.9, 0)
		rods.append([Mats.tube(0.13, 0.13, foot.length(), 8), Transform3D(Basis(Quaternion(Vector3.UP, -foot.normalized())), foot / 2.0), Color("e7e9f5")])
	rods.append([Mats.ball(0.55, 14), Transform3D(), Mats.YELLOW])
	k._mesh(Mats.toy_mesh(hull + rods), Mats.paint(), Transform3D.IDENTITY, g)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, swing_angle(t)), SWING)
	k.mover(g, k.fit(hull, Transform3D.IDENTITY, 0.8) + k.fit(rods, Transform3D.IDENTITY, 0.8), motion, {"power": 10.0, "up": 0.5})
	k.add_hazard(motion, [{"c": Vector3(0, -SWING_L + 0.3, 0), "h": Vector3(3.6, 1.0, 1.25)}], SWING, SWING_L + 6.0)
	var frame := []
	for s in [-1.0, 1.0]:
		frame.append([Mats.tube(0.4, 0.5, 24.0, 14), Transform3D(Basis(), Vector3(s * 11.6, SWING.y - 12.0, SWING.z)), Mats.BLUE])
		frame.append([Mats.ball(0.7, 14), Transform3D(Basis(), Vector3(s * 11.6, SWING.y, SWING.z)), Mats.YELLOW])
	frame.append([Mats.tube(0.4, 0.4, 23.2, 14), Transform3D(Basis(Vector3.BACK, PI / 2.0), SWING), Mats.BLUE])
	k.overhead.append(k._mesh(Mats.toy_mesh(frame), Mats.paint()))
	k.solid(frame)

## The moon is a boat with a sleepy face; the golden pad lies in its lap.
func _moon(k: Kit) -> void:
	k.plat(Vector3(0, GOAL.y - 0.5, -151.4), Vector3(10, 1, 7.4), Color("fff5c9"), Color("ffe48a"), Mats.ORANGE)
	var gold := Color("ffe48f")
	var parts := []
	for i in 16:
		parts.append([_moon_slice(i / 16.0, (i + 1) / 16.0), Transform3D(Basis(), GOAL + Vector3(0, 4.3, 0)), gold])
	k.solid(parts, Transform3D.IDENTITY, false, 0.3)
	for q in [[-5.6, -3.4, 0.75], [5.2, -4.4, 0.55], [-7.9, 1.2, 0.5], [7.6, 0.4, 0.7], [4.2, -5.9, 0.35], [-4.1, -5.6, 0.4]]:
		var deep := _moon_depth(Vector2(q[0], q[1]))
		parts.append([Mats.ball(q[2], 14), Transform3D(Basis.from_scale(Vector3(1, 1, 0.18)), GOAL + Vector3(q[0], q[1] + 4.3, deep)), Color("f5c96a")])
	for s in [-1.0, 1.0]:
		for j in 5:
			var b := lerpf(-0.95, 0.95, j / 4.0)
			parts.append([Mats.ball(0.16, 8), Transform3D(Basis(), _on_moon(s * 1.35 + sin(b) * 0.55, -3.0 - cos(b) * 0.4)), Color("5a3a7a")])
		parts.append([Mats.ball(0.55, 14), Transform3D(Basis.from_scale(Vector3(1, 0.65, 0.4)), _on_moon(s * 2.4, -4.1)), Color("ffa9b8")])
	for j in 5:
		var b := lerpf(-0.8, 0.8, j / 4.0)
		parts.append([Mats.ball(0.13, 8), Transform3D(Basis(), _on_moon(sin(b) * 0.6, -4.1 - cos(b) * 0.3)), Color("5a3a7a")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	k.cyl_plat(GOAL + Vector3(0, 0.2, 0), 2.4, 0.4, Color("ffc83d"), Color("ffe48a"), Color("ffb300"))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.3
	ring.outer_radius = 2.6
	k.soft(k._mesh(ring, Mats.mat(Color("ffd23f"), 0.25, 0.6, Color("ff9d00"), 0.6), Transform3D(Basis(), GOAL + Vector3(0, 0.42, 0))))
	# a star on a string over the pad
	var star := Node3D.new()
	k.root.add_child(star)
	k.soft(star)
	var gem := []
	for i in 5:
		var a := TAU * i / 5.0
		gem.append([Mats.tube(0.46, 0.0, 0.95, 10), Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0) * 0.62), Color("ffd23f")])
	gem.append([Mats.ball(0.56, 16), Transform3D(Basis.from_scale(Vector3(1, 1, 0.75)), Vector3.ZERO), Color("ffd23f")])
	k._mesh(Mats.toy_mesh(gem), Mats.mat(Color("ffd23f"), 0.25, 0.5, Color("ff9d00"), 0.7), Transform3D.IDENTITY, star)
	k.updaters.append(func(t: float, _dt: float) -> void:
		star.position = GOAL + Vector3(0, 3.3 + sin(t * 2.0) * 0.25, 0)
		star.rotation.y = t * 1.5
		for b in bulbs:
			b[0].emission_energy_multiplier = 1.5 if (int(t * 2.4) + b[1]) % 2 == 0 or G.calm() else 0.25)
	for s in [-1, 1]:
		k.balloon(GOAL + Vector3(s * 12, 3 + s, -2), [Mats.EDGE, Mats.BLUE][(s + 1) / 2])

const MOON := [11.0, 9.3, 4.5]          # outer circle, inner circle, how far the inner one sits above it
const MOON_A := 2.147                   # half the angle between the tips, seen from the middle

## Inner edge of the moon in direction a.
static func _moon_in(a: float) -> float:
	var up := sin(a)
	return up * MOON[2] + sqrt(MOON[1] * MOON[1] - MOON[2] * MOON[2] * (1.0 - up * up))

## Half the depth of the moon at a place on its face, 0 outside it.
static func _moon_depth(p: Vector2) -> float:
	var edge := _moon_in(p.angle())
	var half: float = (MOON[0] - edge) / 2.0
	var off: float = (p.length() - edge - half) / maxf(half, 0.01)
	return half * 0.82 * sqrt(maxf(0.0, 1.0 - off * off))

func _on_moon(x: float, y: float) -> Vector3:
	return GOAL + Vector3(x, y, _moon_depth(Vector2(x, y - 4.3)) + 0.02)

static func _moon_slice(from: float, to: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 4
	var segs := 20
	for i in rows + 1:
		var a := -PI / 2.0 + lerpf(-MOON_A, MOON_A, lerpf(from, to, float(i) / rows))
		var e := Vector3(cos(a), sin(a), 0)
		var edge := _moon_in(a)
		var half: float = maxf(0.04, (MOON[0] - edge) / 2.0)
		for j in segs + 1:
			var f := TAU * j / segs
			st.set_normal((e * cos(f) + Vector3.BACK * sin(f) / 0.82).normalized())
			st.add_vertex(e * (edge + half + cos(f) * half) + Vector3.BACK * sin(f) * half * 0.82)
	for i in rows:
		for j in segs:
			var q := i * (segs + 1) + j
			for v in [q, q + 1, q + segs + 1, q + 1, q + segs + 2, q + segs + 1]:
				st.add_index(v)
	return st.commit()

# ---------------------------------------------------------------- the bots

func _nav() -> void:
	nav = [
		{"p": Vector3(0, 0, -9), "w": 4},
		{"p": Vector3(0, 0, -19), "w": 4, "lanes": [-5, -3, 3, 5]},
		{"p": Vector3(0, 0, -23), "w": 4},
		{"p": Vector3(0, 8, -50.5), "w": 4},
	]
	nav.append_array([
		{"p": Vector3(0, 8, -80), "w": 4},
		{"p": Vector3(0, 9, -101.5), "w": 4},
		{"p": Vector3(0, 9, -110.5), "w": 4},
		{"p": Vector3(0, GOAL.y, -149), "w": 1.5},
		{"p": GOAL + Vector3(0, 0.6, 0), "w": 0.3, "final": true},
		{"p": GOAL + Vector3(0, 0.6, -0.6), "w": 0.2},
	])

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	for w in WHEELS.size():
		var q: Dictionary = WHEELS[w]
		if p.z < q.near + 4.0 and p.z > q.far - 0.2:
			return _ride(b, w, p, t, think)
	b.memo.erase("go")
	if p.z < -51.0 and p.z > -78.4 and p.y > 4.0:
		return _over_cups(b, p)
	return b.race_think(dt, t, think)

## One wheel: wait for a gondola at the right height, step on, run on over the top as soon as the next one is in
## reach, and jump off on the other side.
func _ride(b, w: int, p: Vector3, t: float, think: bool) -> Vector2:
	var q: Dictionary = WHEELS[w]
	var c: Contestant = b.c
	if not b.memo.has("x") or b.memo.get("wheel", -1) != w:
		b.memo.wheel = w
		b.memo.x = randf_range(-HALF_W + 0.9, HALF_W - 0.9)
		b.memo.erase("go")
	var pace: float = b.p.speed
	var to_x := clampf((b.memo.x - p.x) * 0.3, -0.5, 0.5)
	if not c.grounded:
		return _aim(b, w, p, t) if b.memo.has("go") else Vector2(to_x, -0.4)
	var here: Array = riders.get(c.ground_collider, [])
	var edge: float = q.near
	var level: float = q.from
	if not here.is_empty():
		var g := seat_at(here[0], here[1], t)
		edge = g.z - q.l
		level = g.y
	elif p.z < q.far:
		return Vector2(to_x, -pace)
	if think:
		b.memo.erase("go")
		# how well a racer judges the height
		if not b.memo.has("eye"):
			b.memo.eye = b.gauss() * (1.15 - b.p.skill) * 0.9
		var soon := t + 0.45
		if not here.is_empty():
			var out: float = edge - q.far
			var climb: float = q.to - seat_at(w, here[1], t + 0.12).y + b.memo.eye * 0.5
			if out < 3.6 and climb < 1.1:
				b.memo.go = -1
		if not b.memo.has("go"):
			var best := 9.0
			for i in q.n:
				if not here.is_empty() and here[1] == i:
					continue
				var g := seat_at(w, i, soon)
				if g.z > (p.z if here.is_empty() else edge + q.l) - 1.0:
					continue
				var gap: float = edge - (g.z + q.l)
				var up: float = g.y - level + b.memo.eye * 0.5
				if gap < 3.4 and gap > -1.4 and up < 1.05 and up > -2.6 and gap + absf(up) < best:
					# not one that is about to dive under the far side, unless there is nothing else
					best = gap + absf(up)
					b.memo.go = i
	if not b.memo.has("go"):
		# nothing in reach: stand ready, a step from the edge
		var stand: float = edge + (1.5 if here.is_empty() else q.l * 0.8)
		return Vector2(to_x, clampf((stand - p.z) * 0.8, -1.0, 1.0) * pace)
	if p.z < edge + 0.55 and randf() > b.p.mistake * 0.4:
		b.jump()
		b.memo.erase("eye")
	return Vector2(to_x * 0.6, -1.0).limit_length(1.0) * pace

## In the air: land on the middle of the gondola, or well on the deck behind the wheel.
func _aim(b, w: int, p: Vector3, t: float) -> Vector2:
	var q: Dictionary = WHEELS[w]
	var v: Vector3 = b.c.linear_velocity
	var goal := Vector3(0, q.to, q.far - 1.6)
	var left := 0.3
	for i in 2:
		if b.memo.go >= 0:
			goal = seat_at(w, b.memo.go, t + left)
		left = clampf((v.y + sqrt(maxf(0.0, v.y * v.y + 60.0 * (p.y - 0.85 - goal.y)))) / 30.0, 0.05, 1.2)
	return Vector2(clampf((b.memo.x - p.x) * 0.3, -0.4, 0.4), clampf((goal.z - p.z - v.z * left) * 0.9, -1.0, 1.0))

## The teacups: around the cup on the shorter side, then a hop onto the next saucer.
func _over_cups(b, p: Vector3) -> Vector2:
	var c: Contestant = b.c
	var pace: float = b.p.speed
	if not b.memo.has("cup"):
		b.memo.cup = CUP_X * (1.0 if p.x > 0.0 else -1.0) if randf() < 0.75 else CUP_X * (1.0 if randf() < 0.5 else -1.0)
	var row := 0                    # the saucer to reach next
	while row < CUPS.size() and p.z < CUPS[row] + CUP_R + 0.2:
		row += 1
	var goal := Vector2(b.memo.cup, CUPS[row] + 2.2) if row < CUPS.size() else Vector2(b.memo.cup, -79.4)
	if not c.grounded:
		var v := c.linear_velocity
		var left := clampf((v.y + sqrt(maxf(0.0, v.y * v.y + 60.0 * (p.y - 8.85)))) / 30.0, 0.05, 1.0)
		return ((goal - Vector2(p.x + v.x * left, p.z + v.z * left)) * 0.9).limit_length(1.0)
	var m: Vector2
	if not saucers.has(c.ground_collider):
		if p.z < -78.0:
			return Vector2(0, -pace)
		m = Vector2(clampf((goal.x - p.x) * 0.5, -1.0, 1.0), -1.0 if absf(goal.x - p.x) < 1.6 or p.z > -52.6 else 0.0).limit_length(1.0) * pace
		if p.z < -53.5 and absf(goal.x - p.x) < 1.8:
			b.jump()
		return m
	var no: int = saucers[c.ground_collider]
	var hub := Vector2(CUP_X * (1.0 if no % 2 else -1.0), CUPS[no / 2])
	var off := Vector2(p.x, p.z) - hub
	# where to leave the saucer: on the side of the next one
	var gate := hub + (goal - hub).normalized() * (CUP_R - 0.35)
	var way_out := gate - Vector2(p.x, p.z)
	var k := clampf(-off.dot(way_out) / maxf(way_out.length_squared(), 0.01), 0.0, 1.0)
	if (off + way_out * k).length() < 1.75:
		# the cup is in the way: walk around it
		var turn := signf(off.cross(gate - hub))
		if absf(off.angle_to(gate - hub)) > 2.6:
			turn = 1.0 if c.cid % 2 else -1.0
		way_out = off.orthogonal().normalized() * -turn + off.normalized() * (2.15 - off.length())
	elif way_out.length() < 0.75 or off.length() > CUP_R - 0.25:
		b.jump()
		way_out = goal - Vector2(p.x, p.z)
	m = way_out.normalized() * pace
	return (m - Vector2(c.ground_vel.x, c.ground_vel.z) / 8.2 * (0.4 + 0.6 * b.p.skill)).limit_length(1.0)
