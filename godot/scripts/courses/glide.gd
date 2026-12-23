extends Course
## Gliding race: hold jump in the air to open an umbrella. Ride the rising air, duck through the windmills,
## keep out of the rain clouds and fly through the hoops for speed.

const DECK1 := 11.0
const DECK2 := 2.0
const LAST := -3.0
## Rising air: x, z, radius, bottom, top.
const DRAFTS := [[-8.5, -86.0, 3.6, 2.0, 27.0], [0.0, -89.0, 3.6, 2.0, 27.0], [8.5, -86.0, 3.6, 2.0, 27.0],
	[-6.0, -187.0, 3.8, -6.0, 23.0], [6.0, -187.0, 3.8, -6.0, 23.0]]
const RISE := 9.0
## Hoops: x, y, z.
const HOOPS := [[0.0, 24.5, -18.0], [-8.0, 15.5, -58.0], [8.0, 15.5, -58.0], [-5.0, 10.0, -139.0], [5.0, 8.5, -150.0],
	[0.0, 13.0, -206.0], [-6.0, 11.0, -219.0], [5.0, 8.0, -232.0]]
const HOOP_R := 2.7
const BOOST := 17.0
## Rain clouds: middle x, y, z, sway, speed, phase.
const CLOUDS := [[-6.0, 18.5, -99.0, 5.0, 0.9, 0.0], [6.5, 17.0, -105.0, 4.5, 1.1, 2.0], [0.0, 15.5, -110.0, 7.0, 0.7, 4.0], [0.0, 11.5, -213.0, 7.5, 0.95, 1.0], [0.0, 8.0, -227.0, 7.0, 1.15, 3.0]]
const CLOUD_R := 2.5
## Trampolines on the water in front of every landing: a second chance for whoever comes in too low. x, y, z.
const FLOATS := [[-7.0, 4.0, -54.5], [0.0, 4.0, -56.5], [7.0, 4.0, -54.5], [-7.5, 5.0, -112.0], [0.0, 5.0, -121.0], [7.5, 5.0, -112.0], [-6.5, -5.0, -152.5], [0.0, -5.0, -154.5], [6.5, -5.0, -152.5],
	[-6.5, -9.5, -240.0], [0.0, -9.5, -242.0], [6.5, -9.5, -240.0]]
const THROW := 22.5
## Where bots want to be: z, the x values to choose from, height of the ground there (null = keep flying).
const ROUTE := [[-31.0, [-9.0, 0.0, 9.0], 20.0], [-50.0, [-6.0, 0.0, 0.0, 6.0], null], [-66.0, [-7.0, 0.0, 7.0], DECK1], [-86.5, [-8.5, 0.0, 8.5], null], [-104.0, [-10.0, 0.0, 10.0], null],
	[-122.0, [-7.5, 7.5], 12.0], [-139.0, [-5.0, 5.0], null], [-150.0, [5.0, -3.0], null], [-165.0, [-6.0, 0.0, 6.0], DECK2], [-187.0, [-6.0, 6.0], null], [-198.0, [-8.0, -3.5, 3.5, 8.0], null], [-206.0, [0.0], null],
	[-219.0, [-6.0, 4.0], null], [-232.0, [5.0, -5.0], null], [-256.0, [-5.0, 0.0, 5.0], LAST]]

var time := 0.0
var brollies := {}                # racer -> its umbrella
var opened := {}
var hoops: Array = []
var clouds: Array = []
var boosted := {}
var swirls: Array = []

func _init() -> void:
	mode = "race"
	glide = true
	custom_ai = true
	kill_y = -11.0
	sea_y = -14.0
	time_limit = 150.0
	finish_z = -252.0
	finish_min_y = LAST - 1.0
	flyover = [Vector3(0, 8, -262), Vector3(26, 20, -205), Vector3(-26, 26, -128), Vector3(22, 28, -60), Vector3(0, 33, 22)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -60.0 and p.z > -76.0 and p.y > DECK1, "spawn": {"x": [-9.0, 9.0], "y": DECK1 + 1.2, "z": [-70.0, -64.0]}},
		{"test": func(p: Vector3) -> bool: return p.z < -116.0 and p.z > -128.0 and p.y > 11.5, "spawn": {"x": [5.5, 9.5], "y": 13.4, "z": [-124.0, -120.0]}},
		{"test": func(p: Vector3) -> bool: return p.z < -158.0 and p.z > -175.0 and p.y > DECK2, "spawn": {"x": [-9.0, 9.0], "y": DECK2 + 1.2, "z": [-170.0, -162.0]}}]

func sights() -> Array:
	return [
		[Vector3(0, 32, -5), Vector3(0, 28, -16), Vector3(0, 21, -24), Vector3(0, 19, -36)],
		[Vector3(0, 24, -29), Vector3(0, 18, -54), Vector3(0, 17, -45), Vector3(0, 11, -66)],
		[Vector3(-5, 13, -147), Vector3(0, 9, -157), Vector3(0, 3, -162), Vector3(0, 3, -172)],
		[Vector3(5, 7, -236), Vector3(0, 4, -246), Vector3(0, -3, -250), Vector3(0, -2, -259)]]

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 5.0, 19.0, 2.6, 27.2)

func build(k: Kit, rnd) -> void:
	start_area(k, 24.0, 18.0, 0.0, 26.0)
	for i in 3:
		_island(k, Vector3((i - 1) * 9.0, 20.0 + (0.6 if i == 1 else 0.0), -31.0), 4.2, [Mats.BLUE, Mats.EDGE, Mats.MINT][i])
	for s in [-1.0, 1.0]:
		_windmill(k, Vector3(s * 10.8, 17.0, -50.0), 7.6, 0.8 * s, 0.4 + s, Mats.HOT if s < 0 else Mats.ORANGE)
	_deck(k, DECK1, -61.0, 14.0, Mats.PURPLE)
	for d in DRAFTS:
		_draft(k, d)
	for i in 2:
		_island(k, Vector3(-7.5 + i * 15.0, 12.0, -122.0), 5.0, [Mats.YELLOW, Mats.EDGE][i])
	_deck(k, DECK2, -159.0, 14.0, Mats.BLUE)
	_windmill(k, Vector3(0, 15.0, -199.0), 7.0, 1.05, 0.0, Mats.PURPLE)
	for i in 2:
		_island(k, Vector3(-10.0 + i * 20.0, 3.0, -224.0), 3.6, [Mats.MINT, Mats.ORANGE][i])
	finish_zone(k, -247.0, LAST, 24.0, 26.0, finish_z)
	for f in FLOATS:
		_float(k, Vector3(f[0], f[1], f[2]))
	for h in HOOPS:
		_hoop(k, Vector3(h[0], h[1], h[2]))
	for c in CLOUDS:
		_cloud(k, c)
	for i in 5:
		k.bunting(Vector3(-14, 27 - i * 5.0, -16 - i * 45.0), Vector3(-14, 25 - i * 5.0, -40 - i * 45.0), 2.0)
		k.balloon(Vector3(16, 26 - i * 5.0, -25 - i * 46.0), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	_umbrellas(k, rnd)

func _island(k: Kit, p: Vector3, r: float, color: Color) -> void:
	k.cyl_plat(p + Vector3(0, -0.5, 0), r, 1.0, Color("fff0d2"), Color("ffe3b0"), color, 30)
	# hangs from a balloon of its own
	var parts := [[Mats.ball(r * 0.62, 20), Transform3D(Basis.from_scale(Vector3(1.25, 0.9, 1.25)), p + Vector3(0, -0.65 - r * 0.558, 0)), color], [Mats.ball(r * 0.36, 16), Transform3D(Basis(), p + Vector3(0, -1.0 - r * 1.1, 0)), color.lightened(0.25)],
		[Mats.ball(r * 0.18, 12), Transform3D(Basis(), p + Vector3(0, -1.1 - r * 1.48, 0)), Color.WHITE]]
	k._mesh(Mats.toy_mesh(parts), Mats.paint())

func _float(k: Kit, p: Vector3) -> void:
	var ring := []
	for i in 14:
		var a := TAU * i / 14.0
		ring.append([Mats.ball(0.55, 10), Transform3D(Basis.from_scale(Vector3(1, 0.75, 1)), p + Vector3(cos(a) * 2.3, -0.12, sin(a) * 2.3)), Mats.HOT if i % 2 else Color.WHITE])
	ring.append([Mats.tube(0.35, 0.5, p.y - sea_y, 14), Transform3D(Basis(), Vector3(p.x, (p.y + sea_y) / 2 - 0.4, p.z)), Color("fffaf0")])
	k._mesh(Mats.toy_mesh(ring), Mats.paint())
	k._mesh(Mats.tube(2.2, 2.2, 0.16, 28), Mats.mat(Mats.MINT, 0.3, 0.0, Mats.MINT, 0.3), Transform3D(Basis(), p))
	var body := k._surface_body({"bounce": THROW, "push": Vector2(0, -4)})
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.6
	cyl.height = 0.5
	k._add_shape(body, cyl, Transform3D(Basis(), p + Vector3(0, -0.15, 0)))

func _deck(k: Kit, y: float, z: float, length: float, color: Color) -> void:
	k.plat(Vector3(0, y - 0.6, z - length / 2), Vector3(24, 1.2, length), Color("fff0d2"), Color("ffdca3"), color)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 8.0, 0, z - length / 2), 1.3, y - 1.2, -24, color)
		k.floor_ring(Vector3(s * 7.0, y + 0.02, z - length / 2), 2.4, 0.4, Color.WHITE)
	k.bleachers(Vector3(-15.0, y - 1, z - length / 2), PI / 2, length - 3)
	k.bleachers(Vector3(15.0, y - 1, z - length / 2), -PI / 2, length - 3)

func _windmill(k: Kit, hub: Vector3, sail: float, speed: float, phase: float, color: Color) -> void:
	var parts := [[Mats.ball(1.15, 18), Transform3D(Basis(), Vector3.ZERO), Mats.YELLOW]]
	var boxes := []
	for i in 4:
		var turn := Basis(Vector3.BACK, TAU * i / 4.0)
		parts.append([Mats.rbox(Vector3(0.4, sail, 0.4), 0.15), Transform3D(turn, turn * Vector3(0, sail / 2, 0)), Color("fffaf0")])
		for j in 4:
			parts.append([Mats.rbox(Vector3(2.2, sail * 0.17, 0.36), 0.12), Transform3D(turn, turn * Vector3(0.75, sail * (0.36 + j * 0.18), 0.05)), color if j % 2 == 0 else Color.WHITE])
	for i in 2:
		boxes.append({"c": Vector3.ZERO, "h": Vector3(1.4, sail, 0.6) if i == 0 else Vector3(sail, 1.4, 0.6)})
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, speed * t + phase), hub)
	k.mover(g, k.fit(parts), motion, {"power": 9.0, "up": 0.3})
	k.add_hazard(motion, boxes, hub, sail + 2.0)
	var tower := [[Mats.tube(2.6, 1.1, hub.y + 14.0, 24), Transform3D(Basis(), Vector3(hub.x, (hub.y - 14.0) / 2.0, hub.z - 2.2)), Color("fff3e2")], [Mats.ball(1.7, 20), Transform3D(Basis.from_scale(Vector3(1, 0.9, 1)), hub + Vector3(0, 0.1, -2.2)), color]]
	for i in 3:
		tower.append([Mats.tube(2.35 - i * 0.3, 2.3 - i * 0.3, 1.2, 24), Transform3D(Basis(), Vector3(hub.x, hub.y - 13.0 + i * 4.0, hub.z - 2.2)), color])
	k._mesh(Mats.toy_mesh(tower), Mats.paint())
	k.solid(tower)

func _draft(k: Kit, d: Array) -> void:
	var tall: float = d[4] - d[3]
	var col := k._mesh(Mats.tube(d[2] * 0.8, d[2] * 1.05, tall, 28), Mats.glow(Color(0.75, 0.95, 1.0, 0.09)), Transform3D(Basis(), Vector3(d[0], d[3] + tall / 2, d[1])))
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a big fan on a float makes the wind
	var base := [[Mats.tube(d[2] + 0.7, d[2] + 0.4, 1.3, 30), Transform3D(Basis(), Vector3(d[0], sea_y + 1.0, d[1])), Mats.BLUE], [Mats.tube(d[2], d[2], 0.3, 30), Transform3D(Basis(), Vector3(d[0], sea_y + 1.7, d[1])), Color("2a1f4d")]]
	k._mesh(Mats.toy_mesh(base), Mats.paint())
	var blades := []
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		blades.append([Mats.rbox(Vector3(d[2] * 0.95, 0.15, 1.3), 0.06), Transform3D(turn * Basis(Vector3.RIGHT, 0.35), turn * Vector3(d[2] * 0.5, 0, 0)), Mats.YELLOW if i % 2 else Color.WHITE])
	blades.append([Mats.ball(0.7), Transform3D(), Mats.HOT])
	var fan := k._mesh(Mats.toy_mesh(blades), Mats.paint(), Transform3D(Basis(), Vector3(d[0], sea_y + 2.0, d[1])))
	k.updaters.append(func(_t: float, dt: float) -> void: fan.rotate_y(dt * 9.0))
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 30
	tm.ring_segments = 6
	for i in 4:
		var r := k._mesh(tm, Mats.glow(Color(0.85, 1.0, 1.0, 0.45)))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		swirls.append([r, d, i / 4.0])

func _hoop(k: Kit, p: Vector3) -> void:
	var parts := []
	for i in 20:
		var a := TAU * i / 20.0
		parts.append([Mats.ball(0.44, 10), Transform3D(Basis.from_scale(Vector3(1, 1, 0.9)), Vector3(cos(a), sin(a), 0) * HOOP_R), Mats.YELLOW if i % 4 < 2 else Color.WHITE])
	var n := k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D(Basis(), p))
	var disc := k._mesh(Mats.tube(HOOP_R - 0.2, HOOP_R - 0.2, 0.05, 28), Mats.glow(Color(1.0, 0.85, 0.3, 0.16)), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(n)
	hoops.append({"p": p, "node": n, "pulse": 0.0})

func _cloud(k: Kit, c: Array) -> void:
	var grey := Color("7f86b5")
	var parts := []
	for b in [[0, 0, 0, 1.7], [-1.6, -0.2, 0.2, 1.2], [1.6, -0.15, 0.1, 1.3], [-0.7, 0.8, -0.2, 1.2], [0.8, 0.7, 0.3, 1.1]]:
		parts.append([Mats.ball(b[3], 16), Transform3D(Basis.from_scale(Vector3(1, 0.85, 1)), Vector3(b[0], b[1], b[2])), grey if b[3] > 1.15 else grey.lightened(0.18)])
	for s in [-1.0, 1.0]:
		# grumpy, and easy to tell from the harmless white ones
		parts.append([Mats.ball(0.3, 10), Transform3D(Basis.from_scale(Vector3(0.75, 1.1, 0.5)), Vector3(s * 0.6, 0.15, 1.62)), Color("201a3c")])
		parts.append([Mats.rbox(Vector3(0.85, 0.2, 0.25), 0.08), Transform3D(Basis(Vector3.BACK, s * 0.45), Vector3(s * 0.62, 0.66, 1.62)), Color("201a3c")])
	var drops := []
	for i in 14:
		var a := i * 2.4
		drops.append([Mats.ball(0.09, 6), Transform3D(Basis.from_scale(Vector3(1, 3.2, 1)), Vector3(cos(a) * (0.4 + i * 0.12), -1.6 - fmod(i * 0.77, 2.2), sin(a) * (0.4 + i * 0.08))), Color("8fd4ff")])
	var n := k._mesh(Mats.toy_mesh(parts), Mats.paint())
	var rain := k._mesh(Mats.toy_mesh(drops), Mats.paint(), Transform3D.IDENTITY, n)
	k.soft(n)
	clouds.append({"c": c, "p": Vector3(c[0], c[1], c[2]), "node": n, "rain": rain})

func _umbrellas(k: Kit, rnd) -> void:
	var looks := [[Mats.EDGE, Color.WHITE], [Mats.YELLOW, Mats.ORANGE], [Mats.BLUE, Color.WHITE], [Mats.PURPLE, Color("ffd6f0")], [Mats.MINT, Color("fff3b8")], [Mats.RED, Color.WHITE]]
	var meshes := looks.map(func(l): return _brolly(l[0], l[1]))
	for i in rnd.contestants.size():
		var c: Contestant = rnd.contestants[i]
		# the player always gets the red and white one
		var n := k._mesh(meshes[5] if c.is_player else meshes[i % 5], Mats.paint())
		k.soft(n)
		if c.is_player:
			k.worn(n)
		n.visible = false
		brollies[c] = n
		opened[c] = 0.0

static func _brolly(a: Color, b: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# eight puffy panels
	for i in 8:
		for j in 4:
			var quad := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u: float = (i + q[0]) / 8.0 * TAU
				var w: float = (j + q[1]) / 4.0
				var r := sin(w * PI * 0.5) * 1.35
				quad.append(Vector3(cos(u) * r, cos(w * PI * 0.5) * 0.78, sin(u) * r))
			for t in [[0, 1, 2], [0, 2, 3]]:
				for v in t:
					st.set_normal(Vector3(quad[v].x, quad[v].y * 2.0 + 0.2, quad[v].z).normalized())
					st.add_vertex(quad[v])
				# and the inside
				for v in [t[0], t[2], t[1]]:
					st.set_normal(Vector3(quad[v].x, -0.6, quad[v].z).normalized())
					st.add_vertex(quad[v] * 0.985)
	var canopy := st.commit()
	# one colour per panel: split it into wedges
	var arr := canopy.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var parts := []
	for half in 2:
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var per := pts.size() / 8
		for i in pts.size():
			if int(i / per) % 2 == half:
				pv.append(pts[i])
				pn.append(nrm[i])
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = pv
		out[Mesh.ARRAY_NORMAL] = pn
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		parts.append([m, Transform3D(), a if half == 0 else b])
	parts.append([Mats.tube(0.045, 0.045, 1.35, 8), Transform3D(Basis(), Vector3(0, 0.1, 0)), Color("fffaf0")])
	parts.append([Mats.ball(0.1, 8), Transform3D(Basis(), Vector3(0, 0.84, 0)), a])
	return Mats.toy_mesh(parts)

func cloud_at(i: int, t: float) -> Vector3:
	var c: Array = CLOUDS[i]
	return Vector3(c[0] + sin(t * c[4] + c[5]) * c[3], c[1] + sin(t * 1.3 + c[5]) * 0.4, c[2])

func lift_at(p: Vector3) -> float:
	for d in DRAFTS:
		if p.y > d[3] - 6.0 and p.y < d[4] and Vector2(p.x - d[0], p.z - d[1]).length() < d[2]:
			return RISE * clampf((d[4] - p.y) / 3.0, 0.12, 1.0)
	return 0.0

func update(t: float, dt: float, rnd) -> void:
	time = t
	for s in swirls:
		var d: Array = s[1]
		var k := fmod(s[2] + t * 0.42, 1.0)
		s[0].position = Vector3(d[0], lerpf(d[3], d[4], k), d[1])
		var r: float = d[2] * (0.75 + 0.3 * k) * minf(1.0, minf(k, 1.0 - k) * 8.0)
		s[0].scale = Vector3(r, r, r)
	for i in clouds.size():
		var c: Dictionary = clouds[i]
		c.p = cloud_at(i, t)
		c.node.position = c.p
		c.rain.position.y = -fmod(t * 5.0, 0.8)
	for h in hoops:
		h.pulse = move_toward(h.pulse, 0.0, dt * 2.5)
		h.node.rotation.z = t * 0.8
		h.node.scale = Vector3.ONE * (1.0 + 0.25 * h.pulse + sin(t * 3.0) * 0.02)
	for c in rnd.contestants:
		_fly(c, dt, rnd)

func _fly(c: Contestant, dt: float, rnd) -> void:
	var n: MeshInstance3D = brollies[c]
	opened[c] = move_toward(opened[c], 1.0 if c.gliding and not c.hidden_out else 0.0, dt * 7.0)
	n.visible = opened[c] > 0.02
	var p: Vector3 = c.global_position
	if c.status == "active" and not c.hidden_out:
		# no pushing inside the rising air, or nobody would get out at the top
		var free := c.gliding and lift_at(p) > 0.0
		c.collision_layer = 0 if free else Kit.L_CHAR
		c.collision_mask = Kit.L_WORLD | Kit.L_OBST if free else Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	if n.visible and c != rnd.watch:
		# somebody else's umbrella right in front of the lens hides the way
		var cam := c.get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_to(p + Vector3(0, 1.5, 0)) < 5.0:
			n.visible = false
	if n.visible:
		var o: float = opened[c]
		var v := c.linear_velocity
		var wide := 0.25 + 0.75 * ease(o, 0.4)
		n.transform = Transform3D(Basis.from_euler(Vector3(clampf(v.z * 0.022, -0.35, 0.35), c.cid, clampf(-v.x * 0.022, -0.35, 0.35))).scaled_local(Vector3(wide, 1.35 - 0.35 * o, wide)), p + Vector3(0, 1.5, 0))
	if c.grounded or c.hidden_out or rnd.phase == "countdown":
		return
	for cl in clouds:
		if p.distance_to(cl.p) < CLOUD_R + 0.4 and c.soaked <= 0.0 and c.state == "normal":
			c.soaked = 1.0
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.5, minf(c.linear_velocity.y, -3.0), c.linear_velocity.z * 0.5)
			Fx.splash(p, Color("8fd4ff"))
			Sfx.play("splash", p, 0.6, 0.1, 1.4)
			Sfx.voice("hit", c, 0.6)
			c.model.kick(-3.0)
			if c == rnd.watch:
				rnd.jolt("hit", 0.5)
	for i in hoops.size():
		var h: Dictionary = hoops[i]
		if absf(p.z - h.p.z) < 0.6 and Vector2(p.x - h.p.x, p.y - h.p.y).length() < HOOP_R and boosted.get(c, -1) != i:
			boosted[c] = i
			h.pulse = 1.0
			c.linear_velocity = Vector3(c.linear_velocity.x * 0.6, maxf(c.linear_velocity.y, 3.5), -BOOST)
			c.model.kick(3.0)
			Fx.ring(h.p, Mats.YELLOW, 5.0, 0.4)
			Sfx.play("whoosh", p, 0.9 if c == rnd.watch else 0.35, 0.05, 1.3)
			if c == rnd.watch:
				Sfx.play("star", null, 0.8)
				rnd.jolt("bounce", 1.0)

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var i := 0
	while i < ROUTE.size() - 1 and p.z < ROUTE[i][0] + (1.5 if ROUTE[i][2] == null else 0.0):
		i += 1
	if b.memo.get("leg", -1) != i:
		b.memo.leg = i
		var xs: Array = ROUTE[i][1]
		b.memo.x = float(xs.pick_random()) if randf() < 0.75 else float(xs.reduce(func(m, x): return x if absf(x - p.x) < absf(m - p.x) else m))
		b.memo.x += b.gauss() * (1.7 - b.p.skill)
	var leg: Array = ROUTE[i]
	var to := Vector2(b.memo.x - p.x, leg[0] - p.z)
	# off a deck the next stop may be a long way to the side: go forward first
	var m := Vector2(clampf(to.x * 0.3, -0.75, 0.75), -1.0)
	if leg[2] != null and to.length() < 3.0 and c.grounded == false:
		m = to * 0.5
	m = m.limit_length(1.0) * b.p.speed
	if c.grounded:
		c.input.hold = true
		if think:
			b.hop(m, t)
		return m
	# rising air: stay inside until there is enough height for the next flight
	var lift := lift_at(p)
	if lift > 0.0:
		for d in DRAFTS:
			if Vector2(p.x - d[0], p.z - d[1]).length() < d[2] and p.y < d[4] - 7.0 + 3.5 * b.p.skill:
				return (Vector2(d[0] - p.x, d[1] - p.z) - Vector2(c.linear_velocity.x, c.linear_velocity.z) * 0.35).limit_length(1.0)
	# too low for the next landing: make for a trampoline
	if c.launched:
		b.memo.up = t + 2.2          # just thrown up: forward now, not back onto it
	if leg[2] != null and t > b.memo.get("up", 0.0) and p.y - 0.9 - maxf(0.0, to.length() - 6.0) * 0.26 < leg[2]:
		var best = null
		for f in FLOATS:
			var way := Vector2(f[0] - p.x, f[2] - p.z)
			if f[2] > leg[0] and way.y < 1.0 and p.y > f[1] and way.length() * 0.24 < p.y - f[1] and (best == null or way.length() < best.length()):
				best = way
		if best != null and b.p.skill > 0.35:
			c.input.hold = best.length() > 1.6
			return (best * 0.6 - Vector2(c.linear_velocity.x, c.linear_velocity.z) * 0.08).limit_length(1.0)
	if think:
		b.memo.erase("dodge")
		for k in clouds.size():
			var q := cloud_at(k, t + 0.6)
			if q.z < p.z + 1.0 and p.z - q.z < 9.0 and absf(q.y - p.y) < 3.6 and absf(q.x - p.x) < 3.4 and randf() > b.p.mistake:
				b.memo.dodge = Vector2(0.9 if p.x > q.x else -0.9, -0.7)
		var hz: Dictionary = b.hazard_check(p, Vector2(0, -1), 9.0, t)
		if hz.t >= 0.0 and hz.t < 0.35 and randf() < b.p.skill:
			b.memo.dodge = Vector2(0.0, 0.3)
		# far above the landing spot: shut the umbrella for a moment
		var spare: float = p.y - 0.9 - (leg[2] if leg[2] != null else -99.0) - maxf(0.0, to.length() - 2.5) * 0.3
		c.input.hold = not (leg[2] != null and spare > 2.4 and to.length() < 14.0)
	return b.memo.get("dodge", m)
