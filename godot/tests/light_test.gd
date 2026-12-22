extends Node3D
## Lights one ball and one box per material with nothing but the sun, with and without shadows.
## Materials that lose the sun when shadows are on fail (Godot's default Burley shading does on the phone renderer).
## godot --path . --rendering-method mobile res://tests/light_test.tscn
func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -20, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 14)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.0
	add_child(cam)
	cam.make_current()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type spatial;\nvoid fragment(){ALBEDO=vec3(1.0);ROUGHNESS=0.6;}"
	var white: Texture2D = Mats.checker_tex(Color.WHITE, Color.WHITE, 2)
	var list := {"shader": sm, "toy": Mats.toy(), "mat": Mats.mat(Color.WHITE), "tex_mat": Mats.tex_mat(white), "tex_mat soft": Mats.tex_mat(white, 0.5, Color.WHITE, true)}
	var ok := true
	var i := 0
	for k in list:
		for row in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = SphereMesh.new() if row == 0 else Mats.rbox(Vector3(1, 1, 1), 0.2)
			mi.material_override = list[k]
			mi.position = Vector3((i - 4) * 1.1, 0.8 - row * 1.6, 0)
			add_child(mi)
		i += 1
	for shadow in [false, true]:
		sun.shadow_enabled = shadow
		for f in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var k2 := Vector2(img.get_size()) / get_viewport().get_visible_rect().size
		i = 0
		for k in list:
			var p := cam.unproject_position(Vector3((i - 4) * 1.1 - 0.1, 0.8 + 0.25, 0))
			var q := cam.unproject_position(Vector3((i - 4) * 1.1, -0.8, 0))
			var ball := img.get_pixelv(p * k2).get_luminance()
			var box := img.get_pixelv(q * k2).get_luminance()
			var good := ball > 0.9 and box > 0.7
			ok = ok and good
			print("%s  shadows %-5s %-13s ball %.2f  box %.2f" % ["ok  " if good else "FAIL", shadow, k, ball, box])
			i += 1
	var arr: Array = Mats.rbox(Vector3(20, 1, 20), 0.35).surface_get_arrays(0)
	var flat := 0
	for n in arr[Mesh.ARRAY_NORMAL]:
		if n.y > 0.999:
			flat += 1
	ok = ok and flat >= 6
	print("%s  flat top of a slab: %d corners" % ["ok  " if flat >= 6 else "FAIL", flat])
	print("LIGHT TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
