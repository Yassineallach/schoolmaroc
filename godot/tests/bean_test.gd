extends Node
func _ready():
	var root3d := Node3D.new()
	add_child(root3d)
	var cam := Camera3D.new(); cam.position = Vector3(0, 2.2, 6.5); root3d.add_child(cam); cam.look_at(Vector3(0, 0.9, 0)); cam.fov = 55
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); l.shadow_enabled = true; root3d.add_child(l)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.6,0.8,1); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.9,0.85,1); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; we.environment = e; root3d.add_child(we)
	var kit := Kit.new(root3d)
	kit.plat(Vector3(0,-0.5,0), Vector3(14,1,6))
	var hats = ["propeller","tophat","bunny","crown","viking"]
	var accs = ["glasses","scarf","cape","headphones","backpack"]
	var eyes = ["round","happy","sleepy","fierce","star"]
	var pats = ["stripes","dots","stars","checker","hearts"]
	for i in 5:
		var lk = G.random_look(); lk.hat = hats[i]; lk.accessory = accs[i]; lk.eyes = eyes[i]; lk.pattern = pats[i]
		var b := BeanModel.new(lk)
		root3d.add_child(b)
		b.position = Vector3(-4.4 + i * 2.2, 0.85, 0)
		b.rotation.y = 0.35 if i != 2 else PI
		b.animate(0.016, {"speed": 0, "grounded": true})
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/567736263411/scratchpad/bean_test.png")
	get_tree().quit()
