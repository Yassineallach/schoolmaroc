extends Course
## Bumper rings on a giant pinball table. Bumpers give points, the one that glows gives three, and knocking somebody
## off the table gives five. The table leans towards the drain, and two flippers throw everybody back up.
## Layout 1: a round table that turns like a whirlpool, with a hole in the middle; the bumpers go round in two circles.
## Layout 2: a second, smaller table stands on top of the first one. Bumpers up there count double.

const W := 13.0
const TOP := -19.0
const END := 17.0
const PADS := [[0.0, -11.5, 1.7], [-6.2, -7.5, 1.5], [6.2, -7.5, 1.5], [0.0, -4.2, 1.5], [-7.6, 0.4, 1.35], [7.6, 0.4, 1.35], [-3.2, 2.6, 1.25], [3.2, 2.6, 1.25]]
const KO := 5
## Whirlpool: the table, its hole, the two circles of bumpers { how many, how far out, how big, how fast }
const ROUND := 15.6
const HOLE := 3.4
const CIRCLES := [[4, 6.9, 1.15, 0.24], [7, 11.7, 1.35, -0.15]]
const STREAM := 1.9
const PULL := 1.0
## Top Table: how high and how big the upper one is, and where its four ramps end.
const RISE := 2.6
const TOP_R := 7.3
const FOOT := 13.4
const RAMP := 3.6

var pads: Array = []              # { "p", "r", "node", "pulse", "cap" }
var lit := 0
var lit_t := 0.0
var floats := {}                  # racer -> its rubber ring
var last_hit := {}                # racer -> [who bumped it, when]
var cool := {}
var flips: Array = []
var time := 0.0
var lamp_on: StandardMaterial3D
var lamp_off: StandardMaterial3D

func _init() -> void:
	mode = "points"
	rings = true
	points_goal = 50
	points_name = "POINTS"
	kill_y = -5.0
	sea_y = -8.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(24, 12, 0), Vector3(0, 8, -26), Vector3(-22, 9, -4), Vector3(0, 12, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [-16.0, 6.0]}

func arrange() -> void:
	if layout > 0:
		points_goal = 60 if layout == 1 else 65
		flyover = [Vector3(0, 25, 34), Vector3(26, 13, 4), Vector3(0, 9, -26), Vector3(-23, 10, 0), Vector3(0, 13, 25)]
		finish_area = {"x": [-9.0, 9.0], "z": [9.0, 12.5]}

func build(k: Kit, rnd) -> void:
	match layout:
		0:
			_long_table(k)
		1:
			_whirlpool(k)
		2:
			_two_storeys(k)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		k.mast(Vector3(cos(a) * 21, 8 + i % 2, sin(a) * 25), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	var cols := [[Mats.RED, Mats.NAVY], [Mats.YELLOW, Mats.NAVY], [Mats.BLUE, Mats.NAVY], [Mats.MINT, Mats.NAVY], [Mats.EDGE, Mats.NAVY]]
	var meshes := cols.map(func(c): return _float_mesh(c[0], c[1]))
	for c in rnd.contestants:
		var n := k._mesh(meshes[0] if c.is_player else meshes[1 + c.cid % 4], Mats.paint())
		k.soft(n)
		if c.is_player:
			k.worn(n)
		floats[c] = n

func _lamps() -> void:
	lamp_on = Mats.mat(Mats.YELLOW, 0.3, 0.0, Mats.YELLOW, 0.9)
	lamp_off = Mats.mat(Color("fff4dc"), 0.4)

func _light(cap: MeshInstance3D, on: bool) -> void:
	for i in cap.mesh.get_surface_count():
		cap.set_surface_override_material(i, lamp_on if on else lamp_off)

## Rolls of padding along a round edge, with gaps to push somebody through.
func _padding(k: Kit, r: float, gaps: int, open: float) -> void:
	var parts := []
	for i in gaps:
		var from := TAU * i / gaps + open / 2.0
		var to := TAU * (i + 1) / gaps - open / 2.0
		var n := int((to - from) * r / 1.35)
		for j in n:
			var a := lerpf(from, to, (j + 0.5) / n)
			var xf := Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, 0.52, sin(a) * r))
			parts.append([Mats.rbox(Vector3(0.95, 1.08, (to - from) * r / n + 0.12), 0.42), xf, Mats.NAVY if j % 4 == 0 else Mats.YELLOW])
			k._add_shape(k.statics, k._box(Vector3(0.95, 1.08, (to - from) * r / n + 0.12)), xf)
	k._mesh(Mats.toy_mesh(parts), Mats.paint())

## A ring of floor in 24 pieces; the stream runs round and a little inwards on each.
func _whirlpool(k: Kit) -> void:
	_lamps()
	var n := 24
	for i in n:
		var a := TAU * (i + 0.5) / n
		var out := Vector3(cos(a), 0, sin(a))
		var body := k._surface_body({"slip": 0.42, "conveyor": Vector3(-out.z, 0, out.x) * STREAM - out * PULL})
		var hull := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for y in [-1.0, 0.0]:
			for e: int in [0, 1]:
				var b := TAU * (i + e) / n
				pts.append(Vector3(cos(b) * ROUND, y, sin(b) * ROUND))
				pts.append(Vector3(cos(b) * HOLE, y, sin(b) * HOLE))
		hull.points = pts
		k._add_shape(body, hull, Transform3D.IDENTITY)
	k._mesh(_ring_floor(HOLE, ROUND, 96), Mats.mat(Color("6a55e0"), 0.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the painted spiral turns with the stream
	var paint := []
	for arm in 6:
		for i in 15:
			var u := i / 14.0
			var a := TAU * arm / 6.0 - u * 2.3
			var r := lerpf(HOLE + 0.9, ROUND - 1.4, u)
			paint.append([Mats.ball(1.0, 12), Transform3D(Basis(Vector3.UP, -a - PI / 2 - 0.55) * Basis.from_scale(Vector3(0.8 + u * 0.8, 0.03, 0.34 + 0.55 * u)), Vector3(cos(a) * r, 0.0, sin(a) * r)), [Color("a08fff"), Color("5fd4ff")][arm % 2]])
	var swirl := k._mesh(Mats.toy_mesh(paint), Mats.paint())
	swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(swirl)
	k.updaters.append(func(_t: float, dt: float) -> void: swirl.rotate_y(-dt * STREAM / 9.0))
	# the rim of the hole, and the water that runs down it
	var rim := TorusMesh.new()
	rim.inner_radius = HOLE - 0.28
	rim.outer_radius = HOLE + 0.22
	rim.rings = 48
	rim.ring_segments = 10
	k._mesh(rim, Mats.mat(Mats.HOT, 0.4), Transform3D(Basis.from_scale(Vector3(1, 0.4, 1)), Vector3(0, -0.02, 0)))
	var funnel := []
	for i in 7:
		var u := i / 6.0
		var r0 := HOLE - 0.1 - 1.9 * sqrt(u)
		funnel.append([Mats.tube(maxf(0.5, HOLE - 0.1 - 1.9 * sqrt(minf(1.0, u + 1.0 / 6.0))), r0, 1.02, 30), Transform3D(Basis(), Vector3(0, -0.5 - i * 1.0, 0)), [Color("57c7ff"), Color("eafaff")][i % 2]])
	var down := Mats.paint().duplicate() as StandardMaterial3D
	down.cull_mode = BaseMaterial3D.CULL_FRONT
	k.soft(k._mesh(Mats.toy_mesh(funnel), down))
	k._mesh(_ring_floor(HOLE, ROUND, 96, 0.9), Mats.mat(Mats.YELLOW))
	k._mesh(_ring_floor(HOLE, ROUND - 0.5, 72, 2.2), Mats.mat(Mats.HOT))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.pillar(Vector3(cos(a) * 9.0, 0, sin(a) * 9.0), 1.3, -2.0, -20, Mats.HOT)
	k.bleachers(Vector3(0, -2, -ROUND - 7), 0.0, 24)
	k.bleachers(Vector3(-ROUND - 7, -2, 0), PI / 2, 24)
	k.bleachers(Vector3(ROUND + 7, -2, 0), -PI / 2, 24)
	_padding(k, ROUND - 0.5, 5, 0.42)
	for c in CIRCLES.size():
		for i in CIRCLES[c][0]:
			_rider(k, c, TAU * i / CIRCLES[c][0])

## A flat ring, or with `side` its outer wall going down that far.
static func _ring_floor(r0: float, r1: float, n: int, side := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		st.set_normal(d if side > 0.0 else Vector3.UP)
		st.add_vertex(d * r1 - Vector3(0, side, 0) if side > 0.0 else d * r0)
		st.add_vertex(d * r1)
	for i in n:
		for v in [0, 2, 1, 1, 2, 3] if side > 0.0 else [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + v)
	return st.commit()

## A bumper that goes round with its circle.
func _rider(k: Kit, circle: int, a: float) -> void:
	var how: Array = CIRCLES[circle]
	var g := Node3D.new()
	var i := pads.size()
	var pad := _bumper_look(k, i, how[2], g)
	var motion := func(t: float) -> Transform3D:
		var b: float = a + float(how[3]) * t
		return Transform3D(Basis(), Vector3(cos(b) * how[1], 0, sin(b) * how[1]))
	var solid := []
	for f in k.fit(pad.parts, Transform3D(Basis.from_scale(pad.size), Vector3.ZERO), 0.25):
		solid.append({"shape": f.shape, "xf": f.xf})
	k.mover(g, solid, motion, {}, {"bounce": 9.5, "push": Vector2.ZERO, "off": Vector3.ZERO, "climb": false})
	pads.append({"p": Vector2(cos(a), sin(a)) * how[1], "r": how[2], "y": 0.0, "worth": 2 if circle == 0 else 1, "node": g.get_child(0), "pulse": 0.0, "cap": pad.cap, "col": pad.col, "motion": motion})

## The big round table, and a smaller one on legs in the middle of it with four ramps.
func _two_storeys(k: Kit) -> void:
	_lamps()
	k.cyl_plat(Vector3(0, -0.5, 0), ROUND, 1.0, Color("6a5cf0"), Color("8a72f5"), Mats.HOT, 64)
	k.pillar(Vector3.ZERO, 5.0, -1.0, -20, Mats.HOT)
	k.cyl_plat(Vector3(0, RISE / 2.0, 0), TOP_R, RISE, Color("ffe08a"), Color("fff5c9"), Mats.BLUE, 48)
	k.floor_ring(Vector3(0, RISE + 0.02, 0), 2.9, 0.3, Color("fff3b8"))
	var long := Vector2(FOOT - TOP_R + 0.35, RISE).length()
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		var lean := atan2(RISE, FOOT - TOP_R + 0.35)
		var mid := turn * Vector3(0, RISE / 2.0, (FOOT + TOP_R - 0.35) / 2.0)
		var xf := Transform3D(turn * Basis(Vector3.RIGHT, lean), mid - turn * Basis(Vector3.RIGHT, lean) * Vector3(0, 0.3, 0))
		k._mesh(Mats.rbox(Vector3(RAMP, 0.6, long), 0.18), Mats.relief("belt", Color("ffd45e"), 0.5), xf)
		k._add_shape(k.statics, k._box(Vector3(RAMP, 0.6, long)), xf)
		# what holds the ramp up
		var wedge := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for x in [-RAMP / 2 + 0.15, RAMP / 2 - 0.15]:
			pts.append_array([turn * Vector3(x, 0, TOP_R - 0.4), turn * Vector3(x, 0, FOOT - 0.9), turn * Vector3(x, RISE - 0.45, TOP_R - 0.4)])
		wedge.points = pts
		k._add_shape(k.statics, wedge, Transform3D.IDENTITY)
		k._mesh(_prism(pts), Mats.mat(Mats.BLUE))
	_padding(k, ROUND - 0.5, 4, 0.5)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (ROUND + 7), -2, 0), -PI / 2 * s, 24)
	k.bleachers(Vector3(0, -2, -ROUND - 7), 0.0, 24)
	for at in [[0.0, 0.0, 1.5, 1]] + range(4).map(func(i): return [4.95, TAU * (i + 0.5) / 4.0, 1.05, 1]) + range(8).map(func(i): return [11.6, TAU * (floorf(i / 2.0) + 0.5) / 4.0 + (0.24 if i % 2 else -0.24), 1.25, 0]):
		_bumper(k, pads.size(), Vector3(cos(at[1]) * at[0], RISE * at[3], sin(at[1]) * at[0]), at[2])
		pads[-1].worth = 2 if at[3] else 1

## Three corners on each side make the wedge under a ramp.
static func _prism(p: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[0, 1, 2], [3, 5, 4], [0, 2, 5], [0, 5, 3], [1, 4, 5], [1, 5, 2]]:
		for v in t:
			st.add_vertex(p[v])
	st.generate_normals()
	return st.commit()

func _long_table(k: Kit) -> void:
	var g := Node3D.new()
	k.root.add_child(g)
	var length := END - TOP
	var mid := (END + TOP) / 2.0
	k._mesh(Mats.rbox(Vector3(W * 2, 0.5, length), 0.3), Mats.relief("studs", Color("6a5cf0")), Transform3D(Basis(), Vector3(0, -0.25, mid)), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k._mesh(Mats.rbox(Vector3(W * 2 - 0.4, 1.4, length - 0.4), 0.5), Mats.mat(Mats.HOT), Transform3D(Basis(), Vector3(0, -1.1, mid)), g)
	var deck := k._surface_body({"slip": 0.42, "conveyor": Vector3(0, 0, 1.5)})
	k._add_shape(deck, k._box(Vector3(W * 2, 1.0, length)), Transform3D(Basis(), Vector3(0, -0.5, mid)))
	for s in [-1, 1]:
		k.pillar(Vector3(s * 8.0, 0, mid - 8), 1.5, -1.6, -20, Mats.HOT)
		k.pillar(Vector3(s * 8.0, 0, mid + 8), 1.5, -1.6, -20, Mats.HOT)
		k.bleachers(Vector3(s * (W + 7), -2, mid), -PI / 2 * s, 26)
	# arrows painted on the table, pointing up
	var paint := []
	for i in 4:
		for s in [-1.0, 1.0]:
			paint.append([Mats.rbox(Vector3(1.5, 0.03, 0.42), 0.01), Transform3D(Basis(Vector3.UP, s * 0.7), Vector3(s * 0.48, 0.015, 12.0 - i * 1.6)), Color("ffe37a") if i % 2 else Color.WHITE])
	for i in 24:
		var a := TAU * i / 24.0
		paint.append([Mats.ball(0.2, 8), Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(cos(a) * 10.6, 0.02, sin(a) * 9.4 - 5.0)), [Mats.YELLOW, Mats.MINT, Color.WHITE][i % 3]])
	k._mesh(Mats.toy_mesh(paint), Mats.paint())
	# soft walls with gaps: rivals leave through those, or down the drain
	for w in [[Vector3(0, 0.55, TOP + 0.45), Vector3(16.0, 1.1, 0.9)], [Vector3(-W + 0.45, 0.55, -10.5), Vector3(0.9, 1.1, 9.0)], [Vector3(W - 0.45, 0.55, -10.5), Vector3(0.9, 1.1, 9.0)],
			[Vector3(-W + 0.45, 0.55, 4.5), Vector3(0.9, 1.1, 11.0)], [Vector3(W - 0.45, 0.55, 4.5), Vector3(0.9, 1.1, 11.0)]]:
		k._mesh(Mats.rbox(w[1], 0.45), Mats.tex_mat(Mats.stripe_tex(Mats.YELLOW, Mats.NAVY, 6, true), 0.35, Color.WHITE, true), Transform3D(Basis(), w[0]))
		k._add_shape(k.statics, k._box(w[1]), Transform3D(Basis(), w[0]))
	_lamps()
	for i in PADS.size():
		_bumper(k, i, Vector3(PADS[i][0], 0, PADS[i][1]), PADS[i][2])
	for s in [-1.0, 1.0]:
		_flipper(k, s)

static func _float_mesh(a: Color, b: Color) -> ArrayMesh:
	var parts := []
	for i in 16:
		var t := TAU * i / 16.0
		parts.append([Mats.ball(0.27, 10), Transform3D(Basis(Vector3.UP, -t) * Basis.from_scale(Vector3(1, 0.95, 1.12)), Vector3(cos(t) * 0.66, 0, sin(t) * 0.66)), a if i % 4 else b])
	return Mats.toy_mesh(parts)

func _bumper(k: Kit, i: int, p: Vector3, r: float) -> void:
	var g := Node3D.new()
	g.position = p
	k.root.add_child(g)
	var pad := _bumper_look(k, i, r, g)
	k.solid(pad.parts, Transform3D(Basis.from_scale(pad.size), p), true, 0.25)
	pads.append({"p": Vector2(p.x, p.z), "r": r, "y": p.y, "worth": 1, "node": g, "pulse": 0.0, "cap": pad.cap, "col": pad.col})

## The model of a bumper as a child of g, and what is solid of it.
func _bumper_look(k: Kit, i: int, r: float, g: Node3D) -> Dictionary:
	var col: Color = [Mats.HOT, Mats.BLUE, Mats.MINT, Mats.ORANGE][i % 4]
	var n := Node3D.new()
	g.add_child(n)
	# the model has radius 1.5; its hat lies a little higher on a big one
	var size := Vector3(r / 1.5, (1.2 + 0.584 * r) / 2.076, r / 1.5)
	k.toy("bumper", Vector3.ZERO, col, n).scale = size
	var cap := k.toy("bumper_lamp", Vector3(0, 1.71 * size.y, 0), Color.WHITE, n)
	cap.scale = size
	_light(cap, false)
	var parts := [[Mats.tube(1.53, 1.2, 0.5, 28), Transform3D(Basis(), Vector3(0, 0.25, 0))], [Mats.tube(1.08, 1.08, 0.9, 24), Transform3D(Basis(), Vector3(0, 0.7, 0))],
		[Mats.ball(1.5, 26), Transform3D(Basis.from_scale(Vector3(1.02, 0.42, 1.02)), Vector3(0, 1.2, 0))], [Mats.ball(0.87, 20), Transform3D(Basis.from_scale(Vector3(1, 0.42, 1)), Vector3(0, 1.71, 0))]]
	return {"col": col, "cap": cap, "parts": parts, "size": size}

func _flipper(k: Kit, s: float) -> void:
	var f := {"side": s, "t": 9.0, "next": 2.0 + (0.7 if s > 0 else 0.0), "hit": {}}
	var g := Node3D.new()
	var arm := k.toy("flipper", Vector3.ZERO, Color.WHITE, g)
	arm.rotation.y = PI if s > 0.0 else 0.0          # it points to the middle
	k.toy("flipper_hub", Vector3.ZERO, Color.WHITE, g)
	var parts := [[World.pick("props", "flipper"), arm.transform], [Mats.tube(0.76, 0.7, 0.75, 20), Transform3D(Basis(), Vector3(0, 1.35, 0))]]
	k.mover(g, k.fit(parts), func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, s * _flip_angle(f)), Vector3(s * 9.0, 0, 13.4)))
	flips.append(f)

## Rests pointing a little downhill, snaps up, and sinks back.
func _flip_angle(f: Dictionary) -> float:
	var up := smoothstep(0.0, 0.1, f.t) * (1.0 - smoothstep(0.3, 0.75, f.t))
	return lerpf(0.38, -0.55, up)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var row := i / 8
		out.append({"pos": Vector3(((i % 8) - 3.5) * 2.7 + (0.5 if row % 2 else -0.5), 1.2, 8.0 - row * 0.0), "yaw": PI})
	if layout > 0:
		# all round, between the bumpers and the edge
		for i in n:
			var a := TAU * (i + 0.5) / n
			var r := 9.3 if i % 2 or layout == 2 and absf(sin(a * 2.0)) < 0.5 else 13.6
			if layout == 2 and r < 10.0:
				r = 8.9 if absf(sin(a * 2.0)) > 0.5 else 14.3
			out[i] = {"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))}
		out.shuffle()
		return out
	# two rows in front of the flippers, two at the top
	var zs := [8.6, 6.2, -14.4, -16.4]
	for i in n:
		out[i].pos.z = zs[(i / 8) % 4]
	out.shuffle()
	return out

func update(t: float, dt: float, rnd) -> void:
	time = t
	lit_t -= dt
	if lit_t <= 0.0:
		var old := lit
		while lit == old:
			lit = randi() % pads.size()
		lit_t = 5.0
		for i in pads.size():
			_light(pads[i].cap, i == lit)
	for p in pads:
		if p.has("motion"):
			var at: Transform3D = p.motion.call(t + dt)
			p.p = Vector2(at.origin.x, at.origin.z)
		p.pulse = move_toward(p.pulse, 0.0, dt * 4.5)
		var s: float = 1.0 + 0.055 * p.pulse          # it hardly grows sideways: there it would reach beyond what is solid
		p.node.scale = Vector3(s, 1.0 - 0.26 * p.pulse, s)
	var live: bool = rnd.phase == "play"
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out)
	for f in flips:
		f.t += dt
		# the arm still swings through racers it has just flicked: no second push from its round side
		if f.t < 0.45:
			for c in f.hit:
				if is_instance_valid(c) and c.state != "tumble":
					var v: Vector3 = c.linear_velocity
					if v.y > 9.0 or Vector2(v.x, v.z).length() > 20.0:
						var flat := Vector2(v.x, v.z).limit_length(20.0)
						c.linear_velocity = Vector3(flat.x, minf(v.y, 9.0), flat.y)
		f.next -= dt
		if f.next <= 0.0 and live:
			f.next = randf_range(1.5, 2.6)
			f.t = 0.0
			f.hit = {}
			Sfx.play("clam", Vector3(f.side * 9.0, 0, 13.4), 0.7, 0.05, 0.8)
		if f.t < 0.16:
			_flick(f, racers, rnd)
	for c in floats:
		var n: MeshInstance3D = floats[c]
		n.visible = not c.hidden_out
		if not n.visible:
			continue
		var tilt: Basis = Basis.from_euler(Vector3(c.lean_x(), c.yaw, c.lean_z())) if c.state != "tumble" else c.global_transform.basis
		n.transform = Transform3D(tilt, c.global_position + Vector3(0, -0.22 + 0.05 * sin(t * 7.0 + c.cid), 0))
		if live and c.status == "active":
			_touch(c, rnd)
	for c in rnd.contestants:
		# over the edge, and somebody gave the last push
		if c.fall_t > 0.0 and c.fall_t < 0.05 and last_hit.has(c) and live:
			var h: Array = last_hit[c]
			last_hit.erase(c)
			var by: Contestant = h[0]
			if time - h[1] < 3.5 and by.status == "active" and not by.hidden_out and not by.is_mate(c):
				rnd.add_points(by, KO)
				Sfx.play("star", by.global_position, 0.5, 0.0, 1.5)
				Fx.confetti(by.global_position + Vector3(0, 1, 0), 10, 1.8)
				if by == rnd.watch and by.is_player:
					rnd.announce.emit("KNOCK-OUT  +%d" % KO, Mats.YELLOW)
	if live and rnd.watch:
		hud_text = "POINTS  %s   ·   %s" % [rnd.tally(), rnd.through_text()]

func _touch(c: Contestant, rnd) -> void:
	var me := Vector2(c.global_position.x, c.global_position.z)
	for i in pads.size():
		var b: Dictionary = pads[i]
		var off: Vector2 = me - b.p
		if off.length() > b.r + 0.75 or c.global_position.y > b.y + 3.4 or c.global_position.y < b.y - 0.4 or cool.get(c, 0.0) > time:
			continue
		cool[c] = time + 0.3
		var d := off.normalized().rotated(randf_range(-0.18, 0.18))
		var into: float = maxf(0.0, -c.last_hv.dot(off.normalized()))
		c.linear_velocity = Vector3(d.x, 0, d.y) * clampf(9.5 + into * 0.45, 9.5, 15.0) + Vector3(0, 3.6, 0)
		if c.state == "dive":
			c.state = "normal"
		c.model.kick(-4.0)
		b.pulse = 1.0
		rnd.add_points(c, (3 if i == lit else 1) * b.worth)
		var mine: bool = c == rnd.watch
		Sfx.play("chime", Vector3(b.p.x, b.y + 1.0, b.p.y), 1.0 if mine else 0.3, 0.0, [1.0, 1.12, 1.26, 1.34, 1.5, 1.68, 1.89, 2.0][i % 8] * (1.0 if i != lit else 1.5) * 0.8)
		Fx.ring(Vector3(b.p.x, b.y + 1.1, b.p.y), b.col.lightened(0.3), 1.2 + b.r, 0.25)
		if mine:
			rnd.jolt("bounce", 0.7)
		return

func _flick(f: Dictionary, racers: Array, rnd) -> void:
	for c in racers:
		if f.hit.has(c) or c.global_position.y > 2.6 or c.status != "active":
			continue
		var x: float = (f.side * 9.0 - c.global_position.x) * f.side
		var z: float = c.global_position.z - 13.4
		if x > -0.6 and x < 7.4 and z > -3.4 and z < 1.6 + 0.3 * x:
			f.hit[c] = true
			c.linear_velocity = Vector3(-f.side * randf_range(0.0, 4.0), 8.5, -18.0)
			c.model.kick(5.0)
			Sfx.play("bounce", c.global_position, 0.9 if c == rnd.watch else 0.5, 0.05, 0.9)
			Fx.ring(c.global_position, Mats.YELLOW, 2.6, 0.3)
			if c == rnd.watch:
				rnd.jolt("bounce", 1.0)

func on_ring_bump(a, b, _force: float) -> void:
	last_hit[a] = [b, time]
	last_hit[b] = [a, time]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var me := Vector2(c.global_position.x, c.global_position.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and (b.memo.hold <= 0.0 or not b.memo.has("plan")):
		b.memo.hold = randf_range(0.7, 1.8)
		b.memo.plan = "pad"
		b.memo.pad = lit if randf() < 0.25 + 0.55 * b.p.skill else randi() % pads.size()
		if randf() < 0.18 + 0.5 * b.p.aggression:
			# somebody near an edge is an easy target
			var best = null
			var cost := 7.5
			for o in b.round_ref.contestants:
				if o == c or c.is_mate(o) or o.hidden_out or o.status != "active":
					continue
				var at := Vector2(o.global_position.x, o.global_position.z)
				var edge: float = minf(W - absf(at.x), END - at.y) if layout == 0 else ROUND - at.length()
				if layout == 1:
					edge = minf(edge, at.length() - HOLE)
				var k: float = me.distance_to(at) + edge * 0.5
				if k < cost:
					cost = k
					best = o
			if best:
				b.memo.plan = "ram"
				b.memo.prey = best
	var goal: Vector2 = pads[b.memo.get("pad", 0)].p
	if b.memo.get("plan", "") == "ram":
		var o = b.memo.prey
		if is_instance_valid(o) and not o.hidden_out and o.status == "active":
			goal = Vector2(o.global_position.x, o.global_position.z) + Vector2(o.linear_velocity.x, o.linear_velocity.z) * 0.2
			if think and me.distance_to(goal) < 3.6 and c.grounded and (me.y < 9.0 and absf(me.x) < 9.0 or layout > 0 and me.length() < 12.0 and me.length() > 6.0) and randf() < 0.3 * b.p.dive:
				c.input.dive = true
	if layout > 0:
		return _round_table(b, me, goal)
	# keep off the edges and out of the drain
	var danger := Vector2.ZERO
	if me.y > 9.5:
		danger.y = -(me.y - 9.5) * 0.6 * (0.4 + b.p.skill)
	if absf(me.x) > W - 2.6:
		danger.x = -signf(me.x) * (absf(me.x) - W + 2.6) * 0.7
	if me.y < TOP + 2.4:
		danger.y = 0.8
	return (b.seek(goal.x, goal.y, b.p.speed) + danger).limit_length(1.0)

## The bots on the two round tables: round the hole and up the ramps.
func _round_table(b, me: Vector2, goal: Vector2) -> Vector2:
	var c: Contestant = b.c
	var r := me.length()
	var way := goal - me
	var ram: bool = b.memo.get("plan", "") == "ram"
	if layout == 2:
		var up: bool = pads[b.memo.get("pad", 0)].y > 1.0 if not ram else b.memo.prey.global_position.y > RISE
		var high: bool = c.global_position.y > RISE + 0.3
		if up and not high:
			# to the foot of the nearest ramp, then straight up
			var side := snappedf(me.angle(), PI / 2.0)
			var dir := Vector2.from_angle(side)
			var off := me.dot(dir.orthogonal())
			if absf(off) > RAMP / 2.0 - 0.6 or c.global_position.y < 1.2 and r > FOOT + 0.5:
				goal = dir * (FOOT + 0.6)
				if absf(off) > 2.0 and r < FOOT - 0.5:
					goal = me.normalized().slerp(dir, 0.35) * (FOOT + 0.4)
			else:
				goal = dir * (TOP_R - 2.0)
			way = goal - me
		elif not up and high:
			way = me.normalized() * 6.0 if r > 1.0 else goal - me
			# down between two ramps
			var dir := Vector2.from_angle(snappedf(me.angle() - PI / 4.0, PI / 2.0) + PI / 4.0)
			way = dir * 9.0 - me
		elif not up:
			var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
			if (me + way * k).length() < TOP_R + 0.9 and k > 0.0 and k < 1.0:
				var by := me.orthogonal().normalized()
				way = by * signf(by.dot(way) + 0.001) * 4.0 + me.normalized() * (1.5 if r < TOP_R + 1.4 else 0.0)
	else:
		var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		if (me + way * k).length() < HOLE + 1.9 and k > 0.0 and k < 1.0:
			var by := me.orthogonal().normalized()
			way = by * signf(by.dot(way) + 0.001) * 4.0 + me.normalized()
	var m := way.normalized() * (float(b.p.speed) * minf(1.0, way.length() / 1.2 + 0.3))
	var danger := Vector2.ZERO
	if r > ROUND - 2.8:
		danger -= me.normalized() * (r - ROUND + 2.8) * 0.7
	if layout == 1 and r < HOLE + 2.6:
		danger += me.normalized() * (HOLE + 2.6 - r) * 0.8 * (0.4 + b.p.skill)
	return (m + danger).limit_length(1.0)
