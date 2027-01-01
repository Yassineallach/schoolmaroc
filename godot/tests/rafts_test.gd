extends Node3D
## Racers dropped around the rafts of Tide Rush at every moment of the tide: how long does anybody stay inside a raft?
func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1)
	var l := []
	for i in 32:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	var r := Round.new()
	r.setup("tide", l, 99, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.05
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = Kit.L_WORLD | Kit.L_OBST
	while r.phase != "play":
		await get_tree().physics_frame
	var worst := []
	var trials := 0
	for turn in 60:
		# from just before the water comes in to just after it is gone
		r.course.clock = randf_range(7.0, 14.6)
		var m := {}
		for c: Contestant in l:
			c.brain = null
			var f: Mover = r.course.floats.pick_random()
			var a := randf() * TAU
			var far := randf_range(1.2, 3.0)
			var lv: float = r.course.level_in(0.0)
			c.freeze = false
			c.state = "normal"
			c.global_position = f.global_position + Vector3(cos(a) * far, 0, sin(a) * far)
			c.global_position.y = 0.95 if lv < 0.6 else (lv + 0.2 if randf() < 0.5 else lv + 1.9)
			c.linear_velocity = Vector3.ZERO
			m[c] = {"n": 0, "log": "", "f": f, "toward": randf() < 0.7}
		trials += 32
		for n in 110:
			await get_tree().physics_frame
			for c: Contestant in l:
				var e: Dictionary = m[c]
				if c.hidden_out or c.fall_t > 0.0:
					continue
				var d: Vector3 = e.f.global_position - c.global_position
				var dir := Vector2(d.x, d.z).normalized() if e.toward else Vector2(0, -1)
				c.input.x = dir.x
				c.input.z = dir.y
				c.input.jump = randf() < 0.04
				c.input.grab = fmod(n * 0.1 + c.get_instance_id() % 7, 3.0) < 2.0
				q.transform = Transform3D(c.global_transform.basis.orthonormalized(), c.global_position)
				var t := get_world_3d().direct_space_state.intersect_shape(q, 1)
				if t.is_empty() or n < 10 or not t[0].collider is Mover:
					if e.n > 0:
						worst.append([e.n, e.log])
					e.n = 0
					e.log = ""
				else:
					e.n += 1
					if e.n % 6 == 1:
						var o: Node3D = t[0].collider
						e.log += "\n   %s p=%s v=%s body=%s lvl=%.2f under=%s" % [c.state, c.global_position.snappedf(0.01), c.linear_velocity.snappedf(0.1), o.global_position.snappedf(0.01), r.course.level, r.course.passing.get([c, o], false)]
	worst.sort_custom(func(a, b): return a[0] > b[0])
	var longest: float = (worst[0][0] / 60.0) if worst else 0.0
	print("%d racers dropped, longest time inside a raft %.2f s" % [trials, longest])
	# a tumbling racer may be brushed along by a raft for half a second; longer would be stuck
	if longest > 0.6:
		print("RAFTS TEST FAIL", worst[0][1])
	else:
		print("RAFTS TEST PASS")
	get_tree().quit()
