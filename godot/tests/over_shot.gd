extends Node
## Looks at race layouts from above, one picture per stretch, and at arenas at three moments, without buttons:
##   godot --path . res://tests/over_shot.tscn -- <out_dir> <round:layout> ...
var main

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	for id: String in a.slice(1):
		seed(4)
		main.start_practice(id)
		await get_tree().process_frame
		main.intro_t = 0.02
		for i in 20:
			await get_tree().process_frame
		main.rnd.countdown = 0.05
		main.ui.root.visible = false
		main.set_process(false)
		if main.rnd.course.mode != "race":
			await arena(a[0], id)
			main.set_process(true)
			continue
		# seven seconds in, so that the racers are on the way and everything turns
		RenderingServer.render_loop_enabled = false
		for i in 400:
			if main.rnd.play_time > 7.0:
				break
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var end: float = main.rnd.course.finish_z
		var n := clampi(ceili(-end / 62.0), 2, 5)
		main.cam.fov = 50
		for i in n:
			var z := lerpf(-14.0, end + 16.0, float(i) / (n - 1))
			var top := 6.0
			var mid: Vector3 = main.rnd.course.at(-z) if main.rnd.course.has_method("at") else Vector3(0, main.rnd.course.finish_min_y * float(i) / (n - 1), z)
			main.cam.global_position = mid + Vector3(30, 30 + top, 26)
			main.cam.look_at(mid + Vector3(0, 0, -4))
			for k in 2:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], id.replace(":", "_"), i])
		print("shot ", id)
		main.set_process(true)
	get_tree().quit()

## An arena early, later and late in the round (AT=4,20,40): from the grandstand and from low over the floor.
func arena(out: String, id: String) -> void:
	main.rnd.target = 1
	main.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
	var times := OS.get_environment("AT").split(",") if OS.has_environment("AT") else PackedStringArray(["4", "20", "40"])
	RenderingServer.render_loop_enabled = false
	for i in 400:
		if main.rnd.phase == "play":
			break
		await get_tree().process_frame
	for when in times:
		RenderingServer.render_loop_enabled = false
		while main.rnd.play_time < float(when) and main.rnd.phase == "play":
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for v in [[Vector3(5, 24, 30), Vector3(0, -2, 1), 50.0], [Vector3(-13, 7, 15), Vector3(2, -0.5, -3), 60.0]]:
			main.cam.fov = v[2]
			main.cam.global_position = v[0]
			main.cam.look_at(v[1])
			for k in 2:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s%s.png" % [out, id.replace(":", "_"), when, "a" if v[0].z > 20.0 else "b"])
	print("shot ", id)
