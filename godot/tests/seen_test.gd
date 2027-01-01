extends Node
## The racer must never be out of the picture: plays rounds from the real game and reports whenever the camera loses them.
##   godot --headless --fixed-fps 60 --path . res://tests/seen_test.tscn -- <seconds> <round[:layout]> …
var main
var bad := 0
var HOLD := int(OS.get_environment("HOLD")) if OS.has_environment("HOLD") else 15

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.data.progress.learned = true
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	while main.state != "menu":
		await get_tree().process_frame
	var a := Array(OS.get_cmdline_user_args())
	for id in a.slice(1):
		main.start_practice(id)
		main.intro_t = 0.3
		while main.state != "round" or main.rnd.phase != "play":
			await get_tree().process_frame
		main.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
		var gone := 0
		var near := 0
		var whom := ""
		var what := ""
		var times := 0
		for i in int(float(a[0]) * 60):
			await get_tree().process_frame
			var p: Contestant = main.player
			if main.state != "round" or p.status != "active":
				break
			var cam: FollowCam = main.cam
			var close: bool = cam.mode == "follow" and not p.hidden_out and cam.global_position.distance_to(p.global_position) < 3.5
			if close:
				if near == 0:
					var q := PhysicsRayQueryParameters3D.create(cam.smooth + Vector3(0, 0.6, 0), cam._place(0.0), Kit.L_WORLD | Kit.L_OBST, cam.ignore)
					var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(q)
					whom = "at %.1f s, racer %s, fall %.1f, reach %.2f lift %.2f, behind %s %s" % [main.rnd.play_time, p.global_position.snapped(Vector3.ONE * 0.1), p.fall_t, cam.reach, cam.lift, hit.collider if hit else "nothing", hit.position.snapped(Vector3.ONE * 0.1) if hit else ""]
				near += 1
			elif near:
				if near > 6:
					print("CLOSE %-12s for %.2f s: %s" % [id, near / 60.0, whom])
				near = 0
			var on: bool = p.fall_t > 0.0 or cam.mode != "follow" or p.hidden_out or cam.is_position_in_frustum(p.global_position + Vector3(0, 0.5, 0))
			if not on:
				if gone == 0:
					var off: Vector3 = p.global_position - cam.smooth
					what = "at %.1f s, racer %s, %.1f m from where the camera thinks, camera %.1f m away, reach %.2f lift %.2f settle %.2f, speed %s" % [main.rnd.play_time, p.global_position.snapped(Vector3.ONE * 0.1), off.length(), cam.global_position.distance_to(p.global_position), cam.reach, cam.lift, cam.settle, p.linear_velocity.snapped(Vector3.ONE * 0.1)]
				gone += 1
			elif gone:
				if gone > HOLD:
					times += 1
					print("LOST  %-12s for %.2f s: %s" % [id, gone / 60.0, what])
				gone = 0
		if gone > HOLD:
			times += 1
			print("LOST  %-12s to the end, %.2f s: %s" % [id, gone / 60.0, what])
		bad += times
		main.to_menu()
		await get_tree().process_frame
	print("SEEN ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(1 if bad else 0)
