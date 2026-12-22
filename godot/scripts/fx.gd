class_name Fx
extends MultiMeshInstance3D
## Every particle in the game lives in one MultiMesh: one draw call in total.

const MAX := 420
const CONFETTI := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("8b5cf6"), Color("3ccf7a"), Color("ff8c42"), Color.WHITE]

static var inst: Fx
var parts: Array = []

func _ready() -> void:
	inst = self
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 6
	m.rings = 3
	mm.mesh = m
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1000, -1000, -1000), Vector3(2000, 2000, 2000))

func _exit_tree() -> void:
	if inst == self:
		inst = null

func spawn(p: Vector3, v: Vector3, life: float, size: float, color: Color, grav := -12.0, flat := false) -> void:
	if parts.size() >= MAX:
		parts.pop_front()
	parts.append({"p": p, "v": v, "life": life, "max": life, "size": size, "color": color, "grav": grav, "flat": flat, "r": Vector3(randf() * 6, randf() * 6, 0), "spin": randf_range(-7, 7)})

func clear() -> void:
	parts.clear()
	multimesh.visible_instance_count = 0

static func dust(_parent: Node, p: Vector3) -> void:
	if not inst:
		return
	for i in 7:
		var a := TAU * i / 7.0
		inst.spawn(p + Vector3(0, 0.15, 0), Vector3(cos(a) * 3, 0.8 + randf(), sin(a) * 3), 0.45, 0.32, Color("fff4fb"), -2)

static func poof(_parent: Node, p: Vector3) -> void:
	if not inst:
		return
	for i in 12:
		var a := randf() * TAU
		var u := randf_range(-1, 1)
		var r := sqrt(1 - u * u)
		inst.spawn(p, Vector3(cos(a) * r * 4, u * 4 + 1, sin(a) * r * 4), 0.55, 0.45, Color.WHITE, 0)

static func splash(p: Vector3, color := Color("a8f4ee")) -> void:
	if not inst:
		return
	for i in 16:
		var a := randf() * TAU
		var s := randf_range(2, 6)
		inst.spawn(p, Vector3(cos(a) * s, randf_range(6, 12), sin(a) * s), 0.9, 0.35, color, -20)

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
		inst.spawn(p + Vector3(randf_range(-0.5, 0.5) * spread, randf() * 2, randf_range(-0.5, 0.5) * spread),
			Vector3(randf_range(-4, 4), randf_range(8, 17), randf_range(-4, 4)), randf_range(2.6, 3.6), 0.22, CONFETTI[i % CONFETTI.size()], -7, true)

func _process(dt: float) -> void:
	var i := parts.size() - 1
	while i >= 0:
		var q: Dictionary = parts[i]
		q.life -= dt
		if q.life <= 0:
			parts.remove_at(i)
		else:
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
	var mm := multimesh
	var n := 0
	for q in parts:
		var k: float = q.life / q.max
		var sz: float = q.size * (1.0 if q.flat else 0.4 + 0.6 * k)
		var sc := Vector3(sz, sz * 0.12, sz * 0.7) if q.flat else Vector3(sz, sz, sz)
		mm.set_instance_transform(n, Transform3D(Basis.from_euler(q.r) * Basis.from_scale(sc), q.p))
		mm.set_instance_color(n, q.color)
		n += 1
	mm.visible_instance_count = n
