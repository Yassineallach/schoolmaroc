class_name BeanModel
extends Node3D
## Procedural "Wobbler": soft jelly body with eyes on the body, painted outfit, hats and accessories.

const Y_BOT := -0.62
const Y_TOP := 0.85
const MID := (Y_TOP + Y_BOT) * 0.5
const HALF := (Y_TOP - Y_BOT) * 0.5
const TW := 256
const TH := 128

static var _body_mesh: ArrayMesh
static var _eye_mesh: SphereMesh
static var _arm_mesh: CapsuleMesh
static var _leg_mesh: CapsuleMesh
static var _body_tex := {}
static var _eye_tex := {}

var look: Dictionary
var tilt: Node3D
var squash: Node3D
var inner: Node3D
var body: MeshInstance3D
var eyes: Array[MeshInstance3D] = []
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var hat: Node3D
var acc: Node3D
var spinner: Node3D
var halo: Node3D
var cape: Node3D
var body_mat: StandardMaterial3D
var eye_mat: StandardMaterial3D
var limb_mat: StandardMaterial3D
var leg_mat: StandardMaterial3D

var sq := 1.0
var sq_v := 0.0
var phase := randf() * 10.0
var run := 0.0
var blink_t := 1.0 + randf() * 3.0
var t := randf() * 10.0
var dive_amt := 0.0

static func profile(tt: float) -> Vector2:
	var a := PI * tt
	var y := MID - cos(a) * HALF
	var k := (y - Y_BOT) / (Y_TOP - Y_BOT)
	var R := 0.5 - 0.075 * k
	return Vector2(R * pow(sin(a), 0.55), y)

static func t_of_y(y: float) -> float:
	return acos(clampf(-(y - MID) / HALF, -1.0, 1.0)) / PI

static func surface_radius(y: float) -> float:
	return profile(t_of_y(y)).x

static func _build_shared() -> void:
	if _body_mesh:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 30
	var S := 32
	var rings := []
	for j in N:
		var tt := float(j) / (N - 1)
		var p := profile(tt)
		var p0 := profile(maxf(0.0, tt - 0.01))
		var p1 := profile(minf(1.0, tt + 0.01))
		var d := p1 - p0
		var ring := []
		for i in S + 1:
			var phi := float(i) / S * TAU
			var pos := Vector3(sin(phi) * p.x, p.y, cos(phi) * p.x)
			var n := Vector3(sin(phi) * d.y, -d.x, cos(phi) * d.y).normalized()
			if j == 0:
				n = Vector3.DOWN
			elif j == N - 1:
				n = Vector3.UP
			ring.append([pos, n, Vector2(float(i) / S, 1.0 - tt)])
		rings.append(ring)
	for j in N - 1:
		for i in S:
			var a = rings[j][i]
			var b = rings[j][i + 1]
			var c = rings[j + 1][i + 1]
			var dd = rings[j + 1][i]
			for v in [a, c, b, a, dd, c]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
	st.generate_tangents()
	_body_mesh = st.commit()
	_eye_mesh = SphereMesh.new()
	_eye_mesh.radius = 0.15
	_eye_mesh.height = 0.3
	_eye_mesh.radial_segments = 20
	_eye_mesh.rings = 12
	_arm_mesh = CapsuleMesh.new()
	_arm_mesh.radius = 0.1
	_arm_mesh.height = 0.4
	_arm_mesh.radial_segments = 10
	_arm_mesh.rings = 4
	_leg_mesh = CapsuleMesh.new()
	_leg_mesh.radius = 0.135
	_leg_mesh.height = 0.42
	_leg_mesh.radial_segments = 10
	_leg_mesh.rings = 4

# ---------------------------------------------------------------- painting

static func _disc(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	var W := img.get_width()
	for yy in range(int(cy - ry), int(cy + ry) + 1):
		if yy < 0 or yy >= img.get_height():
			continue
		var k := 1.0 - pow((yy - cy) / ry, 2)
		if k < 0:
			continue
		var hw := rx * sqrt(k)
		var x0 := int(round(cx - hw))
		var x1 := int(round(cx + hw))
		for off in [0, W, -W]:
			var a := clampi(x0 + off, 0, W)
			var b := clampi(x1 + off, 0, W)
			if b > a:
				img.fill_rect(Rect2i(a, yy, b - a, 1), c)

static func _star(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	_disc(img, cx, cy, r * 0.45, r * 0.45, c)
	for k in 5:
		var a := -PI / 2 + k * TAU / 5
		for s in 4:
			var f := 0.45 + s * 0.17
			_disc(img, cx + cos(a) * r * f, cy + sin(a) * r * f, r * (0.3 - s * 0.06), r * (0.3 - s * 0.06), c)

static func _heart(img: Image, cx: float, cy: float, s: float, c: Color) -> void:
	_disc(img, cx - s * 0.45, cy - s * 0.2, s * 0.5, s * 0.5, c)
	_disc(img, cx + s * 0.45, cy - s * 0.2, s * 0.5, s * 0.5, c)
	for i in 6:
		var w := s * (0.95 - i * 0.16)
		img.fill_rect(Rect2i(int(cx - w), int(cy + i * s * 0.14), int(w * 2), int(ceil(s * 0.15))), c)

static func _pattern(img: Image, kind: String, col: Color, y0: int, h: int) -> void:
	var W := img.get_width()
	match kind:
		"stripes":
			var y := y0 + 3
			while y < y0 + h:
				img.fill_rect(Rect2i(0, y, W, mini(7, y0 + h - y)), col)
				y += 14
		"dots":
			var row := 0
			var y := y0 + 6
			while y < y0 + h + 4:
				var x := (row % 2) * 11
				while x < W + 11:
					_disc(img, x, y, 4, 5, col)
					x += 22
				y += 13
				row += 1
		"zigzag":
			var y := y0 + 7
			while y < y0 + h + 4:
				for x in range(0, W, 2):
					var off := absi((x % 16) - 8) * 0.75
					img.fill_rect(Rect2i(x, int(y + off), 2, 4), col)
				y += 17
		"checker":
			var s := 16
			var row := 0
			var y := y0
			while y < y0 + h:
				var x := (row % 2) * s
				while x < W:
					img.fill_rect(Rect2i(x, y, s, mini(12, y0 + h - y)), col)
					x += s * 2
				y += 12
				row += 1
		"stars":
			var row := 0
			var y := y0 + 10
			while y < y0 + h + 4:
				var x := (row % 2) * 16 + 8
				while x < W + 10:
					_star(img, x, y, 6, col)
					x += 32
				y += 20
				row += 1
		"hearts":
			var row := 0
			var y := y0 + 9
			while y < y0 + h + 4:
				var x := (row % 2) * 15 + 7
				while x < W + 10:
					_heart(img, x, y, 5, col)
					x += 30
				y += 19
				row += 1
		"split":
			img.fill_rect(Rect2i(W / 4, y0, W / 2, h), col)
		"belly":
			_disc(img, 0, y0 + h * 0.62, 35, h * 0.55, col)
		"sparkle":
			for i in 70:
				var x := fmod(i * 97.3 * 0.5, W)
				var y := y0 + fmod(i * 53.7, h)
				_star(img, x, y, 1.5 + (i % 4), Color("fff8c0"))
	# clip any overdraw from the region below/above happens naturally by caller order

static func body_texture(lk: Dictionary) -> ImageTexture:
	var key := "%s|%s|%s|%s|%s" % [lk.upper, lk.lower, lk.pattern, lk.lower_pattern, lk.pattern_color]
	if _body_tex.has(key):
		return _body_tex[key]
	var img := Image.create(TW, TH, false, Image.FORMAT_RGBA8)
	var up := G.color(lk.upper)
	var lo := G.color(lk.lower)
	var pc := G.color(lk.pattern_color)
	var y_split := int((1.0 - t_of_y(-0.18)) * TH)
	img.fill(up)
	_pattern(img, lk.pattern, pc, 0, y_split)
	img.fill_rect(Rect2i(0, y_split, TW, TH - y_split), lo)
	_pattern(img, lk.lower_pattern, lo.darkened(0.14), y_split, TH - y_split)
	img.fill_rect(Rect2i(0, y_split - 2, TW, 4), lo.darkened(0.2))
	# face: blush + smile around u = 0
	var y_mouth := (1.0 - t_of_y(0.27)) * TH
	var y_blush := (1.0 - t_of_y(0.31)) * TH
	var blush := up.lerp(Color("ff5a78"), 0.45)
	_disc(img, -23, y_blush, 7.5, 4, blush)
	_disc(img, 23, y_blush, 7.5, 4, blush)
	var ink := Color("3a1f3d")
	for k in 12:
		var a := lerpf(0.22 * PI, 0.78 * PI, k / 11.0)
		_disc(img, cos(a) * 6.5, y_mouth - 4 + sin(a) * 6.5, 1.3, 1.3, ink)
	var tex := ImageTexture.create_from_image(img)
	_body_tex[key] = tex
	return tex

static func eye_texture(style: String, lid: Color) -> ImageTexture:
	var key := style + lid.to_html()
	if _eye_tex.has(key):
		return _eye_tex[key]
	var W := 64
	var H := 32
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var cy := 16.5
	if style == "star":
		_disc(img, 0, cy, 6.5, 6.5, Color("2a1a4a"))
		_star(img, 0, cy, 5, Color("ffd23f"))
	else:
		_disc(img, 0, cy, 6, 6.5, Color("1d1430"))
		_disc(img, -2, cy - 2.5, 2, 2, Color.WHITE)
		_disc(img, 2, cy + 2, 1, 1, Color.WHITE)
	match style:
		"sleepy":
			img.fill_rect(Rect2i(0, 0, W, 13), lid)
			img.fill_rect(Rect2i(0, 12, W, 2), Color("1d1430"))
		"fierce":
			for x in range(-16, 17):
				var hh := int(clampf(5 + (x + 16) * 0.28, 0, 16))
				var xx := (x + W) % W
				img.fill_rect(Rect2i(xx, 0, 1, hh), lid)
		"happy":
			for x in range(-16, 17):
				var yy := int(23 - (1.0 - pow(x / 16.0, 2)) * 6)
				var xx := (x + W) % W
				img.fill_rect(Rect2i(xx, yy, 1, H - yy), lid)
	var tex := ImageTexture.create_from_image(img)
	_eye_tex[key] = tex
	return tex

# ---------------------------------------------------------------- construction

func _init(lk: Dictionary = {}) -> void:
	_build_shared()
	tilt = Node3D.new()
	add_child(tilt)
	squash = Node3D.new()
	squash.position.y = -0.85
	tilt.add_child(squash)
	inner = Node3D.new()
	inner.position.y = 0.85
	squash.add_child(inner)

	body_mat = StandardMaterial3D.new()
	body_mat.roughness = 0.28
	body_mat.metallic_specular = 0.7
	body_mat.rim_enabled = true
	body_mat.rim = 0.25
	body_mat.rim_tint = 0.6
	body = MeshInstance3D.new()
	body.mesh = _body_mesh
	body.material_override = body_mat
	inner.add_child(body)

	eye_mat = StandardMaterial3D.new()
	eye_mat.roughness = 0.12
	for s in [-1, 1]:
		var e := MeshInstance3D.new()
		e.mesh = _eye_mesh
		e.material_override = eye_mat
		e.position = Vector3(s * 0.158, 0.47, 0.345)
		e.rotation.y = s * 0.28
		e.scale = Vector3(1, 1.15, 0.8)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inner.add_child(e)
		eyes.append(e)

	limb_mat = StandardMaterial3D.new()
	limb_mat.roughness = 0.35
	leg_mat = StandardMaterial3D.new()
	leg_mat.roughness = 0.35
	for s in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.43, 0.05, 0)
		var am := MeshInstance3D.new()
		am.mesh = _arm_mesh
		am.material_override = limb_mat
		am.position.y = -0.17
		arm.add_child(am)
		inner.add_child(arm)
		arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.2, -0.48, 0.02)
		var lm := MeshInstance3D.new()
		lm.mesh = _leg_mesh
		lm.material_override = leg_mat
		lm.position.y = -0.2
		leg.add_child(lm)
		inner.add_child(leg)
		legs.append(leg)
	set_look(lk if not lk.is_empty() else G.DEFAULT_LOOK)

func set_look(lk: Dictionary) -> void:
	look = lk.duplicate()
	body_mat.albedo_texture = body_texture(look)
	eye_mat.albedo_texture = eye_texture(look.get("eyes", "round"), G.color(look.upper))
	limb_mat.albedo_color = G.color(look.upper)
	leg_mat.albedo_color = G.color(look.lower).darkened(0.08)
	if hat:
		hat.queue_free()
	if acc:
		acc.queue_free()
	spinner = null
	halo = null
	cape = null
	hat = _build_hat(look.hat)
	acc = _build_acc(look.accessory)
	inner.add_child(hat)
	inner.add_child(acc)

func set_shadows(on: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.cast_shadow = mode
	for a in arms + legs:
		(a.get_child(0) as MeshInstance3D).cast_shadow = mode

func _mi(mesh: Mesh, m: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = m
	o.position = pos
	return o

static func _sphere(r: float, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * (1.0 if hemi else 2.0)
	s.is_hemisphere = hemi
	s.radial_segments = 18
	s.rings = 8
	return s

static func _cyl(rt: float, rb: float, h: float, seg := 18) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

static func _torus(r: float, tube: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = 24
	t.ring_segments = 8
	return t

static func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 3
	return c

func _build_hat(id: String) -> Node3D:
	var g := Node3D.new()
	var top := 0.82
	var accent := G.color("white" if look.pattern_color == look.upper else look.pattern_color)
	match id:
		"beanie":
			var cap := _mi(_sphere(0.4, true), Mats.mat(G.color(look.lower), 0.8), Vector3(0, top - 0.16, 0))
			cap.scale = Vector3(1, 0.85, 1)
			g.add_child(cap)
			g.add_child(_mi(_torus(0.39, 0.07), Mats.mat(accent, 0.8), Vector3(0, top - 0.14, 0)))
			g.add_child(_mi(_sphere(0.12), Mats.mat(accent, 0.9), Vector3(0, top + 0.22, 0)))
		"propeller":
			var cap := _mi(_sphere(0.4, true), Mats.mat(G.COLORS.yellow), Vector3(0, top - 0.17, 0))
			cap.scale = Vector3(1, 0.7, 1)
			g.add_child(cap)
			var brim := _mi(_cyl(0.26, 0.26, 0.03), Mats.mat(G.COLORS.red), Vector3(0, top - 0.12, 0.22))
			brim.scale = Vector3(1, 1, 0.7)
			g.add_child(brim)
			g.add_child(_mi(_cyl(0.025, 0.025, 0.14, 6), Mats.mat(Color("888888")), Vector3(0, top + 0.17, 0)))
			spinner = Node3D.new()
			spinner.position = Vector3(0, top + 0.24, 0)
			var blade := BoxMesh.new()
			blade.size = Vector3(0.42, 0.02, 0.09)
			spinner.add_child(_mi(blade, Mats.mat(G.COLORS.red), Vector3(0.21, 0, 0)))
			spinner.add_child(_mi(blade, Mats.mat(G.COLORS.blue), Vector3(-0.21, 0, 0)))
			g.add_child(spinner)
		"cone":
			g.add_child(_mi(_cyl(0.0, 0.3, 0.6), Mats.mat(G.COLORS.orange, 0.5), Vector3(0, top + 0.17, 0)))
			g.add_child(_mi(_cyl(0.17, 0.215, 0.1), Mats.mat(Color.WHITE), Vector3(0, top + 0.17, 0)))
			var base := BoxMesh.new()
			base.size = Vector3(0.62, 0.05, 0.62)
			g.add_child(_mi(base, Mats.mat(G.COLORS.orange, 0.5), Vector3(0, top - 0.12, 0)))
		"party":
			var tex := Mats.stripe_tex(G.color("teal" if look.upper == "purple" else "purple"), G.COLORS.yellow, 8)
			g.add_child(_mi(_cyl(0.0, 0.22, 0.55), Mats.tex_mat(tex), Vector3(0, top + 0.15, 0)))
			g.add_child(_mi(_sphere(0.08), Mats.mat(G.COLORS.hotpink, 0.9), Vector3(0, top + 0.45, 0)))
		"cat", "bunny":
			var is_cat := id == "cat"
			for s in [-1, 1]:
				var e := _mi(_cyl(0.0, 0.14, 0.3, 4) if is_cat else _caps(0.08, 0.58), Mats.mat(G.color(look.upper)), Vector3(s * 0.19, top + (0.06 if is_cat else 0.22), 0))
				e.rotation.z = -s * 0.25
				g.add_child(e)
				var inr := _mi(_cyl(0.0, 0.08, 0.18, 4) if is_cat else _caps(0.045, 0.39), Mats.mat(G.COLORS.pink), Vector3(s * 0.19, top + (0.04 if is_cat else 0.22), 0.06 if is_cat else 0.045))
				inr.rotation = e.rotation
				g.add_child(inr)
		"tophat":
			g.add_child(_mi(_cyl(0.46, 0.46, 0.04, 24), Mats.mat(G.COLORS.black, 0.5), Vector3(0, top - 0.08, 0)))
			g.add_child(_mi(_cyl(0.27, 0.3, 0.5, 24), Mats.mat(G.COLORS.black, 0.5), Vector3(0, top + 0.17, 0)))
			g.add_child(_mi(_cyl(0.305, 0.305, 0.09, 24), Mats.mat(G.COLORS.red, 0.5), Vector3(0, top, 0)))
		"chef":
			g.add_child(_mi(_cyl(0.33, 0.33, 0.2, 20), Mats.mat(Color.WHITE, 0.85), Vector3(0, top - 0.05, 0)))
			for i in 5:
				var a := i / 5.0 * TAU
				g.add_child(_mi(_sphere(0.2), Mats.mat(Color.WHITE, 0.85), Vector3(cos(a) * 0.17, top + 0.18, sin(a) * 0.17)))
			g.add_child(_mi(_sphere(0.22), Mats.mat(Color.WHITE, 0.85), Vector3(0, top + 0.28, 0)))
		"sprout":
			g.add_child(_mi(_cyl(0.025, 0.03, 0.25, 6), Mats.mat(G.COLORS.green), Vector3(0, top + 0.08, 0)))
			for s in [-1, 1]:
				var leaf := _mi(_sphere(0.13), Mats.mat(G.COLORS.lime), Vector3(s * 0.12, top + 0.22, 0))
				leaf.scale = Vector3(1.2, 0.35, 0.7)
				leaf.rotation.z = s * 0.4
				g.add_child(leaf)
		"antenna":
			for s in [-1, 1]:
				var stalk := _mi(_cyl(0.02, 0.02, 0.34, 6), Mats.mat(Color("444444")), Vector3(s * 0.14, top + 0.1, 0))
				stalk.rotation.z = -s * 0.3
				g.add_child(stalk)
				g.add_child(_mi(_sphere(0.075), Mats.mat(G.COLORS.lime, 0.2, 0.0, Color("5a8f00"), 0.6), Vector3(s * 0.2, top + 0.26, 0)))
		"viking":
			var helm := _mi(_sphere(0.42, true), Mats.mat(Color("b8bcc8"), 0.3, 0.6), Vector3(0, top - 0.18, 0))
			helm.scale = Vector3(1, 0.8, 1)
			g.add_child(helm)
			g.add_child(_mi(_torus(0.41, 0.045), Mats.mat(G.COLORS.brown, 0.6), Vector3(0, top - 0.16, 0)))
			for s in [-1, 1]:
				var horn := _mi(_cyl(0.0, 0.08, 0.36, 10), Mats.mat(Color("fff4dc"), 0.5), Vector3(s * 0.42, top + 0.04, 0))
				horn.rotation.z = -s * 1.0
				g.add_child(horn)
		"halo":
			halo = _mi(_torus(0.28, 0.045), Mats.mat(G.COLORS.gold, 0.2, 0.0, Color("ffb300"), 0.7), Vector3(0, top + 0.3, 0))
			g.add_child(halo)
		"crown":
			var gold := Mats.mat(G.COLORS.gold, 0.2, 0.7)
			var band := _cyl(0.3, 0.3, 0.18, 20)
			g.add_child(_mi(band, gold, Vector3(0, top + 0.02, 0)))
			for i in 6:
				var a := i / 6.0 * TAU
				g.add_child(_mi(_cyl(0.0, 0.07, 0.17, 8), gold, Vector3(cos(a) * 0.29, top + 0.19, sin(a) * 0.29)))
				g.add_child(_mi(_sphere(0.04), Mats.mat(G.COLORS.red if i % 2 else G.COLORS.sky, 0.2), Vector3(cos(a) * 0.31, top + 0.02, sin(a) * 0.31)))
	return g

func _build_acc(id: String) -> Node3D:
	var g := Node3D.new()
	var accent := G.color(look.pattern_color)
	match id:
		"scarf":
			var r := surface_radius(0.12)
			g.add_child(_mi(_torus(r, 0.09), Mats.mat(G.COLORS.red, 0.85), Vector3(0, 0.12, 0)))
			var tail := BoxMesh.new()
			tail.size = Vector3(0.16, 0.42, 0.07)
			var tm := _mi(tail, Mats.mat(G.COLORS.red, 0.85), Vector3(0.18, -0.08, r + 0.02))
			tm.rotation.z = 0.15
			g.add_child(tm)
		"bowtie":
			var r := surface_radius(0.1)
			for s in [-1, 1]:
				var w := _mi(_cyl(0.0, 0.11, 0.18, 4), Mats.mat(accent), Vector3(s * 0.09, 0.1, r + 0.02))
				w.rotation.z = s * PI / 2
				g.add_child(w)
			g.add_child(_mi(_sphere(0.05), Mats.mat(accent), Vector3(0, 0.1, r + 0.04)))
		"glasses", "shades":
			var frame := Mats.mat(Color("111111") if id == "shades" else Color("3a2a20"), 0.3)
			for s in [-1, 1]:
				var rim := _mi(_torus(0.15, 0.025), frame, Vector3(s * 0.16, 0.47, 0.5))
				rim.rotation.x = PI / 2
				g.add_child(rim)
				if id == "shades":
					var lens := _mi(_cyl(0.15, 0.15, 0.01, 20), Mats.mat(Color("14141e"), 0.1, 0.4), Vector3(s * 0.16, 0.47, 0.505))
					lens.rotation.x = PI / 2
					g.add_child(lens)
			var bridge := BoxMesh.new()
			bridge.size = Vector3(0.06, 0.025, 0.025)
			g.add_child(_mi(bridge, frame, Vector3(0, 0.49, 0.5)))
		"mustache":
			for s in [-1, 1]:
				var h := _mi(_caps(0.045, 0.23), Mats.mat(Color("3a2418"), 0.8), Vector3(s * 0.09, 0.3, surface_radius(0.3) + 0.01))
				h.rotation.z = s * PI / 2 + s * 0.35
				g.add_child(h)
		"backpack":
			var r := surface_radius(0.05)
			g.add_child(_mi(Mats.rbox(Vector3(0.5, 0.55, 0.22), 0.08), Mats.mat(G.COLORS.orange, 0.6), Vector3(0, 0.02, -r - 0.05)))
			g.add_child(_mi(Mats.rbox(Vector3(0.4, 0.2, 0.08), 0.03), Mats.mat(G.COLORS.yellow, 0.6), Vector3(0, -0.1, -r - 0.18)))
		"headphones":
			var band := _mi(_torus(0.42, 0.04), Mats.mat(Color("222222"), 0.3), Vector3(0, 0.55, 0))
			band.rotation.z = PI / 2
			band.rotation.y = PI / 2
			g.add_child(band)
			for s in [-1, 1]:
				var cup := _mi(_cyl(0.13, 0.13, 0.1, 16), Mats.mat(G.COLORS.hotpink, 0.35), Vector3(s * 0.43, 0.52, 0))
				cup.rotation.z = PI / 2
				g.add_child(cup)
		"cape":
			cape = Node3D.new()
			cape.position = Vector3(0, 0.25, -surface_radius(0.25) + 0.02)
			var c := _mi(Mats.rbox(Vector3(0.72, 0.95, 0.05), 0.024), Mats.mat(G.COLORS.red, 0.7), Vector3(0, -0.47, -0.05))
			cape.add_child(c)
			var clasp := _mi(_sphere(0.06), Mats.mat(G.COLORS.gold, 0.2, 0.7), Vector3(0, -0.02, 0.02))
			cape.add_child(clasp)
			g.add_child(cape)
		"medal":
			var r := surface_radius(0.0)
			var ribbon := _mi(_torus(surface_radius(0.15), 0.025), Mats.mat(G.COLORS.blue), Vector3(0, 0.16, 0.02))
			ribbon.rotation.x = -0.25
			g.add_child(ribbon)
			var disc := _mi(_cyl(0.11, 0.11, 0.03, 18), Mats.mat(G.COLORS.gold, 0.2, 0.7), Vector3(0, -0.04, r + 0.02))
			disc.rotation.x = PI / 2
			g.add_child(disc)
	return g

func kick(amount: float) -> void:
	sq_v += amount

## st: speed, grounded, state, grabbing, celebrate, sad
func animate(dt: float, st: Dictionary) -> void:
	t += dt
	var grounded: bool = st.get("grounded", true)
	var state: String = st.get("state", "normal")
	var speed: float = st.get("speed", 0.0)
	var run_target := minf(1.0, speed / 7.0) if grounded else 0.0
	run += (run_target - run) * minf(1.0, dt * 10.0)
	phase += dt * (7.0 + 8.0 * run)

	var acc_s := (1.0 - sq) * 220.0 - sq_v * 13.0
	sq_v += acc_s * dt
	sq += sq_v * dt
	var s := clampf(sq, 0.6, 1.45)
	squash.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))

	var aL := arms[0]
	var aR := arms[1]
	var lL := legs[0]
	var lR := legs[1]
	var sp := sin(phase)
	var lean := 0.0
	var bob := 0.0
	var dive_target := 1.0 if state == "dive" else 0.0
	dive_amt += (dive_target - dive_amt) * minf(1.0, dt * (14.0 if dive_target > 0 else 6.0))

	if state == "tumble":
		var f := sin(t * 22.0)
		aL.rotation = Vector3(f * 0.8, 0, -2.2 + f * 0.4)
		aR.rotation = Vector3(-f * 0.8, 0, 2.2 - f * 0.4)
		lL.rotation = Vector3(0.6 + f * 0.6, 0, -0.3)
		lR.rotation = Vector3(-0.6 - f * 0.6, 0, 0.3)
	elif dive_amt > 0.3:
		aL.rotation = Vector3(-2.9, 0, -0.25)
		aR.rotation = Vector3(-2.9, 0, 0.25)
		lL.rotation = Vector3(0.3, 0, -0.15)
		lR.rotation = Vector3(0.3, 0, 0.15)
	elif st.get("celebrate", false):
		var w := sin(t * 12.0)
		aL.rotation = Vector3(0, 0, -2.6 + w * 0.35)
		aR.rotation = Vector3(0, 0, 2.6 - w * 0.35)
		lL.rotation = Vector3(sin(t * 9.0) * 0.4, 0, 0)
		lR.rotation = Vector3(-sin(t * 9.0) * 0.4, 0, 0)
		bob = absf(sin(t * 6.0)) * 0.35
	elif st.get("sad", false):
		aL.rotation = Vector3(0.2, 0, -0.1)
		aR.rotation = Vector3(0.2, 0, 0.1)
		lL.rotation = Vector3.ZERO
		lR.rotation = Vector3.ZERO
		lean = 0.25
	elif not grounded:
		var f := sin(t * 18.0)
		aL.rotation = Vector3(-0.3 + f * 0.25, 0, -1.9 - f * 0.3)
		aR.rotation = Vector3(-0.3 - f * 0.25, 0, 1.9 + f * 0.3)
		lL.rotation = Vector3(-0.7 + f * 0.3, 0, 0)
		lR.rotation = Vector3(0.4 - f * 0.3, 0, 0)
		lean = 0.1
	else:
		var swing := 0.95 * run
		lL.rotation = Vector3(sp * swing, 0, 0)
		lR.rotation = Vector3(-sp * swing, 0, 0)
		var idle := (1.0 - run) * sin(t * 2.2) * 0.06
		if st.get("grabbing", false):
			aL.rotation = Vector3(-1.45, 0, -0.12)
			aR.rotation = Vector3(-1.45, 0, 0.12)
		else:
			aL.rotation = Vector3(-sp * 0.85 * run, 0, -0.22 - 0.2 * run - idle)
			aR.rotation = Vector3(sp * 0.85 * run, 0, 0.22 + 0.2 * run + idle)
		bob = absf(sin(phase)) * 0.07 * run + (1.0 - run) * sin(t * 2.2) * 0.012
		lean = 0.17 * run

	# Positive x rotation tips the top of the body forward (+Z is the facing direction).
	tilt.rotation.x = lean * (1.0 - dive_amt) + dive_amt * 1.45
	tilt.position.y = -dive_amt * 0.42
	tilt.rotation.z = 0.0 if state == "tumble" else sin(phase * 0.5) * 0.05 * run
	inner.position.y = 0.85 + bob

	blink_t -= dt
	var eye_y := 1.15
	if state == "tumble":
		eye_y = 0.25
	elif blink_t < 0.0:
		eye_y = 0.15
		if blink_t < -0.11:
			blink_t = 1.5 + randf() * 3.5
	for e in eyes:
		e.scale.y += (eye_y - e.scale.y) * minf(1.0, dt * 30.0)

	if spinner:
		spinner.rotation.y += dt * (6.0 + speed * 3.0 + (0.0 if grounded else 20.0))
	if halo:
		halo.position.y = 1.12 + sin(t * 3.0) * 0.04
	if cape:
		cape.rotation.x = -(0.15 + run * 0.55 + (0.0 if grounded else 0.5) + sin(t * 9.0) * 0.05 * run)
