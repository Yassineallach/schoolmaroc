extends Node
## Close pictures of the obstacles of a round: one of every kind of mover and of every big toy.
## godot --path . --rendering-method gl_compatibility --resolution 640x480 res://tests/close_shot.tscn -- <folder> whirly cannons
## A round can also bring its own places for the camera, eye and aim: whale@20,8,10@0,0,-5@0,9,30@0,0,0
var main

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	for word in a.slice(1):
		var asked: PackedStringArray = word.split("@")
		var id := asked[0]
		main.start_practice(id)
		await get_tree().process_frame
		main.intro_t = 0.02
		for i in 40:
			await get_tree().process_frame
		main.ui.root.visible = false
		main.set_process(false)
		for c in main.rnd.contestants:
			c.visible = false
		var kinds := {}
		_collect(main.rnd.course.kit.root if "kit" in main.rnd.course else main.rnd.kit.root, kinds)
		var list := kinds.values()
		list.sort_custom(func(p, q): return p[1] > q[1])
		var n := 0
		for i in range(1, asked.size() - 1, 2):
			main.cam.fov = 50
			main.cam.global_position = _place(asked[i])
			main.cam.look_at(_place(asked[i + 1]))
			main.rnd.course.kit.clear_view(Vector3(0, 900, 0), Vector3(0, 900, 0))
			for j in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_at%d.png" % [a[0], id, n])
			print("shot ", id, " at ", asked[i])
			n += 1
		for e in list.slice(0, 9 if asked.size() < 3 else 0):
			var box: AABB = e[0]
			var c := box.get_center()
			var far := maxf(box.size.length() * 0.95, 3.0)
			main.cam.fov = 50
			main.cam.global_position = c + Vector3(0.45, 0.42, 0.8).normalized() * far
			main.cam.look_at(c)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var f: String = "%s/%s_%d.png" % [a[0], id, n]
			get_viewport().get_texture().get_image().save_png(f)
			print("shot ", f, " ", e[2])
			n += 1
		main.set_process(true)
		main.to_menu()
		main.ui.root.visible = true
	get_tree().quit()

func _place(s: String) -> Vector3:
	var q := s.split_floats(",")
	return Vector3(q[0], q[1], q[2])

## Direct children of the course, without floors and scenery; the same thing twice counts once.
func _collect(root: Node3D, kinds: Dictionary) -> void:
	for g in root.get_children():
		if not g is Node3D or not g.visible:
			continue
		var box := AABB()
		var parts := 0
		for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false) + ([g] if g is MeshInstance3D else []):
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			var b := m.global_transform * m.get_aabb()
			box = b if parts == 0 else box.merge(b)
			parts += 1
		if parts == 0 or box.size.length() < 1.2 or box.size.length() > 34.0:
			continue
		var l := [snappedf(box.size.y, 0.5), snappedf(maxf(box.size.x, box.size.z), 1.0)]
		var key := "%s %s %s" % [parts, l, g.get_class()]
		if not kinds.has(key):
			kinds[key] = [box, parts * 1.0 + (3.0 if g.find_children("*", "Mover", true, false).size() or g.get_class() == "AnimatableBody3D" else 0.0), key]
