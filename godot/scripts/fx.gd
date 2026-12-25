class_name Fx
extends Node3D
## Every particle in the game: three MultiMeshes (soft puffs, stars, flat rings), so three draw calls in total.

const MAX := {"puff": 420, "star": 70, "ring": 24}
const CONFETTI := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("8b5cf6"), Color("3ccf7a"), Color("ff8c42"), Color.WHITE]
const STARS := [Color("ffd23f"), Color("fff6c9"), Color("ff8c42")]

static var inst: Fx
var parts := {"puff": [], "star": [], "ring": []}
var mms := {}

func _ready() -> void:
	inst = self
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.86
	ring_m.outer_radius = 1.0
	ring_m.rings = 28
	ring_m.ring_segments = 6
	_batch("puff", ball, 0.0)
	_batch("star", _star_mesh(), 0.35)
	_batch("ring", ring_m, 0.35)

func _batch(kind: String, mesh: Mesh, glow: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX[kind]
	mm.visible_instance_count = 0
	var mat := Mats.toy()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(1, 0.92, 0.7)
		mat.emission_energy_multiplier = glow
	# puffs in front of the racer do not count as hiding them (see MascotModel.SHAPE_SHADER)
	mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	mat.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	mat.stencil_reference = MascotModel.MARK
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1000, -1000, -1000), Vector3(2000, 2000, 2000))
	add_child(mi)
	mms[kind] = mm

## A chubby five-pointed star, pillowed towards the middle.
func _star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in 10:
		var r := 0.5 if i % 2 == 0 else 0.27
		pts.append(Vector3(sin(TAU * i / 10.0) * r, cos(TAU * i / 10.0) * r, 0))
	for i in 10:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 10]
		for tri in [[Vector3(0, 0, 0.17), a, b], [Vector3(0, 0, -0.17), b, a]]:
			for v in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _exit_tree() -> void:
	if inst == self:
		inst = null

func spawn(p: Vector3, v: Vector3, life: float, size: float, color: Color, grav := -12.0, flat := false, kind := "puff") -> void:
	var list: Array = parts[kind]
	if list.size() >= MAX[kind]:
		list.pop_front()
	list.append({"p": p, "v": v, "life": life, "max": life, "size": size, "color": color, "grav": grav, "flat": flat, "r": Vector3(randf() * 6, randf() * 6, 0), "spin": randf_range(-7, 7)})

func clear() -> void:
	for k in parts:
		parts[k].clear()
		mms[k].visible_instance_count = 0

static func dust(_parent: Node, p: Vector3) -> void:
	if not inst:
		return
	for i in 9:
		var a := TAU * i / 9.0
		inst.spawn(p + Vector3(0, 0.15, 0), Vector3(cos(a) * 3.4, 0.8 + randf(), sin(a) * 3.4), 0.45, 0.34, Color("fff4fb"), -2)

static func poof(_parent: Node, p: Vector3) -> void:
	if not inst:
		return
	for i in 14:
		var a := randf() * TAU
		var u := randf_range(-1, 1)
		var r := sqrt(1 - u * u)
		inst.spawn(p, Vector3(cos(a) * r * 4, u * 4 + 1, sin(a) * r * 4), 0.55, 0.45, Color.WHITE, 0)

## A few soft puffs at the feet (take-off, belly landing).
static func puff(p: Vector3, n: int) -> void:
	if not inst:
		return
	for i in n:
		var a := randf() * TAU
		inst.spawn(p + Vector3(0, 0.12, 0), Vector3(cos(a) * 1.8, randf_range(0.4, 1.2), sin(a) * 1.8), 0.38, 0.26, Color("fff4fb"), -1)

## One small puff kicked up by a running foot.
static func step(p: Vector3, back: Vector3) -> void:
	if inst:
		inst.spawn(p + Vector3(0, 0.1, 0), back * 1.4 + Vector3(randf_range(-0.4, 0.4), 0.9, randf_range(-0.4, 0.4)), 0.34, 0.2, Color("fff4fb"), -1.5)

## A blob left hanging behind something fast.
static func streak(p: Vector3, color: Color) -> void:
	if inst:
		inst.spawn(p + Vector3(randf_range(-0.2, 0.2), randf_range(-0.25, 0.25), randf_range(-0.2, 0.2)), Vector3.ZERO, 0.3, 0.42, color.lightened(0.55), 0)

## A ring that runs outwards over the floor.
static func ring(p: Vector3, color: Color, size: float, life: float) -> void:
	if inst:
		inst.spawn(p + Vector3(0, 0.06, 0), Vector3.ZERO, life, size, color, 0, true, "ring")

## Something hit somebody: stars fly, a ring pops.
static func impact(p: Vector3, force: float) -> void:
	if not inst:
		return
	for i in int(4 + 4 * force):
		var a := randf() * TAU
		inst.spawn(p, Vector3(cos(a) * randf_range(3, 6.5) * force, randf_range(3, 8), sin(a) * randf_range(3, 6.5) * force), randf_range(0.5, 0.8), randf_range(0.34, 0.6), STARS[i % STARS.size()], -14, false, "star")
	for i in 5:
		var a := TAU * i / 5.0
		inst.spawn(p, Vector3(cos(a) * 4.5, randf_range(-1, 2), sin(a) * 4.5), 0.25, 0.5, Color.WHITE, 0)

static func splash(p: Vector3, color := Color("a8f4ee")) -> void:
	if not inst:
		return
	for i in 22:
		var a := randf() * TAU
		var s := randf_range(2, 6)
		inst.spawn(p, Vector3(cos(a) * s, randf_range(6, 14), sin(a) * s), 0.95, 0.4, color if i % 3 else Color.WHITE, -20)
	ring(p, Color("e8fffb"), 4.5, 0.7)
	ring(p, Color("bff5ee"), 2.6, 0.9)

## Falling into the sea of clouds: it opens softly and closes again.
static func cloud(p: Vector3) -> void:
	if not inst:
		return
	for i in 18:
		var a := TAU * i / 18.0 + randf() * 0.3
		var s := randf_range(2.0, 4.5)
		inst.spawn(p, Vector3(cos(a) * s, randf_range(1.5, 6.0), sin(a) * s), randf_range(0.9, 1.4), randf_range(0.8, 1.5), Color.WHITE if i % 3 else Color("dfe9ff"), -4.0)
	ring(p, Color("ffffff"), 5.0, 0.9)

static func crumbs(p: Vector3, color: Color) -> void:
	if not inst:
		return
	for i in 6:
		inst.spawn(p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2)), 0.7, 0.3, color, -14)

static func confetti(p: Vector3, n := 60, spread := 6.0) -> void:
	if G.calm():
		n = n / 5
	if not inst:
		return
	for i in n:
		inst.spawn(p + Vector3(randf_range(-spread, spread), randf_range(-0.5, 0.5), randf_range(-spread, spread)),
			Vector3(randf_range(-4, 4), randf_range(8, 17), randf_range(-4, 4)), randf_range(2.6, 3.6), 0.22, CONFETTI[i % CONFETTI.size()], -7, true)

## Confetti cannon: a cone of paper and stars in one direction.
static func cannon(p: Vector3, dir: Vector3, n := 40) -> void:
	if not inst or G.calm():
		return
	for i in n:
		var v := (dir + Vector3(randf_range(-0.28, 0.28), randf_range(-0.2, 0.2), randf_range(-0.28, 0.28))) * randf_range(12, 21)
		inst.spawn(p, v, randf_range(2.2, 3.4), 0.24, CONFETTI[i % CONFETTI.size()], -8, true)
		if i % 6 == 0:
			inst.spawn(p, v * 0.8, 1.2, 0.5, STARS[i % STARS.size()], -13, false, "star")

func _process(dt: float) -> void:
	for kind in parts:
		var list: Array = parts[kind]
		var i := list.size() - 1
		while i >= 0:
			var q: Dictionary = list[i]
			q.life -= dt
			if q.life <= 0:
				list.remove_at(i)
			elif kind != "ring":
				var v: Vector3 = q.v
				v.y += q.grav * dt
				if q.flat:
					v.x *= 1 - dt * 1.5
					v.z *= 1 - dt * 1.5
					v.y = maxf(v.y, -2.5)
				q.v = v
				q.p += v * dt
				q.r += Vector3(q.spin, q.spin * 0.7, 0) * dt
			i -= 1
		var mm: MultiMesh = mms[kind]
		var n := 0
		for q in list:
			var k: float = q.life / q.max
			var xf: Transform3D
			if kind == "ring":
				# quick at first, then it thins out and is gone
				var g: float = q.size * (0.25 + 0.75 * (1.0 - k * k * k))
				xf = Transform3D(Basis.from_scale(Vector3(g, 0.5 * k, g)), q.p)
			else:
				var sz: float = q.size * (1.0 if q.flat else (minf(1.0, k * 2.2) if kind == "star" else 0.4 + 0.6 * k))
				var sc := Vector3(sz, sz * 0.12, sz * 0.7) if q.flat else Vector3(sz, sz, sz)
				xf = Transform3D(Basis.from_euler(q.r) * Basis.from_scale(sc), q.p)
			mm.set_instance_transform(n, xf)
			mm.set_instance_color(n, q.color)
			n += 1
		mm.visible_instance_count = n
