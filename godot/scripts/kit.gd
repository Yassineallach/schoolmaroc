class_name Kit
extends RefCounted
## Builders for course geometry, physics and AI hazard data.
##
## Colours tell what a piece does:
##   hot colours with white stripes (red, orange, hot pink) = it knocks you over
##   mint with a glowing ring = it throws you up; blue with arrows = it carries you
##   soft pinks and creams = safe floor; yellow = frames, handles and goals

const L_WORLD := 1
const L_CHAR := 2
const L_OBST := 4

var root: Node3D
var statics: StaticBody3D
## Arches, posts and frames: solid, but nobody is meant to stand on them.
var frames: StaticBody3D
var movers: Array[Mover] = []
## Frames that can stand between camera and racer; the camera hides the one it is about to touch.
var overhead: Array = []
var bulb_rows: Array = []
var balloons: Array[Node3D] = []         # they step aside for the camera
var hazards: Array = []
var updaters: Array[Callable] = []
var dynamics: Array = []
## Boxes of moving air: { "center", "half", "push" (m/s), "power" (0..1, updated every step) }.
var winds: Array = []
## Every floor and wall { "xf", "size", "color", "round", "wall" } and every loose lamp [place, way it faces, size, phase, colour]:
## scripts/trim.gd puts the edging of the world on them.
var decks: Array = []
var lamps: Array = []
static var title_font: Font
## How excited the spectators are (0..1); goes up when somebody qualifies and calms down again.
static var cheer := 0.0

func _init(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Course"
	parent.add_child(root)
	statics = StaticBody3D.new()
	statics.collision_layer = L_WORLD
	statics.collision_mask = 0
	root.add_child(statics)
	frames = StaticBody3D.new()
	frames.collision_layer = L_WORLD
	frames.collision_mask = 0
	frames.set_meta("no_climb", true)
	root.add_child(frames)
	if not title_font:
		title_font = load("res://assets/fonts/Fredoka-Bold.woff2")

func _add_shape(body: CollisionObject3D, shape: Shape3D, xf: Transform3D) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	body.add_child(cs)
	return cs

func _box(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b

func _mesh(mesh: Mesh, m: Material, xf := Transform3D.IDENTITY, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = xf
	(parent if parent else root).add_child(mi)
	return mi

## Things the player wears or carries do not count as hiding them.
func worn(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		mi.material_override = MascotModel.marked(mi.material_override)

## Body for a special surface (bounce, conveyor...) so ground probes can read its info.
func _surface_body(surface: Dictionary) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = L_WORLD
	b.collision_mask = 0
	b.set_meta("surface", surface)
	root.add_child(b)
	return b

## Solid shapes that fit a toy exactly: every part of a toy_mesh() list becomes a ball or the hull of what is drawn.
## Painted marks and small buttons are left out. The result can go into mover() or solid().
func fit(parts: Array, xf := Transform3D.IDENTITY, smallest := 0.5) -> Array:
	var out := []
	for part in parts:
		var mesh: Mesh = part[0]
		var at: Transform3D = xf * part[1]
		var size: Vector3 = mesh.get_aabb().size * at.basis.get_scale()
		if size[size.max_axis_index()] < smallest or size[size.min_axis_index()] < 0.1:
			continue
		if mesh is SphereMesh and absf(size.x - size.y) < 0.01 and absf(size.x - size.z) < 0.01:
			var ball := SphereShape3D.new()
			ball.radius = size.x / 2.0
			out.append({"shape": ball, "xf": Transform3D(Basis(), at.origin)})
			continue
		var from: Mesh = Mats.ball(mesh.radius, 20) if mesh is SphereMesh and not mesh.is_hemisphere else mesh
		var seen := {}
		for v: Vector3 in from.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			seen[(at.basis * v).snappedf(0.002)] = true
		var hull := ConvexPolygonShape3D.new()
		hull.points = PackedVector3Array(seen.keys())
		out.append({"shape": hull, "xf": Transform3D(Basis(), at.origin)})
	return out

## Makes a standing toy solid. A springy one throws off whoever lands on top, so nobody sits out a round up there.
func solid(parts: Array, xf := Transform3D.IDENTITY, springy := false, smallest := 0.5) -> void:
	var body: CollisionObject3D = _surface_body({"bounce": 9.5, "push": Vector2.ZERO, "off": xf * _middle(parts), "climb": false}) if springy else statics
	for f in fit(parts, xf, smallest):
		_add_shape(body, f.shape, f.xf)

static func _middle(parts: Array) -> Vector3:
	var box: AABB = parts[0][1] * parts[0][0].get_aabb()
	for part in parts:
		box = box.merge(part[1] * part[0].get_aabb())
	return box.get_center()

## Things a racer may pass through on purpose: flags, weeds, prizes. The check in tests/solid_test.gd skips them.
func soft(n: Node) -> Node:
	n.set_meta("soft", true)
	return n

## An unseen fence next to the course, only where falling off is not part of the game.
func fence(p: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = L_WORLD
	b.collision_mask = 0
	b.set_meta("fence", true)
	b.set_meta("no_climb", true)
	root.add_child(b)
	_add_shape(b, _box(s), Transform3D(Basis(), p))

## Solid things the camera need not avoid: fences nobody sees, frames that clear_view hides, and obstacles that swing past
## (not those that can keep a racer company: they carry the mark "stays").
func unseen() -> Array[RID]:
	var out: Array[RID] = [frames.get_rid()]
	for n in root.find_children("*", "StaticBody3D", true, false):
		if n.has_meta("fence") or n is Mover and n.hit_power > 0.0 and not n.has_meta("stays"):
			out.append(n.get_rid())
	return out

## Frames and arches that would stand right in front of the camera drop out of the picture; their shadow stays.
func clear_view(eye: Vector3, racer: Vector3) -> void:
	if not root.is_inside_tree():
		return
	for m: MeshInstance3D in overhead:
		# a bow is judged link by link: the box around all of it would be mostly air
		var links: Array = m.get_meta("links", [m.get_aabb()])
		var near := 1.7 if m.has_meta("links") else 3.2
		var hidden := m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var more := 0.4 if hidden else 0.0
		var blocks := false
		for link: AABB in links:
			var box := m.global_transform * link
			blocks = blocks or box.grow(near + more).has_point(eye) or box.grow(0.35 + more).intersects_segment(eye, racer) != null
		if blocks != hidden:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if blocks else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for m: MeshInstance3D in bulb_rows:
		m.visible = not (m.global_transform * m.get_aabb()).grow(2.0).has_point(eye)
	for g: Node3D in balloons:
		g.visible = g.global_position.distance_squared_to(eye) > 49.0

func _post(p: Vector3, r: float, h: float) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	_add_shape(frames, c, Transform3D(Basis(), p))

# ---------------------------------------------------------------- static pieces

func plat(p: Vector3, s: Vector3, color := Mats.FLOOR_A, color2 := Mats.FLOOR_B, skirt := Mats.EDGE, tex := "pad", rot := Vector3.ZERO, r := 0.35, tex_scale := 4.0, surface := {}) -> void:
	var xf := Transform3D(Basis.from_euler(rot), p)
	var g := Node3D.new()
	g.transform = xf
	root.add_child(g)
	var top_mat: StandardMaterial3D
	match tex:
		"pad": top_mat = Mats.relief("studs" if minf(s.x, s.z) < 9.0 else "grip", Mats.ground(color2))
		"stripe": top_mat = Mats.tex_mat(Mats.stripe_tex(Mats.rich(color).lightened(0.25), Mats.rich(color2), 4)) if Mats.world == "lagoon" else Mats.relief("slope", Mats.ground(color2))
		"diag": top_mat = Mats.tex_mat(Mats.stripe_tex(color, color2, 6, true))
		"check": top_mat = Mats.tex_mat(Mats.checker_tex(color, color2, 2))
		"grip", "studs", "quilt", "waves": top_mat = Mats.relief(tex, Mats.ground(color2))
		_: top_mat = Mats.mat(color, 0.5)
	var top_h := minf(0.5, s.y)
	var top := MeshInstance3D.new()
	top.mesh = Mats.rbox(Vector3(s.x, top_h, s.z), r, tex_scale)
	top.material_override = top_mat
	top.position.y = s.y / 2 - top_h / 2
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(top)
	if s.y > top_h + 0.05:
		var sk := MeshInstance3D.new()
		sk.mesh = Mats.rbox(Vector3(s.x - 0.2, s.y - top_h + 0.1, s.z - 0.2), r)
		sk.material_override = Mats.side(skirt)
		sk.position.y = -top_h / 2
		sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(sk)
	var body: CollisionObject3D = statics if surface.is_empty() else _surface_body(surface)
	_add_shape(body, _box(s), xf)
	deck(xf, s, skirt)

## Remembers a floor or wall for the edging.
func deck(xf: Transform3D, size: Vector3, color: Color, is_round := false, is_wall := false) -> void:
	decks.append({"xf": xf, "back": xf.affine_inverse(), "size": size, "color": color, "round": is_round, "wall": is_wall})

func cyl_plat(p: Vector3, radius: float, h := 1.0, color := Mats.FLOOR_A, color2 := Color.WHITE, skirt := Mats.EDGE, segments := 40) -> void:
	var top := CylinderMesh.new()
	top.top_radius = radius
	top.bottom_radius = radius
	top.height = 0.4
	top.radial_segments = segments
	_mesh(top, Mats.tex_mat(Mats.stripe_tex(color, color2, 8, true)), Transform3D(Basis(), p + Vector3(0, h / 2 - 0.2, 0)))
	var sk := CylinderMesh.new()
	sk.top_radius = radius - 0.06
	sk.bottom_radius = radius - 0.2
	sk.height = h - 0.3
	sk.radial_segments = segments
	var sm := Mats.side(skirt)
	_mesh(sk, sm, Transform3D(Basis(), p + Vector3(0, -0.15, 0)))
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = h
	_add_shape(statics, c, Transform3D(Basis(), p))
	deck(Transform3D(Basis(), p), Vector3(radius * 2, h, radius * 2), skirt, true)

func wall(p: Vector3, s: Vector3, color := Mats.BLUE, visible := true, r := 0.25) -> void:
	if visible:
		_mesh(Mats.rbox(s, r), Mats.relief("rolls", color if Mats.world != "alps" else Mats.WOOD.lerp(color, 0.45), 0.4, true), Transform3D(Basis(), p))
		deck(Transform3D(Basis(), p), s, color, false, true)
	_add_shape(statics, _box(s), Transform3D(Basis(), p))

# ---------------------------------------------------------------- movers & hazards

## colliders: [{ "shape": Shape3D, "xf": Transform3D, "hit": bool }]
func mover(visual: Node3D, colliders: Array, motion: Callable, hit := {}, surface := {}) -> Mover:
	var m := Mover.new()
	m.setup(motion)
	root.add_child(m)
	m.add_child(visual)
	for c in colliders:
		_add_shape(m, c.shape, c.get("xf", Transform3D.IDENTITY))
	if not hit.is_empty():
		m.hit_power = hit.power
		m.hit_up = hit.get("up", 0.5)
	m.surface = surface
	if not surface.is_empty():
		m.set_meta("surface", surface)
	movers.append(m)
	return m

## Boxes are in the obstacle's local frame: [{ "c": Vector3, "h": Vector3 }]
func add_hazard(motion: Callable, boxes: Array, center: Vector3, radius := 15.0, jumpable := false, no_jump := false) -> Dictionary:
	var hz := {"motion": motion, "boxes": boxes, "center": center, "radius": radius, "jumpable": jumpable, "no_jump": no_jump}
	hazards.append(hz)
	return hz

static func occupies(hz: Dictionary, p: Vector3, t: float, margin := 0.5) -> bool:
	var xf: Transform3D = hz.motion.call(t)
	var l := xf.affine_inverse() * p
	for b in hz.boxes:
		var c: Vector3 = b.c
		var h: Vector3 = b.h
		if absf(l.x - c.x) < h.x + margin and absf(l.y - c.y) < h.y + 0.85 and absf(l.z - c.z) < h.z + margin:
			return true
	return false

func update(t: float, dt: float) -> void:
	cheer = maxf(0.0, cheer - dt * 0.45)
	for m in movers:
		m.advance(t + dt, dt)
	for u in updaters:
		u.call(t, dt)

# ---------------------------------------------------------------- obstacles

## Bar(s) spinning around a vertical pole. angle_fn(t) gives the rotation angle.
func sweeper(center: Vector3, length := 10.0, height := 0.6, angle_fn: Callable = Callable(), speed := 1.5, phase := 0.0, arms := 2, bar_r := 0.38, color := Mats.RED, power := 11.0, jumpable := true, no_jump := false, pole := true, pole_h := 2.4) -> Mover:
	var g := Node3D.new()
	var cols := []
	var boxes := []
	for i in arms:
		var a := float(i) / arms * PI
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, PI / 2)
		var bxf := Transform3D(turn, Vector3(0, height, 0))
		_mesh(_bar(length, bar_r, color), Mats.puff(), bxf, g)
		var cs := CapsuleShape3D.new()
		cs.radius = bar_r
		cs.height = length * 2
		cols.append({"shape": cs, "xf": bxf})
		boxes.append({"c": Vector3(0, height, 0), "h": Vector3(length + bar_r, bar_r, bar_r) if i == 0 else Vector3(bar_r, bar_r, length + bar_r)})
	var angle := angle_fn if angle_fn.is_valid() else func(t: float) -> float: return speed * t + phase
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, angle.call(t)), center)
	var m := mover(g, cols, motion, {"power": power, "up": 0.55})
	add_hazard(motion, boxes, center, length + 2, jumpable, no_jump)
	if pole:
		toy("spin_post", center, color, root, World.pulled("props", "spin_post", Vector3(0, pole_h - 2.38, 0), Vector3(0, 0.3, 0), Vector3(0, 2.1, 0)))
		toy("spin_knob", center + Vector3(0, pole_h, 0), color)
		var ring := toy("spin_ring", Vector3(0, height, 0), color, g)
		ring.scale.y = (bar_r + 0.10) / 0.36
		var c := CylinderShape3D.new()
		c.radius = 0.85
		c.height = pole_h
		_add_shape(statics, c, Transform3D(Basis(), center + Vector3(0, pole_h / 2, 0)))
		var knob := SphereShape3D.new()
		knob.radius = 0.75
		_add_shape(statics, knob, Transform3D(Basis(), center + Vector3(0, pole_h, 0)))
		var still := func(_t: float) -> Transform3D: return Transform3D(Basis(), center)
		add_hazard(still, [{"c": Vector3(0, pole_h / 2, 0), "h": Vector3(0.9, pole_h / 2, 0.9)}], center, 3.0).static = true
	return m

## A padded arm along y, `length` to both sides: blown-up links in two colours and a gold cushion at each end.
static func _bar(length: float, r: float, color: Color) -> ArrayMesh:
	var h := Trim.Heap.new()
	var straight := length - r
	var n := maxi(4, roundi(straight * 2.0 / (r * 3.4)))
	n += 1 - n % 2                                          # an odd number, so both ends look the same
	for i in n:
		var col := color if i % 2 == 0 else Color("fffaf2")
		Trim.puff(h, func(u: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, -straight + straight * 2.0 * (i + u) / n, 0)), r * 0.86, r, col, col)
	for s in [-1.0, 1.0]:
		var last := []
		for k in 5:
			var q := PI / 2.0 * k / 4.0
			var row := []
			for j in 13:
				var a := TAU * j / 12.0
				var out := Vector3(cos(a) * cos(q), s * sin(q), sin(a) * cos(q))
				var dim := 0.82 if k == 0 else 1.0
				row.append(h.put(Vector3(0, s * straight, 0) + out * r, out, Color(Mats.YELLOW.r * dim, Mats.YELLOW.g * dim, Mats.YELLOW.b * dim)))
			if last.size():
				for j in 12:
					for t in ([[last[j], row[j], row[j + 1]], [last[j], row[j + 1], last[j + 1]]] if s > 0.0 else [[last[j], row[j + 1], row[j]], [last[j], last[j + 1], row[j + 1]]]):
						h.tri(t[0], t[1], t[2])
			last = row
	return h.mesh()

## A cloth that waves, seen from both sides; the picture fills it. x runs from the mast outwards.
static func flag_mesh(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for side in [1.0, -1.0]:
		for i in n + 1:
			var u := float(i) / n
			var z := sin(u * 6.2) * 0.13 * sqrt(u)
			var lean := cos(u * 6.2) * 0.8 * sqrt(u)
			for v in 2:
				st.set_normal(Vector3(-lean * side, 0, side).normalized())
				st.set_uv(Vector2(u if side > 0.0 else 1.0 - u, v))
				st.add_vertex(Vector3((u - 0.5) * w, (0.5 - v) * h * (1.0 - 0.06 * u), z + side * 0.025))
	for side in 2:
		for i in n:
			var a := side * (n + 1) * 2 + i * 2
			for k in ([a, a + 2, a + 1, a + 1, a + 2, a + 3] if side == 0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2]):
				st.add_index(k)
	return st.commit()

## An obstacle from the Blender workshop.
func toy(what: String, p := Vector3.ZERO, tint := Color.WHITE, to: Node3D = null, mesh: Mesh = null) -> MeshInstance3D:
	var mi := World.prop("props", what, tint, mesh)
	mi.position = p
	(to if to else root).add_child(mi)
	return mi

## Ball swinging across the course on a rod. axis "z": swings in the x-y plane.
func pendulum(pivot: Vector3, length := 10.0, ball_r := 1.6, amp := 0.9, speed := 1.6, phase := 0.0, axis := "z", color := Mats.PURPLE, power := 14.0) -> Mover:
	var g := Node3D.new()
	var links := Trim.Heap.new()
	var many := maxi(3, roundi((length - ball_r) / 0.62))
	for i in many:
		var col := Color("fff6e6") if i % 2 else color
		Trim.puff(links, func(u: float) -> Transform3D: return Transform3D(Basis(), Vector3(0, -(length - ball_r) * (i + u) / many, 0)), 0.095, 0.15, col, col)
	_mesh(links.mesh(), Mats.puff(), Transform3D.IDENTITY, g)
	toy("beach_ball", Vector3(0, -length, 0), color, g).scale = Vector3.ONE * ball_r
	toy("ball_cap", Vector3(0, -length + ball_r, 0), Color.WHITE, g)
	var joint := toy("joint", Vector3.ZERO, Color.WHITE, g)
	joint.set_meta("soft", true)
	if axis != "z":
		joint.rotation.y = PI / 2
	var ax := Vector3(0, 0, 1) if axis == "z" else Vector3(1, 0, 0)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(ax, sin(t * speed + phase) * amp), pivot)
	var bs := SphereShape3D.new()
	bs.radius = ball_r
	var rs := CylinderShape3D.new()
	rs.radius = 0.12
	rs.height = length
	var m := mover(g, [{"shape": bs, "xf": Transform3D(Basis(), Vector3(0, -length, 0))}, {"shape": rs, "xf": Transform3D(Basis(), Vector3(0, -length / 2, 0))}], motion, {"power": power, "up": 0.5})
	add_hazard(motion, [{"c": Vector3(0, -length, 0), "h": Vector3(ball_r, ball_r, ball_r)}], pivot, length + 4)
	var span := length * sin(amp) + ball_r + 1.2
	var across := Vector3.RIGHT if axis == "z" else Vector3.BACK
	for s in [-1, 1]:
		var lp := pivot + (Vector3(s * span, 0, 0) if axis == "z" else Vector3(0, 0, s * span))
		lp.y = pivot.y / 2 - 2
		_strut(Vector3(lp.x, -4, lp.z), Vector3(lp.x, pivot.y - 0.35, lp.z), 0.45)
		_post(lp, 0.45, pivot.y + 4)
	_strut(pivot - across * (span + 0.6), pivot + across * (span + 0.6), 0.48)
	root.get_child(-1).set_meta("soft", true)                 # far above everybody's head
	return m

## A bar of the frames: blown-up links between two points, with a pale one now and then and a yellow cap at both ends.
func _strut(from: Vector3, to: Vector3, r: float) -> void:
	var up := (to - from).normalized()
	var side := (Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).cross(up).normalized()
	var turn := Basis(side, up, side.cross(up))
	var long := from.distance_to(to)
	var n := maxi(2, roundi(long / (r * 4.2)))
	var tone: Color = {"fair": Color("8a5cf6"), "alps": Color("4f9dff")}.get(Mats.world, Color("3fa4ff"))
	var h := Trim.Heap.new()
	for i in n:
		var col := Color("fff6e6") if i % 3 == 1 else tone
		Trim.puff(h, func(u: float) -> Transform3D: return Transform3D(turn, from + up * (0.12 + (long - 0.24) * (i + u) / n)), r * 0.84, r, col, col)
	for k in 2:
		var at := from + up * (0.0 if k == 0 else long - 0.3)
		Trim.puff(h, func(u: float) -> Transform3D: return Transform3D(turn, at + up * 0.3 * u), r * 0.9, r * 1.12, Mats.YELLOW, Mats.YELLOW)
	overhead.append(_mesh(h.mesh(), Mats.puff()))

## Hammer spinning windmill-style around a horizontal axis.
func hammer(pivot: Vector3, arm := 5.0, speed := 2.0, phase := 0.0, axis := "z", color := Mats.ORANGE, power := 15.0, legs := Vector2(-2.7, 2.7)) -> Mover:
	var g := Node3D.new()
	toy("handle", Vector3.ZERO, color, g, World.pulled("props", "handle", Vector3(0, arm - 5.0, 0), Vector3(0, 1.7, 0), Vector3(0, 3.2, 0)))
	var hb := Basis(Vector3.RIGHT, PI / 2) if axis == "z" else Basis(Vector3.FORWARD, PI / 2)
	var head := World.prop("common", "mallet", color)
	head.transform = Transform3D(Basis() if axis == "z" else Basis(Vector3.UP, PI / 2), Vector3(0, -arm, 0))
	g.add_child(head)
	var hub := toy("joint", Vector3.ZERO, Color.WHITE, g)
	if axis != "z":
		hub.rotation.y = PI / 2
	var ax := Vector3(0, 0, 1) if axis == "z" else Vector3(1, 0, 0)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(ax, t * speed + phase), pivot)
	var cs := CylinderShape3D.new()
	cs.radius = 0.95
	cs.height = 2.6
	var rs := CylinderShape3D.new()
	rs.radius = 0.22
	rs.height = arm
	var m := mover(g, [{"shape": cs, "xf": Transform3D(hb, Vector3(0, -arm, 0))}, {"shape": rs, "xf": Transform3D(Basis(), Vector3(0, -arm / 2, 0))}], motion, {"power": power, "up": 0.6})
	var hl := Vector3(1.6, 1.1, 1.25) if axis == "z" else Vector3(1.25, 1.1, 1.6)
	add_hazard(motion, [{"c": Vector3(0, -arm, 0), "h": hl}], pivot, arm + 5)
	# the frame stands beside the path, so nothing hides the racer
	var back := Vector3(0, 0, -1.6) if axis == "z" else Vector3(-1.6, 0, 0)
	var across := Vector3.RIGHT if axis == "z" else Vector3.BACK
	for x in [legs.x, legs.y]:
		var pp: Vector3 = pivot + back + across * x
		pp.y = pivot.y / 2 - 1.5
		_strut(Vector3(pp.x, -3, pp.z), Vector3(pp.x, pivot.y - 0.3, pp.z), 0.4)
		_post(pp, 0.4, pivot.y + 3)
	_strut(pivot + back + across * (legs.x - 0.5), pivot + back + across * (legs.y + 0.5), 0.42)
	var axle := CylinderMesh.new()
	axle.top_radius = 0.2
	axle.bottom_radius = 0.2
	axle.height = 1.6
	_mesh(axle, Mats.mat(Mats.YELLOW), Transform3D(hb, pivot + back / 2))
	return m

func bounce_pad(p: Vector3, s := Vector2(4, 4), power := 17.0, push := Vector2.ZERO, color := Mats.MINT) -> void:
	var g := Node3D.new()
	g.position = p
	root.add_child(g)
	var small := minf(s.x, s.y)
	var k := small / 4.0
	var more := Vector3(s.x - small, 0, s.y - small) / 2.0 / k
	toy("pad_frame", Vector3.ZERO, color, g, World.pulled("props", "pad_frame", more, Vector3.ZERO, Vector3(0.9, 1, 0.9))).scale = Vector3(k, 1, k)
	var pad := toy("pad_cloth", Vector3.ZERO, color, g, World.pulled("props", "pad_cloth", more, Vector3(1.15, 0, 1.15), Vector3(1.4, 1, 1.4)))
	pad.scale = Vector3(k, 1, k)
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = small * 0.24 - 0.05
	ring_m.outer_radius = small * 0.24 + 0.05
	var ring := _mesh(ring_m, Mats.mat(Color.WHITE, 0.4, 0.0, Color.WHITE, 0.6), Transform3D(Basis(), Vector3(0, 0.27, 0)), g)
	soft(ring)
	updaters.append(func(t: float, _dt: float) -> void:
		pad.scale.y = 1 + sin(t * 8) * 0.06
		ring.scale = Vector3.ONE * (1 + fmod(t * 0.8, 1.0) * 0.42))
	var b := _surface_body({"bounce": power, "push": push})
	# round where the cushions are round: at the corners, and along the upper and lower edge
	var hull := ConvexPolygonShape3D.new()
	var edge := PackedVector3Array()
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			for lip in [[-0.3, 0.2], [-0.12, 0.0], [0.12, 0.0], [0.3, 0.2]]:
				var off: float = lip[1] * k
				edge.append(Vector3(x * (s.x / 2.0 - off), lip[0], z * (s.y / 2.0 - 0.41 * k)))
				edge.append(Vector3(x * (s.x / 2.0 - 0.41 * k), lip[0], z * (s.y / 2.0 - off)))
	hull.points = edge
	_add_shape(b, hull, Transform3D(Basis(), p))

func conveyor(p: Vector3, s: Vector3, dir := Vector2(0, 1), speed := 4.0, color := Mats.BLUE) -> void:
	# the chevrons in the picture point to -z: turn the belt picture round, and the belt the way it runs
	var m: StandardMaterial3D = Mats.relief("belt", color, 0.6).duplicate()
	m.uv1_scale = Vector3(1, -1, 1)
	var long := Vector3(s.z, s.y, s.x) if absf(dir.x) > absf(dir.y) else s
	_mesh(Mats.rbox(long, 0.25, 4.0), m, Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), p))
	updaters.append(func(_t: float, dt: float) -> void: m.uv1_offset.y = fposmod(m.uv1_offset.y + dir.length() * speed / 4.0 * dt, 1.0))
	var b := _surface_body({"conveyor": Vector3(dir.x * speed, 0, dir.y * speed)})
	_add_shape(b, _box(s), Transform3D(Basis(), p))

## A row of doors across the course. Real ones give way when somebody runs into them, the others do not budge.
## Returns { "z", "doors": [{ "x", "real", "open", "tried", "body", "leaf", "t" }], "half" }.
func door_row(z: float, y: float, count: int, door_w: float, real: int, color := Mats.PURPLE) -> Dictionary:
	var h := 3.2
	var total := count * door_w
	var g := Node3D.new()
	g.position = Vector3(0, y, z)
	root.add_child(g)
	var row := {"z": z, "doors": [], "half": door_w / 2, "node": g}
	var is_real := []
	for i in count:
		is_real.append(i < real)
	is_real.shuffle()
	for i in count + 1:
		var post := Vector3(0.5, h, 0.8)
		wall(Vector3(-total / 2 + i * door_w, y + h / 2, z), post, Mats.YELLOW, false)
		toy("door_post", Vector3(-total / 2 + i * door_w, 0, 0), color, g)
	var beam := Vector3(total + 0.5, 0.5, 0.9)
	wall(Vector3(0, y + h + 0.25, z), beam, Mats.YELLOW, false)
	var top := Trim.Heap.new()
	var many := count * 3
	for i in many:
		var col := Color("fff6e6") if i % 2 else color
		Trim.puff(top, func(u: float) -> Transform3D: return Transform3D(Basis(Vector3.DOWN * 0.27, Vector3.RIGHT, Vector3.BACK * 0.45), Vector3((float(i + u) / many - 0.5) * (total + 0.5), h + 0.25, 0)), 0.86, 1.0, col, col)
	_mesh(top.mesh(), Mats.puff(), Transform3D.IDENTITY, g)
	var w := door_w - 0.5
	for i in count:
		var x := -total / 2 + (i + 0.5) * door_w
		var leaf := Node3D.new()
		leaf.position = Vector3(x, 0, 0)
		g.add_child(leaf)
		toy("door_leaf", Vector3.ZERO, color, leaf, World.pulled("props", "door_leaf", Vector3((w - 3.3) / 2.0, 0, 0), Vector3(0.56, 0, 0), Vector3(1.3, 1, 1)))
		var body := StaticBody3D.new()
		body.collision_layer = L_WORLD
		body.collision_mask = 0
		root.add_child(body)
		body.set_meta("no_climb", true)
		_add_shape(body, _box(Vector3(w, h, 0.4)), Transform3D(Basis(), Vector3(x, y + h / 2, z)))
		row.doors.append({"x": x, "real": is_real[i], "open": false, "tried": false, "body": body, "leaf": leaf, "t": 0.0})
	return row

## Checks the contestants against a door row and drops the doors they push open. Call it every step.
func update_doors(row: Dictionary, contestants: Array, dt: float, watch: Contestant = null) -> void:
	if watch:
		# a wall behind the watched racer folds down (only its picture) so it never blocks the camera
		var low: bool = watch.global_position.z < row.z - 0.8
		row.node.scale.y = move_toward(row.node.scale.y, 0.06 if low else 1.0, dt * 4.0)
	for c in contestants:
		var p: Vector3 = c.global_position
		if c.hidden_out or absf(p.z - row.z) > 0.95:
			continue
		for d in row.doors:
			if d.open or absf(p.x - d.x) > row.half - 0.25:
				continue
			if c.input.z > -0.3 and c.state != "dive":
				continue
			if d.real:
				d.open = true
				d.body.collision_layer = 0
				soft(d.leaf)
				Sfx.play("door", p)
				Fx.crumbs(Vector3(d.x, p.y + 0.6, row.z), Mats.YELLOW)
			elif not d.tried:
				d.tried = true
				Sfx.play("thud", p, 0.8)
	row.clock = row.get("clock", 0.0) + dt
	# the tell: real doors rattle for a moment every few seconds
	var beat := fmod(row.clock + row.z, 3.2)
	for d in row.doors:
		if d.real and not d.open:
			d.leaf.rotation.z = sin(beat * 46.0) * 0.022 if beat < 0.5 else 0.0
			d.leaf.position.x = d.x + (sin(beat * 60.0) * 0.05 if beat < 0.5 else 0.0)
		if d.open and d.t < 1.0:
			d.t = minf(1.0, d.t + dt * 2.2)
			d.leaf.rotation.x = -PI / 2 * ease(d.t, 2.2)
			d.leaf.position.y = -0.17 * ease(d.t, 2.2)

## Fan that blows across a box of air in pulses. The blades speed up before the wind starts.
func fan(p: Vector3, dir: Vector3, center: Vector3, half: Vector3, push := 5.0, on := 2.4, off := 1.8, phase := 0.0) -> void:
	var g := Node3D.new()
	g.transform = Transform3D(Basis.looking_at(-dir), p)
	root.add_child(g)
	toy("fan_frame", Vector3.ZERO, Mats.RED, g)
	var blades := toy("fan_blades", Vector3.ZERO, Mats.RED, g)
	_strut(p + Vector3(0, -22.2, 0), p + Vector3(0, -2.3, 0), 0.36)
	var air := {"center": center, "half": half, "push": dir * push, "power": 0.0}
	winds.append(air)
	# streaks that show where the wind is and which way it goes
	var streaks := []
	var sm := Mats.mat(Color(1, 1, 1), 0.8, 0.0, Color.WHITE, 0.5)
	for i in 12:
		var bar := _mesh(Mats.rbox(Vector3(1.4, 0.05, 0.05), 0.02), sm)
		soft(bar)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streaks.append([bar, randf(), randf_range(-0.9, 0.9), randf_range(-0.8, 0.7)])
	var reach := absf(half.dot(dir.abs()))
	var side := Vector3(absf(dir.z), 0, absf(dir.x))
	updaters.append(func(t: float, dt: float) -> void:
		var k := fposmod(t + phase, on + off)
		var warming := k > on + off - 0.7
		air.power = move_toward(air.power, 1.0 if k < on else 0.0, dt * 4.0)
		blades.rotation.z += dt * (2.0 + 16.0 * maxf(air.power, 0.5 if warming else 0.0))
		for s in streaks:
			s[1] = fmod(s[1] + dt * 1.3, 1.0)
			var bar: MeshInstance3D = s[0]
			bar.visible = air.power > 0.3
			bar.position = center + dir * (s[1] * 2.0 - 1.0) * reach + side * s[2] * half + Vector3(0, s[3] * half.y, 0)
			bar.rotation.y = 0.0 if absf(dir.x) > 0.5 else PI / 2)

## Total push of the wind at a point.
func wind_at(p: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for w in winds:
		if w.power <= 0.0:
			continue
		var d: Vector3 = (p - w.center).abs()
		if d.x < w.half.x and d.y < w.half.y and d.z < w.half.z:
			out += w.push * w.power
	return out

## Big ball that rolls along `from` -> `to` again and again, weaving a little from side to side.
func roller(from: Vector3, to: Vector3, r := 1.6, speed := 9.0, phase := 0.0, weave := 1.2, color := Mats.RED, power := 11.0, look: Node3D = null) -> Mover:
	var g := Node3D.new()
	if look:
		g.add_child(look)
	else:
		look = toy("beach_ball", Vector3.ZERO, color, g)
	look.scale = Vector3.ONE * r
	var length := from.distance_to(to)
	var way := (to - from) / length
	var spin := way.cross(Vector3.UP).normalized() * -1.0
	var place := func(t: float) -> Vector3:
		var s := fposmod(t * speed + phase, length + speed * 0.6)       # a short pause between two balls
		return from + way * minf(s, length) + Vector3(sin(minf(s, length) * 0.22 + phase) * weave, 0, 0)
	var motion := func(t: float) -> Transform3D:
		return Transform3D(Basis(spin, fposmod(t * speed + phase, length + speed * 0.6) / r), place.call(t))
	var sh := SphereShape3D.new()
	sh.radius = r
	var m := mover(g, [{"shape": sh}], motion, {"power": power, "up": 0.5})
	# it blows itself up at the start and lets its air out at the end; the solid ball is always as big as the visible one
	updaters.append(func(t: float, _dt: float) -> void:
		var s := fposmod(t * speed + phase, length + speed * 0.6)
		var size := clampf(minf(s / (speed * 0.4), 1.0 - (s - length) / (speed * 0.2)), 0.0, 1.0)
		m.collision_layer = L_OBST if size > 0.3 else 0
		g.visible = size > 0.02
		size = ceilf(size * 12.0) / 12.0
		if absf(size - g.scale.x) > 0.01 and size > 0.0:
			g.scale = Vector3.ONE * size
			g.position.y = 0.0
			sh.radius = r * size)
	add_hazard(func(t: float) -> Transform3D: return Transform3D(Basis(), place.call(t)), [{"c": Vector3.ZERO, "h": Vector3(r, r, r)}], (from + to) / 2, length / 2 + 3)
	return m

# ---------------------------------------------------------------- decoration

func arch(p: Vector3, width := 14.0, color := Mats.BLUE, label := "", checker := false) -> void:
	if color == Mats.BLUE:                           # the colour of a gate belongs to its world
		color = {"fair": Color("ff4f9e"), "alps": Color("ff5a64")}.get(Mats.world, color)
	var r := width / 2
	var g := Node3D.new()
	g.position = p
	root.add_child(g)
	# blown-up segments, welded together on an arc; in pieces, so the camera can hide what stands in its way
	var puffs := maxi(10, roundi(PI * r / 1.45 / 2.0) * 2 + 1)
	var a0 := PI / puffs
	for from in range(0, puffs, 4):
		var h := Trim.Heap.new()
		var links := []
		for i in range(from, mini(from + 4, puffs)):
			links.append(AABB(Vector3(cos((i + 0.5) * a0) * r, sin((i + 0.5) * a0) * r, 0), Vector3.ZERO).grow(0.9))
			var frame := func(u: float) -> Transform3D:
				var a := (i + u) * a0
				return Transform3D(Basis(Vector3(cos(a), sin(a), 0), Vector3(-sin(a), cos(a), 0), Vector3.BACK), Vector3(cos(a) * r, sin(a) * r, 0))
			if checker:
				Trim.puff(h, frame, 0.75, 0.83, Color("2a2438"), Color.WHITE, i % 2 == 0)
			else:
				Trim.puff(h, frame, 0.75, 0.83, Color.WHITE if i % 2 else color, Color.WHITE if i % 2 else color)
		var piece := _mesh(h.mesh(), Mats.puff(), Transform3D.IDENTITY, g)
		piece.set_meta("links", links)
		overhead.append(piece)
	var n := 16
	for i in n:
		var b0 := PI * i / n
		var b1 := PI * (i + 1) / n
		var p0 := Vector3(cos(b0) * r, sin(b0) * r, 0)
		var p1 := Vector3(cos(b1) * r, sin(b1) * r, 0)
		var mid := (p0 + p1) / 2
		var dirv := (p1 - p0).normalized()
		var tube := CapsuleShape3D.new()
		tube.radius = 0.75
		tube.height = p0.distance_to(p1) + 1.5
		_add_shape(frames, tube, Transform3D(Basis(dirv.cross(Vector3.BACK).normalized(), dirv, Vector3.BACK).orthonormalized(), p + mid))
	# a padded cuff around each foot
	for side in [-1.0, 1.0]:
		var h := Trim.Heap.new()
		for k in 2:
			var frame := func(u: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(side * r, 0.02 + (k + u) * 0.34, 0))
			Trim.puff(h, frame, 0.80, 1.0 - 0.08 * k, Mats.YELLOW if k == 0 else Color.WHITE, Mats.YELLOW if k == 0 else Color.WHITE)
		overhead.append(_mesh(h.mesh(), Mats.puff(), Transform3D.IDENTITY, g))
		_post(p + Vector3(side * r, 0.34, 0), 0.94, 0.66)
	if Mats.world == "fair":
		for q in 4:                                  # in four pieces, so the camera can hide what stands in its way
			var spots := []
			for i in 8:
				var a := PI * (q * 8 + i + 0.5) / 32.0
				spots.append([Vector3(cos(a) * r, sin(a) * r, 0.74), Vector3.BACK, 0.15, i / 4.0])
			var lit := _mesh(Trim.lights(spots), Trim.glow_mat(), Transform3D.IDENTITY, g)
			lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			soft(lit)
			bulb_rows.append(lit)
	if label != "":
		# a puffy board with a rim, held by two straps
		overhead.append(_mesh(Mats.rbox(Vector3(7.6, 2.5, 0.9), 0.42), Mats.stuff(Color("fff6e4")), Transform3D(Basis(), Vector3(0, r + 1.85, 0)), g))
		overhead.append(_mesh(Mats.rbox(Vector3(6.9, 1.85, 1.16), 0.5), Mats.stuff(color), Transform3D(Basis(), Vector3(0, r + 1.85, 0)), g))
		for x in [-3.75, 3.75]:
			overhead.append(_mesh(Mats.ball(0.55, 16), Mats.stuff(Mats.YELLOW), Transform3D(Basis(), Vector3(x, r + 1.85, 0)), g))
		for side in [1, -1]:
			var l := Label3D.new()
			l.text = label
			l.font = title_font
			l.font_size = 150
			l.pixel_size = 0.009
			l.outline_size = 34
			l.outline_modulate = Color("2a1f4d")
			l.modulate = Color.WHITE
			l.position = Vector3(0, r + 1.85, 0.62 * side)
			l.rotation.y = 0.0 if side > 0 else PI
			g.add_child(l)

## A ring painted on a round floor: helps to judge distances.
func floor_ring(p: Vector3, radius: float, width: float, color: Color) -> void:
	var m := TorusMesh.new()
	m.inner_radius = radius - width / 2.0
	m.outer_radius = radius + width / 2.0
	m.rings = 56
	m.ring_segments = 6
	var mi := _mesh(m, Mats.mat(color, 0.5), Transform3D(Basis.from_scale(Vector3(1, 0.03 / width, 1)), p))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func finish_strip(p: Vector3, width := 20.0) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(width, 1.6)
	var m := Mats.tex_mat(Mats.checker_tex(Color("222222"), Color.WHITE, 8), 0.6).duplicate()
	m.uv1_scale = Vector3(width / 3.0, 0.5, 1)
	_mesh(q, m, Transform3D(Basis(Vector3.RIGHT, -PI / 2), p + Vector3(0, 0.03, 0)))

func pillar(p: Vector3, r := 1.2, top := 0.0, bottom := -16.0, color := Mats.EDGE) -> void:
	var h := top - bottom
	_column(Vector3(p.x, 0, p.z), r, top, bottom, color, root)
	if h > 0.0:
		_post(Vector3(p.x, bottom + h / 2, p.z), r * 1.05, h)

## A leg of the course: blown-up rolls by the sea, sugar sticks at the funfair, trunks with rope in the mountains.
func _column(p: Vector3, r: float, top: float, bottom: float, color: Color, to: Node3D) -> void:
	var h := top - bottom
	if h <= 0.1:
		return
	var heap := Trim.Heap.new()
	var tone := color.lerp(Color.WHITE, 0.72)
	if Mats.world == "alps":
		var c := CylinderMesh.new()
		c.top_radius = r * 0.94
		c.bottom_radius = r * 1.1
		c.height = h
		c.radial_segments = 16
		var m: StandardMaterial3D = Mats.relief("post", Mats.WOOD, 0.8).duplicate()
		m.uv1_scale = Vector3(2, h / 4.0, 1)
		_mesh(c, m, Transform3D(Basis(), Vector3(p.x, bottom + h / 2, p.z)), to).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 3:                                  # rope
			var y := top - 1.5 - k * 0.32
			if y > bottom:
				Trim.puff(heap, func(u: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(p.x, y + u * 0.32, p.z)), r * 0.96, r * 1.05, Color("f3dfb4"), Color("e3c78f"))
	else:
		var n := maxi(1, roundi(h / (r * 1.5)))
		for k in n:
			var a := top - h * k / n
			var frame := func(u: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(p.x, a - h / n * (1.0 - u), p.z))
			Trim.puff(heap, frame, r * 0.88, r * 1.04, color if k % 2 else tone, color if k % 2 else tone)
	# the collar that carries the floor
	Trim.puff(heap, func(u: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(p.x, top - 0.55 + u * 0.55, p.z)), r * 1.0, r * 1.3, Color("fff3dc"), Color("fff3dc"))
	soft(_mesh(heap.mesh(), Mats.puff(), Transform3D.IDENTITY, to)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func balloon(p: Vector3, color := Color("ff6fae")) -> void:
	var g := Node3D.new()
	g.position = p
	root.add_child(g)
	balloons.append(g)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.4
	s.radial_segments = 28
	s.rings = 14
	match Mats.world:
		"fair":
			var star := _mesh(World.pick("fair", "star_balloon"), null, Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3(0, -0.1, 0)), g)
			star.material_override = Mats.foil(color)
		"alps":
			_mesh(s, Mats.stuff(color), Transform3D.IDENTITY, g)
			_mesh(Mats.ball(0.34, 12), Mats.stuff(Color("fff6ea")), Transform3D(Basis(), Vector3(0, 1.35, 0)), g)
		_: _mesh(s, Mats.mat(color, 0.2), Transform3D.IDENTITY, g)
	var str := CylinderMesh.new()
	str.top_radius = 0.02
	str.bottom_radius = 0.02
	str.height = 4
	str.radial_segments = 4
	soft(_mesh(str, Mats.mat(Color.WHITE), Transform3D(Basis(), Vector3(0, -3.1, 0)), g))
	var ph := randf() * 6.0
	var base := p.y
	updaters.append(func(t: float, _dt: float) -> void:
		g.position.y = base + sin(t * 1.2 + ph) * 0.4
		g.rotation.z = sin(t * 0.9 + ph) * 0.08)

func bunting(from: Vector3, to: Vector3, sag := 1.5) -> void:
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a"), Color("8b5cf6")]
	var n := maxi(4, int(from.distance_to(to) / 1.3))
	var flag := PrismMesh.new()
	flag.size = Vector3(0.7, 0.8, 0.05)
	var line := []                                   # all flags of a line are drawn in one go
	for i in n + 1:
		var t := float(i) / n
		var p := from.lerp(to, t)
		p.y -= sin(t * PI) * sag + 0.4
		line.append([flag, Transform3D(Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z) + PI / 2) * Basis(Vector3.FORWARD, PI), p), cols[i % cols.size()]])
	_mesh(Mats.toy_mesh(line), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in [from, to]:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.12
		pole.bottom_radius = 0.12
		pole.height = p.y + 2
		_mesh(pole, Mats.mat(Color.WHITE), Transform3D(Basis(), Vector3(p.x, p.y / 2 - 1, p.z)))
		_post(Vector3(p.x, p.y / 2 - 1, p.z), 0.14, p.y + 2)

## Grandstand with cheering spectators. Every kind of piece is drawn in one go.
const FANS := [["ff6fae", "ff93c3", "ffd9ea"], ["4aa8ff", "78c0ff", "d8edff"], ["ffc53d", "ffd770", "fff0c4"], ["34cfa8", "6ee0c2", "d6fbee"], ["9a72ff", "b698ff", "e8deff"], ["ff8f4f", "ffb07f", "ffe2cc"]]
var stands := 0

func bleachers(p: Vector3, rot_y := 0.0, width := 16.0) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = rot_y
	root.add_child(g)
	var per := int(width / 1.3)
	var rows := []
	var tones := []
	var pair: Array = {"fair": [Color("ff5fae"), Color("ffc93a")], "alps": [Color("ff5a68"), Color("4f9dff")]}.get(Mats.world, [Color("3fa9f5"), Color("ff7a5c")])
	for i in per:
		rows.append(Transform3D(Basis(), Vector3(-width / 2 + 0.8 + i * 1.3, 0, 0)))
		tones.append(pair[(i / 3) % 2])
	soft(World.copies("common", "stand_seat", rows, tones, g))
	var first: float = rows[0].origin.x - 0.92
	var last: float = rows[-1].origin.x + 0.92
	soft(World.copies("common", "stand_end", [Transform3D(Basis(), Vector3(first, 0, 0)), Transform3D(Basis(), Vector3(last, 0, 0))], [pair[0], pair[1]], g))
	for x in [lerpf(first, last, 0.2), lerpf(first, last, 0.8)]:
		_column(Vector3(x, 0, -2.2), 0.8, -0.55, -26.0 - p.y, pair[1], g)
	# every stand is a fan club with a colour of its own: from far away one calm patch instead of confetti
	var cols: Array = FANS[stands % FANS.size()]
	stands += 1
	var kinds: Array = {"fair": ["fan_a", "fan_b"], "alps": ["fan_w", "fan_v"]}.get(Mats.world, ["fan_a", "fan_c", "fan_b"])
	var seats := []
	var groups := []
	for kind in kinds:
		groups.append([])
	for row in 3:
		for i in per:
			var k := row * per + i
			var g_i := (k * 7 + row) % 5 % kinds.size()
			groups[g_i].append(Color(cols[[0, 1, 0, 0, 2, 1, 0][(k * 5 + row) % 7]]))
			seats.append([Vector3(rows[i].origin.x, row + 1.24, -row * 2 + 0.1), randf() * 6.0, g_i, groups[g_i].size() - 1])
	var crowd: Array[MultiMesh] = []
	for i in kinds.size():
		var blank := []
		blank.resize(groups[i].size())
		blank.fill(Transform3D())
		var mmi := World.copies("common", kinds[i], blank, groups[i], g)
		mmi.custom_aabb = AABB(Vector3(-width / 2 - 1, 0, -6), Vector3(width + 2, 6, 8))
		soft(mmi)
		crowd.append(mmi.multimesh)
	updaters.append(func(t: float, _dt: float) -> void:
		# everybody bounces on their own; now and then a wave runs through the stand
		var up := 0.3 + 0.75 * cheer
		var wave := fmod(t * 9.0, 90.0) - width / 2.0
		for i in seats.size():
			var s = seats[i]
			var o: Vector3 = s[0]
			var hop := absf(sin(t * (4.6 + 2.6 * cheer) + s[1]))
			var w := maxf(0.0, 1.0 - absf(o.x - wave) / 2.2)
			var y := maxf(hop * up, w * 1.0)
			var sq := 0.88 + 0.2 * minf(1.0, y)
			crowd[s[2]].set_instance_transform(s[3], Transform3D(Basis(Vector3.UP, sin(t * 0.7 + s[1] * 3.0) * 0.35) * Basis(Vector3.BACK, sin(t * 3.0 + s[1]) * 0.14) * Basis.from_scale(Vector3(1.0 / sq, sq, 1.0 / sq)), o + Vector3(0, y, 0))))
