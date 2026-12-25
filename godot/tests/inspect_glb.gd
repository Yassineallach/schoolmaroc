extends SceneTree
## Prints the structure Godot imported from a GLB: nodes, skeleton, meshes, blend shapes, animations.

func _init() -> void:
	for path in ["res://assets/characters/wobbler/wobbler_mobile.glb", "res://assets/characters/wobbler/wobbler_hq.glb"]:
		var ps: PackedScene = load(path)
		if ps == null:
			print("FAILED to load ", path)
			continue
		var root := ps.instantiate()
		print("== ", path)
		_walk(root, 0)
		var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
		var names := ap.get_animation_list()
		print("animations (%d): %s" % [names.size(), ", ".join(names)])
		for n in names:
			var a := ap.get_animation(n)
			print("  %-12s len=%.2f tracks=%d loop=%d" % [n, a.length, a.get_track_count(), a.loop_mode])
		root.free()
	quit()

func _walk(n: Node, d: int) -> void:
	var extra := ""
	if n is Skeleton3D:
		var bones := []
		for i in n.get_bone_count():
			bones.append(n.get_bone_name(i))
		extra = " bones=%d %s" % [n.get_bone_count(), bones]
	elif n is MeshInstance3D:
		var m: Mesh = n.mesh
		var tris := 0
		var mats := []
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var mat := m.surface_get_material(s)
			mats.append(mat.resource_name if mat else "none")
		var shapes := []
		if m is ArrayMesh:
			for i in (m as ArrayMesh).get_blend_shape_count():
				shapes.append((m as ArrayMesh).get_blend_shape_name(i))
		extra = " tris=%d surfaces=%d mats=%s skin=%s shapes=%s" % [tris, m.get_surface_count(), mats, n.skin != null, shapes]
	if d < 4:
		print("  ".repeat(d), n.name, " <", n.get_class(), ">", extra)
	for c in n.get_children():
		_walk(c, d + 1)
