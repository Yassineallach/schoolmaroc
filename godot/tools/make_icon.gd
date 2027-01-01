extends Node
## Renders the launcher icons from the orange hero.
## godot --path . --rendering-method mobile res://tools/make_icon.tscn

func shot(size: int, hero_size: float, bg: bool, hero: bool) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	if bg:
		var c := CanvasLayer.new()
		c.layer = -10
		vp.add_child(c)
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		var mid := Vector2(size, size) * 0.5
		for y in size:
			for x in size:
				var d := Vector2(x, y) - Vector2(mid.x, mid.y * 1.25)
				var ray := 0.5 + 0.5 * sin(d.angle() * 14.0)
				var col := Color("35c9f2").lerp(Color("1f8fe8"), clampf(float(y) / size, 0.0, 1.0))
				img.set_pixel(x, y, col.lerp(Color("9ff0ff"), smoothstep(0.45, 0.55, ray) * 0.35))
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(img)
		c.add_child(tr)
	if hero:
		var look: Dictionary = G.DEFAULT_LOOK.duplicate()
		var m := MascotModel.new(look, true)
		m.rotation.y = 0.32
		vp.add_child(m)
		m.animate(0.016, {"speed": 0.0, "vy": 0.0, "grounded": true, "state": "normal", "grabbing": false, "celebrate": true, "sad": false})
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, -0.5, 0)
		sun.light_energy = 0.75
		vp.add_child(sun)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_CANVAS if bg else Environment.BG_COLOR
		we.environment.background_color = Color(0, 0, 0, 0)
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color("fff2ea")
		we.environment.ambient_light_energy = 0.66
		vp.add_child(we)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = hero_size
		cam.position = Vector3(0, 0.08, 6)
		vp.add_child(cam)
		for i in 26:
			await get_tree().process_frame
			m.animate(0.016, {"speed": 0.0, "vy": 0.0, "grounded": true, "state": "normal", "grabbing": false, "celebrate": true, "sad": false})
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := vp.get_texture().get_image()
	vp.queue_free()
	return out

func _ready() -> void:
	(await shot(192, 2.5, true, true)).save_png("res://assets/icon/icon_192.png")
	(await shot(512, 2.5, true, true)).save_png("res://assets/icon/icon_512.png")
	(await shot(432, 3.6, false, true)).save_png("res://assets/icon/adaptive_front.png")
	(await shot(432, 3.6, true, false)).save_png("res://assets/icon/adaptive_back.png")
	get_tree().quit()
