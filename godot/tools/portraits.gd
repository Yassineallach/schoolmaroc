extends Node3D
## Draws the small pictures of the wardrobe, the rewards and the emote bubbles into assets/ui/portraits.
##   godot --path . --rendering-method gl_compatibility --resolution 400x400 res://tools/portraits.tscn [-- <name>]

## Extras that are worn on the back are shown from behind.
const BEHIND := ["backpack", "cape", "wings", "ukulele", "balloon", "jetpack", "snowboard", "banner", "skis"]
const AT := {"Wave": 0.3, "Dance": 0.3, "Victory": 0.45, "Twirl": 0.45, "Giggle": 0.2, "Drums": 0.86, "Flex": 0.18, "Nap": 0.3, "Backflip": 0.395, "Rocket": 0.418}

func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	var dir := ProjectSettings.globalize_path("res://assets/ui/portraits/")
	DirAccess.make_dir_recursive_absolute(dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.8, -0.4, 0)
	light.light_energy = 0.65
	vp.add_child(light)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.68
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var all := []
	for g in [["skin_", G.SKINS], ["emote_", G.EMOTES], ["hat_", G.HATS], ["extra_", G.ACCESSORIES], ["pattern_", G.PATTERNS]]:
		all += g[1].filter(func(x): return x.id != "none").map(func(x): return g[0] + x.id)
	for t in League.THEMES:
		for m in 3:
			all.append("cup_%s_%d" % [t.id, m])
	all += range(4).map(func(i): return "badge_%d" % i)
	all += League.RIVALS.map(func(r): return "rival_" + r.id)
	for what in all:
		if only and not what in only and not what.get_slice("_", 0) in only:
			continue
		var id: String = what.get_slice("_", 1)
		var emote: bool = what.begins_with("emote")
		if what.begins_with("hat_") or what.begins_with("extra_"):
			var item := Wear.build(id, {"upper": "orange", "pattern_color": "white"}, {})
			item.rotation = Vector3(0.28, 0.5 + (PI if id in BEHIND else 0.0), 0) if id != "banner" else Vector3(0.0, PI + 0.4, 0)
			if id == "skis":
				item.rotation = Vector3(0.05, PI + 0.12, 0)
			if id == "wings":
				for k in 2:
					item.get_child(k).rotation.y = -0.35 if k else 0.35
			vp.add_child(item)
			cam.far = 100.0 if not id in BEHIND else (5.86 if id != "banner" else 6.0)          # leaves out the straps that go around the body
			await _snap(vp, cam, 3.4, dir + what + ".png", item.basis * Vector3(0, 0.75, 0))
			item.free()
			continue
		cam.far = 100.0
		if what.begins_with("cup_") or what.begins_with("badge_"):
			var prize := Prizes.cup(id, int(what.get_slice("_", 2))) if what.begins_with("cup_") else Prizes.badge(int(id))
			prize.rotation = Vector3(0.16, 0.42, 0) if what.begins_with("cup_") else Vector3(0.05, 0.16, 0)
			vp.add_child(prize)
			await _snap(vp, cam, 3.4, dir + what + ".png", prize.basis * Vector3(0, 0.75 if what.begins_with("cup_") else 0.0, 0), 256)
			prize.free()
			continue
		if what.begins_with("rival_"):
			# head and shoulders
			var face := MascotModel.new(League.look(League.rival(id)), true)
			face.rotation = Vector3(0.04, 0.32, 0)
			vp.add_child(face)
			face.player.play("Idle", 0.0)
			face.player.seek(0.3, true)
			await _snap(vp, cam, 6.0, dir + what + ".png", Vector3.ZERO, 160, 0.62)
			face.free()
			continue
		var pattern: bool = what.begins_with("pattern_")
		var m := MascotModel.new({"skin": "classic" if emote or pattern else id, "pattern": id if pattern else "solid", "pattern_color": "white"}, true)
		m.rotation = {"Nap": Vector3(0.75, 0.7, 0), "Backflip": Vector3(0, PI + 0.5, 0), "Rocket": Vector3(0, 0.35, -0.3), "Giggle": Vector3(-0.2, 0.4, 0)}.get(id, Vector3(0, 0.4, 0))
		vp.add_child(m)
		m.player.play(id if emote else "Idle", 0.0)
		m.player.seek(m.player.get_animation(id).length * AT[id] if emote else 0.3, true)
		await _snap(vp, cam, 6.0, dir + what.to_lower() + ".png")
		m.free()
	get_tree().quit()

func _snap(vp: SubViewport, cam: Camera3D, wide: float, to: String, at := Vector3.ZERO, px := 192, bust := 1.0) -> void:
	cam.size = wide
	cam.position = Vector3(at.x, at.y, 6)
	for pass_ in 2:
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var r := img.get_used_rect()
		if pass_ == 0:
			# fill the frame, whatever the pose, costume or thing
			var unit := cam.size / 512.0
			var c := Vector2(r.get_center()) - Vector2(256, 256)
			cam.position += Vector3(c.x, -c.y, 0) * unit
			cam.size = maxf(r.size.x, r.size.y) * unit * 1.06
			if bust < 1.0:
				# only the upper part, as wide as it is high
				cam.position.y += r.size.y * unit * (1.0 - bust) * 0.5 + 0.02
				cam.size *= bust
		else:
			img.fix_alpha_edges()
			img.resize(px, px, Image.INTERPOLATE_LANCZOS)
			img.save_png(to)
