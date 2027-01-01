extends Node
## Follows a racer through every round with the real game camera and measures what stands in the way.
##   godot --headless --fixed-fps 60 --path . res://tests/camera_test.tscn -- [seconds] [round ...]
## BLOCKED  something solid hides the racer for more than a moment    INSIDE  the camera is inside something solid
var main

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	var secs := 20.0
	if not ids.is_empty() and ids[0].is_valid_float():
		secs = float(ids.pop_front())
	if ids.is_empty():
		for kind in [Courses.RACES, Courses.SURVIVALS, Courses.LOGIC, Courses.POINTS, Courses.CHASES, Courses.TEAMS, Courses.GLIDES, Courses.BOSSES, Courses.RHYTHMS, Courses.BUMPERS, Courses.TAGS, Courses.SPLASHES, Courses.DELIVERIES, Courses.FINALS]:
			ids.append_array(kind)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	main.autoplay = true
	var fails := 0
	for id in ids:
		seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
		main.start_practice(id)
		main.intro_t = 0.05
		await get_tree().create_timer(0.3).timeout
		var rnd: Round = main.rnd
		rnd.countdown = 0.2
		var all := 0
		var blocked := 0
		var inside := 0
		var in_run := 0
		var in_longest := 0
		var where := ""
		var run := 0
		var longest := 0
		var who := {}
		while is_instance_valid(rnd) and main.rnd == rnd and rnd.phase != "over" and rnd.play_time < secs:
			await get_tree().physics_frame
			var tg = rnd.watch
			if main.cam.mode != "follow" or tg == null or tg.hidden_out or tg.status != "active" or tg.fall_t > 0.0:
				continue
			all += 1
			var space: PhysicsDirectSpaceState3D = tg.get_world_3d().direct_space_state
			var eye: Vector3 = main.cam.global_position
			var q := PhysicsPointQueryParameters3D.new()
			q.position = eye
			q.collision_mask = Kit.L_WORLD | Kit.L_OBST
			var buried := false
			for h in space.intersect_point(q, 4):
				if not h.collider.has_meta("fence") and h.collider != rnd.kit.frames:
					inside += 1
					buried = true
					where = "%s at %s" % [h.collider.get_class(), str(eye.snappedf(0.1))]
					break
			in_run = in_run + 1 if buried else 0
			in_longest = maxi(in_longest, in_run)
			# head and middle both hidden
			var hidden := true
			var what := ""
			for up in [0.55, 0.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, tg.global_position + Vector3(0, up, 0), Kit.L_WORLD | Kit.L_OBST))
				if hit.is_empty() or hit.collider.has_meta("fence") or hit.collider == rnd.kit.frames:
					hidden = false
				else:
					what = "%s %s" % [hit.collider.get_class(), str(hit.position.snappedf(1.0))]
			run = run + 1 if hidden else 0
			longest = maxi(longest, run)
			if hidden:
				blocked += 1
				if run == 20:
					who[what] = true
		var bad := longest > 45 or in_longest > 15
		fails += 1 if bad else 0
		print("%-11s %s  hidden %.1f %% of the time, longest %.1f s; camera inside something %.1f %%, longest %.2f s  %s %s" % [id, "BAD " if bad else "good", 100.0 * blocked / maxi(1, all), longest / 60.0, 100.0 * inside / maxi(1, all), in_longest / 60.0, where, ", ".join(who.keys().slice(0, 4))])
	print("CAMERA ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)
