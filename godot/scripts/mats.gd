class_name Mats
## Shared materials, procedural textures and soft rounded meshes.

const FLOOR_A := Color("ffd9ec")
const FLOOR_B := Color("ffc1dd")
const EDGE := Color("ff6fae")
const BLUE := Color("5aa9ff")
const YELLOW := Color("ffd23f")
const ORANGE := Color("ff8c42")
const PURPLE := Color("9b6bff")
const MINT := Color("6fe3c1")
const RED := Color("ff4d6d")
const HOT := Color("ff3d8b")
const WHITE := Color("fbfbff")
const POLE := Color("ffe9f3")

## Which world the course is built for: the same pieces wear other surfaces there.
static var world := "lagoon"
const DRESS := {
	"fair": {"grip": "planks", "studs": "startile", "waves": "planks", "slope": "planks", "side": "boards", "post": "boards"},
	"alps": {"grip": "snow", "studs": "icetile", "waves": "snow", "slope": "piste", "rolls": "logs", "side": "logs", "post": "boards"},
}
const WOOD := Color("c98d5e")

static var _mats := {}
static var _texs := {}
static var _meshes := {}

## Every material starts here. Godot's default diffuse shading (Burley) goes dark on the phone renderer
## as soon as the sun casts shadows; Lambert stays bright and is cheaper.
static func toy() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	return m

static func mat(c: Color, rough := 0.42, metal := 0.0, emission := Color.BLACK, emission_e := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [c.to_html(), rough, metal, emission.to_html(), emission_e]
	if _mats.has(key):
		return _mats[key]
	var m := toy()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.6
	_vinyl(m)
	if emission_e > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_e
	_mats[key] = m
	return m

## Surfaces with a relief you can almost feel, baked by tools/make_textures.py. One picture covers 4 x 4 m.
## grip = course floors, studs = islands and small pads, quilt = sewn foam, waves = sand and snow,
## rolls = blown-up sides, vinyl = smooth skin, belt = ribbed conveyor.
## The other worlds swap the pictures (DRESS). side = under a floor, slope = long ways, post = pillars.
static func relief(pattern: String, c: Color, rough := 0.5, soft := false) -> StandardMaterial3D:
	pattern = DRESS.get(world, {}).get(pattern, {"side": "rolls", "slope": "grip", "post": "rolls"}.get(pattern, pattern))
	var key := "relief|%s|%s|%s|%s" % [pattern, c.to_html(), rough, soft]
	if _mats.has(key):
		return _mats[key]
	var m := toy()
	m.albedo_color = c
	m.albedo_texture = load("res://assets/textures/%s_a.png" % pattern)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s_n.png" % pattern)
	m.roughness = rough
	m.metallic_specular = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if soft:
		_vinyl(m)
	_mats[key] = m
	return m

## A pastel turned into full candy colour. Greys and whites stay what they are.
static func rich(c: Color) -> Color:
	if c.s < 0.05 or c.v < 0.6:
		return c
	# yellow needs more of it than pink or blue before it stops looking like sand
	var most := lerpf(0.74, 0.52, clampf(absf(c.h - 0.14) / 0.12, 0.0, 1.0))
	return Color.from_hsv(c.h + (0.022 if absf(c.h - 0.11) < 0.05 else 0.0), clampf(c.s * 1.75 + 0.03, c.s, maxf(c.s, most)), minf(c.v * 1.04, 1.0), c.a)

## A safe floor in this world: painted boards at the funfair, snow with a breath of the colour in the mountains.
static func ground(c: Color) -> Color:
	match world:
		"fair": return rich(c).lerp(Color("ffe9d2"), 0.22)
		"alps":
			# yellow and orange would turn snow into sand: they become the blue of ice
			var tone := rich(c)
			if tone.h > 0.03 and tone.h < 0.22:
				tone = Color("6fb6ff")
			return Color("e4efff").lerp(tone, 0.62)
	return rich(c)

## What is under a floor.
static func side(c: Color) -> StandardMaterial3D:
	match world:
		"fair": return relief("side", c.lerp(Color("6a43c8"), 0.22), 0.5)
		"alps": return relief("side", WOOD.lerp(c, 0.12), 0.75)
	return relief("side", c, 0.4, true)

## Obstacles look as if made there: sugar gloss at the funfair, thick wool in the mountains.
static func _touch(m: StandardMaterial3D) -> void:
	match world:
		"fair":
			m.roughness = minf(m.roughness, 0.16)
			m.rim = 0.5
		"alps":
			m.roughness = 0.9
			m.metallic_specular = 0.25
			m.rim = 0.55
			m.rim_tint = 0.8
			# the stitches run over the piece as a second layer, laid on from three sides, so they never stretch
			m.detail_enabled = true
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_mask = white()
			m.detail_albedo = load("res://assets/textures/knit_a.png")
			m.detail_normal = load("res://assets/textures/knit_n.png")
			m.uv2_triplanar = true
			m.uv2_triplanar_sharpness = 4.0
			m.uv2_scale = Vector3.ONE * 0.42

## Shiny foil of the star balloons.
static func foil(c: Color) -> StandardMaterial3D:
	var key := "foil|" + c.to_html()
	if not _mats.has(key):
		var m := toy()
		m.albedo_color = c.lightened(0.08)
		m.roughness = 0.14
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.16
		_vinyl(m)
		_mats[key] = m
	return _mats[key]

static func white() -> ImageTexture:
	if not _texs.has("white"):
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_texs["white"] = ImageTexture.create_from_image(img)
	return _texs["white"]

## Plain pieces that belong to an obstacle or a toy, in the material of this world.
static func stuff(c: Color, rough := 0.35) -> StandardMaterial3D:
	if world == "lagoon":
		return mat(c, rough)
	var key := "stuff|%s|%s" % [c.to_html(), world]
	if not _mats.has(key):
		var m: StandardMaterial3D = mat(c, rough).duplicate()
		_touch(m)
		_mats[key] = m
	return _mats[key]

## soft: round inflatable pieces get the vinyl edge light; floors do not, it would bleach them.
static func tex_mat(t: Texture2D, rough := 0.5, tint := Color.WHITE, soft := false) -> StandardMaterial3D:
	var key := "t%d|%s|%s|%s" % [t.get_instance_id(), rough, tint.to_html(), world if soft else ""]
	if _mats.has(key):
		return _mats[key]
	var m := toy()
	m.albedo_texture = t
	m.albedo_color = tint
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if soft:
		_vinyl(m)
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/vinyl_n.png")
		_touch(m)
	_mats[key] = m
	return m

## Blown-up vinyl: edges catch the light, which makes every piece look soft and full of air.
static func _vinyl(m: StandardMaterial3D) -> void:
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.55

static func _tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Stripes with clean edges. Every row is the row above moved by one pixel, so this is quick on a phone too.
static func stripe_tex(a: Color, b: Color, stripes := 4, diagonal := false) -> ImageTexture:
	var key := "s%s%s%d%s" % [a.to_html(), b.to_html(), stripes, diagonal]
	if _texs.has(key):
		return _texs[key]
	const N := 256
	var s := float(N) / stripes
	# two rounds of the pattern along one line, blended over a pixel at every edge
	var line := PackedByteArray()
	for x in N * 2:
		var p := fposmod(x + 0.5, s * 2.0)
		var k := clampf(p - s + 0.5, 0.0, 1.0) if p < s * 1.5 else clampf(s * 2.0 - p + 0.5, 0.0, 1.0)
		if p < 0.5:
			k = 0.5 - p
		var c := (a if diagonal else b).lerp(b if diagonal else a, k)
		line.append_array(PackedByteArray([c.r8, c.g8, c.b8]))
	var data := PackedByteArray()
	if diagonal:
		for y in N:
			data.append_array(line.slice(y * 3, (y + N) * 3))
	else:
		for y in N:
			var row := line.slice(y * 3, y * 3 + 3)
			while row.size() < N * 3:
				row.append_array(row)
			data.append_array(row)
	var t := _tex(Image.create_from_data(N, N, false, Image.FORMAT_RGB8, data))
	_texs[key] = t
	return t

static func checker_tex(a: Color, b: Color, n := 4) -> ImageTexture:
	var key := "c%s%s%d" % [a.to_html(), b.to_html(), n]
	if _texs.has(key):
		return _texs[key]
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var s := 256.0 / n
	for y in n:
		for x in n:
			var from := Vector2i(roundi(x * s), roundi(y * s))
			img.fill_rect(Rect2i(from, Vector2i(roundi((x + 1) * s), roundi((y + 1) * s)) - from), a if (x + y) % 2 else b)
	var t := _tex(img)
	_texs[key] = t
	return t

## Soft wavy lines that run across the stream.
static func ripple_tex(a: Color, b: Color) -> ImageTexture:
	var key := "w%s%s" % [a.to_html(), b.to_html()]
	if _texs.has(key):
		return _texs[key]
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for x in 128:
		var u := TAU * x / 128.0
		for y in 128:
			var most := 0.0
			for i in 2:
				var mid := 32.0 + 64.0 * i + 9.0 * sin(u + i * 2.2)
				# every line is thick in one place and fades out in another
				var thick := 2.5 + 4.5 * maxf(0.0, sin(u + 1.0 + i * 3.0))
				most = maxf(most, 1.0 - smoothstep(thick - 1.5, thick + 1.5, absf(y - mid)))
			img.set_pixel(x, y, a.lerp(b, most))
	var t := _tex(img)
	_texs[key] = t
	return t

static func radial_tex(inner: Color, outer: Color, size := 64) -> ImageTexture:
	var key := "r%s%s%d" % [inner.to_html(), outer.to_html(), size]
	if _texs.has(key):
		return _texs[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size / 2.0
	for y in size:
		for x in size:
			var d := clampf(Vector2(x - c + 0.5, y - c + 0.5).length() / c, 0.0, 1.0)
			img.set_pixel(x, y, inner.lerp(outer, d))
	var t := _tex(img)
	_texs[key] = t
	return t

## One mesh out of many coloured parts ([mesh, transform, colour]): a whole toy costs a single draw call.
static func toy_mesh(parts: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for part in parts:
		var xf: Transform3D = part[1]
		var arr: Array = part[0].surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var turn := xf.basis.inverse().transposed()
		var base := verts.size()
		for i in v.size():
			verts.append(xf * v[i])
			norms.append((turn * nrm[i]).normalized())
			cols.append(part[2])
		if arr[Mesh.ARRAY_INDEX] == null or arr[Mesh.ARRAY_INDEX].is_empty():
			for i in v.size():
				idx.append(base + i)
		else:
			for i in arr[Mesh.ARRAY_INDEX]:
				idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh

## The material for toy_mesh(): the colours come from the parts.
static func paint() -> StandardMaterial3D:
	if not _mats.has("paint"):
		var m := toy()
		m.albedo_color = Color.WHITE
		m.roughness = 0.34
		m.metallic_specular = 0.6
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_vinyl(m)
		_mats["paint"] = m
	return _mats["paint"]

## The same for blown-up pieces of the course: with the touch of this world (gloss, vinyl or wool).
static func puff() -> StandardMaterial3D:
	var key := "puff|" + world
	if not _mats.has(key):
		var m: StandardMaterial3D = paint().duplicate()
		_touch(m)
		_mats[key] = m
	return _mats[key]

static func ball(r: float, seg := 18) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	return m

static func tube(r0: float, r1: float, h: float, seg := 18) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r1
	m.bottom_radius = r0
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m

## Light you can see through: search lights, glowing water.
static func glow(c: Color) -> StandardMaterial3D:
	var m := toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m

## Rounded box mesh: the inflatable look for every platform.
static func rbox(size: Vector3, radius := 0.3, uv_scale := 4.0) -> ArrayMesh:
	var r := minf(radius, minf(size.x, minf(size.y, size.z)) * 0.5 - 0.01)
	r = maxf(r, 0.01)
	var key := "%s|%s|%s" % [size, r, uv_scale]
	if _meshes.has(key):
		return _meshes[key]
	var h := size * 0.5
	var inner := h - Vector3(r, r, r)
	var seg := 3
	var coords := func(half: float) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		for i in seg + 1:
			out.append(-half + r - r * tan(PI * 0.25 * (1.0 - float(i) / seg)))
		for i in seg + 1:
			out.append(half - r + r * tan(PI * 0.25 * float(i) / seg))
		return out
	var cx: PackedFloat32Array = coords.call(h.x)
	var cy: PackedFloat32Array = coords.call(h.y)
	var cz: PackedFloat32Array = coords.call(h.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# faces: axis index, sign
	var faces := [[0, 1], [0, -1], [1, 1], [1, -1], [2, 1], [2, -1]]
	for f in faces:
		var ax: int = f[0]
		var sg: int = f[1]
		var ua := (ax + 1) % 3
		var va := (ax + 2) % 3
		var cu: PackedFloat32Array = [cx, cy, cz][ua]
		var cv: PackedFloat32Array = [cx, cy, cz][va]
		var grid := []
		for i in cu.size():
			var row := []
			for j in cv.size():
				var p := Vector3.ZERO
				p[ax] = h[ax] * sg
				p[ua] = cu[i]
				p[va] = cv[j]
				var q := p.clamp(-inner, inner)
				var d := p - q
				var n := d.normalized() if d.length() > 1e-5 else Vector3.ZERO
				var pos := q + n * r
				if n == Vector3.ZERO:
					n = Vector3.ZERO
					n[ax] = sg
				row.append([pos, n])
			grid.append(row)
		for i in cu.size() - 1:
			for j in cv.size() - 1:
				var quad := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
				# Godot draws the side whose corners run clockwise
				var order := [0, 2, 1, 0, 3, 2] if sg > 0 else [0, 1, 2, 0, 2, 3]
				for k in order:
					var v = quad[k]
					var pos: Vector3 = v[0]
					st.set_normal(v[1])
					# seen from above the picture lies along x and z; on the sides "up" in the picture is up
					st.set_uv((Vector2(pos.x, pos.z) if ax == 1 else Vector2(pos.z if ax == 0 else pos.x, -pos.y)) / uv_scale)
					st.add_vertex(pos)
	st.generate_tangents()
	var m := st.commit()
	_meshes[key] = m
	return m
