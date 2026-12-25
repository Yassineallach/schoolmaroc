extends Node3D
## Looks at the toys of a world one by one, in their own materials and the light of the game.
##   godot --path . res://tests/toys_view.tscn -- out.png lagoon day [names ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := Stage.new()
	add_child(stage)
	stage.set_mood(a[2])
	for c in stage.get_children():
		if c is Node3D and not c is DirectionalLight3D:
			c.visible = false
	var names := a.slice(3)
	if names.is_empty():
		World.pick(a[1], World._picked.get(a[1], {}).keys()[0] if World._picked.has(a[1]) else _first(a[1]))
		names = PackedStringArray(World._picked[a[1]].keys())
	var cols := ceili(sqrt(names.size() * 1.5))
	var rows := ceili(float(names.size()) / cols)
	var size := get_viewport().get_visible_rect().size
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	add_child(grid)
	for n in names:
		var vc := SubViewportContainer.new()
		var vp := SubViewport.new()
		vp.size = Vector2i(size.x / cols, size.y / rows)
		vp.own_world_3d = false
		vp.msaa_3d = Viewport.MSAA_4X
		vc.add_child(vp)
		grid.add_child(vc)
		var i := grid.get_child_count()
		var spot := Vector3(0, 500.0 * i, 0)
		var toy := World.prop(a[1], n, [Color("ff6fae"), Color("3fa9f5"), Color("ffc93a"), Color("22c9b8")][i % 4])
		add_child(toy)
		toy.position = spot
		var box := toy.mesh.get_aabb()
		var cam := Camera3D.new()
		cam.fov = 30
		vp.add_child(cam)
		var r := box.size.length() * 0.5
		cam.far = 900
		cam.position = spot + box.get_center() + Vector3(0.45, 0.42, 1.0).normalized() * r / tan(deg_to_rad(15)) * 0.98
		cam.look_at(spot + box.get_center())
		var l := Label.new()
		l.text = n
		l.add_theme_color_override("font_color", Color.BLACK)
		vc.add_child(l)
	for k in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	print("shot ", a[0])
	get_tree().quit()
func _first(w: String) -> String:
	var inst: Node = World.scene_of(w).instantiate()
	var n := String(inst.find_children("*", "MeshInstance3D", true, false)[0].name)
	inst.free()
	return n
