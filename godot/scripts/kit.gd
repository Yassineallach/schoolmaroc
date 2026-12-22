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
var movers: Array[Mover] = []
var hazards: Array = []
var updaters: Array[Callable] = []
var dynamics: Array = []
## Boxes of moving air: { "center", "half", "push" (m/s), "power" (0..1, updated every step) }.
var winds: Array = []
static var title_font: Font
## How excited the spectators are (0..1); goes up when somebody qualifies and calms down again.
static var cheer := 0.0
static var _fan_tex: ImageTexture

func _init(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Course"
	parent.add_child(root)
	statics = StaticBody3D.new()
	statics.collision_layer = L_WORLD
	statics.collision_mask = 0
	root.add_child(statics)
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

## Body for a special surface (bounce, conveyor...) so ground probes can read its info.
func _surface_body(surface: Dictionary) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = L_WORLD
	b.collision_mask = 0
	b.set_meta("surface", surface)
	root.add_child(b)
	return b

# ---------------------------------------------------------------- static pieces

func plat(p: Vector3, s: Vector3, color := Mats.FLOOR_A, color2 := Mats.FLOOR_B, skirt := Mats.EDGE, tex := "pad", rot := Vector3.ZERO, r := 0.35, tex_scale := 4.0, surface := {}) -> void:
	var xf := Transform3D(Basis.from_euler(rot), p)
	var g := Node3D.new()
	g.transform = xf
	root.add_child(g)
	var t: Texture2D = null
	match tex:
		"pad": t = Mats.pad_tex(color2, color)
		"stripe": t = Mats.stripe_tex(color, color2, 4)
		"diag": t = Mats.stripe_tex(color, color2, 6, true)
		"check": t = Mats.checker_tex(color, color2, 2)
	var top_h := minf(0.5, s.y)
	var top := MeshInstance3D.new()
	top.mesh = Mats.rbox(Vector3(s.x, top_h, s.z), r, tex_scale)
	top.material_override = Mats.tex_mat(t) if t else Mats.mat(color, 0.5)
	top.position.y = s.y / 2 - top_h / 2
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(top)
	if s.y > top_h + 0.05:
		var sk := MeshInstance3D.new()
		sk.mesh = Mats.rbox(Vector3(s.x - 0.2, s.y - top_h + 0.1, s.z - 0.2), r)
		sk.material_override = Mats.mat(skirt, 0.45)
		sk.position.y = -top_h / 2
		sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(sk)
	var body: CollisionObject3D = statics if surface.is_empty() else _surface_body(surface)
	_add_shape(body, _box(s), xf)

func cyl_plat(p: Vector3, radius: float, h := 1.0, color := Mats.FLOOR_A, color2 := Color.WHITE, skirt := Mats.EDGE, segments := 40) -> void:
	var top := CylinderMesh.new()
	top.top_radius = radius
	top.bottom_radius = radius
	top.height = 0.4
	top.radial_segments = segments
	_mesh(top, Mats.tex_mat(Mats.stripe_tex(color, color2, 8, true)), Transform3D(Basis(), p + Vector3(0, h / 2 - 0.2, 0)))
	var sk := CylinderMesh.new()
	sk.top_radius = radius - 0.15
	sk.bottom_radius = radius - 0.4
	sk.height = h - 0.3
	sk.radial_segments = segments
	_mesh(sk, Mats.mat(skirt), Transform3D(Basis(), p + Vector3(0, -0.15, 0)))
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = h
	_add_shape(statics, c, Transform3D(Basis(), p))

func wall(p: Vector3, s: Vector3, color := Mats.BLUE, visible := true, r := 0.25) -> void:
	if visible:
		_mesh(Mats.rbox(s, r), Mats.mat(color), Transform3D(Basis(), p))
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
	var bar_mat := Mats.tex_mat(Mats.stripe_tex(color, Color.WHITE, 8, true), 0.35, Color.WHITE, true)
	var cols := []
	var boxes := []
	for i in arms:
		var a := float(i) / arms * PI
		var cap := CapsuleMesh.new()
		cap.radius = bar_r
		cap.height = length * 2
		cap.radial_segments = 14
		var bxf := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, PI / 2), Vector3(0, height, 0))
		_mesh(cap, bar_mat, bxf, g)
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
		var pm := CylinderMesh.new()
		pm.top_radius = 0.7
		pm.bottom_radius = 0.85
		pm.height = pole_h
		_mesh(pm, Mats.mat(Mats.POLE), Transform3D(Basis(), center + Vector3(0, pole_h / 2, 0)))
		var sm := SphereMesh.new()
		sm.radius = 0.75
		sm.height = 1.5
		_mesh(sm, Mats.mat(color), Transform3D(Basis(), center + Vector3(0, pole_h, 0)))
		var c := CylinderShape3D.new()
		c.radius = 0.8
		c.height = pole_h
		_add_shape(statics, c, Transform3D(Basis(), center + Vector3(0, pole_h / 2, 0)))
		var still := func(_t: float) -> Transform3D: return Transform3D(Basis(), center)
		add_hazard(still, [{"c": Vector3(0, pole_h / 2, 0), "h": Vector3(0.9, pole_h / 2, 0.9)}], center, 3.0).static = true
	return m

## Ball swinging across the course on a rod. axis "z": swings in the x-y plane.
func pendulum(pivot: Vector3, length := 10.0, ball_r := 1.6, amp := 0.9, speed := 1.6, phase := 0.0, axis := "z", color := Mats.PURPLE, power := 14.0) -> Mover:
	var g := Node3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.12
	rod.bottom_radius = 0.12
	rod.height = length
	rod.radial_segments = 8
	_mesh(rod, Mats.mat(Color("d8d8e8"), 0.3, 0.5), Transform3D(Basis(), Vector3(0, -length / 2, 0)), g)
	var ball := SphereMesh.new()
	ball.radius = ball_r
	ball.height = ball_r * 2
	ball.radial_segments = 28
	ball.rings = 14
	_mesh(ball, Mats.tex_mat(Mats.stripe_tex(color, Color.WHITE, 6), 0.3, Color.WHITE, true), Transform3D(Basis(), Vector3(0, -length, 0)), g)
	var hub := SphereMesh.new()
	hub.radius = 0.4
	hub.height = 0.8
	_mesh(hub, Mats.mat(Mats.YELLOW), Transform3D.IDENTITY, g)
	var ax := Vector3(0, 0, 1) if axis == "z" else Vector3(1, 0, 0)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(ax, sin(t * speed + phase) * amp), pivot)
	var bs := SphereShape3D.new()
	bs.radius = ball_r
	var m := mover(g, [{"shape": bs, "xf": Transform3D(Basis(), Vector3(0, -length, 0))}], motion, {"power": power, "up": 0.5})
	add_hazard(motion, [{"c": Vector3(0, -length, 0), "h": Vector3(ball_r, ball_r, ball_r)}], pivot, length + 4)
	var span := length * sin(amp) + ball_r + 1.2
	var frame := Mats.mat(Mats.BLUE)
	for s in [-1, 1]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.35
		leg.bottom_radius = 0.45
		leg.height = pivot.y + 4
		var lp := pivot + (Vector3(s * span, 0, 0) if axis == "z" else Vector3(0, 0, s * span))
		lp.y = pivot.y / 2 - 2
		_mesh(leg, frame, Transform3D(Basis(), lp))
	var beam := CapsuleMesh.new()
	beam.radius = 0.4
	beam.height = span * 2 + 0.8
	_mesh(beam, frame, Transform3D(Basis(Vector3.FORWARD, PI / 2) if axis == "z" else Basis(Vector3.RIGHT, PI / 2), pivot))
	return m

## Hammer spinning windmill-style around a horizontal axis.
func hammer(pivot: Vector3, arm := 5.0, speed := 2.0, phase := 0.0, axis := "z", color := Mats.ORANGE, power := 15.0, legs := Vector2(-2.7, 2.7)) -> Mover:
	var g := Node3D.new()
	var a := CylinderMesh.new()
	a.top_radius = 0.22
	a.bottom_radius = 0.22
	a.height = arm
	_mesh(a, Mats.mat(Color("e7e9f5"), 0.3, 0.3), Transform3D(Basis(), Vector3(0, -arm / 2, 0)), g)
	var head := CylinderMesh.new()
	head.top_radius = 0.95
	head.bottom_radius = 0.95
	head.height = 2.6
	head.radial_segments = 20
	var hb := Basis(Vector3.RIGHT, PI / 2) if axis == "z" else Basis(Vector3.FORWARD, PI / 2)
	_mesh(head, Mats.tex_mat(Mats.stripe_tex(color, Color.WHITE, 4), 0.35, Color.WHITE, true), Transform3D(hb, Vector3(0, -arm, 0)), g)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.6
	hub.bottom_radius = 0.6
	hub.height = 0.8
	_mesh(hub, Mats.mat(Mats.YELLOW), Transform3D(hb, Vector3.ZERO), g)
	var ax := Vector3(0, 0, 1) if axis == "z" else Vector3(1, 0, 0)
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(ax, t * speed + phase), pivot)
	var cs := CylinderShape3D.new()
	cs.radius = 0.95
	cs.height = 2.6
	var m := mover(g, [{"shape": cs, "xf": Transform3D(hb, Vector3(0, -arm, 0))}], motion, {"power": power, "up": 0.6})
	var hl := Vector3(1.6, 1.1, 1.25) if axis == "z" else Vector3(1.25, 1.1, 1.6)
	add_hazard(motion, [{"c": Vector3(0, -arm, 0), "h": hl}], pivot, arm + 5)
	var post := CylinderMesh.new()
	post.top_radius = 0.3
	post.bottom_radius = 0.4
	post.height = pivot.y + 3
	# the frame stands beside the path, so nothing hides the racer
	var back := Vector3(0, 0, -1.6) if axis == "z" else Vector3(-1.6, 0, 0)
	var across := Vector3.RIGHT if axis == "z" else Vector3.BACK
	for x in [legs.x, legs.y]:
		var pp: Vector3 = pivot + back + across * x
		pp.y = pivot.y / 2 - 1.5
		_mesh(post, Mats.mat(Mats.BLUE), Transform3D(Basis(), pp))
	var beam := CapsuleMesh.new()
	beam.radius = 0.32
	beam.height = legs.y - legs.x + 0.64
	_mesh(beam, Mats.mat(Mats.BLUE), Transform3D(Basis(Vector3.FORWARD, PI / 2) if axis == "z" else Basis(Vector3.RIGHT, PI / 2), pivot + back + across * (legs.x + legs.y) / 2))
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
	_mesh(Mats.rbox(Vector3(s.x, 0.5, s.y), 0.2), Mats.mat(Color("5b5f86")), Transform3D(Basis(), Vector3(0, -0.15, 0)), g)
	var pad := _mesh(Mats.rbox(Vector3(s.x - 0.4, 0.3, s.y - 0.4), 0.14), Mats.mat(color, 0.3, 0.0, color, 0.35), Transform3D(Basis(), Vector3(0, 0.15, 0)), g)
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = minf(s.x, s.y) * 0.28 - 0.08
	ring_m.outer_radius = minf(s.x, s.y) * 0.28 + 0.08
	var ring := _mesh(ring_m, Mats.mat(Color.WHITE, 0.4, 0.0, Color.WHITE, 0.6), Transform3D(Basis(), Vector3(0, 0.32, 0)), g)
	updaters.append(func(t: float, _dt: float) -> void:
		pad.scale = Vector3(1, 1 + sin(t * 8) * 0.06, 1)
		ring.scale = Vector3.ONE * (1 + fmod(t * 0.8, 1.0) * 0.6))
	var b := _surface_body({"bounce": power, "push": push})
	_add_shape(b, _box(Vector3(s.x, 0.6, s.y)), Transform3D(Basis(), p))

func conveyor(p: Vector3, s: Vector3, dir := Vector2(0, 1), speed := 4.0, color := Mats.BLUE) -> void:
	var tex := Mats.arrow_tex(color, color.lightened(0.25))
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.6
	m.uv1_scale = Vector3(1, 1, 1)
	var mi := _mesh(Mats.rbox(s, 0.25, 3.0), m, Transform3D(Basis(), p))
	# the top face's v axis runs along z; scroll toward the belt direction
	updaters.append(func(_t: float, dt: float) -> void:
		m.uv1_offset.y -= dir.y * speed / 3.0 * dt
		m.uv1_offset.x -= dir.x * speed / 3.0 * dt)
	if dir.y > 0:
		mi.rotation.y = 0.0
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
		_mesh(Mats.rbox(post, 0.2), Mats.mat(Mats.YELLOW), Transform3D(Basis(), Vector3(-total / 2 + i * door_w, h / 2, 0)), g)
	var beam := Vector3(total + 0.5, 0.5, 0.9)
	wall(Vector3(0, y + h + 0.25, z), beam, Mats.YELLOW, false)
	_mesh(Mats.rbox(beam, 0.2), Mats.mat(Mats.YELLOW), Transform3D(Basis(), Vector3(0, h + 0.25, 0)), g)
	var w := door_w - 0.5
	for i in count:
		var x := -total / 2 + (i + 0.5) * door_w
		var leaf := Node3D.new()
		leaf.position = Vector3(x, 0, 0)
		g.add_child(leaf)
		_mesh(Mats.rbox(Vector3(w, h, 0.4), 0.15), Mats.tex_mat(Mats.stripe_tex(color, color.lightened(0.18), 4)), Transform3D(Basis(), Vector3(0, h / 2, 0)), leaf)
		var knob := SphereMesh.new()
		knob.radius = 0.16
		knob.height = 0.32
		_mesh(knob, Mats.mat(Mats.YELLOW), Transform3D(Basis(), Vector3(w * 0.32, h * 0.45, 0.26)), leaf)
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
			d.leaf.position.y += dt * 0.12

## Fan that blows across a box of air in pulses. The blades speed up before the wind starts.
func fan(p: Vector3, dir: Vector3, center: Vector3, half: Vector3, push := 5.0, on := 2.4, off := 1.8, phase := 0.0) -> void:
	var g := Node3D.new()
	g.transform = Transform3D(Basis.looking_at(-dir), p)
	root.add_child(g)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.9
	ring.outer_radius = 2.4
	_mesh(ring, Mats.mat(Mats.RED), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), g)
	var hub := SphereMesh.new()
	hub.radius = 0.45
	hub.height = 0.9
	_mesh(hub, Mats.mat(Mats.YELLOW), Transform3D.IDENTITY, g)
	var blades := Node3D.new()
	g.add_child(blades)
	for i in 4:
		_mesh(Mats.rbox(Vector3(0.7, 1.5, 0.1), 0.04), Mats.mat(Color.WHITE), Transform3D(Basis(Vector3.BACK, i * PI / 2) * Basis(Vector3.UP, 0.5), Basis(Vector3.BACK, i * PI / 2) * Vector3(0, 1.05, 0)), blades)
	var post := CylinderMesh.new()
	post.top_radius = 0.3
	post.bottom_radius = 0.4
	post.height = 20
	_mesh(post, Mats.mat(Mats.BLUE), Transform3D(Basis(), p + Vector3(0, -12.2, 0)))
	var air := {"center": center, "half": half, "push": dir * push, "power": 0.0}
	winds.append(air)
	# streaks that show where the wind is and which way it goes
	var streaks := []
	var sm := Mats.mat(Color(1, 1, 1), 0.8, 0.0, Color.WHITE, 0.5)
	for i in 12:
		var bar := _mesh(Mats.rbox(Vector3(1.4, 0.05, 0.05), 0.02), sm)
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
func roller(from: Vector3, to: Vector3, r := 1.6, speed := 9.0, phase := 0.0, weave := 1.2, color := Mats.RED, power := 11.0) -> Mover:
	var g := Node3D.new()
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2
	ball.radial_segments = 28
	ball.rings = 14
	_mesh(ball, Mats.tex_mat(Mats.stripe_tex(color, Color.WHITE, 6), 0.35), Transform3D.IDENTITY, g)
	var length := from.distance_to(to)
	var way := (to - from) / length
	var spin := way.cross(Vector3.UP).normalized() * -1.0
	var place := func(t: float) -> Vector3:
		var s := fposmod(t * speed + phase, length + speed * 0.6)       # a short pause between two balls
		return from + way * s + Vector3(sin(s * 0.22 + phase) * weave, -maxf(0.0, s - length) * 2.0, 0)
	var motion := func(t: float) -> Transform3D:
		return Transform3D(Basis(spin, fposmod(t * speed + phase, length + speed * 0.6) / r), place.call(t))
	var sh := SphereShape3D.new()
	sh.radius = r
	var m := mover(g, [{"shape": sh}], motion, {"power": power, "up": 0.5})
	add_hazard(func(t: float) -> Transform3D: return Transform3D(Basis(), place.call(t)), [{"c": Vector3.ZERO, "h": Vector3(r, r, r)}], (from + to) / 2, length / 2 + 3)
	return m

# ---------------------------------------------------------------- decoration

func arch(p: Vector3, width := 14.0, color := Mats.BLUE, label := "", checker := false) -> void:
	var r := width / 2
	var g := Node3D.new()
	g.position = p
	root.add_child(g)
	var tex := Mats.checker_tex(Color("222222"), Color.WHITE, 6) if checker else Mats.stripe_tex(color, Color.WHITE, 10)
	var m := Mats.tex_mat(tex, 0.35, Color.WHITE, true)
	# half torus from capsules arranged on an arc
	var n := 16
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var p0 := Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := Vector3(cos(a1) * r, sin(a1) * r, 0)
		var seg := CapsuleMesh.new()
		seg.radius = 0.75
		seg.height = p0.distance_to(p1) + 1.5
		seg.radial_segments = 12
		seg.rings = 2
		var mid := (p0 + p1) / 2
		var dirv := (p1 - p0).normalized()
		var basis := Basis(dirv.cross(Vector3.BACK).normalized(), dirv, Vector3.BACK)
		_mesh(seg, m, Transform3D(basis.orthonormalized(), mid), g)
	if label != "":
		var plate := _mesh(Mats.rbox(Vector3(7, 1.7, 0.4), 0.4), Mats.mat(color), Transform3D(Basis(), Vector3(0, r + 0.2, 0)), g)
		for side in [1, -1]:
			var l := Label3D.new()
			l.text = label
			l.font = title_font
			l.font_size = 120
			l.pixel_size = 0.009
			l.outline_size = 24
			l.outline_modulate = Color("2a1f4d")
			l.modulate = Color.WHITE
			l.position = Vector3(0, r + 0.2, 0.22 * side)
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
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.15
	c.height = h
	c.radial_segments = 16
	var m := Mats.tex_mat(Mats.stripe_tex(color, color.lightened(0.2), 6), 0.5).duplicate()
	m.uv1_scale = Vector3(1, h / 6.0, 1)
	var mi := _mesh(c, m, Transform3D(Basis(), Vector3(p.x, bottom + h / 2, p.z)))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func balloon(p: Vector3, color := Color("ff6fae")) -> void:
	var g := Node3D.new()
	g.position = p
	root.add_child(g)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.4
	_mesh(s, Mats.mat(color, 0.2), Transform3D.IDENTITY, g)
	var str := CylinderMesh.new()
	str.top_radius = 0.02
	str.bottom_radius = 0.02
	str.height = 4
	str.radial_segments = 4
	_mesh(str, Mats.mat(Color.WHITE), Transform3D(Basis(), Vector3(0, -3.1, 0)), g)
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
	for i in n + 1:
		var t := float(i) / n
		var p := from.lerp(to, t)
		p.y -= sin(t * PI) * sag + 0.4
		var mi := _mesh(flag, Mats.mat(cols[i % cols.size()], 0.7), Transform3D(Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z) + PI / 2) * Basis(Vector3.FORWARD, PI), p))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in [from, to]:
		var pole := CylinderMesh.new()
		pole.top_radius = 0.12
		pole.bottom_radius = 0.12
		pole.height = p.y + 2
		_mesh(pole, Mats.mat(Color.WHITE), Transform3D(Basis(), Vector3(p.x, p.y / 2 - 1, p.z)))

## Stand of bobbing spectators (single MultiMesh draw).
func bleachers(p: Vector3, rot_y := 0.0, width := 16.0) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = rot_y
	root.add_child(g)
	for i in 3:
		_mesh(Mats.rbox(Vector3(width, 1, 2), 0.2), Mats.mat(Mats.PURPLE if i % 2 else Mats.BLUE), Transform3D(Basis(), Vector3(0, i, -i * 2)), g)
	var per := int(width / 1.3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.3
	cap.radial_segments = 8
	cap.rings = 2
	mm.mesh = cap
	mm.instance_count = per * 3
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a"), Color("8b5cf6"), Color("ff8c42"), Color.WHITE]
	var seats := []
	var k := 0
	for row in 3:
		for i in per:
			seats.append([Vector3(-width / 2 + 0.8 + i * 1.3, row + 1.15, -row * 2), randf() * 6.0])
			mm.set_instance_color(k, cols[k % cols.size()])
			mm.set_instance_transform(k, Transform3D(Basis(), seats[k][0]))
			k += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.vertex_color_is_srgb = true
	cm.roughness = 0.35
	cm.albedo_texture = _fan_face()
	mmi.material_override = cm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mmi)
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
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, sin(t * 3.0 + s[1]) * 0.14) * Basis.from_scale(Vector3(1.0 / sq, sq, 1.0 / sq)), o + Vector3(0, y, 0))))

## Two dark eyes on an otherwise white texture; the seat colour tints the rest.
static func _fan_face() -> ImageTexture:
	if _fan_tex:
		return _fan_tex
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for s in [-1, 1]:
		for y in range(16, 32):
			for x in range(-4, 5):
				var d := Vector2(x / 3.6, (y - 23.5) / 7.0)
				if d.length() < 1.0:
					img.set_pixel(64 + s * 8 + x, y, Color("2a1f4d"))
	img.generate_mipmaps()
	_fan_tex = ImageTexture.create_from_image(img)
	return _fan_tex
