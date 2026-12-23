extends Course
## Boss: a giant kettle in a rage. Everybody fetches ice from the edge and brings it to him. He pours hot cocoa over
## everything in the red, throws marshmallows and boils over. Cooled right down he freezes solid and can be bopped.

const R := 16.0
const BIG := 0.85
const STOVE := 3.8
const HANDS := 5.2                # this close to the middle a racer throws the ice in
const SWEEP := 1.05               # how far round he pours
const DROPS := 7
const BLAST := 1.7
const CUBES := 16

var now := 0.0
var act := "rest"                 # rest, aim, pour, lid, boil, frozen
var act_t := 2.2
var last := "lid"
var yaw := 0.0
var from_yaw := 0.0
var turn_dir := 1.0
var heat := 0.55
var anger := 0
var wave := -1.0                  # radius of the steam ring
var hit_by := {}                  # who the current attack has already caught
var cool := {}
var load := {}                    # racer -> true while carrying ice
var ice: Array = []               # { "p": Vector3, "t" (s until it is there), "turn" }
var flying: Array = []            # { "from", "t", "who" }
var drops: Array = []             # { "p": Vector2, "t" (s until it lands), "rest" (s it lies there) }
var body: Node3D
var lid: Node3D
var skin: StandardMaterial3D
var eyes: Array = []
var brows: Array = []
var frost: Node3D
var stream: Node3D
var zone: MeshInstance3D
var ring: MeshInstance3D
var marks: MultiMesh
var mallows: MultiMesh
var blocks: MultiMesh
var steam_t := 0.0
var look := Vector2(0, 1)
var shake := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 20
	points_name = "POINTS"
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 20, 38), Vector3(24, 9, 14), Vector3(2, 7, 25), Vector3(-22, 10, 14), Vector3(0, 13, 33)]
	finish_area = {"x": [-7.0, 7.0], "z": [8.0, 13.0]}

func build(k: Kit, _round) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), R, 1.0, Color("e8f3ff"), Color("f8fcff"), Mats.BLUE, 60)
	k.floor_ring(Vector3(0, 0.01, 0), 5.6, 0.5, Color("ffc9a0"))
	k.floor_ring(Vector3(0, 0.01, 0), 12.0, 0.4, Color("bcd8ff"))
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.BLUE)
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (R + 7), -2, 3), -PI / 2 * s, 22)
		k.balloon(Vector3(s * 21, 10, -10), [Mats.YELLOW, Mats.EDGE][(s + 1) / 2])
		k.balloon(Vector3(s * 23, 8, 14), [Mats.BLUE, Mats.MINT][(s + 1) / 2])
	_stove(k)
	_kettle(k)
	zone = k._mesh(_fan(5.3, R - 0.1, SWEEP + 0.3), _flat(Color(1.0, 0.16, 0.25, 0.5)))
	zone.visible = false
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 8
	ring = k._mesh(tm, Mats.glow(Color(1.0, 0.96, 0.92, 0.85)))
	ring.visible = false
	marks = _many(k, Mats.tube(1.0, 1.0, 0.02, 32), DROPS, _flat(Color(1.0, 0.18, 0.28, 0.5)))
	mallows = _many(k, Mats.toy_mesh([[Mats.tube(0.95, 0.95, 1.0, 22), Transform3D(Basis(), Vector3(0, 0.62, 0)), Color("fffafc")], [Mats.ball(0.95, 22), Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(0, 1.12, 0)), Color("ffffff")], [Mats.ball(0.95, 22), Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(0, 0.14, 0)), Color("ffe0ea")]]), DROPS, Mats.paint())
	blocks = _many(k, Mats.toy_mesh([[Mats.rbox(Vector3(0.95, 0.95, 0.95), 0.16), Transform3D(), Color("8fdcff")], [Mats.rbox(Vector3(0.6, 0.6, 0.98), 0.1), Transform3D(), Color("d6f5ff")], [Mats.rbox(Vector3(0.98, 0.5, 0.5), 0.1), Transform3D(), Color("b8ecff")], [Mats.ball(0.1, 8), Transform3D(Basis(), Vector3(0.28, 0.3, 0.44)), Color.WHITE]]), CUBES + 64, Mats.paint())
	for i in CUBES:
		ice.append({"p": Vector3.ZERO, "t": 0.0, "turn": randf() * TAU})
		_lay(ice[i])

static func _flat(c: Color) -> StandardMaterial3D:
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m

func _many(k: Kit, mesh: Mesh, n: int, m: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, Color.WHITE)
		_away(mm, i)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-R - 2, -2, -R - 2), Vector3(R * 2 + 4, 24, R * 2 + 4))
	k.root.add_child(mi)
	k.soft(mi)
	return mm

static func _away(mm: MultiMesh, i: int) -> void:
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))

## A flat slice of a ring, looking to +z, `wide` radians across.
static func _fan(r0: float, r1: float, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := 18
	for i in n + 1:
		var a := lerpf(-wide / 2.0, wide / 2.0, float(i) / n)
		st.add_vertex(Vector3(sin(a) * r0, 0, cos(a) * r0))
		st.add_vertex(Vector3(sin(a) * r1, 0, cos(a) * r1))
	for i in n:
		for v in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + v)
	return st.commit()

func _stove(k: Kit) -> void:
	var iron := Color("4b4468")
	var parts := [[Mats.tube(STOVE, STOVE - 0.35, 1.3, 40), Transform3D(Basis(), Vector3(0, 0.75, 0)), iron], [Mats.tube(STOVE - 0.2, STOVE - 0.5, 0.3, 40), Transform3D(Basis(), Vector3(0, 1.5, 0)), Color("625a86")], [Mats.tube(STOVE + 0.12, STOVE + 0.12, 0.26, 40), Transform3D(Basis(), Vector3(0, 0.2, 0)), Mats.YELLOW]]
	var fire := []
	for i in 10:
		var a := TAU * i / 10.0
		var at := Vector3(sin(a), 0, cos(a)) * (STOVE - 0.12) + Vector3(0, 0.78, 0)
		var rot := Basis(Vector3.UP, a)
		parts.append([Mats.rbox(Vector3(1.35, 0.85, 0.2), 0.1), Transform3D(rot, at), Mats.YELLOW])
		for j in 3:
			fire.append([Mats.ball(0.24 + 0.08 * (1 - absi(j - 1)), 10), Transform3D(rot * Basis.from_scale(Vector3(0.8, 1.25 + 0.4 * (1 - absi(j - 1)), 0.5)), at + rot * Vector3((j - 1) * 0.36, -0.05, 0.1)), [Color("ff7a1a"), Color("ffd23f"), Color("ff5a2a")][j]])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	k._mesh(Mats.toy_mesh(fire), Mats.mat(Color("ffb347"), 0.6, 0.0, Color("ff7a1a"), 1.1))
	var foot := CylinderShape3D.new()
	foot.radius = STOVE
	foot.height = 1.66
	k._add_shape(_block(k), foot, Transform3D(Basis(), Vector3(0, 0.83, 0)))

func _block(k: Kit) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Kit.L_WORLD
	b.collision_mask = 0
	b.set_meta("no_climb", true)
	b.set_meta("surface", {"bounce": 10.0, "push": Vector2.ZERO, "off": Vector3.ZERO, "climb": false})          # hot: nobody stands on it
	k.root.add_child(b)
	return b

## His nose is the spout, his hat the lid. Looks to +z.
func _kettle(k: Kit) -> void:
	var enamel := Color("ff6a55")
	var cream := Color("fff3dc")
	var gold := Color("ffc93d")
	var root := Node3D.new()
	var g := Node3D.new()
	g.scale = Vector3(BIG, BIG, BIG)
	root.add_child(g)
	var parts := [
		[Mats.ball(3.9, 40), Transform3D(Basis.from_scale(Vector3(1.0, 0.86, 1.0)), Vector3(0, 4.9, 0)), enamel],
		[Mats.tube(3.2, 3.75, 1.2, 40), Transform3D(Basis(), Vector3(0, 2.3, 0)), enamel],
		[Mats.tube(3.3, 3.3, 0.35, 40), Transform3D(Basis(), Vector3(0, 1.85, 0)), gold],
		[Mats.tube(3.94, 3.94, 0.5, 44), Transform3D(Basis(), Vector3(0, 4.5, 0)), cream],
		[Mats.tube(2.15, 2.0, 0.5, 34), Transform3D(Basis(), Vector3(0, 7.95, 0)), gold],
		# the spout: a nose that points at whoever he is angry with
		[Mats.tube(0.95, 0.72, 1.7, 22), Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0, 4.5, 4.3)), gold],
		[Mats.tube(0.72, 0.58, 1.3, 20), Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 5.2, 5.4)), gold],
		[Mats.tube(0.82, 0.86, 0.3, 22), Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 5.72, 5.84)), cream]]
	for s in [-1.0, 1.0]:
		# rosy cheeks and a grumpy mouth under the nose
		parts.append([Mats.ball(0.62, 16), Transform3D(Basis.from_scale(Vector3(1, 0.65, 0.4)), Vector3(s * 2.15, 4.0, 3.12)), Color("ffb09c")])
		parts.append([Mats.ball(0.34, 12), Transform3D(Basis(Vector3.BACK, -s * 0.6) * Basis.from_scale(Vector3(1.6, 0.62, 0.5)), Vector3(s * 0.55, 3.2, 3.42)), Color("5a2440")])
		# stubby arms on the hips
		for i in 7:
			var b := -1.35 + 2.7 * i / 6.0
			parts.append([Mats.ball(0.42, 14), Transform3D(Basis(), Vector3(s * (3.55 + cos(b) * 1.15), 4.3 + sin(b) * 1.15, 0.2)), gold])
	for q in [[0.9, 6.8, 2.75, 0.34], [-1.9, 6.75, 2.1, 0.28], [2.4, 6.4, -2.2, 0.4], [-2.6, 6.1, -2.3, 0.34], [0.2, 6.9, -2.7, 0.3]]:
		parts.append([Mats.ball(q[3], 12), Transform3D(Basis(), Vector3(q[0], q[1], q[2])), Color("ff9c86")])
	# the handle, like a tuft of hair
	for i in 19:
		var a := PI * i / 18.0
		parts.append([Mats.ball(0.4, 14), Transform3D(Basis(), Vector3(cos(a) * 3.1, 7.1 + sin(a) * 3.4, -0.9)), Color("6b4a86") if i in range(6, 13) else gold])
	skin = Mats.paint().duplicate()
	k._mesh(Mats.toy_mesh(parts), skin, Transform3D.IDENTITY, g)
	lid = Node3D.new()
	lid.position = Vector3(0, 8.1, 0)
	g.add_child(lid)
	var cap := [[Mats.ball(1.95, 30), Transform3D(Basis.from_scale(Vector3(1, 0.42, 1)), Vector3.ZERO), enamel], [Mats.ball(0.55, 18), Transform3D(Basis(), Vector3(0, 1.05, 0)), Color("6b4a86")], [Mats.tube(0.26, 0.2, 0.4, 12), Transform3D(Basis(), Vector3(0, 0.75, 0)), gold]]
	k._mesh(Mats.toy_mesh(cap), skin, Transform3D.IDENTITY, lid)
	for s in [-1.0, 1.0]:
		var eye := [[Mats.ball(0.95, 22), Transform3D(), Color.WHITE], [Mats.ball(0.5, 18), Transform3D(Basis.from_scale(Vector3(1, 1.15, 0.45)), Vector3(0, -0.05, 0.78)), Color("2a1f4d")], [Mats.ball(0.15, 8), Transform3D(Basis(), Vector3(0.17, 0.2, 0.98)), Color.WHITE]]
		eyes.append(k._mesh(Mats.toy_mesh(eye), Mats.paint(), Transform3D(Basis(), Vector3(s * 1.45, 6.05, 2.95)), g))
		brows.append(k._mesh(Mats.toy_mesh([[Mats.rbox(Vector3(2.0, 0.5, 0.6), 0.22), Transform3D(), Color("6b4a86")]]), Mats.paint(), Transform3D(Basis(), Vector3(s * 1.5, 7.05, 3.15)), g))
	# frozen: he sits in a block of ice with icicles
	frost = Node3D.new()
	var glass := [[Mats.ball(4.35, 30), Transform3D(Basis.from_scale(Vector3(1, 0.98, 1)), Vector3(0, 4.7, 0)), Color("bfeaff")]]
	k._mesh(Mats.toy_mesh(glass), _flat(Color(0.42, 0.76, 1.0, 0.36)), Transform3D.IDENTITY, frost)
	var spikes := []
	for i in 14:
		var a := TAU * i / 14.0
		spikes.append([Mats.tube(0.05, 0.34, 1.2 + 0.5 * (i % 3), 8), Transform3D(Basis(), Vector3(sin(a) * 3.95, 3.0 - 0.2 * (i % 3), cos(a) * 3.95)), Color("d9f4ff")])
	k._mesh(Mats.toy_mesh(spikes), Mats.paint(), Transform3D.IDENTITY, frost)
	g.add_child(frost)
	frost.visible = false
	k.soft(frost)
	k.soft(lid)
	var solid := k.fit(parts, Transform3D(Basis.from_scale(Vector3(BIG, BIG, BIG)), Vector3.ZERO), 0.6)
	body = k.mover(root, solid, func(t: float) -> Transform3D: return _stance(t), {}, {"bounce": 10.0, "push": Vector2.ZERO, "off": Vector3.ZERO, "climb": false})
	body.set_meta("no_climb", true)
	# a river of cocoa: out of the spout, down to the floor and on to the edge
	stream = Node3D.new()
	k.root.add_child(stream)
	var flow := []
	for i in 26:
		var u := i / 25.0
		var r := lerpf(5.4, R + 1.0, u)
		var y := 4.9 - 4.3 * pow(minf(1.0, u / 0.26), 1.7)
		flow.append([Mats.ball(0.62 + 0.42 * minf(1.0, u * 3.0), 14), Transform3D(Basis.from_scale(Vector3(1.35 if u > 0.26 else 1.0, 0.8, 1.0)), Vector3(0.22 * sin(i * 2.1), y, r)), Color("8a4b2e") if i % 3 else Color("a9623d")])
		if i % 3 == 0 and u > 0.25:
			flow.append([Mats.ball(0.4, 10), Transform3D(Basis.from_scale(Vector3(1.3, 0.5, 1.0)), Vector3(0.7 * sin(i * 1.3), y + 0.72, r)), Color("fff1dc")])
	k._mesh(Mats.toy_mesh(flow), Mats.paint(), Transform3D.IDENTITY, stream)
	k.soft(stream)
	stream.visible = false

## Breathes, trembles with heat, leans back before he pours.
func _stance(t: float) -> Transform3D:
	var tremble := 0.0 if act == "frozen" else maxf(0.0, heat - 0.6) * 0.16 + shake * 0.12
	var lean := 0.0
	if act == "aim":
		lean = -0.13 * smoothstep(0.0, 0.7, _aim_time() - act_t)
	elif act == "pour":
		lean = 0.2 * minf(1.0, act_t * 5.0)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), Vector3(sin(t * 47.0) * tremble, absf(sin(t * 2.2)) * 0.07 + absf(sin(t * 39.0)) * tremble, cos(t * 43.0) * tremble))

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(sin(a) * 11.6, 1.2, cos(a) * 11.6), "yaw": atan2(-sin(a), -cos(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func _aim_time() -> float:
	return maxf(0.8, 1.25 - 0.12 * anger)

func _pour_time() -> float:
	return maxf(1.3, 1.9 - 0.12 * anger)

func update(t: float, dt: float, rnd) -> void:
	now = t
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active" and c.fall_t == 0.0)
	if rnd.phase == "play":
		_direct(dt, racers, rnd)
		_carry(dt, racers, rnd)
	for d in drops:
		_drop(d, dt, racers, rnd)
	drops = drops.filter(func(d): return d.rest > 0.0)
	_steam(dt, racers, rnd)
	_show(dt, rnd)

func _say(rnd, text: String, c: Color) -> void:
	rnd.announce.emit(text, c)

func _direct(dt: float, racers: Array, rnd) -> void:
	act_t -= dt
	if act != "frozen":
		if heat <= 0.0 and act in ["rest", "aim", "lid"]:
			_freeze(rnd)
			return
		if heat > 0.0:
			heat = minf(1.0, heat + dt * (0.014 + 0.004 * anger))
	match act:
		"rest":
			# glare at somebody
			if not racers.is_empty() and rnd.watch:
				var q: Vector3 = rnd.watch.global_position
				look = look.slerp(Vector2(q.x, q.z).normalized(), minf(1.0, dt * 2.0)) if Vector2(q.x, q.z).length() > 1.0 and look.length() > 0.1 else look
			if act_t <= 0.0:
				if heat >= 1.0:
					act = "boil"
					act_t = 1.5
					Sfx.play("kettle", null, 1.0, 0.0)
					_say(rnd, "HE BOILS OVER!\nJUMP!", Mats.ORANGE)
				elif last == "pour" and randf() < 0.75 or racers.is_empty():
					_throw_lid(racers, rnd)
				else:
					_aim(racers)
		"aim":
			var goal := from_yaw
			yaw = rotate_toward(yaw, goal, dt * 5.0)
			if act_t <= 0.0:
				act = "pour"
				act_t = _pour_time()
				hit_by = {}
				Sfx.play("pour", null, 0.9, 0.05)
		"pour":
			var u := 1.0 - act_t / _pour_time()
			yaw = from_yaw + turn_dir * SWEEP * smoothstep(0.0, 1.0, u)
			var dir := Vector2(sin(yaw), cos(yaw))
			for c in racers:
				var q := Vector2(c.global_position.x, c.global_position.z)
				if hit_by.has(c) or q.dot(dir) < 6.6 or absf(q.cross(dir)) > 1.45 or c.global_position.y > 3.0:
					continue
				hit_by[c] = true
				_scald(c, Vector3(dir.x, 0, dir.y) * 8.0 + Vector3(0, 6.0, 0), rnd)
			if act_t <= 0.0:
				_rest()
		"lid":
			if act_t <= 0.0:
				_rest()
		"boil":
			if act_t <= 0.0:
				wave = STOVE + 0.5
				hit_by = {}
				heat = 0.6
				Sfx.play("boom", null, 0.9, 0.05, 0.8)
				Sfx.play("steam", null, 1.0)
				rnd.jolt("land", 0.9)
				_rest()
		"frozen":
			_bops(racers, rnd)
			if act_t <= 0.0:
				anger += 1
				heat = 0.62
				Sfx.play("crack", null, 1.0, 0.0, 0.7)
				Sfx.play("growl", null, 0.9, 0.0, 1.2)
				Fx.confetti(Vector3(0, 7, 0), 30, 7.0)
				_say(rnd, "NOW HE IS FURIOUS!", Mats.RED)
				_rest()

func _rest() -> void:
	act = "rest"
	act_t = maxf(0.5, randf_range(1.1, 1.7) - 0.22 * anger)

func _aim(racers: Array) -> void:
	act = "aim"
	last = "pour"
	act_t = _aim_time()
	turn_dir = 1.0 if randf() < 0.5 else -1.0
	# where most of them are
	var best := -1
	for i in 6:
		var a := randf() * TAU
		var n := 0
		for c in racers:
			if absf(wrapf(atan2(c.global_position.x, c.global_position.z) - a, -PI, PI)) < SWEEP / 2.0:
				n += 1
		if n > best:
			best = n
			from_yaw = a - turn_dir * SWEEP / 2.0
	Sfx.play("growl", null, 0.7, 0.05, 1.3)

func _throw_lid(racers: Array, rnd) -> void:
	act = "lid"
	last = "lid"
	act_t = 1.7
	Sfx.play("boom", null, 0.7, 0.05, 1.3)
	shake = 1.0
	for i in DROPS:
		var p := Vector2.from_angle(randf() * TAU) * randf_range(7.4, R - 1.6)
		if i < 3 and racers.size() > i:
			var c: Contestant = racers.pick_random()
			p = Vector2(c.global_position.x + c.linear_velocity.x * 0.5, c.global_position.z + c.linear_velocity.z * 0.5)
			p = p.normalized() * clampf(p.length(), 7.4, R - 1.6)
		drops.append({"p": p, "t": 1.25 + i * 0.09, "rest": 1.0, "whole": 1.25 + i * 0.09, "down": false})
	if drops.size() > DROPS:
		drops = drops.slice(-DROPS)

func _drop(d: Dictionary, dt: float, racers: Array, rnd) -> void:
	if d.t > 0.0:
		d.t -= dt
		if d.t > 0.0:
			return
		d.down = true
		d.rest = 4.0
		var at := Vector3(d.p.x, 0.3, d.p.y)
		Fx.impact(at, 0.7)
		Sfx.play("land", at, 0.9, 0.1, 0.8)
		for c in racers:
			var off := Vector2(c.global_position.x, c.global_position.z) - Vector2(d.p)
			if off.length() < BLAST and c.global_position.y < 2.6:
				var away := off.normalized() if off.length() > 0.1 else Vector2(0, 1)
				_scald(c, Vector3(away.x * 6.0, 6.5, away.y * 6.0), rnd)
		return
	d.rest -= dt
	# lying about they are soft and springy
	for c in racers:
		var p: Vector3 = c.global_position
		var off := Vector2(p.x, p.z) - Vector2(d.p)
		if off.length() < 1.3 and p.y < 2.0 and now > cool.get(c, 0.0):
			if p.y - 0.85 > 0.7 and c.linear_velocity.y < 0.0:
				c.linear_velocity.y = 11.5
				cool[c] = now + 0.3
				Sfx.play("bounce", p, 0.6, 0.1, 1.2)
			elif off.length() > 0.05:
				var away := off.normalized()
				var into: float = -Vector2(c.linear_velocity.x, c.linear_velocity.z).dot(away)
				if into > 0.0:
					c.linear_velocity += Vector3(away.x, 0, away.y) * into * 1.3

func _steam(dt: float, racers: Array, rnd) -> void:
	if wave < 0.0:
		return
	wave += dt * 9.5
	for c in racers:
		var p: Vector3 = c.global_position
		var r := Vector2(p.x, p.z).length()
		if not hit_by.has(c) and absf(r - wave) < 0.55 and p.y - 0.85 < 0.75:
			hit_by[c] = true
			_scald(c, Vector3(p.x, 0, p.z).normalized() * 6.5 + Vector3(0, 6.5, 0), rnd)
	if wave > R + 1.0:
		wave = -1.0

## Knocked over, and the ice is gone.
func _scald(c: Contestant, v: Vector3, rnd) -> void:
	c.knock(v, true)
	if load.erase(c):
		c.speed_mul = 1.0
		Fx.crumbs(c.global_position + Vector3(0, 1.2, 0), Color("bfeaff"))
		Sfx.play("crack", c.global_position, 0.6, 0.1, 1.5)
	if c == rnd.watch:
		rnd.jolt("hit", 0.9)

func _lay(q: Dictionary) -> void:
	var a := randf() * TAU
	var r := randf_range(12.2, R - 1.5)
	q.p = Vector3(sin(a) * r, 0.55, cos(a) * r)

func _carry(dt: float, racers: Array, rnd) -> void:
	for q in ice:
		q.t = maxf(0.0, q.t - dt)
	for c in racers:
		var p: Vector3 = c.global_position
		if load.has(c):
			if Vector2(p.x, p.z).length() < HANDS and act != "frozen" and c.state != "tumble":
				load.erase(c)
				c.speed_mul = 1.0
				flying.append({"from": p + Vector3(0, 1.5, 0), "t": 0.0, "who": c})
				Sfx.play("throw", p, 0.6, 0.1)
				c.model.kick(3.0)
			continue
		if c.state == "tumble":
			continue
		for q in ice:
			if q.t <= 0.0 and Vector2(p.x - q.p.x, p.z - q.p.z).length() < 1.15 and p.y < 2.2:
				q.t = randf_range(1.2, 2.6)
				load[c] = true
				c.speed_mul = 0.93
				Sfx.play("chime", p, 0.7 if c == rnd.watch else 0.25, 0.08, 1.2)
				_lay(q)
				break
	var still := []
	for f in flying:
		f.t += dt * 2.1
		if f.t < 1.0:
			still.append(f)
			continue
		Sfx.play("sizzle", Vector3(0, 6, 0), 0.8 if f.who == rnd.watch else 0.4, 0.1)
		for i in 3:
			Fx.puff(Vector3(randf_range(-1, 1), 7.4, randf_range(-1, 1)), 2)
		shake = 0.6
		heat = maxf(0.0, heat - 0.24 / clampf(rnd.alive_count(), 4.0, 32.0))
		if f.who.status == "active":
			rnd.add_points(f.who, 1)
	flying = still

func _freeze(rnd) -> void:
	act = "frozen"
	act_t = 5.6
	cool = {}
	for c in load:
		c.speed_mul = 1.0
	load = {}
	Sfx.play("freeze", null, 1.0)
	Sfx.play("ooh", null, 0.9)
	_say(rnd, "FROZEN SOLID!\nBOP HIM!", Color("8fe0ff"))

func _bops(racers: Array, rnd) -> void:
	for c in racers:
		var p: Vector3 = c.global_position
		if Vector2(p.x, p.z).length() > STOVE + 1.0 or now < cool.get(c, 0.0) or c.state == "tumble":
			continue
		var n := 3 if c.state == "dive" else 2
		cool[c] = now + 2.2
		var away := Vector3(p.x, 0, p.z).normalized()
		c.linear_velocity = away * 7.0 + Vector3(0, 5.0, 0)
		c.model.kick(-4.0)
		shake = 1.0
		Fx.impact(p - away * 0.6, 0.6)
		Sfx.play("bonk", p, 0.9 if c == rnd.watch else 0.4, 0.08)
		rnd.add_points(c, n)
		if c == rnd.watch:
			rnd.jolt("hit", 0.4)

func _show(dt: float, rnd) -> void:
	shake = move_toward(shake, 0.0, dt * 3.0)
	var cold := act == "frozen"
	frost.visible = cold
	var hot := smoothstep(0.35, 1.0, heat)
	skin.albedo_color = Color("9fd4ff") if cold else Color.WHITE.lerp(Color(1.0, 0.62, 0.55), hot)
	skin.emission_enabled = true
	skin.emission = Color("ff4a1f")
	skin.emission_energy_multiplier = 0.0 if cold else hot * 0.22
	# the lid rattles as he heats up, and flies off when he throws
	var hop := absf(sin(now * 23.0)) * maxf(0.0, heat - 0.45) * 0.55
	if act == "lid":
		hop = sin(clampf((1.7 - act_t) / 1.3, 0.0, 1.0) * PI) * 4.5
	elif act == "boil":
		hop = 0.4 + absf(sin(now * 31.0)) * 0.7
	lid.position.y = 8.1 + (0.0 if cold else hop)
	lid.rotation = Vector3(sin(now * 19.0) * hop * 0.05, 0, cos(now * 17.0) * hop * 0.05)
	var here := Vector3(sin(yaw), 0, cos(yaw))
	var side := look.x * here.z - look.y * here.x
	for i in 2:
		eyes[i].rotation = Vector3(0.25, 0.0 if cold else clampf(side, -0.6, 0.6), 0)
		brows[i].rotation.z = (0.12 if cold else lerpf(-0.12, -0.5, hot)) * (1.0 if i == 0 else -1.0)
		brows[i].position.y = 7.05 - (0.0 if cold else 0.3 * hot)
	if act == "rest" and rnd.phase == "play":
		yaw = rotate_toward(yaw, atan2(look.x, look.y), dt * 0.9)
	zone.visible = act in ["aim", "pour"]
	if zone.visible:
		zone.transform = Transform3D(Basis(Vector3.UP, from_yaw + turn_dir * SWEEP / 2.0), Vector3(0, 0.05, 0))
		zone.material_override.albedo_color.a = 0.32 + 0.2 * absf(sin(now * 9.0))
	stream.visible = act == "pour"
	if stream.visible:
		var k := 1.0 + 0.06 * sin(now * 31.0)
		stream.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(k, 2.0 - k, 1.0)), Vector3.ZERO)
		if randf() < dt * 30.0:
			Fx.crumbs(here * randf_range(9.0, R - 1.0) + Vector3(0, 0.8, 0), Color("a9623d"))
	ring.visible = wave > 0.0
	if ring.visible:
		ring.transform = Transform3D(Basis.from_scale(Vector3(wave, 7.0, wave)), Vector3(0, 0.3, 0))
	steam_t -= dt
	if steam_t <= 0.0 and not cold:
		steam_t = lerpf(0.5, 0.07, hot)
		Fx.puff(Vector3(0, 0, 0) + here * 5.1 + Vector3(0, 5.3, 0), 1)
	for i in DROPS:
		if i >= drops.size():
			_away(marks, i)
			_away(mallows, i)
			continue
		var d: Dictionary = drops[i]
		if d.down:
			_away(marks, i)
			var s := minf(1.0, d.rest * 2.0)
			var sq := 1.0 + 0.35 * exp(-(4.0 - d.rest) * 5.0) * cos((4.0 - d.rest) * 20.0)
			mallows.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sq, 2.0 - sq, sq) * maxf(0.01, s)), Vector3(d.p.x, 0, d.p.y)))
		else:
			var u: float = 1.0 - d.t / d.whole
			marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(BLAST, 1, BLAST) * minf(1.0, 0.35 + u)), Vector3(d.p.x, 0.06, d.p.y)))
			# out of the kettle, up and down again
			var at: Vector3 = Vector3(0, 7.2, 0).lerp(Vector3(d.p.x, 0, d.p.y), u) + Vector3(0, sin(u * PI) * 9.0, 0)
			mallows.set_instance_transform(i, Transform3D(Basis(Vector3(d.p.y, 0, -d.p.x).normalized(), u * 9.0) * Basis.from_scale(Vector3.ONE * 0.9), at))
	var n := 0
	for q in ice:
		if q.t <= 0.0:
			var a: float = q.turn + now * 0.8
			blocks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a), q.p + Vector3(0, 0.12 + 0.1 * sin(now * 2.5 + q.turn), 0)))
			n += 1
	for c in load:
		if not c.hidden_out and c.status == "active":
			blocks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, c.yaw) * Basis.from_scale(Vector3.ONE * 0.8), c.global_position + c.facing() * 0.82 + Vector3(0, 0.12, 0)))
			n += 1
	for f in flying:
		var at: Vector3 = f.from.lerp(Vector3(0, 7.2, 0), f.t) + Vector3(0, sin(f.t * PI) * 3.0, 0)
		blocks.set_instance_transform(n, Transform3D(Basis(Vector3(1, 1, 0).normalized(), f.t * 8.0), at))
		n += 1
	for i in range(n, CUBES + 64):
		_away(blocks, i)
	if rnd.watch and rnd.phase == "play":
		var word := "BOP HIM!" if cold else ("BRING THE ICE TO HIM!" if load.has(rnd.watch) else "FETCH SOME ICE")
		hud_text = "%s   ·   HEAT  %d %%   ·   POINTS  %d / %d" % [word, roundi(heat * 100.0), rnd.watch.score, points_goal]
	elif rnd.phase == "over":
		hud_text = ""

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	var pace: float = b.p.speed
	# the steam ring: jump it
	if wave > 0.0 and c.grounded and me.length() - wave > 0.0 and me.length() - wave < 2.6 + b.gauss() * (1.1 - b.p.skill) * 2.0:
		b.jump()
	var out := Vector2.ZERO
	if act in ["aim", "pour"] and me.length() > 5.0:
		var mid := from_yaw + turn_dir * SWEEP / 2.0
		var off := wrapf(atan2(p.x, p.z) - mid, -PI, PI)
		if absf(off) < SWEEP / 2.0 + 0.28 and (b.memo.get("heed", 0.0) > 0.0 or randf() < 0.05 + 0.14 * b.p.skill):
			b.memo.heed = 1.0
			# out on the nearer side; while he pours, always away from the cocoa
			var way := signf(off + 0.001)
			if act == "pour":
				way = signf(wrapf(atan2(p.x, p.z) - yaw, -PI, PI) + 0.001)
			var round_ := Vector2(me.y, -me.x).normalized()
			out = round_ * way
	else:
		b.memo.heed = 0.0
	for d in drops:
		var off: Vector2 = me - Vector2(d.p)
		if not d.down and off.length() < BLAST + 0.7 and b.p.skill > 0.3:
			out += off.normalized() if off.length() > 0.1 else Vector2(0, 1)
	if out.length() > 0.1:
		var m := out.normalized() * pace
		if me.length() > R - 1.6:
			m = (m - me.normalized() * 0.5).limit_length(1.0)
		return m
	var goal := Vector2.ZERO
	if act == "frozen":
		if now < cool.get(c, 0.0) - 0.7:
			return me.normalized() * 0.3
		if think and me.length() < STOVE + 3.4 and me.length() > STOVE + 1.6 and c.grounded and randf() < 0.1 + b.p.dive * 0.3:
			c.input.dive = true
	elif not load.has(c):
		b.memo.hold = b.memo.get("hold", 0.0) - dt
		if b.memo.hold <= 0.0 or not b.memo.has("cube") or ice[b.memo.cube].t > 0.0:
			b.memo.hold = randf_range(0.6, 1.4)
			var cost := INF
			for i in ice.size():
				var far: float = me.distance_to(Vector2(ice[i].p.x, ice[i].p.z)) + randf() * 6.0 * (1.15 - b.p.skill) + ice[i].t * 6.0
				if far < cost:
					cost = far
					b.memo.cube = i
		var q: Vector3 = ice[b.memo.cube].p
		goal = Vector2(q.x, q.z)
	# around the stove, not through it
	var way := goal - me
	if goal != Vector2.ZERO:
		var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		if (me + way * k).length() < STOVE + 1.2 and k > 0.0 and k < 1.0:
			var by := me.orthogonal().normalized()
			way = by * signf(by.dot(way) + 0.001) + me.normalized() * (0.4 if me.length() < STOVE + 1.6 else 0.0)
	var m := way.normalized() * pace
	if think:
		b.hop(m, t)
	return m
