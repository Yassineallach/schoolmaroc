extends World
## Skyline Arena: a harbour at night with a stadium, towers, rides and LED walls on steel piers.

const ROSE := Color("ff4f86")
const ORANGE := Color("ff8a3d")
const GOLD := Color("ffbe3a")
const TEAL := Color("1fc7b6")
const SKY := Color("3f9dff")
const VIOLET := Color("7a5cff")
const TONES := [ROSE, GOLD, TEAL, VIOLET, ORANGE, SKY]
const TRAIN := 5
const TRACK := Vector3(-84, 0, -58)

var wheel: Node3D
var cabins: MultiMeshInstance3D
var wheel_at: Transform3D
var swing_top: Node3D
var chairs: MultiMeshInstance3D
var cars: MultiMeshInstance3D
var car_u := 0.0
var car_v := 12.0
var boats: Array = []           # [node, centre, radius, speed, phase]
var floats: Array = []          # [node, height, phase]
var rockets: MultiMeshInstance3D
var bursts: Array = []          # { "p", "t", "col", "size" }
var moon: Node3D
var back: Node3D                # what closes the view behind the finish; it moves away from long courses
var further: Node3D             # more of the harbour, for the long courses

func build() -> void:
	load_toys("fair")
	back = Node3D.new()
	add_child(back)
	_rides()
	_city()
	_promenade()
	_shore()
	_sky()

func _pier(p: Vector3, big := true, high := 0.9) -> Node3D:
	var g := Node3D.new()
	g.position = p + Vector3(0, high, 0)
	add_child(g)
	toy("pier_big" if big else "pier_small", Transform3D.IDENTITY, Color.WHITE, g)
	return g

func _rides() -> void:
	# the big wheel: the first thing everybody sees
	var a := _pier(Vector3(58, 0, -104))
	a.rotation.y = -0.42
	toy("ferris_stand", Transform3D.IDENTITY, Color.WHITE, a)
	wheel = Node3D.new()
	wheel.position.y = 27.0
	a.add_child(wheel)
	toy("ferris_ring", Transform3D.IDENTITY, Color.WHITE, wheel)
	var spots := []
	for i in 12:
		spots.append(Transform3D())
	cabins = many("ferris_cabin", spots, TONES, a)

	toy("stadium", at(Vector3(-66, 1.2, -116), 0.3, 1.1))

	var c := _pier(Vector3(46, 0, -44), false)
	toy("swing_stand", Transform3D.IDENTITY, Color.WHITE, c)
	swing_top = Node3D.new()
	c.add_child(swing_top)
	toy("swing_top", Transform3D.IDENTITY, Color.WHITE, swing_top)
	var hung := []
	for i in 12:
		hung.append(Transform3D())
	chairs = many("swing_chair", hung, TONES, swing_top)

	toy("coaster", Transform3D(Basis(), TRACK))
	var train := []
	for i in TRAIN:
		train.append(Transform3D())
	cars = many("coaster_car", train, [ROSE, SKY, GOLD, TEAL, VIOLET])

	# halls and LED walls
	var i := 0
	for t in [[Vector3(-44, 0, -172), 0.5, 1.25, ROSE], [Vector3(54, 0, -176), -0.5, 1.15, TEAL], [Vector3(60, 0, 30), -1.7, 1.1, VIOLET], [Vector3(-56, 0, 46), 2.2, 1.2, ORANGE], [Vector3(-20, 0, 112), 2.9, 1.3, SKY], [Vector3(30, 0, 124), 3.4, 1.3, TEAL]]:
		var g := _pier(t[0])
		toy("hall", at(Vector3.ZERO, t[1], t[2]), t[3], g)
		toy("flood", at(Basis(Vector3.UP, t[1]) * Vector3(12.0, 0, 3.0), t[1], 0.9), Color.WHITE, g)
		if i > 1 and i < 4:
			extras.append(g)
		i += 1
	i = 0
	for t in [[Vector3(35, 0, -80), -0.8], [Vector3(-35, 0, -62), 0.8], [Vector3(34, 0, -146), -0.8], [Vector3(-33, 0, -142), 0.8], [Vector3(35, 0, 8), -1.5], [Vector3(-36, 0, 18), 1.6], [Vector3(4, 0, 86), 3.1]]:
		var g := _pier(t[0], false)
		g.scale = Vector3.ONE * 0.8
		g.rotation.y = t[1]
		toy("screen", at(Vector3(0, 0, -1), 0.0, 1.05), TONES[i % 6], g)
		if i % 2 and i < 5:
			extras.append(g)
		i += 1

func _city() -> void:
	# towers stand in groups; the eye needs open water between them
	var stand := {"tower_a": [], "tower_b": [], "tower_c": []}
	var tints := {"tower_a": [], "tower_b": [], "tower_c": []}
	var n := 0
	for p in [[Vector3(-96, 0, -170), 1.2], [Vector3(-112, 0, -152), 0.95], [Vector3(-90, 0, -196), 0.8], [Vector3(98, 0, -146), 1.15], [Vector3(112, 0, -170), 1.3], [Vector3(92, 0, -186), 0.85], 
			[Vector3(100, 0, -30), 1.0], [Vector3(112, 0, -8), 0.8], [Vector3(-96, 0, 34), 1.0], [Vector3(-108, 0, 58), 1.2], [Vector3(70, 0, 104), 1.1], [Vector3(-56, 0, 128), 1.0], [Vector3(-72, 0, 118), 0.8]]:
		var what: String = ["tower_a", "tower_b", "tower_c"][(n * 2 + n / 3) % 3]
		stand[what].append(at(p[0], (0.0 if p[0].z < -120.0 else -signf(p[0].x) * PI / 2.0 if p[0].z < 80.0 else PI) + 0.3 * sin(n * 2.0), p[1]))
		tints[what].append(TONES[n % 6])
		n += 1
	for what in stand:
		many(what, stand[what], tints[what])
	for q in [["tower_a", Vector3(16, 0, -262), 0.3, 1.35, TEAL], ["tower_b", Vector3(-8, 0, -274), -0.2, 1.05, ROSE], ["tower_c", Vector3(36, 0, -278), 0.1, 0.95, GOLD]]:
		toy(q[0], at(q[1], q[2], q[3]), q[4], back)
	# rows of flags on the piers beside the course
	var poles := []
	var cloth := []
	for side in [-1.0, 1.0]:
		for i in 4:
			for k in 3:
				poles.append(at(Vector3(side * (31.0 + k * 1.2), 0.0, [-30.0, -52.0, -118.0, 34.0][i] - k * 3.2), 0.2 * side + (PI if side > 0.0 else 0.0), 1.15))
				cloth.append(TONES[(i * 2 + (0 if side < 0.0 else 3)) % 6])
	many("flag", poles, cloth)
	for k in 7:
		var side := -1.0 if k % 2 else 1.0
		var b := toy("buoy", Transform3D(), ROSE if k % 3 == 0 else GOLD)
		b.position = Vector3(side * [24.0, 40.0, 27.0, 38.0, 25.0, 36.0, 28.0][k], 0.2, 30 - k * 34)
		floats.append([b, 0.2, k * 1.9])

## The lights of the city all around, so that the horizon is never empty.
func _shore() -> void:
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		toy("shore_a" if k % 2 else "shore_b", Transform3D(Basis(Vector3.UP, -a - PI / 2), Vector3(cos(a) * 215.0, 0, -86.0 + sin(a) * 262.0)), Color.WHITE, back if sin(a) < 0.0 else null)

func set_end(z: float) -> void:
	back.position.z = minf(0.0, z + 215.0)
	if z < -215.0 and further == null:
		further = Node3D.new()
		add_child(further)
		var n := 0
		for q in [[Vector3(-98, 0, -238), 1.15], [Vector3(-114, 0, -256), 0.9], [Vector3(104, 0, -226), 1.0], [Vector3(96, 0, -306), 1.2], [Vector3(112, 0, -326), 0.9], [Vector3(-92, 0, -334), 1.0]]:
			toy(["tower_b", "tower_c", "tower_a"][n % 3], at(q[0], 0.3 * sin(n * 2.0), q[1]), TONES[(n * 2 + 1) % 6], further)
			n += 1
		for q in [Vector3(-52, 0, -214), Vector3(54, 0, -268), Vector3(-50, 0, -316)]:
			toy("pier_small", at(q + Vector3(0, 0.9, 0), n), Color.WHITE, further)
			for k in 3:
				toy("flag", at(q + Vector3(k * 3.0 - 3.0, 0.9, 0), 0.0, 1.3), TONES[(n + k) % 6], further)
			n += 1
		for side in [-1.0, 1.0]:
			for i in [9, 10, 12, 13]:
				toy("lamp", at(Vector3(side * 33.0, 0, 18 - i * 26), 0.0 if side < 0 else PI, 1.25), Color.WHITE, further)
			for i in [9, 12]:
				toy("garland", Transform3D(Basis(), Vector3(side * 33.0, 11.0, 18 - i * 26)), Color.WHITE, further)
	if further:
		further.visible = z < -215.0

func _promenade() -> void:
	# street lamps with cables of light lead along the course
	var posts := []
	for side in [-1.0, 1.0]:
		for i in 9:
			if i % 3 < 2:                  # two lamps with a string between them, then a gap
				posts.append(at(Vector3(side * 33.0, 0, 18 - i * 26), 0.0 if side < 0 else PI, 1.25))
	many("lamp", posts, [Color.WHITE])
	var ropes := []
	for side in [-1.0, 1.0]:
		for i in [0, 3, 6]:
			ropes.append(Transform3D(Basis(), Vector3(side * 33.0, 11.0, 18 - i * 26)))
	many("garland", ropes, [Color.WHITE])
	for k in 5:
		var n := toy("speedboat", Transform3D(), [GOLD, ROSE, SKY, TEAL, ORANGE][k])
		boats.append([n, Vector3([-38, 36, -48, 44, 0][k], 0.0, [-8, -92, -150, -20, 58][k]), [14.0, 12.0, 17.0, 14.0, 20.0][k], [0.42, -0.46, 0.36, 0.4, -0.3][k], k * 1.7])

func _sky() -> void:
	moon = Node3D.new()
	add_child(moon)
	moon.position = Vector3(-70, 105, -300)
	var disc := ShaderMaterial.new()
	disc.shader = shader(MOON)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(110, 110)
	q.mesh = qm
	q.material_override = disc
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.add_child(q)
	moon.look_at_from_position(moon.position, Vector3(0, 0, 0), Vector3.UP, true)
	# fireworks far behind the rides
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Mats.ball(0.5, 6)
	mm.instance_count = 2 * SPARKS
	rockets = MultiMeshInstance3D.new()
	rockets.multimesh = mm
	var fm := Mats.toy()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.disable_fog = true
	rockets.material_override = fm
	rockets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rockets.custom_aabb = AABB(Vector3(-250, 0, -350), Vector3(500, 200, 250))
	add_child(rockets)
	for k in 2:
		bursts.append({"p": Vector3.ZERO, "t": 3.1, "late": 1.0 + k * 1.7, "col": GOLD, "size": 10.0})

const SPARKS := 40
const MOON := """
shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p) / 0.34;
	float disc = 1.0 - smoothstep(0.985, 1.015, d);
	float spots = 0.0;
	spots = max(spots, 1.0 - smoothstep(0.85, 1.0, length((p - vec2(-0.10, -0.08)) / vec2(0.085, 0.07))));
	spots = max(spots, 1.0 - smoothstep(0.85, 1.0, length((p - vec2(0.12, 0.05)) / vec2(0.11, 0.095))));
	spots = max(spots, 1.0 - smoothstep(0.85, 1.0, length((p - vec2(-0.07, 0.17)) / vec2(0.06, 0.05))));
	spots = max(spots, 1.0 - smoothstep(0.85, 1.0, length((p - vec2(0.05, -0.2)) / vec2(0.045, 0.036))));
	vec3 body = mix(vec3(0.92, 0.95, 1.0), vec3(0.72, 0.78, 0.94), spots * 0.6) * (0.9 - 0.25 * d * d);
	float halo = pow(clamp(1.0 - length(p), 0.0, 1.0), 2.2) * 0.34;
	ALBEDO = body * disc + vec3(0.55, 0.65, 1.0) * halo * (1.0 - disc);
}
"""

## The rail of the coaster (same formula in tools/blender/world_fair.py).
static func track(u: float) -> Vector3:
	var a := TAU * u
	return Vector3(9.0 * sin(a) + 4.0 * sin(3 * a + 0.6), 15.0 + 8.5 * sin(3 * a + 1.1) + 4.2 * sin(5 * a + 0.4) + 1.4 * cos(a), -(62.0 * cos(a) + 3.0 * sin(2 * a)))

func tick(t: float, dt: float) -> void:
	var turn := t * 0.16
	wheel.rotation.z = turn
	for i in 12:
		var a := turn + TAU * (i + 0.5) / 12.0
		var p := Vector3(-sin(a), cos(a), 0) * 21.0 + Vector3(0, 27, 0)
		cabins.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, sin(t * 1.4 + i) * 0.06), p))
	# the swings fly out further the faster they turn
	var pace := 0.75 + 0.35 * sin(t * 0.25)
	swing_top.rotation.y += dt * pace
	for i in 12:
		var a := TAU * i / 12.0
		var out := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.35 + 0.6 * (pace - 0.4) + sin(t * 1.7 + i) * 0.03)
		chairs.multimesh.set_instance_transform(i, Transform3D(out * Basis(Vector3.UP, PI), Vector3(cos(a) * 8.6, 18.8, sin(a) * 8.6)))
	_train(dt)
	for b in boats:
		var a: float = t * b[3] + b[4]
		var n: Node3D = b[0]
		n.position = b[1] + Vector3(cos(a) * b[2], sin(t * 0.9 + b[4]) * 0.25, sin(a) * b[2])
		n.rotation = Vector3(0.10 + sin(t * 1.8 + b[4]) * 0.03, -a + (PI if b[3] > 0 else 0.0), -signf(b[3]) * 0.16)
	for f in floats:
		f[0].position.y = f[1] + sin(t * 0.8 + f[2]) * 0.35
		f[0].rotation.y += dt * 0.12
	_fireworks(dt)

func _train(dt: float) -> void:
	var here := track(car_u)
	var ahead := track(car_u + 0.002)
	car_v = clampf(sqrt(maxf(30.0, 2.0 * 7.0 * (30.0 - here.y))), 7.0, 21.0)
	car_u = fposmod(car_u + 0.002 * car_v * dt / maxf(here.distance_to(ahead), 0.01), 1.0)
	var u := car_u
	for i in TRAIN:
		var p := track(u)
		var fwd := (track(u + 0.0015) - p).normalized()
		cars.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(-fwd, Vector3.UP), TRACK + p + Vector3(0, 0.25, 0)))
		# the next car hangs three metres behind
		var gone := 0.0
		while gone < 3.0:
			gone += p.distance_to(track(u - 0.001))
			u -= 0.001
			p = track(u)

func _fireworks(dt: float) -> void:
	rockets.visible = not G.calm()
	if not rockets.visible:
		return
	for k in 2:
		var b: Dictionary = bursts[k]
		b.t += dt
		if b.t > 3.0:
			b.t = -(b.late if b.late > 0.0 else randf_range(1.0, 4.0))
			b.late = 0.0
			b.p = Vector3(randf_range(-150, 150), randf_range(60, 95), randf_range(-300, -240))
			b.col = TONES.pick_random()
			b.size = randf_range(15.0, 26.0)
		for i in SPARKS:
			var y := 1.0 - 2.0 * (i + 0.5) / SPARKS
			var a := i * 2.399963
			var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
			var age: float = maxf(b.t, 0.0)
			var p: Vector3 = b.p + dir * b.size * (1.0 - exp(-2.6 * age)) + Vector3(0, -2.2 * age * age, 0)
			var s := 0.001 if b.t < 0.0 else 2.3 * (1.0 - smoothstep(0.9, 2.9, age + 0.4 * fposmod(i * 0.37, 1.0)))
			rockets.multimesh.set_instance_transform(k * SPARKS + i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), p))
			rockets.multimesh.set_instance_color(k * SPARKS + i, (b.col as Color).lightened(0.55 if i % 3 == 0 else 0.15))
