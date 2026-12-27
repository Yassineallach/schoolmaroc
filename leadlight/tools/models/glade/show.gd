extends Node3D
## Shows the sample scene with the hero in it and takes pictures: scene file, then where to put them, then views as x:y:z:yaw:pitch:distance:fov.

const HERE := "res://tools/models/glade/"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var file := FileAccess.open(args[0], FileAccess.READ)
	var noise := load("res://assets/models/noise.png")
	for kind: String in ["solid", "leafy", "glass", "water"]:
		var corners := file.get_32()
		var ends := file.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = file.get_buffer(corners * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = file.get_buffer(corners * 12).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = file.get_buffer(corners * 16).to_color_array()
		a[Mesh.ARRAY_TEX_UV] = file.get_buffer(corners * 8).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = file.get_buffer(ends * 4).to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var look := ShaderMaterial.new()
		look.shader = load(HERE + kind + ".gdshader")
		look.set_shader_parameter("noise", noise)
		mesh.surface_set_material(0, look)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		if kind in ["glass", "water"]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("dfe6dc")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2c8de")
	env.ambient_light_energy = 0.82
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("e4e6cf")
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 60.0
	env.fog_sky_affect = 0.0
	var air := WorldEnvironment.new()
	air.environment = env
	add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, 0.85, 0)
	sun.light_color = Color("ffe6bf")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 44
	sun.shadow_blur = 1.6
	add_child(sun)
	for at: Vector3 in [Vector3(-1.0, 1.8, 0.0), Vector3(-4.2, 1.7, -1.9)]:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = Color("ffb35c")
		lamp.light_energy = 0.7
		lamp.omni_range = 2.4
		add_child(lamp)
	var models := Models.new()
	var clouds := models.material("sea", {"noise": noise, "heaps": models.picture("heaps")})
	var sky: Dictionary = Isles.SKIES.noon
	for key: String in ["top", "low", "cream", "rose", "shade", "deep", "glow", "haze"]:
		clouds.set_shader_parameter(key, Color(sky[key]))
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(420, 420)
	sea.mesh.subdivide_width = 160
	sea.mesh.subdivide_depth = 160
	sea.material_override = clouds
	sea.position.y = -22
	add_child(sea)
	var hero := Hero.new(models)
	hero.position = Vector3(1.35, 0.13, 3.1)
	hero.rotation.y = 0.5
	add_child(hero)
	var eye := Camera3D.new()
	add_child(eye)
	for i in args.size() - 2:
		var p := args[i + 2].split_floats(":")
		var focus := Vector3(p[0], p[1], p[2])
		eye.fov = p[6]
		eye.position = focus + Vector3(sin(p[3]) * cos(p[4]), sin(p[4]), cos(p[3]) * cos(p[4])) * p[5]
		eye.look_at(focus)
		for f in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [args[1], i])
		print("view %d: %d draws, %d thousand triangles" % [i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
