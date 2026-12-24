extends World
## Moonlight Funfair: rides, sweets and lights on wooden piers in a dark lake.

const PINK := Color("ff5fae")
const ORANGE := Color("ff8f45")
const GOLD := Color("ffcb3f")
const TEAL := Color("2fd3c4")
const SKY := Color("5cb8ff")
const VIOLET := Color("a27bff")
const SWEET := [PINK, GOLD, TEAL, VIOLET, ORANGE, SKY]
const TRAIN := 5
const TRACK := Vector3(-84, 0, -58)

var wheel: Node3D
var cabins: MultiMeshInstance3D
var wheel_at: Transform3D
var round_top: Node3D
var riders: MultiMeshInstance3D
var swing_top: Node3D
var chairs: MultiMeshInstance3D
var cars: MultiMeshInstance3D
var car_u := 0.0
var car_v := 12.0
var boats: Array = []           # [node, centre, radius, speed, phase]
var floats: Array = []          # [node, height, phase]
var lanterns: MultiMeshInstance3D
var lift: Array = []            # [x, z, speed, phase, size]
var cup: Node3D
var hero: MascotModel
var rockets: MultiMeshInstance3D
var bursts: Array = []          # { "p", "t", "col", "size" }
var moon: Node3D

func build() -> void:
	load_toys("fair")
	_rides()
	_sweets()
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
	cabins = many("ferris_cabin", spots, SWEET, a)

	var b := _pier(Vector3(-54, 0, -112))
	toy("carousel_base", Transform3D.IDENTITY, Color.WHITE, b)
	round_top = Node3D.new()
	b.add_child(round_top)
	toy("carousel_top", Transform3D.IDENTITY, Color.WHITE, round_top)
	var seats := []
	for i in 10:
		seats.append(Transform3D())
	riders = many("narwhal", seats, [SKY, PINK, VIOLET, TEAL, ORANGE], round_top)

	var c := _pier(Vector3(46, 0, -44), false)
	toy("swing_stand", Transform3D.IDENTITY, Color.WHITE, c)
	swing_top = Node3D.new()
	c.add_child(swing_top)
	toy("swing_top", Transform3D.IDENTITY, Color.WHITE, swing_top)
	var hung := []
	for i in 12:
		hung.append(Transform3D())
	chairs = many("swing_chair", hung, SWEET, swing_top)

	toy("coaster", Transform3D(Basis(), TRACK))
	var train := []
	for i in TRAIN:
		train.append(Transform3D())
	cars = many("coaster_car", train, [PINK, SKY, GOLD, TEAL, VIOLET])

	# big tops and booths
	var i := 0
	for t in [[Vector3(-44, 0, -168), 0.5, 1.25, PINK], [Vector3(52, 0, -172), -0.5, 1.1, TEAL], [Vector3(60, 0, 30), -1.7, 1.1, VIOLET], [Vector3(-56, 0, 46), 2.2, 1.2, ORANGE], [Vector3(6, 0, -236), 0.0, 1.5, GOLD], [Vector3(-20, 0, 112), 2.9, 1.45, PINK], [Vector3(30, 0, 124), 3.4, 1.6, TEAL]]:
		var g := _pier(t[0])
		toy("tent", at(Vector3.ZERO, t[1], t[2]), t[3], g)
		if i > 1 and i < 5:
			extras.append(g)
		i += 1
	i = 0
	for t in [[Vector3(33, 0, -76), -0.7], [Vector3(-33, 0, -84), 0.7], [Vector3(33, 0, -146), -0.7], [Vector3(-32, 0, -142), 0.7], [Vector3(33, 0, 8), -1.5], [Vector3(-34, 0, 18), 1.6]]:
		var g := _pier(t[0], false)
		g.scale = Vector3.ONE * 0.72
		g.rotation.y = t[1]
		toy("booth", at(Vector3(0, 0, -1), 0.0, 1.5), SWEET[i % 6], g)
		toy("lamp", at(Vector3(-6.5, 0, 3.5), 0.4), Color.WHITE, g)
		if i % 2:
			extras.append(g)
		i += 1

func _sweets() -> void:
	toy("icecream", at(Vector3(-40, 0, -72), 0.3))
	toy("popcorn", at(Vector3(40, 0.6, -128), -0.5, 1.15))
	# behind the start, for arenas that are seen from every side
	toy("icecream", at(Vector3(4, 0, 100), 3.0, 0.95))
	toy("popcorn", at(Vector3(-52, 0.6, 88), 2.6, 1.1))
	var stems := []
	var tints := []
	for p in [Vector3(60, 0, -18), Vector3(-58, 0, -34), Vector3(-26, 0, -104), Vector3(29, 0, -108), Vector3(-60, 0, -18), Vector3(70, 0, -70), Vector3(27, 0, -196), Vector3(-28, 0, -204), Vector3(36, 0, 52), Vector3(-30, 0, 66), Vector3(8, 0, 74), Vector3(54, 0, 92), Vector3(-40, 0, 108), Vector3(18, 0, 92)]:
		stems.append(at(p, -signf(p.x) * 0.5, 0.75 + 0.35 * fposmod(p.z * 0.37, 1.0)))
		tints.append(SWEET[stems.size() % 6])
	many("lolly", stems, tints)
	var fluff := []
	for p in [Vector3(36, 0, -30), Vector3(-37, 0, -44), Vector3(-34, 0, -120), Vector3(44, 0, -76), Vector3(-66, 0, -140), Vector3(68, 0, -140), Vector3(-44, 0, 8), Vector3(52, 0, 6), Vector3(-10, 0, 84)]:
		fluff.append(at(p, p.x, 0.85 + 0.3 * fposmod(p.z * 0.61, 1.0)))
	fluff.shuffle()
	many("floss", fluff, [Color("ff8ccb"), Color("7fd2ff"), Color("8ff0d0"), Color("ffe27a")]).set_meta("thin", true)
	for k in 9:
		var side := -1.0 if k % 2 else 1.0
		var n := toy("donut", Transform3D(), [Color("ff8cc6"), Color("8a5a3c"), Color("9ff0d8"), Color("ffe08a")][k % 4])
		n.position = Vector3(side * randf_range(23, 44), 0.3, 40 - k * 27)
		n.rotation = Vector3(randf_range(-0.16, 0.16), randf() * TAU, randf_range(-0.16, 0.16))
		floats.append([n, 0.3, randf() * TAU])
	# the orange hero takes a turn in a tea cup
	cup = Node3D.new()
	cup.position = Vector3(-35, 0.5, -52)
	add_child(cup)
	toy("teacup", Transform3D.IDENTITY, Color.WHITE, cup)
	var look: Dictionary = G.DEFAULT_LOOK.duplicate()
	look.hat = "party"
	hero = MascotModel.new(look)
	hero.set_shadows(false)
	hero.scale = Vector3.ONE * 8.0
	hero.position.y = 0.85 * 8.0 + 4.6
	cup.add_child(hero)

## Gumdrop hills all around the lake, so that the horizon is never empty.
func _shore() -> void:
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		toy("shore_a" if k % 2 else "shore_b", Transform3D(Basis(Vector3.UP, -a - PI / 2), Vector3(cos(a) * 215.0, 0, -86.0 + sin(a) * 262.0)))

func _promenade() -> void:
	# lamps with strings of lights lead along the course
	var posts := []
	for side in [-1.0, 1.0]:
		for i in 9:
			posts.append(at(Vector3(side * 29.0, 0, 18 - i * 26), 0.0 if side < 0 else PI, 1.25))
	many("lamp", posts, [Color.WHITE])
	var ropes := []
	for side in [-1.0, 1.0]:
		for i in 8:
			ropes.append(Transform3D(Basis(), Vector3(side * 29.0, 11.0, 18 - i * 26)))
	many("garland", ropes, [Color.WHITE])
	for k in 5:
		var n := toy("moonboat", Transform3D(), [GOLD, PINK, SKY, TEAL, ORANGE][k])
		boats.append([n, Vector3([-38, 36, -48, 44, 0][k], 0.0, [-8, -92, -150, -20, 58][k]), [9.0, 8.0, 12.0, 10.0, 14.0][k], [0.12, -0.1, 0.09, 0.11, -0.08][k], k * 1.7])

func _sky() -> void:
	var up := []
	for k in 46:
		up.append(Transform3D())
		# they rise beside the course, never in front of the camera
		lift.append([(-1.0 if k % 2 else 1.0) * randf_range(30, 140), randf_range(-240, 90), randf_range(0.7, 1.7), randf() * 90.0, randf_range(0.8, 1.5)])
	lanterns = many("sky_lantern", up, [Color.WHITE])
	lanterns.custom_aabb = AABB(Vector3(-200, -10, -300), Vector3(400, 160, 460))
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
	mm.instance_count = 3 * SPARKS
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
	for k in 3:
		bursts.append({"p": Vector3.ZERO, "t": 3.1, "late": 1.0 + k * 1.7, "col": GOLD, "size": 10.0})

const SPARKS := 54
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
	vec3 body = mix(vec3(1.0, 0.86, 0.56), vec3(0.93, 0.68, 0.42), spots * 0.6) * (0.9 - 0.25 * d * d);
	float halo = pow(clamp(1.0 - length(p), 0.0, 1.0), 2.2) * 0.34;
	ALBEDO = body * disc + vec3(1.0, 0.62, 0.8) * halo * (1.0 - disc);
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
	round_top.rotation.y = -t * 0.5
	for i in 10:
		var a := TAU * i / 10.0
		var r := 9.4 if i % 2 else 6.6
		riders.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, 4.4 + sin(t * 2.0 + i * 2.1) * 0.8, sin(a) * r)))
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
		n.rotation = Vector3(sin(t * 0.8 + b[4]) * 0.05, -a + (PI if b[3] > 0 else 0.0), sin(t * 0.7 + b[4]) * 0.06)
	for f in floats:
		f[0].position.y = f[1] + sin(t * 0.8 + f[2]) * 0.35
		f[0].rotation.y += dt * 0.12
	for i in lift.size():
		var l: Array = lift[i]
		var h: float = fmod(t * l[2] + l[3], 90.0)
		var size: float = l[4] * smoothstep(0.0, 5.0, h) * (1.0 - smoothstep(76.0, 90.0, h))
		lanterns.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), Vector3(l[0] + sin(t * 0.3 + l[3]) * 3.0, h, l[1])))
	cup.rotation.y = sin(t * 0.35) * 0.9 + 0.5
	cup.position.y = 0.5 + sin(t * 0.8) * 0.3
	hero.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true})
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
	for k in 3:
		var b: Dictionary = bursts[k]
		b.t += dt
		if b.t > 3.0:
			b.t = -(b.late if b.late > 0.0 else randf_range(1.0, 4.0))
			b.late = 0.0
			b.p = Vector3(randf_range(-150, 150), randf_range(60, 95), randf_range(-300, -240))
			b.col = SWEET.pick_random()
			b.size = randf_range(15.0, 26.0)
		for i in SPARKS:
			var y := 1.0 - 2.0 * (i + 0.5) / SPARKS
			var a := i * 2.399963
			var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
			var age: float = maxf(b.t, 0.0)
			var p: Vector3 = b.p + dir * b.size * (1.0 - exp(-2.6 * age)) + Vector3(0, -2.2 * age * age, 0)
			var s := 0.001 if b.t < 0.0 else 1.9 * (1.0 - smoothstep(0.9, 2.9, age + 0.4 * fposmod(i * 0.37, 1.0)))
			rockets.multimesh.set_instance_transform(k * SPARKS + i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), p))
			rockets.multimesh.set_instance_color(k * SPARKS + i, (b.col as Color).lightened(0.55 if i % 3 == 0 else 0.15))

func apply_quality(q: String) -> void:
	super(q)
	lanterns.multimesh.visible_instance_count = 16 if q == "low" else -1
