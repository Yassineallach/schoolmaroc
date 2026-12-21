class_name MeshKit
## Collects flat-shaded, vertex-coloured triangles into one mesh.

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


func tri(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		_verts.append(v)
		_normals.append(n)
		_colours.append(colour)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	tri(a, b, c, colour)
	tri(a, c, d, colour)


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
	for i in range(1, n - 1):
		tri(high[0], high[i], high[i + 1], colour.lightened(0.05))


static func ring(sides: int, wobble := 0.0, rng: RandomNumberGenerator = null) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in sides:
		var r := 0.5 + (rng.randf_range(-wobble, wobble) if rng else 0.0)
		out.append(Vector2.from_angle(TAU * i / sides) * r)
	return out


func cylinder(base: Vector3, r: float, h: float, colour: Color, sides := 8, taper := 1.0) -> void:
	prism(base, ring(sides), Vector3(r * 2, h, r * 2), colour, 0.0, taper)


func cone(base: Vector3, r: float, h: float, colour: Color, sides := 7, turn := 0.0) -> void:
	var tip := base + Vector3(0, h, 0)
	for i in sides:
		var a := Vector2.from_angle(TAU * i / sides + turn) * r
		var b := Vector2.from_angle(TAU * (i + 1) / sides + turn) * r
		tri(base + Vector3(a.x, 0, a.y), base + Vector3(b.x, 0, b.y), tip, colour.darkened(0.09 * (i % 2)))
		tri(base + Vector3(b.x, 0, b.y), base + Vector3(a.x, 0, a.y), base, colour.darkened(0.3))


## A lumpy ball for bushes and rocks.
func blob(at: Vector3, size: Vector3, colour: Color, rng: RandomNumberGenerator, lump := 0.14) -> void:
	var rows := 4
	var sides := 7
	var grid: Array = []
	for r in rows + 1:
		var line: Array[Vector3] = []
		var lat := PI * r / rows - PI / 2
		for s in sides:
			var a := TAU * (s + 0.5 * (r % 2)) / sides
			var k := 1.0 if r in [0, rows] else 1.0 + rng.randf_range(-lump, lump)
			line.append(at + Vector3(cos(a) * cos(lat), sin(lat), sin(a) * cos(lat)) * k * size)
		grid.append(line)
	for r in rows:
		for s in sides:
			var t := (s + 1) % sides
			var c := colour.lerp(colour.lightened(0.16), float(r) / rows)
			if r % 2 == 0:
				tri(grid[r][s], grid[r][t], grid[r + 1][s], c)
				tri(grid[r][t], grid[r + 1][t], grid[r + 1][s], c)
			else:
				tri(grid[r][s], grid[r][t], grid[r + 1][t], c)
				tri(grid[r][s], grid[r + 1][t], grid[r + 1][s], c)


func build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func node() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = build()
	m.material_override = material()
	return m
