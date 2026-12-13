extends SceneTree
func _init():
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.5, 4); root3d.add_child(cam); cam.look_at(Vector3.ZERO)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); l.shadow_enabled = true; root3d.add_child(l)
	var m := MeshInstance3D.new(); m.mesh = CapsuleMesh.new(); var mat := StandardMaterial3D.new(); mat.albedo_color = Color.HOT_PINK; m.material_override = mat; root3d.add_child(m)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.6,0.8,1); e.ambient_light_color = Color.WHITE; we.environment = e; root3d.add_child(we)
	for i in 5: await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png("/tmp/claude-0/s/567736263411/scratchpad/render_test.png")
	print("saved ", img.get_size())
	quit()
