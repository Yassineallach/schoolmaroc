extends Course
## Water balloon fight: tubs hand out balloons, the action button throws them. Every racer you soak is a point.
## Soaked racers drop what they carry and are left alone for a moment.
## Layout 1: a fort of sand in the middle with the biggest tub on its roof. Two ramps and two trampolines lead up.
## Layout 2: a round arena where nothing stays put. The walls turn round the middle, and the tubs drive round the edge.

const HALF := 18.0
const CARRY := 3
const SPEED := 19.0
const LIFT := 5.2
const GRAV := 21.0
const DIRECT := 1.25
const BURST := 2.0
const TUBS := [[0.0, 0.0], [-13.0, -13.0], [13.0, -13.0], [-13.0, 13.0], [13.0, 13.0]]
## Sand walls to hide behind: x, z, length, along x?
const TALL := 3.0
const FORT := 5.5
const FORT_FOOT := 12.2
const FORT_TUBS := [[0.0, 0.0], [-14.4, -14.4], [14.4, -14.4], [-14.4, 14.4], [14.4, 14.4]]
const FORT_WALLS := [[-9.5, -9.0, 5.0, true], [9.5, 9.0, 5.0, true], [9.5, -9.0, 5.0, true], [-9.5, 9.0, 5.0, true], [-15.0, -5.8, 5.0, false], [15.0, 5.8, 5.0, false], [-15.0, 5.8, 5.0, false], [15.0, -5.8, 5.0, false]]
## What bots have to walk round, and where they turn off.
const FORT_BOXES := [Rect2(-7.2, -7.2, 14.4, 14.4), Rect2(-11.9, -2.2, 23.8, 4.4)]
const FORT_CORNERS := [Vector2(-7.9, -7.9), Vector2(7.9, -7.9), Vector2(-7.9, 7.9), Vector2(7.9, 7.9), Vector2(-12.6, -2.6), Vector2(12.6, -2.6), Vector2(-12.6, 2.6), Vector2(12.6, 2.6)]
## Moving Walls: how far out, how long, how many, how fast each circle of walls is; then the tubs.
const DISC := 19.0
const TURNING := [[5.6, 5.0, 3, 0.30], [10.4, 6.0, 4, -0.17]]
const CARTS := 4
const CART_R := 15.4
const CART_SPEED := 0.135
const WALLS := [[-6.5, -6.5, 5.0, true], [6.5, 6.5, 5.0, true], [6.5, -6.5, 5.0, false], [-6.5, 6.5, 5.0, false], [0.0, -13.0, 6.0, true], [0.0, 13.0, 6.0, true], [-13.0, 0.0, 6.0, false], [13.0, 0.0, 6.0, false]]

var ammo := {}
var fill_t := {}
var cool := {}                    # racer -> when it may throw again
var dry := {}                     # racer -> when it can be soaked again
var hands := {}                   # racer -> balloon over its head
var shots: Array = []             # { "on", "p", "v", "by", "node", "t" }
var time := 0.0
var meshes: Array = []
var target_ring: MeshInstance3D
var tubs: Array = TUBS            # { x, z } of every tub, and how high it stands
var walls: Array = WALLS
var turning: Array = []           # the moving walls: { "r", "a", "w", "long" }

func _init() -> void:
	mode = "points"
	action = "THROW"
	points_goal = 14
	points_name = "SOAKED"
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 25, 36), Vector3(27, 13, 4), Vector3(0, 9, -26), Vector3(-24, 9, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [7.0, 12.0]}

func arrange() -> void:
	if layout == 1:
		tubs = FORT_TUBS
		walls = FORT_WALLS
		finish_area = {"x": [-7.0, 7.0], "z": [14.0, 16.0]}
	elif layout == 2:
		tubs = range(CARTS).map(func(i): return _cart(i, 0.0))
		walls = []
		finish_area = {"x": [-3.0, 3.0], "z": [-3.0, 3.0]}

func build(k: Kit, rnd) -> void:
	if layout == 2:
		_turntable(k)
	else:
		_square(k)
	if layout == 1:
		_fort(k)
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 27, 9 + i % 2, sin(a) * 27), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	_balloons(k, rnd)

func _square(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("ffeec4"), Color("ffe2a6"), Mats.BLUE)
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.BLUE)
	for s in [-1.0, 1.0]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 26)
		for ax in 2:
			var p := Vector3(s * (HALF - 0.4), 0.35, 0) if ax == 0 else Vector3(0, 0.35, s * (HALF - 0.4))
			var size := Vector3(0.8, 0.7, HALF * 2) if ax == 0 else Vector3(HALF * 2 - 1.6, 0.7, 0.8)
			k._mesh(Mats.rbox(size, 0.34), Mats.tex_mat(Mats.stripe_tex(Mats.EDGE, Color.WHITE, 6, true), 0.35, Color.WHITE, true), Transform3D(Basis(), p))
			k._add_shape(k.statics, k._box(size), Transform3D(Basis(), p))
	for w in walls:
		_wall(k, w)
	for t in tubs:
		_tub(k, Vector3(t[0], high(t), t[1]))

## How high the floor is where this tub stands.
func high(t) -> float:
	return TALL if layout == 1 and t[0] == 0.0 else 0.0

static func _cart(i: int, t: float) -> Array:
	var a := TAU * i / CARTS + CART_SPEED * t + 0.4
	return [cos(a) * CART_R, sin(a) * CART_R]

## The fort: ramps on the left and on the right, a trampoline in front and one behind.
func _fort(k: Kit) -> void:
	var g := World.prop("tricks", "fort")
	k.root.add_child(g)
	k._add_shape(k.statics, k._box(Vector3(FORT * 2 + 0.05, TALL, FORT * 2 + 0.05)), Transform3D(Basis(), Vector3(0, TALL / 2.0 - 0.02, 0)))
	var parts := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at := Vector3(sx * FORT, 0, sz * FORT)
			parts.append([Mats.tube(1.18, 1.1, 3.6, 20), Transform3D(Basis(), at + Vector3(0, 1.75, 0))])
			parts.append([Mats.tube(1.24, 1.24, 0.9, 20), Transform3D(Basis(), at + Vector3(0, 3.95, 0))])
			parts.append([Mats.tube(1.02, 0.12, 1.8, 16), Transform3D(Basis(), at + Vector3(0, 4.9, 0))])
	k.solid(parts, Transform3D.IDENTITY, true)
	for q in 4:
		var turn := Basis(Vector3.UP, q * PI / 2.0)
		for s in [-1.0, 1.0]:
			for i in 2:
				k._add_shape(k.frames, k._box(Vector3(0.92, 0.72, 0.62)), Transform3D(turn, turn * Vector3(s * (2.72 + 1.3 * i), TALL + 0.28, FORT - 0.36)))
	var run := FORT_FOOT - FORT + 0.2
	var long := Vector2(run, TALL).length()
	for s in [-1.0, 1.0]:
		var basis := Basis(Vector3.UP, s * PI / 2.0) * Basis(Vector3.RIGHT, atan2(TALL, run))
		var xf := Transform3D(basis, Vector3(s * (FORT_FOOT + FORT - 0.2) / 2.0, TALL / 2.0, 0) - basis * Vector3(0, 0.3, 0))
		k._mesh(Mats.rbox(Vector3(3.6, 0.6, long), 0.2), Mats.relief("slope", Color("ff9ccf"), 0.5), xf)
		k._add_shape(k.statics, k._box(Vector3(3.6, 0.6, long)), xf)
		var wedge := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for z in [-1.65, 1.65]:
			pts.append_array([Vector3(s * (FORT - 0.3), 0, z), Vector3(s * (FORT_FOOT - 1.0), 0, z), Vector3(s * (FORT - 0.3), TALL - 0.5, z)])
		wedge.points = pts
		k._add_shape(k.statics, wedge, Transform3D.IDENTITY)
		k._mesh(_prism(pts), Mats.mat(Color("ffd18f")))
		k.bounce_pad(Vector3(0, 0.05, s * 8.6), Vector2(3.2, 3.0), 15.5, Vector2(0, -s * 4.2), Mats.MINT if s < 0 else Mats.YELLOW)

static func _prism(p: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[0, 1, 2], [3, 5, 4], [0, 2, 5], [0, 5, 3], [1, 4, 5], [1, 5, 2]]:
		# whichever way round the corners were given
		var n := (p[t[1]] - p[t[0]]).cross(p[t[2]] - p[t[0]])
		var mid := (p[0] + p[1] + p[2] + p[3] + p[4] + p[5]) / 6.0
		var order: Array = [t[0], t[2], t[1]] if n.dot(p[t[0]] - mid) > 0.0 else t
		for v in order:
			st.add_vertex(p[v])
	st.generate_normals()
	return st.commit()

## Round floor, two circles of walls that turn against each other, and four tubs on wagons.
func _turntable(k: Kit) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), DISC, 1.0, Color("ffeec4"), Color("ffe2a6"), Mats.BLUE, 64)
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.BLUE)
	k.floor_ring(Vector3(0, 0.01, 0), CART_R, 0.5, Color("8fdcff"))
	k.floor_ring(Vector3(0, 0.01, 0), 8.0, 0.3, Color("ffc9e6"))
	var rim := []
	for i in 44:
		var a := TAU * i / 44.0
		var xf := Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (DISC - 0.45) + Vector3(0, 0.35, 0))
		var size := Vector3(0.8, 0.75, TAU * (DISC - 0.45) / 44.0 + 0.1)
		rim.append([Mats.rbox(size, 0.34), xf, Mats.EDGE if i % 2 else Color("fffaf0")])
		k._add_shape(k.statics, k._box(size), xf)
	k._mesh(Mats.toy_mesh(rim), Mats.paint())
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		k.bleachers(Vector3(sin(a) * 26, -2, cos(a) * 26), a + PI, 24)
	for c in TURNING:
		for i in c[2]:
			var a: float = TAU * i / c[2]
			var g := Node3D.new()
			k.toy("sand_wall_b" if c[1] > 5.5 else "sand_wall_a", Vector3.ZERO, Color.WHITE, g)
			var r: float = c[0]
			var w: float = c[3]
			var solid := k.fit(_wall_parts(c[1], Vector3.ZERO, true))
			k.mover(g, solid, func(t: float) -> Transform3D:
				var b := a + w * t
				return Transform3D(Basis(Vector3.UP, -b + PI / 2.0), Vector3(cos(b) * r, 0, sin(b) * r)))
			turning.append({"r": r, "a": a, "w": w, "long": c[1]})
	for i in CARTS:
		var g := Node3D.new()
		var cart := World.prop("tricks", "wagon", [Mats.HOT, Mats.BLUE, Mats.MINT, Mats.ORANGE][i])
		cart.scale = Vector3(0.86, 0.8, 0.9)
		g.add_child(cart)
		k.toy("balloon_tub", Vector3(0, 0.42, 0), Color.WHITE, g)
		var solid := k.fit(_tub_parts(Vector3(0, 0.42, 0)), Transform3D.IDENTITY, 0.4)
		solid.append({"shape": k._box(Vector3(4.3, 0.5, 4.2)), "xf": Transform3D(Basis(), Vector3(0, 0.25, 0))})
		k.mover(g, solid, func(t: float) -> Transform3D:
			var p := _cart(i, t)
			return Transform3D(Basis(Vector3.UP, -Vector2(p[0], p[1]).angle() + PI / 2.0), Vector3(p[0], 0, p[1])))

func _balloons(k: Kit, rnd) -> void:
	for col in [Mats.HOT, Mats.BLUE, Mats.YELLOW, Mats.MINT, Mats.PURPLE]:
		meshes.append(_balloon(col))
	for c in rnd.contestants:
		ammo[c] = 0
		var n := k._mesh(meshes[c.cid % 5], Mats.paint())
		k.soft(n)
		if c.is_player:
			k.worn(n)
		n.visible = false
		hands[c] = n
	for i in 40:
		var n := k._mesh(meshes[i % 5], Mats.paint())
		k.soft(n)
		n.visible = false
		shots.append({"on": false, "p": Vector3.ZERO, "v": Vector3.ZERO, "by": null, "node": n, "t": 0.0})
	# shows the watched racer whom a throw would go for
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 6
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff2d55")
	target_ring = k._mesh(tm, m)
	target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target_ring.visible = false

static func _balloon(c: Color) -> ArrayMesh:
	return Mats.toy_mesh([[Mats.ball(0.4, 14), Transform3D(Basis.from_scale(Vector3(1, 1.12, 1)), Vector3.ZERO), c], [Mats.tube(0.14, 0.03, 0.18, 8), Transform3D(Basis(), Vector3(0, 0.5, 0)), c.darkened(0.15)], [Mats.ball(0.09, 6), Transform3D(Basis(), Vector3(-0.17, 0.2, 0.3)), Color.WHITE]])

func _wall(k: Kit, w: Array) -> void:
	k.toy("sand_wall_b" if w[2] > 5.5 else "sand_wall_a", Vector3(w[0], 0, w[1])).rotation.y = 0.0 if w[3] else PI / 2
	k.solid(_wall_parts(w[2], Vector3(w[0], 0, w[1]), w[3]))

static func _wall_parts(long: float, at: Vector3, along: bool) -> Array:
	var w := [0.0, 0.0, long, along]
	var size := Vector3(w[2], 1.5, 1.3) if w[3] else Vector3(1.3, 1.5, w[2])
	var p := at + Vector3(0, 0.75, 0)
	var parts := [[Mats.rbox(size, 0.35), Transform3D(Basis(), p), Color("ffc877")]]
	var n := int(w[2] / 1.25)
	for i in n:
		var off: float = (i - (n - 1) / 2.0) * 1.25
		parts.append([Mats.rbox(Vector3(0.95, 0.5, 0.9), 0.16), Transform3D(Basis(), p + Vector3(off if w[3] else 0.0, 0.92, 0.0 if w[3] else off)), Color("ffdca3")])
	for i in 3:
		var off: float = (i - 1) * w[2] * 0.3
		for s in [-1.0, 1.0]:
			parts.append([Mats.ball(0.2, 10), Transform3D(Basis(), p + (Vector3(off, 0.1, s * 0.62) if w[3] else Vector3(s * 0.62, 0.1, off))), [Mats.EDGE, Color.WHITE, Mats.BLUE][i]])
	return parts

func _tub(k: Kit, p: Vector3) -> void:
	k.toy("balloon_tub", p)
	k.floor_ring(p + Vector3(0, 0.02, 0), 2.9, 0.3, Color("8fdcff"))
	k.solid(_tub_parts(p), Transform3D.IDENTITY, false, 0.4)

static func _tub_parts(p: Vector3) -> Array:
	var parts := [[Mats.tube(1.5, 1.75, 0.9, 26), Transform3D(Basis(), p + Vector3(0, 0.45, 0)), Mats.BLUE], [Mats.tube(1.55, 1.55, 0.05, 26), Transform3D(Basis(), p + Vector3(0, 0.91, 0)), Color("bdf0ff")]]
	for i in 12:
		var a := TAU * i / 12.0
		parts.append([Mats.ball(0.24, 8), Transform3D(Basis(), p + Vector3(cos(a) * 1.68, 0.9, sin(a) * 1.68)), Color.WHITE])
	var cols := [Mats.HOT, Mats.YELLOW, Mats.MINT, Mats.PURPLE, Mats.ORANGE]
	for i in 9:
		var a := i * 2.4
		var r := 0.32 * sqrt(i) * 1.15
		parts.append([Mats.ball(0.42, 12), Transform3D(Basis.from_scale(Vector3(1, 1.1, 1)), p + Vector3(cos(a) * r, 1.32 - r * 0.32, sin(a) * r)), cols[i % 5]])
		parts.append([Mats.ball(0.22, 8), Transform3D(Basis(), p + Vector3(cos(a) * r * 1.24, 1.78 - r * 0.42, sin(a) * r * 1.24)), cols[i % 5]])          # its knot
	# close the gaps between the padded edge and the balloons, so that nobody finds a foothold in them
	parts.append([Mats.tube(1.45, 1.62, 0.16, 26), Transform3D(Basis(), p + Vector3(0, 0.98, 0)), Color.WHITE])
	return parts

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := 9.6 if i % 2 else 15.6
		var p := Vector3(cos(a) * r, 1.2, sin(a) * r)
		if layout == 1:
			p = Vector3(cos(a) * (12.8 if i % 2 else 16.2), 1.2, sin(a) * (12.8 if i % 2 else 16.2))
			if absf(p.z) < 2.8 and absf(p.x) < FORT_FOOT + 1.0:
				p.z = 3.0 * signf(p.z + 0.001)
		elif layout == 2:
			p = Vector3(cos(a) * (8.0 if i % 2 else 12.9), 1.2, sin(a) * (8.0 if i % 2 else 12.9))
		out.append({"pos": _clear(p), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

## Moves a spot out of the walls and tubs.
func _clear(p: Vector3) -> Vector3:
	for w in walls:
		var hx: float = (w[2] if w[3] else 1.3) / 2.0 + 0.8
		var hz: float = (1.3 if w[3] else w[2]) / 2.0 + 0.8
		if absf(p.x - w[0]) < hx and absf(p.z - w[1]) < hz:
			if w[3]:
				p.z = w[1] + signf(p.z - w[1] + 0.001) * hz
			else:
				p.x = w[0] + signf(p.x - w[0] + 0.001) * hx
	for t in tubs:
		var off := Vector2(p.x - t[0], p.z - t[1])
		if off.length() < 2.6 and layout != 2:
			off = off.normalized() * 2.7 if off.length() > 0.05 else Vector2(2.7, 0)
			p.x = t[0] + off.x
			p.z = t[1] + off.y
	return p

func can_be_soaked(c: Contestant) -> bool:
	return c.status == "active" and not c.hidden_out and dry.get(c, 0.0) <= time and c.fall_t == 0.0

## Whom a throw goes for: the nearest one in front, unless a wall is in between.
func aim(c: Contestant, spread := 0.55) -> Contestant:
	var p := c.global_position
	var f := c.facing()
	var best: Contestant = null
	var cost := INF
	var reach := 17.0 if p.y < TALL else 23.0          # from the roof of the fort
	for o in c.round_ref.contestants:
		if o == c or c.is_mate(o) or not can_be_soaked(o):
			continue
		var d: Vector3 = o.global_position - p
		var l := Vector2(d.x, d.z).length()
		if l > reach or l < 0.1:
			continue
		var turn := acos(clampf((d.x * f.x + d.z * f.z) / l, -1.0, 1.0))
		if turn > spread + 0.5 / l:
			continue
		var k := l + turn * 9.0
		if k < cost:
			cost = k
			best = o
	return best

func on_action(c) -> void:
	var goal := aim(c)
	if goal:
		throw_at(c, goal, 0.0)
	else:
		var f: Vector3 = c.facing()
		_throw(c, f * SPEED * 0.8 + Vector3(0, LIFT, 0))

func throw_at(c: Contestant, goal: Contestant, miss: float) -> void:
	# leads the target and picks the arc that comes down on it
	var from := c.global_position + Vector3(0, 1.5, 0)
	var at := goal.global_position
	var v := goal.linear_velocity
	var time_there := 0.4
	for i in 3:
		time_there = Vector2(at.x + v.x * time_there - from.x, at.z + v.z * time_there - from.z).length() / SPEED
	at += Vector3(v.x, 0, v.z) * time_there * 0.9 + Vector3(randf_range(-miss, miss), 0, randf_range(-miss, miss))
	var flat := Vector3(at.x - from.x, 0, at.z - from.z)
	time_there = maxf(0.12, flat.length() / SPEED)
	_throw(c, flat / time_there + Vector3(0, (at.y - from.y) / time_there + GRAV * time_there / 2.0, 0))

func _throw(c: Contestant, v: Vector3) -> void:
	if c.round_ref == null or c.round_ref.phase != "play" or c.status != "active" or cool.get(c, 0.0) > time:
		return
	if ammo[c] <= 0:
		cool[c] = time + 0.4
		if c.is_player:
			Sfx.play("tick", null, 0.7)
			c.round_ref.announce.emit("+ GET A BALLOON!", Color.WHITE)
		return
	for s in shots:
		if s.on:
			continue
		s.on = true
		s.p = c.global_position + Vector3(0, 1.5, 0) + Vector3(v.x, 0, v.z).normalized() * 0.4
		s.v = v
		s.by = c
		s.t = 0.0
		s.node.mesh = hands[c].mesh
		ammo[c] -= 1
		cool[c] = time + 0.42
		c.yaw = atan2(v.x, v.z)
		c.model.kick(2.6)
		c.model.flop(0.0, 5.0)
		Sfx.play("throw", c.global_position, 0.9 if c == c.round_ref.watch else 0.4, 0.08)
		return

func update(t: float, dt: float, rnd) -> void:
	time = t
	if layout == 2:
		for i in CARTS:
			tubs[i] = _cart(i, t + dt)
	for s in shots:
		s.node.visible = s.on
		if s.on:
			_fly(s, dt, rnd)
	for c in rnd.contestants:
		_carry(c, dt, rnd)
	var w: Contestant = rnd.watch
	var goal: Contestant = aim(w) if w and w.status == "active" and not w.hidden_out and ammo[w] > 0 and rnd.phase == "play" else null
	target_ring.visible = goal != null
	if goal:
		target_ring.position = Vector3(goal.global_position.x, goal.shadow_y + 0.08, goal.global_position.z)
		var r := 1.1 + 0.1 * sin(t * 9.0)
		target_ring.scale = Vector3(r, 0.5, r)
	if w and rnd.phase == "play":
		hud_text = "BALLOONS  %d   ·   SOAKED  %s   ·   %s" % [ammo[w], rnd.tally(), rnd.through_text()]

func _carry(c: Contestant, dt: float, rnd) -> void:
	var n: MeshInstance3D = hands[c]
	n.visible = ammo[c] > 0 and not c.hidden_out and c.status == "active"
	if n.visible:
		var f := c.facing()
		var side := Vector3(f.z, 0, -f.x)
		n.position = c.global_position + Vector3(0, 0.25, 0) + f * 0.55 + side * -0.42
		var s: float = 0.85 + 0.14 * ammo[c] + 0.05 * sin(time * 8.0 + c.cid)
		n.scale = Vector3(s, 1.7 - s * 0.7, s)
	if c.hidden_out or c.status != "active" or c.state == "tumble" or rnd.phase == "over":
		return
	var near := false
	var big := 1.0
	for t in tubs:
		if Vector2(c.global_position.x - t[0], c.global_position.z - t[1]).length() < (3.0 if layout != 2 else 3.4) and c.global_position.y > high(t) - 0.2:
			near = true
			big = 1.6 if high(t) > 0.0 else 1.0
	fill_t[c] = fill_t.get(c, 0.0) + dt * big if near else 0.25
	if near and fill_t[c] > 0.4 and ammo[c] < CARRY:
		fill_t[c] = 0.0
		ammo[c] += 1
		c.model.kick(1.4)
		if c == rnd.watch:
			Sfx.play("pop", null, 0.7, 0.0, 0.9 + 0.15 * ammo[c])

func _fly(s: Dictionary, dt: float, rnd) -> void:
	s.t += dt
	var from: Vector3 = s.p
	s.v.y -= GRAV * dt
	s.p += s.v * dt
	s.node.position = s.p
	s.node.rotation = Vector3(s.t * 9.0, 0, s.t * 6.0)
	for c in rnd.contestants:
		if c != s.by and not c.is_mate(s.by) and can_be_soaked(c) and s.p.distance_to(c.global_position + Vector3(0, 0.1, 0)) < DIRECT:
			_burst(s, rnd)
			return
	if s.p.y < -8.0 or s.t > 4.0:
		s.on = false
		return
	var hit: Dictionary = rnd.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, s.p, Kit.L_WORLD | Kit.L_OBST))
	if not hit.is_empty():
		s.p = hit.position
		_burst(s, rnd)

func _burst(s: Dictionary, rnd) -> void:
	s.on = false
	s.node.visible = false
	var p: Vector3 = s.p
	Fx.splash(p, Color("8fe3ff"))
	Fx.ring(Vector3(p.x, maxf(0.1, p.y - 0.6), p.z), Color("d8f6ff"), 1.9, 0.25)
	Sfx.play("splat", p, 0.8)
	for c in rnd.contestants:
		if c == s.by or c.is_mate(s.by) or not can_be_soaked(c):
			continue
		var d: Vector3 = c.global_position - p
		if d.length() < BURST:
			_soak(c, s, d, rnd)

func _soak(c: Contestant, s: Dictionary, d: Vector3, rnd) -> void:
	dry[c] = time + 2.2
	cool[c] = time + 1.1
	ammo[c] = 0
	var push := Vector3(s.v.x, 0, s.v.z).normalized() * 6.0 + Vector3(d.x, 0, d.z).limit_length(1.0) * 2.0
	c.hit_immune = 0.0
	c.knock(push + Vector3(0, 5.5, 0), randf() < 0.45)
	if c == rnd.watch:
		rnd.jolt("hit", 0.8)
	var by: Contestant = s.by
	if by and is_instance_valid(by) and by.status == "active" and not by.hidden_out:
		rnd.add_points(by, 1)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var goal = null
	if ammo[c] == 0 or (b.memo.get("filling", false) and ammo[c] < CARRY):
		b.memo.filling = true
		var near := INF
		for q in tubs:
			var at := Vector2(q[0], q[1])
			# the tub in the middle is handy, and everybody knows it
			var k: float = me.distance_to(at) + (4.0 if at == Vector2.ZERO else 0.0) * b.p.caution
			if high(q) > 0.0 and p.y < TALL:
				k += 9.0 * b.p.caution
			if k < near:
				near = k
				goal = at + (me - at).normalized() * 2.45
	else:
		b.memo.filling = false
		var prey = b.memo.get("prey")
		if prey == null or not is_instance_valid(prey) or not can_be_soaked(prey) or b.memo.hold <= 0.0:
			prey = null
			var cost := INF
			for o in b.round_ref.contestants:
				if o == c or c.is_mate(o) or not can_be_soaked(o):
					continue
				var k: float = me.distance_to(Vector2(o.global_position.x, o.global_position.z)) + randf() * 5.0
				if k < cost:
					cost = k
					prey = o
			b.memo.prey = prey
			b.memo.hold = randf_range(1.0, 2.4)
		if prey:
			var at := Vector2(prey.global_position.x, prey.global_position.z)
			var far := me.distance_to(at)
			var side: Vector2 = (at - me).orthogonal().normalized() * (1.0 if c.cid % 2 else -1.0)
			# walk around the target at throwing distance
			goal = at - (at - me).normalized() * 6.0 + side * 3.0
			if think and far < 12.0 and cool.get(c, 0.0) <= t and randf() < 0.1 + 0.14 * b.p.skill and _sees(b, prey):
				throw_at(c, prey, (1.25 - b.p.skill) * far * 0.3)
	if goal == null:
		return b.idle_around(dt, finish_area)
	goal = goal.clamp(Vector2(-HALF + 1.6, -HALF + 1.6), Vector2(HALF - 1.6, HALF - 1.6))
	if layout == 1:
		goal = _to_the_roof(b, me, goal, b.memo.filling)
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed * 0.95)
	# duck away from balloons that are about to land here
	if think:
		b.memo.erase("dodge")
		for s in shots:
			if s.on and s.by != c:
				var to := me - Vector2(s.p.x, s.p.z)
				var v := Vector2(s.v.x, s.v.z)
				if to.length() < 6.5 and v.dot(to) > 0.0 and absf(v.normalized().cross(to)) < 1.4 and randf() < b.p.skill * 0.5:
					b.memo.dodge = v.orthogonal().normalized() * signf(v.cross(to) + 0.001)
	if b.memo.has("dodge"):
		return b.memo.dodge
	return _slide(me, m)

func _sees(b, prey: Contestant) -> bool:
	var q := PhysicsRayQueryParameters3D.create(b.c.global_position + Vector3(0, 1.3, 0), prey.global_position + Vector3(0, 0.6, 0), Kit.L_WORLD)
	return b.c.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Follows walls and tubs around instead of running into them.
func _slide(me: Vector2, m: Vector2) -> Vector2:
	if m.length() < 0.1:
		return m
	for w in turning:
		# the same for a wall that turns: seen from the wall it lies along x
		var a: float = w.a + w.w * time
		var axis := Vector2.from_angle(a + PI / 2.0)
		var out := Vector2.from_angle(a)
		var off: Vector2 = me - out * w.r
		var x := off.dot(axis)
		var y := off.dot(out)
		if absf(x) < w.long / 2.0 + 1.1 and absf(y) < 1.9 and m.dot(out) * y < 0.0:
			var along := m.dot(axis)
			return axis * signf(along if absf(along) > 0.25 else x + 0.001) * m.length()
	for w in walls:
		var hx: float = (w[2] if w[3] else 1.3) / 2.0 + 1.0
		var hz: float = (1.3 if w[3] else w[2]) / 2.0 + 1.0
		var off := me - Vector2(w[0], w[1])
		if absf(off.x) < hx + 0.5 and absf(off.y) < hz + 0.5:
			if w[3] and m.y * off.y < 0.0 and absf(off.x) < hx:
				return Vector2(signf(m.x if absf(m.x) > 0.25 else off.x + 0.001), 0) * m.length()
			if not w[3] and m.x * off.x < 0.0 and absf(off.y) < hz:
				return Vector2(0, signf(m.y if absf(m.y) > 0.25 else off.y + 0.001)) * m.length()
	return m

## The fort: up over one of the ramps, down over the edge, and around it when the way does not lead up at all.
func _to_the_roof(b, me: Vector2, goal: Vector2, filling: bool) -> Vector2:
	var up: bool = b.c.global_position.y > TALL + 0.3
	var top: bool = maxf(absf(goal.x), absf(goal.y)) < FORT - 0.2
	if up:
		if not filling and b.p.caution < 0.6 and b.memo.get("prey") != null:
			# a good place to throw from: walk along the battlements
			return goal.clamp(Vector2(-3.6, -3.6), Vector2(3.6, 3.6))
		return goal
	var on_ramp: bool = absf(me.y) < 1.7 and absf(me.x) < FORT_FOOT + 0.4 and absf(me.x) > FORT - 0.4 and b.c.global_position.y > 0.95
	if top and filling:
		if on_ramp or absf(me.y) < 1.1 and absf(me.x) > FORT_FOOT - 0.6:
			return Vector2(0.0, me.y * 0.5)
		return detour(me, Vector2(signf(me.x + 0.001) * (FORT_FOOT + 0.7), 0.0), FORT_BOXES, FORT_CORNERS)
	if top:
		goal = goal.normalized() * 9.5 if goal.length() > 0.5 else me
	return detour(me, goal, FORT_BOXES, FORT_CORNERS)
