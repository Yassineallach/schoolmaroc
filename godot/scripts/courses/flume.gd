extends Course
## Race: a long winding water slide. The stream carries everybody along; racers steer, take the arrows and fly over gaps.
## Every layout is a river of its own: other bends, other gaps, other things in the way.

var long := 640.0
const Z0 := -8.4
const TOP := 32.0
const FLOW := 9.5
var gaps := [[214.0, 221.0], [452.0, 458.0]]
var drop := 2.6                 # how much lower the slide goes on after a gap
## Half of the trough: distance from the middle and height.
const SHAPE := [[0.0, 0.0], [3.4, 0.0], [4.6, 0.28], [5.6, 0.95], [6.2, 1.8]]
var arrows := [[48.0, 1.8], [92.0, -2.4], [150.0, 2.4], [196.0, 0.0], [262.0, -2.4], [330.0, 2.6], [392.0, -1.6], [440.0, 0.0], [505.0, 2.4], [560.0, -2.4], [600.0, 0.6]]
var rocks := [[122.0, 0.0], [290.0, 0.8], [362.0, -0.6], [535.0, 0.0]]
var buoys := [[72.0, 1.5], [104.0, -1.7], [172.0, 1.9], [246.0, -1.6], [312.0, 2.0], [345.0, -2.1], [410.0, 1.8], [488.0, -2.0], [522.0, 2.1], [582.0, 2.3]]

## The bends: two waves on top of each other, [length, width] each, and a third for the hairpins.
var waves := [[31.0, 17.0], [73.0, 13.0]]
var fall := 0.047

var water: StandardMaterial3D
var boosted := {}
var now := 0.0

func arrange() -> void:
	if layout == 1:
		# tight bends one after the other, rocks to choose a side at, one gap
		long = 600.0
		waves = [[22.0, 13.5], [90.0, 9.0]]
		fall = 0.05
		gaps = [[318.0, 324.0]]
		arrows = [[40.0, -2.2], [76.0, 2.2], [118.0, -2.4], [160.0, 0.0], [204.0, 2.6], [250.0, -2.4], [304.0, 0.0], [366.0, 2.4], [410.0, -2.6], [455.0, 2.2], [500.0, -2.0], [552.0, 0.0]]
		rocks = [[96.0, 0.0], [140.0, -1.6], [184.0, 1.6], [272.0, 0.0], [388.0, 1.2], [432.0, -1.2], [478.0, 0.0], [526.0, 0.0]]
		buoys = [[60.0, 1.6], [228.0, 1.8], [350.0, -1.7], [574.0, 2.0]]
	elif layout == 2:
		# wide, quick curves and five gaps to fly over
		long = 660.0
		waves = [[46.0, 20.0], [110.0, 10.0]]
		fall = 0.036
		drop = 1.7
		gaps = [[104.0, 110.0], [214.0, 220.5], [330.0, 336.5], [446.0, 452.5], [566.0, 572.5]]
		arrows = [[48.0, 0.0], [90.0, 0.0], [152.0, 2.4], [200.0, 0.0], [262.0, -2.4], [316.0, 0.0], [376.0, 2.6], [432.0, 0.0], [492.0, -2.4], [552.0, 0.0], [616.0, 1.8]]
		rocks = [[170.0, 0.0], [396.0, 0.0], [520.0, 0.8]]
		buoys = [[66.0, 1.5], [134.0, -1.8], [240.0, 1.7], [286.0, -1.9], [356.0, 2.0], [470.0, -1.8], [600.0, 2.2], [636.0, -2.2]]
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	time_limit = 130.0
	custom_ai = true
	finish_z = Z0 - long - 9.0
	finish_min_y = at(long).y - 1.6
	flyover = [at(520.0) + Vector3(0, 15, 0), at(430.0) + Vector3(0, 11, 0), at(340.0) + Vector3(0, 10, 0), at(250.0) + Vector3(0, 10, 0), at(160.0) + Vector3(0, 10, 0), at(70.0) + Vector3(0, 10, 0), Vector3(0, TOP + 9, 16)]
	# whoever has made it over a gap does not have to do it again
	for u: float in [[96.0, 226.0, 280.0, 372.0, 466.0, 556.0], [90.0, 172.0, 256.0, 330.0, 420.0, 510.0], [60.0, 117.0, 228.0, 344.0, 460.0, 580.0]][layout]:
		var q := at(u)
		var lim := q.z
		checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < lim, "spawn": {"x": [q.x - 2.2, q.x + 2.2], "y": q.y + 1.2, "z": [q.z - 0.5, q.z - 1.5], "yaw": PI}})

func way() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 33:
		out.append(at(long * i / 32.0))
	return out

func bend(u: float) -> float:
	var ease_in := smoothstep(0.0, 60.0, u) * (1.0 - smoothstep(long - 60.0, long - 8.0, u))
	return waves.reduce(func(sum, w): return sum + sin(u / w[0]) * w[1], 0.0) * ease_in

func height(u: float) -> float:
	var y := TOP - fall * u
	for g in gaps:
		if u > (g[0] + g[1]) / 2.0:
			y -= drop
		# the last metres before a gap curl up a little
		elif u > g[0] - 6.0:
			y += 0.55 * pow((u - g[0] + 6.0) / 6.0, 2.0)
	return y

func at(u: float) -> Vector3:
	return Vector3(bend(u), height(u), Z0 - u)

func ahead(u: float) -> Vector3:
	var a := at(u - 0.5)
	var b := at(u + 0.5)
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()

func side(u: float) -> Vector3:
	var d := ahead(u)
	return Vector3(-d.z, 0, d.x)

## A point on the slide: how far along, how far from the middle.
func on(u: float, off: float, up := 0.0) -> Vector3:
	var h := 0.0
	for i in range(1, SHAPE.size()):
		if absf(off) <= SHAPE[i][0]:
			h = lerpf(SHAPE[i - 1][1], SHAPE[i][1], inverse_lerp(SHAPE[i - 1][0], SHAPE[i][0], absf(off)))
			break
	return at(u) + side(u) * off + Vector3(0, h + up, 0)

func solid(u: float) -> bool:
	for g in gaps:
		if u > g[0] and u < g[1]:
			return false
	return true

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0, TOP)
	for s in [-1.0, 1.0]:
		k.wall(Vector3(s * 9.05, TOP + 0.75, -8.4), Vector3(6.3, 1.5, 1.1), Mats.YELLOW)
		k.wall(Vector3(s * 11.6, TOP + 0.75, -4.0), Vector3(0.9, 1.5, 9.6), Mats.YELLOW)
	water = Mats.tex_mat(Mats.ripple_tex(Color("46bdf5"), Color("a8e8ff")), 0.22).duplicate()
	k.updaters.append(func(_t: float, dt: float) -> void: water.uv1_offset.y -= FLOW / 6.0 * dt)
	var from := 0.0
	# the slide in one long piece between the gaps, but every few metres push in their own direction
	for g in gaps + [[long, long]]:
		_skin(k, from, g[0])
		# the solid floor starts and ends exactly where the visible one does
		var pieces := ceili((g[0] - from) / 4.0)
		for i in pieces:
			_floor(k, lerpf(from, g[0], float(i) / pieces), lerpf(from, g[0], float(i + 1) / pieces))
		from = g[1]
	for p in range(24, int(long), 44):
		if solid(p):
			var q := at(p)
			k.pillar(Vector3(q.x, 0, q.z), 1.3, q.y - 0.4, -22, [Mats.EDGE, Mats.YELLOW, Mats.MINT][p / 44 % 3])
	for p in [40.0, 180.0, 320.0, 500.0]:
		_hoop(k, p, [Mats.RED, Mats.PURPLE, Mats.ORANGE, Mats.BLUE][int(p / 140.0) % 4])
	var marks := []
	for a in arrows:
		var turn := Basis(Vector3.UP, -atan2(ahead(a[0]).x, -ahead(a[0]).z))
		for i in 3:
			for s in [-1.0, 1.0]:
				marks.append([Mats.rbox(Vector3(1.5, 0.05, 0.5), 0.02), Transform3D(turn * Basis(Vector3.UP, s * -0.75), on(a[0] + i * 1.3, a[1], 0.05) + side(a[0]) * s * 0.5), Mats.YELLOW if i % 2 == 0 else Color.WHITE])
	k._mesh(Mats.toy_mesh(marks), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in rocks:
		_rock(k, on(r[0], r[1]))
	for i in buoys.size():
		_buoy(k, i)
	for i in 9:
		var q := at(40.0 + i * 66.0)
		k.balloon(q + Vector3(13.0 if i % 2 else -13.0, 7.0, 0), [Mats.EDGE, Mats.YELLOW, Mats.BLUE][i % 3])
	var end := at(long)
	finish_zone(k, end.z + 1.0, end.y - 0.1, 26, 26, end.z - 9.0)

func _skin(k: Kit, a: float, b: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := SHAPE.size() * 2 - 1
	var steps := ceili((b - a) / 2.0)
	for i in steps + 1:
		var u := lerpf(a, b, float(i) / steps)
		for j in row:
			var e: Array = SHAPE[absi(j - SHAPE.size() + 1)]
			var off: float = e[0] * signf(j - SHAPE.size() + 1)
			st.set_uv(Vector2(off / 6.2 + 0.5, -u / 6.0))
			st.add_vertex(at(u) + side(u) * off + Vector3(0, e[1], 0))
		# rails and the coloured outside of the tube
		for s in [-1.0, 1.0]:
			for j in 7:
				var c := Mats.RED if int(u / 4.0) % 2 else Color.WHITE
				var q: Vector2 = [Vector2(6.1, 1.7), Vector2(5.95, 2.1), Vector2(6.3, 2.4), Vector2(6.75, 2.2), Vector2(6.8, 1.75), Vector2(5.2, -0.35), Vector2(0.0, -1.0)][j]
				rim.set_color(c if j < 5 else Mats.EDGE)
				rim.add_vertex(at(u) + side(u) * q.x * s + Vector3(0, q.y, 0))
	for i in steps:
		for j in row - 1:
			var n := i * row + j
			for v in [n, n + row, n + 1, n + 1, n + row, n + row + 1]:
				st.add_index(v)
		for s in 2:
			for j in 6:
				var n := i * 14 + s * 7 + j
				var quad := [n, n + 14, n + 1, n + 1, n + 14, n + 15]
				if s == 1:
					quad = [n, n + 1, n + 14, n + 1, n + 15, n + 14]
				for v in quad:
					rim.add_index(v)
	st.generate_normals()
	rim.generate_normals()
	var m := k._mesh(st.commit(), water)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: StandardMaterial3D = Mats.paint().duplicate()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	k._mesh(rim.commit(), paint)

func _floor(k: Kit, a: float, b: float) -> void:
	var body := k._surface_body({"slip": 0.55, "conveyor": ahead((a + b) / 2.0) * FLOW})
	var faces := PackedVector3Array()
	var edge := []
	for e in SHAPE:
		edge.append([e[0], e[1]])
	edge.append([6.5, 2.4])
	edge.append([7.4, 6.0])              # an unseen lip: only a hard hit gets anybody over the edge
	for s in [-1.0, 1.0]:
		for j in edge.size() - 1:
			var q := []
			for u in [a - 0.02, b + 0.02]:
				for e in [edge[j], edge[j + 1]]:
					q.append(at(u) + side(u) * e[0] * s + Vector3(0, e[1], 0))
			for v in [0, 1, 2, 1, 3, 2]:
				faces.append(q[v])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	k._add_shape(body, shape, Transform3D.IDENTITY)

func _hoop(k: Kit, u: float, col: Color) -> void:
	var parts := []
	var q := at(u)
	for i in 19:
		var a := PI * i / 18.0
		parts.append([Mats.ball(0.75, 12), Transform3D(Basis(), q + side(u) * cos(a) * 8.0 + Vector3(0, sin(a) * 8.0 + 0.6, 0)), col if i % 2 else Color.WHITE])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	k.solid(parts)

func _rock(k: Kit, p: Vector3) -> void:
	var parts := [[Mats.ball(1.5, 22), Transform3D(Basis(), p + Vector3(0, 0.9, 0))], [Mats.tube(1.55, 1.55, 0.3, 24), Transform3D(Basis(), p + Vector3(0, 0.95, 0))], [Mats.tube(1.85, 1.6, 0.5, 24), Transform3D(Basis(), p + Vector3(0, 0.2, 0))]]
	k.toy("flume_buoy", p)
	k.solid(parts)

func _buoy(k: Kit, i: int) -> void:
	var u: float = buoys[i][0]
	var rate: float = buoys[i][1]
	var g := Node3D.new()
	k.toy("beach_ball", Vector3.ZERO, Mats.HOT, g).scale = Vector3.ONE * 0.95
	var sh := SphereShape3D.new()
	sh.radius = 0.95
	var motion := func(t: float) -> Transform3D:
		var off := sin(t * absf(rate) + i) * 3.6
		return Transform3D(Basis(ahead(u), -off / 0.95), on(u, off, 0.92))
	k.mover(g, [{"shape": sh}], motion, {"power": 6.5, "up": 0.5})
	k.add_hazard(motion, [{"c": Vector3.ZERO, "h": Vector3(1.1, 1.2, 1.1)}], at(u), 9.0)

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 6.0, 19.0, 2.6, TOP + 1.2)

func progress(c) -> float:
	return -c.global_position.z

func update(t: float, dt: float, rnd) -> void:
	now = t
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or boosted.get(c, 0.0) > t or c.state == "tumble":
			continue
		var p: Vector3 = c.global_position
		var u := Z0 - p.z
		for a in arrows:
			if u > a[0] - 0.8 and u < a[0] + 3.4 and absf((p - at(u)).dot(side(u)) - a[1]) < 1.7 and p.y - at(u).y < 1.8:
				boosted[c] = t + 0.8
				c.linear_velocity += ahead(u) * 8.5 + Vector3(0, 1.5, 0)
				c.model.kick(3.0)
				Fx.streak(p, Mats.YELLOW)
				if c == rnd.watch:
					Sfx.play("whoosh", null, 0.9, 0.05, 1.2)
					rnd.jolt("bounce", 0.6)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var u := Z0 - p.z
	if u < 2.0:
		if absf(p.x) > 5.4 and p.z < -1.5:
			return Vector2(-signf(p.x), 0.0) * b.p.speed          # around the wall beside the way in
		return Vector2(clampf(-p.x * 0.06, -0.5, 0.5), -1.0).normalized() * b.p.speed
	if u > long:
		return Vector2(0, -1) * b.p.speed
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and b.memo.hold <= 0.0:
		b.memo.hold = randf_range(0.8, 2.2)
		b.memo.lane = b.gauss() * 2.4
		for a in arrows:
			if a[0] > u + 4.0 and a[0] < u + 26.0 and randf() < 0.25 + 0.6 * b.p.skill:
				b.memo.lane = a[1] + b.gauss() * 0.6
	var lane: float = clampf(b.memo.get("lane", 0.0), -3.6, 3.6)
	var off := (p - at(u)).dot(side(u))
	for r in rocks:
		if r[0] > u - 1.0 and r[0] < u + 8.0 + 8.0 * b.p.skill and absf(lane - r[1]) < 2.6:
			lane = r[1] + (3.0 if off > r[1] else -3.0)
	if think:
		b.memo.erase("dodge")
		for i in buoys.size():
			var gap: float = buoys[i][0] - u
			if gap > 0.0 and gap < 15.0 and randf() > b.p.mistake:
				var when := gap / maxf(9.0, -c.linear_velocity.z)
				var x := sin((t + when) * absf(buoys[i][1]) + i) * 3.6
				if absf(x - lane) < 2.2:
					b.memo.dodge = x + (-2.8 if x > 0.0 else 2.8)
		for g in gaps:
			if u > g[0] - 2.2 and u < g[0] and c.grounded and randf() < 0.55 + 0.4 * b.p.skill:
				b.jump()
	lane = b.memo.get("dodge", lane)
	var to := on(u + 8.0, clampf(lane, -4.2, 4.2)) - p
	return Vector2(to.x, to.z).normalized() * b.p.speed
