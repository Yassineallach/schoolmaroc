extends Node3D
## Plays every mascot clip in the engine and checks that the skeleton really moves.
##   godot --headless --path . res://tests/mascot_test.tscn
##   godot --path . res://tests/mascot_test.tscn -- --shots <dir>     (also saves pictures)

const CLIPS := ["Idle", "LookAround", "Walk", "Run", "JumpStart", "Jump", "Fall", "Land", "Wave", "Victory", "Dance",
		"Dive", "Grab", "Hold", "Stumble", "KnockBack", "Tumble", "GetUp", "Eliminated"]


func _ready() -> void:
	var shots := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "--shots":
		shots = args[1]
	_stage()
	var fails := 0
	for hq: bool in [true, false]:
		var m := Mascot.new()
		m.high_quality = hq
		m.autoplay = ""
		add_child(m)
		var mesh: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
		var tris := 0
		for s in mesh.mesh.get_surface_count():
			tris += (mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("%s: %d triangles, %d materials, %d bones, %d clips" % ["HQ" if hq else "MOBILE", tris,
				mesh.mesh.get_surface_count(), m.skeleton.get_bone_count(), m.player.get_animation_list().size()])
		for clip: String in CLIPS:
			if not m.player.has_animation(clip):
				print("  MISSING ", clip)
				fails += 1
				continue
			fails += await _check(m, clip, shots if hq else "")
		# cross-fade and the "then" queue
		m.play("JumpStart", "Jump")
		m.player.advance(0.35)
		if m.player.current_animation != "Jump":
			print("  QUEUE failed: ", m.player.current_animation)
			fails += 1
		m.queue_free()
		await get_tree().process_frame
	print("MASCOT TEST ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	get_tree().quit(fails)


func _check(m: Mascot, clip: String, shots: String) -> int:
	var length := m.player.get_animation(clip).length
	m.play(clip, "", 0.0)
	var first := {}
	var moved := {}
	var steps := 8
	for i in steps:
		m.player.seek(length * i / steps, true)
		m.skeleton.force_update_all_bone_transforms()
		for b in m.skeleton.get_bone_count():
			var t := m.skeleton.get_bone_global_pose(b)
			if not t.is_finite():
				print("  BROKEN pose in ", clip)
				return 1
			var tip := t * Vector3(0, 0.1, 0)
			if i == 0:
				first[b] = tip
			else:
				moved[b] = maxf(moved.get(b, 0.0), tip.distance_to(first[b]))
		if shots != "" and i in [1, 4, 6]:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [shots, clip, i])
	var most := 0.0
	var count := 0
	for b: int in moved:
		most = maxf(most, moved[b])
		count += 1 if moved[b] > 0.002 else 0
	var ok := count >= 5 and most > 0.01
	print("  %-11s %.2f s  loop=%-5s bones moving %2d  largest move %.2f m  %s" % [clip, length,
			m.player.get_animation(clip).loop_mode != Animation.LOOP_NONE, count, most, "ok" if ok else "FAIL"])
	return 0 if ok else 1


func _stage() -> void:
	var cam := Camera3D.new()
	cam.fov = 22
	add_child(cam)
	cam.look_at_from_position(Vector3(1.7, 1.1, 3.6), Vector3(0, 0.62, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 25, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.5
	sun.shadow_opacity = 0.45
	sun.shadow_blur = 3.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color8(203, 203, 205)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.98, 0.96)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(203, 203, 205)
	floor_mesh.material_override = mat
	add_child(floor_mesh)
