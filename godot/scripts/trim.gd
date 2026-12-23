class_name Trim
## Edging along every floor and wall of the funfair and the mountains: awnings with running lights, or snow that
## hangs over with icicles. Only for the eye; all of it becomes a few big meshes, so it costs a few draw calls.

const CREAM := Color("fff4e2")
const WARM := Color("ffe2a0")
const SNOW := Color("fbfdff")
const ICE := Color("bfeaff")
const CHUNK := 60.0             # metres of course in one mesh

## out from the edge, up from the floor, how much it follows the drips
const LIP := [[-0.30, 0.012, 0.0], [-0.12, 0.05, 0.0], [0.07, 0.03, 0.0], [0.19, -0.10, 0.0], [0.20, -0.26, 0.35], [0.12, -0.40, 0.9], [0.0, -0.46, 1.0], [-0.08, -0.40, 0.8]]

class Heap:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func put(p: Vector3, nrm: Vector3, col: Color, u := Vector2.ZERO) -> int:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(u)
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:
		# Godot draws the side whose corners run clockwise: turn a triangle that looks away from its normal
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0:
			idx.append_array([a, d, b])
		else:
			idx.append_array([a, b, d])

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

var paint := {}
var glow := {}
var decks: Array
var count := 0

## Walks around everything the kit has built. Returns the number of edge pieces.
static func dress(kit: Kit) -> int:
	if Mats.world == "lagoon":
		return 0
	var t := Trim.new()
	t.decks = kit.decks
	for d in kit.decks:
		if d.round:
			t._round(d)
		else:
			t._box(d)
	for b in kit.lamps:
		t._bulb(t._heap(t.glow, b[0]), b[0], b[1], b[2], b[3], b[4])
	for k in [[t.paint, World.PAINT], [t.glow, World.GLOW]]:
		var m := glow_mat()
		if k[1] == World.PAINT:
			m = ShaderMaterial.new()
			m.shader = World.shader(k[1])
			m.set_shader_parameter("tint", Color.WHITE)
			m.set_shader_parameter("rough", 0.42 if Mats.world == "fair" else 0.85)
			m.set_shader_parameter("spill", 0.55)
		for h: Heap in k[0].values():
			var mi := kit._mesh(h.mesh(), m)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.name = "Trim"
			kit.soft(mi)
	return t.count

static var _glow_mat: ShaderMaterial

static func glow_mat() -> ShaderMaterial:
	if not _glow_mat:
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = World.shader(World.GLOW)
		_glow_mat.set_shader_parameter("tint", Color.WHITE)
	_glow_mat.set_shader_parameter("still", 1.0 if G.calm() else 0.0)
	return _glow_mat

## One mesh of bulbs: [[place, way it faces, size, phase], ...]
static func lights(spots: Array) -> ArrayMesh:
	var h := Heap.new()
	var t := Trim.new()
	for s in spots:
		t._bulb(h, s[0], s[1], s[2], fposmod(s[3], 1.0), WARM)
	return h.mesh()

func _heap(where: Dictionary, p: Vector3) -> Heap:
	var k := int(floor(p.z / CHUNK))
	if not where.has(k):
		where[k] = Heap.new()
	return where[k]

## True where another floor or wall goes on, so nothing hangs in the way there.
func _taken(p: Vector3, near: Array) -> bool:
	for d in near:
		var l: Vector3 = d.back * p
		if d.round:
			if Vector2(l.x, l.z).length() < d.size.x / 2 + 0.05 and absf(l.y) < d.size.y / 2 + 0.05:
				return true
		elif absf(l.x) < d.size.x / 2 + 0.05 and absf(l.y) < d.size.y / 2 + 0.05 and absf(l.z) < d.size.z / 2 + 0.05:
			return true
	return false

func _near(d: Dictionary) -> Array:
	var box: AABB = (d.xf * AABB(-d.size / 2, d.size)).grow(1.0)
	return decks.filter(func(o): return o != d and box.intersects(o.xf * AABB(-o.size / 2, o.size)))

func _box(d: Dictionary) -> void:
	var s: Vector3 = d.size
	if s.y < 0.45 or minf(s.x, s.z) < 0.3:
		return
	var near := _near(d)
	for e in [[Vector3.RIGHT, Vector3.BACK, s.x, s.z], [Vector3.LEFT, Vector3.FORWARD, s.x, s.z], [Vector3.FORWARD, Vector3.RIGHT, s.z, s.x], [Vector3.BACK, Vector3.LEFT, s.z, s.x]]:
		var length: float = e[2]
		var frame := func(u: float) -> Transform3D:        # x along the edge, y up, z outwards
			return d.xf * Transform3D(Basis(e[0], Vector3.UP, e[1]), e[0] * (u - 0.5) * length + e[1] * e[3] / 2.0 + Vector3(0, s.y / 2, 0))
		_edge(d, frame, length, near)

func _round(d: Dictionary) -> void:
	if d.size.y < 0.45:
		return
	var r: float = d.size.x / 2
	var frame := func(u: float) -> Transform3D:
		var a := u * TAU
		var out := Vector3(sin(a), 0, cos(a))
		return d.xf * Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), Vector3.UP, out), out * r + Vector3(0, d.size.y / 2, 0))
	_edge(d, frame, TAU * r, _near(d))

func _edge(d: Dictionary, frame: Callable, length: float, near: Array) -> void:
	var fair := Mats.world == "fair"
	var wide := 0.85 if fair else 0.5
	var n := maxi(1, roundi(length / wide))
	if d.round:
		n = maxi(n, 12)
	var free := []
	for i in n:
		var f: Transform3D = frame.call((i + 0.5) / n)
		free.append(not _taken(f * Vector3(0, -0.2, 0.3), near) and not _taken(f * Vector3(0, 0.25, 0.1), near) and (d.wall or not _taken(f * Vector3(0, 0.25, -0.25), near)))
	if fair:
		_awning(d, frame, n, length / n, free)
	else:
		_snow(d, frame, n, length / n, free)

func _awning(d: Dictionary, frame: Callable, n: int, w: float, free: Array) -> void:
	var tone: Color = (d.color as Color).lightened(0.06)
	for i in n:
		if not free[i]:
			continue
		count += 1
		var f: Transform3D = frame.call((i + 0.5) / n)
		var h := _heap(paint, f.origin)
		var out := (f.basis.z + f.basis.y * 0.12).normalized()
		if not d.wall:
			var col := CREAM if i % 2 else tone
			var first := h.put(f * Vector3(0, -0.24, 0.03), out, col, Vector2(0.55, 0))
			var last := -1
			for k in 9:
				var p := Vector3(-w / 2, -0.24, 0.02) if k == 0 else (Vector3(w / 2, -0.24, 0.02) if k == 8 else Vector3(-cos(PI * (k - 1) / 6.0) * w / 2, -0.52 - sin(PI * (k - 1) / 6.0) * 0.3, 0.09 + 0.05 * sin(PI * (k - 1) / 6.0)))
				var now := h.put(f * p, out, col if k in [0, 8] else col.darkened(0.06), Vector2(0.45 if k in [0, 8] else 0.0, 0))
				if last >= 0:
					h.tri(first, last, now)
				last = now
		if i % 2 == 0:
			_bulb(_heap(glow, f.origin), f * Vector3(0, -0.22, 0.04), out, 0.115, (i / 2 % 4) / 4.0, WARM)

func _bulb(h: Heap, p: Vector3, out: Vector3, r: float, phase: float, col: Color, kind := 0.5) -> void:
	var side := out.cross(Vector3.UP).normalized() if absf(out.y) < 0.9 else Vector3.RIGHT
	var up := side.cross(out).normalized()
	var u := Vector2(phase, kind)
	var tip := h.put(p + out * r, out, col, u)
	var rows := [[], []]
	for k in 6:
		var a := TAU * k / 6.0
		var dir := side * cos(a) + up * sin(a)
		rows[0].append(h.put(p + dir * r * 0.75 + out * r * 0.66, (dir + out).normalized(), col, u))
		rows[1].append(h.put(p + dir * r - out * r * 0.2, dir, col, u))
	for k in 6:
		var j := (k + 1) % 6
		h.tri(tip, rows[0][k], rows[0][j])
		h.tri(rows[0][k], rows[1][k], rows[1][j])
		h.tri(rows[0][k], rows[1][j], rows[0][j])

func _snow(d: Dictionary, frame: Callable, n: int, w: float, free: Array) -> void:
	var seed_ := fposmod(d.xf.origin.x * 1.7 + d.xf.origin.z * 0.31, 10.0)
	var size := 0.75 if d.wall else 1.0
	var last := []
	for i in n + 1:
		var here: bool = i < n and free[i]
		var before: bool = i > 0 and free[i - 1]
		if d.round and i == 0:
			before = free[n - 1]
		if not here and not before:
			last = []
			continue
		var f: Transform3D = frame.call(float(i) / n)
		var s := i * w + seed_
		if d.round:
			s = sin(TAU * i / n) * 7.0 + cos(TAU * i / n * 3.0) * 2.0 + seed_
		var drip := 0.10 + 0.34 * pow(absf(sin(s * 1.15)), 1.6) + 0.14 * absf(sin(s * 2.9 + 1.0))
		var puff := 1.0 + 0.16 * sin(s * 1.9 + 0.6)
		var h := _heap(paint, frame.call((clampf(i - 0.5, 0.5, n - 0.5)) / n).origin)
		var row := []
		var ring := []
		for k in LIP.size():
			ring.append(Vector3(0, LIP[k][1] * size - LIP[k][2] * drip * size, LIP[k][0] * (puff if LIP[k][0] > 0.0 else 1.0) * size))
		for k in LIP.size():
			var a: Vector3 = ring[maxi(k - 1, 0)]
			var b: Vector3 = ring[mini(k + 1, LIP.size() - 1)]
			var nrm := (f.basis * Vector3(0, b.z - a.z, a.y - b.y)).normalized()
			row.append(h.put(f * ring[k], nrm, SNOW.lerp(Color("c9dcff"), 0.75 * smoothstep(0.1, 0.9, LIP[k][2])), Vector2.ZERO))
		if before and last.size() and last[0] == h:
			count += 1
			for k in LIP.size() - 1:
				h.tri(last[1][k], row[k], row[k + 1])
				h.tri(last[1][k], row[k + 1], last[1][k + 1])
		last = [h, row]
		if here and not d.wall and sin(s * 3.7) > 0.35:
			var tip := 0.35 + 0.45 * absf(sin(s * 5.3))
			var g: Transform3D = frame.call((i + 0.5) / n)
			var top := -0.42 - drip * 0.8
			var end := h.put(g * Vector3(0, top - tip, 0.05), -g.basis.y, ICE)
			var rim := []
			for k in 5:
				var dir := Vector3(cos(TAU * k / 5.0), 0.15, sin(TAU * k / 5.0))
				rim.append(h.put(g * (Vector3(0, top + 0.12, 0.05) + dir * 0.085), (g.basis * dir).normalized(), Color.WHITE))
			for k in 5:
				h.tri(end, rim[k], rim[(k + 1) % 5])
