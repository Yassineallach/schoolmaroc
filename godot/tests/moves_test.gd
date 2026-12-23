extends Node
## Plays every move once, in a real round and through the real game camera, and writes down what is on screen:
## clip, state, where the racer stands in the picture (as on a 1920x1080 screen) and how big it is.
##   godot --headless --fixed-fps 60 --path . res://tests/moves_test.tscn -- <file.csv>
## With --write-movie <file.avi> instead of --headless the same moves are filmed.
## With "flights" as second argument it checks the flight at the start of every round instead: how much of the
## picture shows the course (floor, obstacles) and not just sea and sky.

const PLACE := Vector3(320, 0, 0)

var main: Node
var p: Contestant
var log_file: FileAccess
var clock := 0.0
var part := "start"

func _ready() -> void:
	process_priority = 100
	var args := OS.get_cmdline_user_args()
	log_file = FileAccess.open(args[0] if args.size() > 0 else "user://moves.csv", FileAccess.WRITE)
	log_file.store_line("t,part,state,clip,clip_t,x,y,z,yaw,grounded,mark_x,mark_y,foot_y,head_y,fov,roll,lean_side,lean_ahead,squash,scale_t,cam_yaw,shake")
	G.data.settings.quality = "high"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _sec(0.5)
	main._apply_settings()
	main.autoplay = true
	main.filming = true
	if args.size() > 1 and args[1] == "flights":
		await _flights()
		get_tree().quit()
		return
	part = "intro"
	main.start_practice("whirly")
	p = main.player
	while main.rnd.phase != "play":
		await get_tree().process_frame
		if main.rnd.phase == "countdown" and part == "intro":
			part = "countdown"
	var kit: Kit = main.rnd.kit
	kit.plat(PLACE + Vector3(0, -0.5, 0), Vector3(60, 1, 120))
	kit.plat(PLACE + Vector3(-20, 1.25, 0), Vector3(12, 2.5, 8))
	var other: Contestant
	for c: Contestant in main.rnd.contestants:
		if c != p:
			other = c
			break
	p.brain = null
	other.brain = null
	other.input.x = 0.0
	other.input.z = 0.0
	await _put(p, Vector3(0, 0.9, 40))
	other.sleeping = false
	other.pending_tp = PLACE + Vector3(25, 0.9, 50)

	part = "idle"
	await _sec(3.0)
	part = "run"
	_go(0, -1)
	await _sec(2.0)
	part = "stop"
	_go(0, 0)
	await _sec(1.0)
	part = "turn"
	for d: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		_go(d.x, d.y)
		await _sec(0.5)
	_go(0, 0)
	await _sec(0.6)
	await _put(p, Vector3(0, 0.9, 40))
	part = "jump_run"
	_go(0, -1)
	await _sec(0.6)
	await _jump()
	await _sec(1.4)
	_go(0, 0)
	await _sec(0.5)
	part = "jump_still"
	await _jump()
	await _sec(1.3)
	await _put(p, Vector3(0, 0.9, 40))
	part = "dive"
	_go(0, -1)
	await _sec(0.6)
	p.input.dive = true
	await _sec(1.8)
	_go(0, 0)
	await _sec(0.4)
	part = "jump_dive"
	_go(0, -1)
	await _sec(0.4)
	await _jump()
	await _sec(0.3)
	p.input.dive = true
	await _sec(2.0)
	_go(0, 0)
	await _put(p, Vector3(0, 0.9, 20))
	part = "stun"
	await _hit(Vector3(4, 2, 0), false)
	part = "hit"
	await _hit(Vector3(9, 6, 0), true)
	await _put(p, Vector3(0, 0.9, 20))
	part = "hit_hard"
	await _hit(Vector3(6, 11, 14), true)
	await _put(p, Vector3(0, 0.9, 20))
	part = "grab"
	other.sleeping = false
	other.pending_tp = PLACE + Vector3(0, 0.9, 18.7)
	p.yaw = PI
	await _sec(0.4)
	p.input.grab = true
	await _sec(1.0)
	if p.grab_target == null:
		print("grab missed: %s away, %s %s" % [p.global_position.distance_to(other.global_position), other.status, other.state])
	_go(0, -1)
	await _sec(1.6)
	_go(0, 0)
	p.input.grab = false
	await _sec(0.6)
	other.sleeping = false
	other.pending_tp = PLACE + Vector3(25, 0.9, 50)
	await _put(p, Vector3(-20, 0.9, 8))
	part = "climb"
	_go(0, -1)
	p.input.grab = true
	await _sec(0.2)
	await _jump()
	await _sec(1.2)
	_go(0, 0)
	p.input.grab = false
	await _sec(0.5)
	await _put(p, Vector3(24, 0.9, 0))
	part = "fall_off"
	_go(1, 0)
	await _sec(3.6)
	_go(0, 0)
	await _put(p, Vector3(0, 0.9, 20))
	part = "sad"
	p.sad = true
	await _sec(2.0)
	p.sad = false
	part = "celebrate"
	p.celebrate = true
	p.model.happy = "Victory"
	await _sec(2.0)
	p.model.happy = "Dance"
	await _sec(2.0)
	p.celebrate = false
	log_file.close()
	print("MOVES written, ", snappedf(clock, 0.1), " s")
	get_tree().quit()

func _process(dt: float) -> void:
	if log_file == null or not log_file.is_open() or main == null or main.rnd == null or p == null or p.model == null:
		return
	clock += dt / Engine.time_scale
	var cam: FollowCam = main.cam
	var size := get_viewport().get_visible_rect().size
	var k := 1080.0 / size.y
	var body := p.global_position
	var m := cam.unproject_position(body + Vector3(0, 1.3, 0)) if not cam.is_position_behind(body) else Vector2.ZERO
	var foot := cam.unproject_position(body - Vector3(0, 0.85, 0))
	var head := cam.unproject_position(body + Vector3(0, 0.85, 0))
	log_file.store_line(",".join([snappedf(clock, 0.001), part, p.state, p.model.clip, snappedf(p.model.player.current_animation_position, 0.01),
		snappedf(body.x - PLACE.x, 0.01), snappedf(body.y, 0.01), snappedf(body.z, 0.01), snappedf(p.yaw, 0.01), int(p.grounded),
		snappedf((m.x - size.x * 0.5) * k, 0.1), snappedf(m.y * k, 0.1), snappedf(foot.y * k, 0.1), snappedf(head.y * k, 0.1), snappedf(cam.fov, 0.01),
		snappedf(cam.global_rotation.z, 0.0001), snappedf(p.model.lean.x, 0.001), snappedf(p.model.lean.y, 0.001), snappedf(p.model.sq, 0.001),
		Engine.time_scale, snappedf(cam.yaw, 0.001), snappedf(cam.shake_amt, 0.001)].map(func(v) -> String: return str(v))))

func _go(x: float, z: float) -> void:
	p.input.x = x
	p.input.z = z

func _jump() -> void:
	p.input.jump = true
	p.input.hold = true
	await _sec(0.02)

func _hit(dv: Vector3, strong: bool) -> void:
	p.hit_immune = 0.0
	p.knock(dv, strong)
	main._on_jolt("hit", clampf(dv.length() / 14.0, 0.5, 1.0))
	await _sec(2.6)

func _put(c: Contestant, at: Vector3) -> void:
	part = "-"
	_go(0, 0)
	c.input.grab = false
	c.state = "normal"
	c.sleeping = false
	c.pending_tp = PLACE + at
	c.yaw = PI
	await _sec(0.1)
	main.cam.snap(PLACE + at, 0.0)
	await _sec(0.7)

## Waits in the player's time, whatever slow motion does.
func _sec(s: float) -> void:
	var left := s
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time() / Engine.time_scale

## Rays through a grid of 16 x 9 points: the share that meets something of the course within 150 m.
func _flights() -> void:
	for id: String in Courses.all():
		main.start_practice(id)
		p = main.player
		await _sec(0.1)
		var line := PackedStringArray()
		var sum := 0.0
		var low := 1.0
		var n := 0
		for k in 23:
			await _sec(0.2)
			if main.rnd.phase != "intro":
				break
			var cam: Camera3D = main.cam
			var size := get_viewport().get_visible_rect().size
			var hits := 0
			for ix in 16:
				for iy in 9:
					var at := Vector2((ix + 0.5) / 16.0 * size.x, (iy + 0.5) / 9.0 * size.y)
					var o := cam.project_ray_origin(at)
					var q := PhysicsRayQueryParameters3D.create(o, o + cam.project_ray_normal(at) * 150.0, Kit.L_WORLD | Kit.L_OBST, main.cam.ignore)
					if not cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						hits += 1
			var share := hits / 144.0
			line.append(str(roundi(share * 100)))
			sum += share
			low = minf(low, share)
			n += 1
		print("FLIGHT %-12s %-8s mean %3d%%  lowest %3d%%  | %s" % [id, main.rnd.mode, roundi(sum / maxi(1, n) * 100), roundi(low * 100), " ".join(line)])
