extends Node3D
## Compares what can be seen with what can be touched, in every round and at several moments.
##   xvfb-run -a godot --fixed-fps 60 --path . --rendering-method gl_compatibility res://tests/solid_test.tscn -- [round ...] [v]
## (needs a renderer: without one the sheets of tiles have no positions; nothing is drawn, so it is still quick)
## GHOST  you can see it, but a racer walks into it   HIDDEN  nothing to see, but something stops the racer
## SINK   the floor you see lies above or below the floor you stand on   CRACK  a slit between two floors
const SEEN := 1 << 20
const GRID := 0.5
var fails := 0
var verbose := false
var space: PhysicsDirectSpaceState3D
var trimeshes := {}
var fences: Array[RID] = []
var frames: Object
var statics: Object
var area := AABB()
var course_root: Node

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	verbose = ids.has("v")
	ids.erase("v")
	if ids.is_empty():
		for kind in [Courses.RACES, Courses.SURVIVALS, Courses.LOGIC, Courses.POINTS, Courses.CHASES, Courses.TEAMS, Courses.GLIDES, Courses.BOSSES, Courses.RHYTHMS, Courses.BUMPERS, Courses.TAGS, Courses.SPLASHES, Courses.DELIVERIES, Courses.FINALS]:
			ids.append_array(kind)
	RenderingServer.render_loop_enabled = false
	add_child(Fx.new())
	for id in ids:
		await check(id)
	print("SOLID ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)

func check(id: String) -> void:
	seed(3)
	var l := []
	for i in 8:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	var r := Round.new()
	r.setup(id, l, 4, false, null, true)
	add_child(r)
	r.build()
	course_root = r.kit.root
	frames = r.kit.frames
	statics = r.kit.statics
	r.start_countdown()
	r.countdown = 0.05
	var found := {}
	for moment in [0.4, 5.0, 11.0]:
		while r.play_time < moment and r.phase != "over":
			await get_tree().physics_frame
		# a boss that has just been hit swells or trembles for a moment: look when it has its own shape again
		while r.phase != "over" and shaken(r.course):
			await get_tree().physics_frame
		get_tree().paused = true
		await scan(id, r, found)
		get_tree().paused = false
	r.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var keys := found.keys()
	keys.sort_custom(func(a, b): return found[a].n > found[b].n)
	var shown := 0
	for k in keys:
		if found[k].n < 30:
			continue
		shown += 1
		fails += 1
		if shown <= (40 if verbose else 9):
			print("%-11s %-42s %4d spots, e.g. %s" % [id, k, found[k].n, found[k].at])
	if shown == 0:
		print("%-11s clean" % id)

func shaken(c: Course) -> bool:
	return c.id == "crab" and c.claws.any(func(q): return q.shake > 0.2) or c.id == "hothead" and c.shake > 0.2 or c.id == "shells" and c.step == "swap"          # shells fly past each other too fast to be copied

func note(found: Dictionary, key: String, p: Vector3) -> void:
	if not found.has(key):
		found[key] = {"n": 0, "at": "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]}
	found[key].n += 1
	if verbose and found[key].n % 5 == 0 and found[key].n < 100:
		found[key].at += " (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]

## A copy of every solid-looking mesh, for the physics engine to feel.
func seen_bodies(n: Node, holder: Node3D, skip: Dictionary) -> void:
	if n is Contestant or n is Label3D or n is GPUParticles3D or n is CPUParticles3D or n.has_meta("soft") or n is Mover and (n.collision_layer == 0 or n.prev_xf.origin.distance_to(n.global_position) > 0.5):          # a claw in the air is switched off on purpose, a slamming one is between two places
		return
	if n is Node3D and not n.visible:
		return
	if n is MeshInstance3D and n.mesh:
		var m: Material = n.material_override if n.material_override else n.mesh.surface_get_material(0)
		var clear: bool = m is ShaderMaterial or (m is BaseMaterial3D and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
		if not clear:
			_copy(n.mesh, n.global_transform, n, holder)
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		for i in (n.multimesh.instance_count if n.multimesh.visible_instance_count < 0 else n.multimesh.visible_instance_count):
			var xf: Transform3D = n.global_transform * n.multimesh.get_instance_transform(i)
			if n.has_meta("cells") and n.get_meta("cells")[i].state == "fall":
				continue                          # on its way down: nobody stands on it any more
			if absf(xf.basis.determinant()) > 1e-6:
				_copy(n.multimesh.mesh, xf, n, holder)
	for c in n.get_children():
		seen_bodies(c, holder, skip)

func _copy(mesh: Mesh, xf: Transform3D, from: Node, holder: Node3D) -> void:
	if not area.intersects(xf * mesh.get_aabb()):
		return
	var key := mesh.get_instance_id()
	if not trimeshes.has(key):
		trimeshes[key] = mesh.get_faces()
	var faces: PackedVector3Array = trimeshes[key]
	if faces.is_empty():
		return
	# scaled bodies are trouble: bake the transform into the points
	var out := PackedVector3Array()
	out.resize(faces.size())
	for i in faces.size():
		out[i] = xf * faces[i]
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(out)
	var b := StaticBody3D.new()
	b.collision_layer = SEEN
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = s
	b.add_child(cs)
	b.set_meta("from", label(from))
	b.set_meta("xf", xf)
	holder.add_child(b)

func label(n: Node) -> String:
	var up := n
	while up and not (up is Mover) and up.get_parent() and up.get_parent() != course_root:
		up = up.get_parent()
	var mesh := ""
	if n is MeshInstance3D and n.mesh:
		var a: Vector3 = n.mesh.get_aabb().size
		mesh = "%s %.1fx%.1fx%.1f" % [n.mesh.get_class().replace("Mesh", ""), a.x, a.y, a.z]
	elif n is MultiMeshInstance3D:
		mesh = "many " + n.multimesh.mesh.get_class()
	return ("mover " if up is Mover else "") + mesh

func body_name(hit: Dictionary) -> String:
	var b: CollisionObject3D = hit.collider
	var s: Shape3D = b.shape_owner_get_shape(b.shape_find_owner(hit.shape), 0)
	var a := size_of(s).size
	return "%s%s %s %.1fx%.1fx%.1f" % ["mover" if b is Mover else "", " " + str(b.get_meta("surface").keys()) if b.has_meta("surface") else "", s.get_class().replace("Shape3D", ""), a.x, a.y, a.z]

## Fences next to the course are meant to be unseen.
func ray(p: Vector3, q: Vector3, layer: int) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, layer, fences))

## Deep inside something solid there is nothing to see, and nobody gets there.
func inside(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = Kit.L_WORLD | Kit.L_OBST
	return not space.intersect_point(q, 1).is_empty()

## Where the floor ends between a point with floor and one without.
func edge(a: Vector3, b: Vector3, down: float) -> Vector3:
	for i in 7:
		var m := (a + b) / 2.0
		if ray(m, Vector3(m.x, down, m.z), Kit.L_WORLD | Kit.L_OBST).is_empty():
			b = m
		else:
			a = m
	return a

func scan(id: String, r: Round, found: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var solid := Kit.L_WORLD | Kit.L_OBST
	# the course as a whole: everything solid
	var box := AABB()
	var first := true
	for s in find_shapes(course_root):
		var a: AABB = s.global_transform * size_of(s.shape)
		if a.size.length() > 400.0:
			continue
		box = a if first else box.merge(a)
		first = false
	area = box.grow(0.5)
	var holder := Node3D.new()
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(holder)
	seen_bodies(course_root, holder, {})
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = get_world_3d().direct_space_state
	var t1 := Time.get_ticks_msec()
	var probe := CapsuleShape3D.new()
	probe.radius = 0.32
	probe.height = 1.2
	var qs := PhysicsShapeQueryParameters3D.new()
	qs.shape = probe
	fences.clear()
	for n in course_root.get_children():
		if n.has_meta("fence"):
			fences.append(n.get_rid())
	qs.exclude = fences
	var top := box.end.y + 2.0
	if verbose:
		print('  box ', box, ' meshes ', holder.get_child_count(), ' copy ms ', t1 - t0)
	var x := box.position.x + 0.2
	while x < box.end.x:
		var z := box.position.z + 0.2
		while z < box.end.z:
			# every storey, from the top down
			var y := top
			for level in 4:
				var hit := ray(Vector3(x, y, z), Vector3(x, box.position.y - 1.0, z), solid)
				if hit.is_empty():
					break
				var p: Vector3 = hit.position
				y = p.y - 1.0
				if hit.normal.y < 0.75 or hit.collider == frames or p.y < -24.0:          # below the water: tiles that have fallen
					continue
				# tops of towers, and the far side of a fence: out of reach
				if not ray(p - Vector3(0, 5.0, 0), Vector3(x, box.position.y - 1.0, z), Kit.L_WORLD).is_empty() and hit.collider == statics:
					continue
				if not fences.is_empty() and not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, p.y + 6, z), p + Vector3(0, 6, 0), solid)).is_empty():
					continue
				qs.transform = Transform3D(Basis(), p + Vector3(0, 0.95, 0))
				qs.collision_mask = solid
				var touch := space.intersect_shape(qs, 4)
				qs.collision_mask = SEEN
				probe.radius = 0.24 if touch.is_empty() else 0.32
				var see := space.intersect_shape(qs, 6)
				probe.radius = 0.32
				if touch.is_empty():
					# room to stand: does the floor lie where it seems to lie?
					var eye := {}
					for o in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
						var e := ray(p + o + Vector3(0, 0.6, 0), p + o - Vector3(0, 1.2, 0), SEEN)
						if not e.is_empty() and (eye.is_empty() or absf(e.position.y - p.y) < absf(eye.position.y - p.y)):
							eye = e
					if eye.is_empty():
						note(found, "HIDDEN floor " + body_name(hit), p)
					elif absf(eye.position.y - p.y) > 0.12:
						note(found, "SINK %.1f %s" % [snappedf(eye.position.y - p.y, 0.1), eye.collider.get_meta("from")], p)
					for s in see:
						# with v: the place as the model sees it, which is easier to find on something that moves
						note(found, "GHOST " + s.collider.get_meta("from"), s.collider.get_meta("xf").affine_inverse() * p if verbose else p)
				elif see.is_empty() and not inside(p + Vector3(0, 0.95, 0)):
					# stopped by something: is there anything to see within a hand's breadth?
					probe.radius = 0.55
					var near := space.intersect_shape(qs, 1)
					probe.radius = 0.32
					# deep inside something big there is nothing to see either: look in from outside
					var c := p + Vector3(0, 0.95, 0)
					for d in [Vector3(0, 6, 0), Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5), Vector3(0, 0, -5)]:
						if near.is_empty() and not ray(c + d, c, SEEN).is_empty():
							near.append({"from": d})
					if near.is_empty():
						note(found, "HIDDEN wall " + body_name(touch[0]), p)
			z += GRID
		x += GRID
	var t2 := Time.get_ticks_msec()
	cracks(box, top, found)
	if verbose:
		print("  ", id, " box ", box.size.round(), " meshes ", holder.get_child_count(), " ms: copy ", t1 - t0, " scan ", t2 - t1, " cracks ", Time.get_ticks_msec() - t2)
	holder.queue_free()

func size_of(s: Shape3D) -> AABB:
	if s is BoxShape3D:
		return AABB(-s.size / 2, s.size)
	if s is SphereShape3D:
		return AABB(-Vector3.ONE * s.radius, Vector3.ONE * s.radius * 2)
	if s is CylinderShape3D or s is CapsuleShape3D:
		var h := Vector3(s.radius, s.height / 2, s.radius)
		return AABB(-h, h * 2)
	return s.get_debug_mesh().get_aabb()

## Slits: floor, a short stretch without any, floor again at the same height.
func cracks(box: AABB, top: float, found: Dictionary) -> void:
	for axis in 2:
		var a0: float = box.position.x if axis == 0 else box.position.z
		var a1: float = box.end.x if axis == 0 else box.end.z
		var b: float = (box.position.z if axis == 0 else box.position.x) + 0.35
		var b1: float = box.end.z if axis == 0 else box.end.x
		while b < b1:
			var a := a0
			var last_y := INF
			var last_a := 0.0
			var last_c: Object = null
			while a < a1:
				var from := Vector3(a, top, b) if axis == 0 else Vector3(b, top, a)
				var hit := ray(from, Vector3(from.x, box.position.y - 1.0, from.z), Kit.L_WORLD | Kit.L_OBST)
				if not hit.is_empty():
					var y: float = hit.position.y
					var gap := a - last_a
					if last_y != INF and gap > 0.15 and gap < 1.0 and absf(y - last_y) < 0.4:
						var low := box.position.y - 1.0
						var step := Vector3(0.1, 0, 0) if axis == 0 else Vector3(0, 0, 0.1)
						var before := from - (step / 0.1) * gap
						gap = edge(from, from - step, low).distance_to(edge(before, before + step, low))
						# a seesaw needs room to tilt; the ragged rim of a tile board is not a slit
						if (hit.collider is Mover or hit.collider is RigidBody3D or last_c is Mover or last_c is RigidBody3D) and gap < 0.55 or a < a0 + 3.0 or a > a1 - 3.0:
							gap = 0.0
					else:
						gap = 0.0
					if gap > 0.2:
						note(found, "CRACK %.1f wide along %s" % [snappedf(gap, 0.1), "z" if axis == 0 else "x"], hit.position)
					last_y = y
					last_c = hit.collider
					last_a = a
				a += 0.1
			b += 1.0

func find_shapes(n: Node, out := []) -> Array:
	if n is Contestant:
		return out
	if n is CollisionShape3D and n.shape and not n.disabled:
		out.append(n)
	for c in n.get_children():
		find_shapes(c, out)
	return out
