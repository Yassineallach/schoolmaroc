extends Node
## The three worlds: every round gets the right place and look, no scenery stands in a course, nothing is left over
## when the place changes.
##   godot --headless --path . res://tests/worlds_test.tscn

var bad := 0

func check(what: String, good: bool, detail := "") -> void:
	bad += 0 if good else 1
	print("%s  %s  %s" % ["ok  " if good else "FAIL", what, detail])

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() else 5)              # clouds and floats lie somewhere else every time
	var stage := Stage.new()
	add_child(stage)
	var where := {}
	for id in Courses.all():
		where.get_or_add(Stage.world_of(Courses.info(id).mood), []).append(id)
	for w in Stage.PLACES:
		check("rounds in " + Stage.PLACES[w].name, where.get(w, []).size() >= 8, "%d: %s" % [where.get(w, []).size(), ", ".join(where.get(w, []))])
	var black := []
	var every := []                                 # each layout of a race lies somewhere else
	for id: String in Courses.all():
		every.append(id)
		for k in range(1, Courses.LAYOUTS.get(id, []).size()):
			every.append("%s:%d" % [id, k])
	for id: String in every:
		var info := Courses.info(id)
		check("mood of " + id, Stage.MOODS.has(info.mood), info.mood)
		var w := Stage.world_of(info.mood)
		var holder := Node3D.new()
		add_child(holder)
		Mats.world = w
		var kit := Kit.new(holder)
		var course := Courses.create(id)
		course.kit = kit
		course.build(kit, FakeRound.new())
		var edges := Trim.dress(kit)
		var tris := 0
		for mi in kit.root.find_children("Trim*", "MeshInstance3D", true, false):
			tris += mi.mesh.get_faces().size() / 3
		stage.set_sea(course.sea_y)
		stage.set_end(course.finish_z)
		stage.set_mood(info.mood)
		for k in 40:
			stage._process(0.25)
		var hit := _in_the_way(stage.worlds[w], kit, course.sea_y)
		check("%s: free of scenery" % id, hit.is_empty(), ", ".join(hit.keys().slice(0, 6)) if hit.size() else "%d edge pieces, %d triangles" % [edges, tris])
		check("%s: edging stays small" % id, tris < 60000, str(tris))
		black.append_array(_black(kit.root, id))
		holder.free()
	for w in stage.worlds:
		black.append_array(_black(stage.worlds[w], w))
	check("copies have colours of their own (or they are black on older phones)", black.is_empty(), str(black.slice(0, 5)))
	# places come and go
	for m in ["dusk", "day", "crisp", "neon", "sunset", "aurora", "day"]:
		stage.set_mood(m)
		var w := Stage.world_of(m)
		var shown: Array = stage.worlds.keys().filter(func(k): return stage.worlds[k].visible)
		check("only %s is shown in %s" % [w, m], shown == [w] and Mats.world == w)
	# each place has its own music for races and for play
	var heard := {}
	for w in Stage.PLACES:
		Mats.world = w
		for track in ["race", "bounce", "survival"]:
			var name: String = Sfx.world_music(track)
			heard[name] = ResourceLoader.exists("res://assets/audio/music_%s.ogg" % name)
	check("own music in every place", heard.size() == 7 and not heard.values().has(false), ", ".join(heard.keys()))
	Mats.world = "lagoon"
	for q in ["low", "high"]:
		stage.apply_quality(q)
	# a show travels
	var same := 0
	var steps := 0
	for i in 200:
		var plan := G.plan_show("classic")
		for k in plan.size() - 1:
			steps += 1
			same += 1 if Stage.world_of(Courses.info(plan[k].id).mood) == Stage.world_of(Courses.info(plan[k + 1].id).mood) else 0
	check("a show travels from place to place", same < steps * 0.25, "%d of %d steps stay" % [same, steps])
	print("WORLDS %s" % ("PASS" if bad == 0 else "%d FAIL" % bad))
	get_tree().quit(bad)

## The OpenGL renderer of older phones paints copies black that carry data of their own but no colour.
func _black(root: Node, where: String) -> Array:
	return root.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n): return n.multimesh and n.multimesh.use_custom_data and not n.multimesh.use_colors).map(func(n): return where + "/" + n.name)

## Big scenery whose box reaches into a floor or the air right above it. Balloons, birds and smoke drift high above.
func _in_the_way(world: World, kit: Kit, sea: float) -> Dictionary:
	var out := {}
	var boxes: Array = []
	for d in kit.decks:
		var b: AABB = d.xf * AABB(-d.size / 2, d.size + Vector3(0, 3.0, 0))
		boxes.append(b)
	for cs in kit.root.find_children("*", "CollisionShape3D", true, false):
		if cs.shape is ConcavePolygonShape3D:             # a long bent slide: piece by piece
			var f: PackedVector3Array = cs.shape.get_faces()
			for i in range(0, f.size() - 5, 6):
				var part := AABB(cs.global_transform * f[i], Vector3.ZERO)
				for j in range(1, 6):
					part = part.expand(cs.global_transform * f[i + j])
				boxes.append(part.grow(0.2))
		else:
			var b: AABB = cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
			# the legs of a course stand in the water, in clouds or in snow: only what is above counts
			var low: float = sea + 6.0
			if b.size.y > 8.0 and maxf(b.size.x, b.size.z) < 4.0 and b.position.y < low:
				b.size.y -= low - b.position.y
				b.position.y = low
				if b.size.y <= 0.0:
					continue
			boxes.append(b)
	for n in world.find_children("*", "GeometryInstance3D", true, false):
		var places := []
		var mesh: Mesh
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			for xf in n.get_meta("places", []):      # without a screen the engine does not keep these
				places.append(n.global_transform * xf)
		else:
			mesh = n.mesh
			places = [n.global_transform]
		# cars, birds and lanterns get their places while they move; the rails are looked at, lanterns keep 30 m away
		if n.name.begins_with("coaster_car") or n.name.begins_with("sky_lantern") or n.name.begins_with("bird"):
			continue
		if mesh == null or not n.is_visible_in_tree() or n.custom_aabb.size.x > 900.0:
			continue
		var pts := mesh.get_faces()
		for i in range(0, pts.size(), 3):                  # the middle of every triangle as well
			pts.append((pts[i] + pts[i + 1] + pts[i + 2]) / 3.0)
		var step := maxi(1, pts.size() / 1500)
		for xf: Transform3D in places:
			var around: AABB = xf * mesh.get_aabb()
			for b: AABB in boxes:
				if not b.intersects(around):
					continue
				for i in range(0, pts.size(), step):
					if b.has_point(xf * pts[i]):
						out["%s at %s" % [n.name, xf.origin.snappedf(1.0)]] = true
						break
	return out

## Courses only ask a round for a few things while they are built.
class FakeRound:
	extends Node3D
	var contestants := []
	var mode := "race"
	var target := 16
	var player = null
	var watch = null
	var stage = null
	var autoplay := false
	var is_final := false
