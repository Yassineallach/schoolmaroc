class_name MeshKit
## Collects vertex-coloured triangles into one mesh. Pictures run in units along each face.

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uvs := PackedVector2Array()
var _folded := PackedVector2Array()
var _stamped := 0


func is_empty() -> bool:
	return _verts.is_empty()


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


func tri(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	var along := (b - a).normalized()
	for v: Vector3 in [a, b, c]:
		point(v, n, colour, Vector2((v - a).dot(along), (v - a).dot(along.cross(n))))


func point(at: Vector3, normal: Vector3, colour: Color, uv := Vector2.ZERO) -> void:
	_verts.append(at)
	_normals.append(normal)
	_colours.append(colour)
	_uvs.append(uv)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	var along := (b - a).normalized()
	for v: Vector3 in [a, b, c, a, c, d]:
		point(v, n, colour, Vector2((v - a).dot(along), (v - a).dot(along.cross(n))))


## A flat outline that faces "out", whichever way round its corners come.
func face(corners: Array, out: Vector3, colour: Color) -> void:
	var c := corners
	if ((c[2] - c[0]) as Vector3).cross(c[1] - c[0]).dot(out) < 0.0:
		c = corners.duplicate()
		c.reverse()
	for k in range(1, c.size() - 1):
		tri(c[0], c[k], c[k + 1], colour)


## Writes a number into the alpha of every corner added since the last time.
func stamp(k: float) -> void:
	for v in range(_stamped, _colours.size()):
		_colours[v].a = k
	_stamped = _colours.size()


## A box from its centre of base, turned about the vertical.
func box(base: Vector3, size: Vector3, colour: Color, turn := 0.0, taper := 1.0) -> void:
	prism(base, [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)], size, colour, turn, taper)


## Extrudes an outline (clockwise seen from above) scaled by size.x and size.z.
func prism(base: Vector3, outline: Array, size: Vector3, colour: Color, turn := 0.0, taper := 1.0) -> void:
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for p: Vector2 in outline:
		var q := Vector2(p.x * size.x, p.y * size.z).rotated(turn)
		low.append(base + Vector3(q.x, 0, q.y))
		high.append(base + Vector3(q.x * taper, size.y, q.y * taper))
	var n := low.size()
	for i in n:
		var j := (i + 1) % n
		quad(low[i], low[j], high[j], high[i], colour.darkened(0.06 * (i % 2)))
	# The grain of a plank runs along its longer side.
	var along := high[1] - high[0]
	if high[2].distance_to(high[1]) > along.length():
		along = high[2] - high[1]
	along = along.normalized()
	for i in range(1, n - 1):
		for v: Vector3 in [high[0], high[i], high[i + 1]]:
			point(v, Vector3.UP, colour.lightened(0.05), Vector2((v - base).dot(along), (v - base).dot(along.cross(Vector3.UP))))


## Turns an outline of (radius, height) pairs, from the bottom up, about the vertical.
func lathe(base: Vector3, outline: Array, colour: Color, sides := 16, smooth := true, turn := 0.0) -> void:
	for k in outline.size() - 1:
		var a: Vector2 = outline[k]
		var b: Vector2 = outline[k + 1]
		var slope := Vector2(b.y - a.y, a.x - b.x).normalized()
		var wide := maxf(a.x, b.x)
		var length := a.distance_to(b)
		for i in sides:
			var t0 := TAU * i / sides + turn
			var t1 := TAU * (i + 1) / sides + turn
			var mid := (t0 + t1) / 2
			var put := func(t: float, p: Vector2, v: float) -> void:
				var face := t if smooth else mid
				point(base + Vector3(cos(t) * p.x, p.y, sin(t) * p.x), Vector3(cos(face) * slope.x, slope.y, sin(face) * slope.x),
						colour, Vector2((t - turn) * wide, -a.y - v))
			for c: Array in [[t0, a, 0.0], [t1, a, 0.0], [t1, b, length], [t0, a, 0.0], [t1, b, length], [t0, b, length]]:
				put.call(c[0], c[1], c[2])


## A round stick between two points.
func rod(a: Vector3, b: Vector3, r: float, colour: Color, sides := 6) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := way.cross(x)
	for i in sides:
		var p := x * cos(TAU * i / sides) + y * sin(TAU * i / sides)
		var q := x * cos(TAU * (i + 1) / sides) + y * sin(TAU * (i + 1) / sides)
		var long := a.distance_to(b)
		for c: Array in [[a, p, 0.0], [b, p, long], [b, q, long], [a, p, 0.0], [b, q, long], [a, q, 0.0]]:
			point(c[0] + c[1] * r, c[1], colour, Vector2(c[2], float(i) * r))


## A closed ring of round section in the plane of "u" and "v", whose lengths are its radii.
## "part" less than 1 leaves an arch that starts at "u".
func torus(at: Vector3, u: Vector3, v: Vector3, thick: float, colour: Color, n := 16, sides := 7, part := 1.0) -> void:
	var up := u.cross(v).normalized() * thick
	for k in n:
		var a := u * cos(TAU * part * k / n) + v * sin(TAU * part * k / n)
		var b := u * cos(TAU * part * (k + 1) / n) + v * sin(TAU * part * (k + 1) / n)
		for i in sides:
			var t0 := TAU * i / sides
			var t1 := TAU * (i + 1) / sides
			var a0 := a.normalized() * cos(t0) * thick + up * sin(t0)
			var a1 := a.normalized() * cos(t1) * thick + up * sin(t1)
			var b0 := b.normalized() * cos(t0) * thick + up * sin(t0)
			var b1 := b.normalized() * cos(t1) * thick + up * sin(t1)
			for c: Array in [[a, a0, 0.0], [b, b1, 1.0], [b, b0, 1.0], [a, a0, 0.0], [a, a1, 0.0], [b, b1, 1.0]]:
				point(at + c[0] + c[1], c[1] / thick, colour, Vector2((k + c[2]) * u.length() * TAU * part / n, i * thick))


## A tube along a path, with its own radius at each place.
func tube(path: Array, radii: Array, colour: Color, sides := 7) -> void:
	var most := Vector3.ZERO
	for k in path.size() - 1:
		most += (path[k + 1] - path[k]).abs()
	var aside := Vector3.UP if most.y < most.x or most.y < most.z else (Vector3.RIGHT if most.x < most.z else Vector3.BACK)
	var rings: Array = []
	for k in path.size():
		var way: Vector3 = (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var x := way.cross(aside).normalized()
		rings.append([x, way.cross(x)])
	var far := 0.0
	for k in path.size() - 1:
		var long: float = path[k].distance_to(path[k + 1])
		for i in sides:
			var spots: Array = []
			for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:
				var out: Vector3 = rings[c[0]][0] * cos(TAU * c[1] / sides) + rings[c[0]][1] * sin(TAU * c[1] / sides)
				point(path[c[0]] + out * radii[c[0]], out, colour, Vector2(far + (c[0] - k) * long, c[1] * radii[k] * TAU / sides))
		far += long


static func ring(sides: int, wobble := 0.0, rng: RandomNumberGenerator = null) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in sides:
		var r := 0.5 + (rng.randf_range(-wobble, wobble) if rng else 0.0)
		out.append(Vector2.from_angle(TAU * i / sides) * r)
	return out


## A lumpy ball for bushes and rocks.
## Moves everything so far.
func shift(by: Transform3D) -> void:
	_verts = by * _verts
	var turned := by.basis.orthonormalized()
	for k in _normals.size():
		_normals[k] = turned * _normals[k]


## Normals that are smooth across hard edges, folded into two numbers. The ink outlines need them.
## Slow for a large mesh, so another thread may do this before "build".
func fold() -> void:
	var met := {}
	for k in _verts.size():
		var at := _verts[k].snappedf(0.005)
		met[at] = met.get(at, Vector3.ZERO) + _normals[k]
	_folded.clear()
	for v in _verts:
		_folded.append((met[v.snappedf(0.005)] as Vector3).normalized().octahedron_encode())


## Takes over a copy of all that is in another one.
func add(other: MeshKit, at: Vector3) -> void:
	_verts.append_array(Transform3D(Basis.IDENTITY, at) * other._verts)
	_normals.append_array(other._normals)
	_colours.append_array(other._colours)
	_uvs.append_array(other._uvs)


## "inked" meshes can have an outline.
func build(inked := true) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	if inked:
		if _folded.size() != _verts.size():
			fold()
		arrays[Mesh.ARRAY_TEX_UV2] = _folded
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func node(own: Material = null, inked := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = build(inked)
	m.material_override = own if own else material()
	return m
