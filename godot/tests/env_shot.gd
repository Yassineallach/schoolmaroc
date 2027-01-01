extends Node
## env_shot: clean pictures of a course from set cameras, no buttons.
var main
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.2).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	for id in a.slice(1):
		main.start_practice(id)
		await get_tree().process_frame
		main.intro_t = 0.02
		for i in 30:
			await get_tree().process_frame
		main.ui.root.visible = false
		var p: Vector3 = main.player.global_position
		await shot(a[0] + "/" + id + "_play.png")
		main.set_process(false)
		var race: bool = main.rnd.mode == "race"
		var views := [[p + Vector3(0, 9, 14), p + Vector3(0, 0, -20)], [p + Vector3(26, 14, 4), p + Vector3(-6, 0, -26)]] if race else [[Vector3(0, 16, 34), Vector3(0, 0, 0)], [Vector3(-30, 7, 14), Vector3(10, 3, -10)]]
		for i in views.size():
			main.cam.global_position = views[i][0]
			main.cam.look_at(views[i][1])
			main.cam.fov = 60
			await get_tree().process_frame
			await get_tree().process_frame
			await shot(a[0] + "/" + id + "_v%d.png" % i)
		main.set_process(true)
		main.to_menu()
		main.ui.root.visible = true
	get_tree().quit()
func shot(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)
	print("shot ", f)
