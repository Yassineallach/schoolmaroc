extends Node
## Pictures of a round from cameras that never change, without buttons, to compare the scenery of two versions:
##   godot --path . res://tests/back_shot.tscn -- <out_dir> [bare] <round> ...
## "bare" leaves the course and the racers out.
var main

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(4)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	for id: String in a.slice(1):
		if id == "bare":
			continue
		seed(4)
		main.start_practice(id)
		await get_tree().process_frame
		main.intro_t = 0.02
		for i in 20:
			await get_tree().process_frame
		main.ui.root.visible = false
		main.set_process(false)
		if a.has("bare"):
			main.rnd.visible = false
			for c in main.rnd.contestants:
				c.visible = false
		var c = main.rnd.course
		var race: bool = main.rnd.mode == "race"
		var end: float = c.finish_z if race else 0.0
		# where the camera of a player stands: behind and above, looking down the course
		var spots := [Vector3(0, 0, -4), Vector3(0, 0, end * 0.33), Vector3(0, 0, end * 0.66)] if race else [Vector3(0, 0, 8), Vector3(0, 0, 8)]
		main.cam.fov = 60
		for i in spots.size():
			var p: Vector3 = spots[i]
			if c.has_method("at"):
				p = c.at(-p.z + 6.0)
			var turn: float = 0.0 if race else [0.0, 0.9][i]
			var off := Vector3(0, 5.2, 9.0).rotated(Vector3.UP, turn)
			main.cam.global_position = p + off
			main.cam.look_at(p + Vector3(0, 1.4, 0) - Vector3(off.x, 0, off.z) * 0.8)
			for k in 2:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], id.replace(":", "-"), i])
		print("shot ", id)
		main.set_process(true)
	get_tree().quit()
