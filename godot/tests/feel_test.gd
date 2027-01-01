extends Node
## Checks the player's moves one by one on a small test floor.
## godot --headless --fixed-fps 60 --path . res://tests/feel_test.tscn

class Yard extends Node3D:
	var course = null
	var phase := "play"
	var countdown := 0.0
	## Stand-in for a round: just enough for one or two racers.
	var contestants: Array = []
	var watch: Contestant
	var kit: Kit
	var jolts: Array = []
	func knock_from_hitter(_c, _m) -> void: pass
	func char_bump(_a, _b) -> void: pass
	func on_tile(_t, _c) -> void: pass
	func jolt(kind: String, _f: float) -> void: jolts.append(kind)

var yard: Yard
var c: Contestant
var failed := 0

func _ready() -> void:
	process_priority = 1000
	yard = Yard.new()
	add_child(yard)
	yard.kit = Kit.new(yard)
	yard.kit.plat(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	yard.kit.plat(Vector3(0, 1.25, -20), Vector3(20, 2.5, 10))        # a ledge 2.5 m high: too high to jump onto
	yard.kit.bounce_pad(Vector3(20, 0, 0), Vector2(4, 4), 17.0)
	c = Contestant.new()
	c.setup(0, "Test", G.DEFAULT_LOOK.duplicate(), true)
	yard.add_child(c)
	c.round_ref = yard
	yard.contestants = [c]
	yard.watch = c
	var full := await _jump(true)
	var hop := await _jump(false)
	_ok("full jump is higher than a short hop", full > hop + 0.5, "%.2f m / %.2f m" % [full, hop])
	_ok("a full jump still clears a 1.7 m step", full > 1.7, "%.2f m" % full)

	# ledge
	await _at(Vector3(0, 0.9, -13.0))
	c.yaw = PI
	c.input.z = -1.0
	await _steps(16)
	c.input.jump = true
	await _steps(30)
	_ok("the ledge is too high for a plain jump", c.global_position.y < 2.6 or c.global_position.z > -15.0, str(c.global_position.snapped(Vector3.ONE * 0.1)))
	await _at(Vector3(0, 0.9, -13.0))
	c.yaw = PI
	c.input.z = -1.0
	c.input.grab = true
	await _steps(16)
	c.input.jump = true
	await _steps(80)
	c.input.z = 0.0
	c.input.grab = false
	await _steps(20)
	_ok("holding grab climbs it", c.grounded and c.global_position.y > 3.2 and c.state == "normal", str(c.global_position.snapped(Vector3.ONE * 0.1)))

	# dive, then jump out of the slide
	await _at(Vector3(0, 0.9, 10))
	c.input.z = -1.0
	await _steps(20)
	c.input.dive = true
	var jumped := false
	for i in 90:
		await get_tree().physics_frame
		if c.state == "dive" and c.dive_ground_t > 0.05 and not jumped:
			c.input.jump = true
			jumped = true
		if jumped and c.state == "normal":
			break
	_ok("jumping out of a belly slide", jumped and c.state == "normal" and c.linear_velocity.y > 3.0, "vy %.1f" % c.linear_velocity.y)

	# getting up: waiting against pressing jump
	var slow := await _tumble(false)
	var quick := await _tumble(true)
	_ok("pressing jump gets you up sooner", quick < slow, "%.2f s / %.2f s" % [quick, slow])

	# knocked over: goes limp, and gets up from where it lies without a jump in the picture
	var longest := 0.0
	var leap := 0.0
	var leap_at := ""
	var limp_seen := true
	for n in 6:
		await _at(Vector3(0, 0.9, 10))
		c.knock(Vector3([9, -7, 0, 3, -10, 5][n], 4 + n, [0, 5, -11, 13, -4, -8][n]), true)
		var t := 0.0
		var last := Vector3.ZERO
		await _steps(2)
		while c.state != "normal" and t < 5.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var at := head_at             # as drawn in the last picture
			if last != Vector3.ZERO:
				if at.distance_to(last) > leap:
					leap = at.distance_to(last)
					leap_at = "%s/%s after %.2f s" % [c.state, c.model.clip, c.state_t]
			last = at
			limp_seen = limp_seen and (c.state != "tumble" or c.model.clip == "Tumble")
		longest = maxf(longest, t)
	_ok("nobody rolls on for ever", longest < 2.6, "%.2f s" % longest)
	_ok("limp while it is knocked over", limp_seen, "")
	_ok("lying and getting up fit together", leap < 0.42, "head moves %.2f m at most from one picture to the next, %s" % [leap, leap_at])

	# braking
	await _at(Vector3(0, 0.9, 20))
	c.input.z = -1.0
	await _steps(60)
	c.input.z = 0.0
	var braked := false
	for i in 30:
		await get_tree().process_frame
		braked = braked or c.model.clip == "Stop"
	_ok("letting go at full speed brakes", braked, "")

	# standing around
	await _at(Vector3(0, 0.9, 5))
	yard.phase = "countdown"
	yard.countdown = 9.0
	var seen := {}
	for i in 900:
		await get_tree().process_frame
		seen[c.fidget] = true
	_ok("something to do before the start", seen.size() >= 3, str(seen.keys()))
	c.emote("Dance")
	await _steps(4)
	_ok("the player picks an emote", c.model.clip == "Dance", c.model.clip)
	yard.countdown = 0.3
	await _steps(4)
	var ready := c.model.clip
	yard.phase = "play"
	await _steps(4)
	_ok("crouches for the start and lets go", ready == "JumpStart" and c.model.clip != "JumpStart", "%s, %s" % [ready, c.model.clip])

	# the camera cuts to a new place
	var cam := FollowCam.new()
	add_child(cam)
	cam.snap(Vector3.ZERO, 0.0)
	cam.cut(Vector3(40, 0, 0), 0.0)
	_ok("the camera cuts", cam.global_position.distance_to(Vector3(40, 0, 0)) < 13.0, "%.1f m away" % cam.global_position.distance_to(Vector3(40, 0, 0)))
	cam.queue_free()
	_ok("only the player shows through walls", c.model.mesh.material_overlay != null and MascotModel.new().mesh.material_overlay == null, "")

	# bounce pad keeps its height
	await _at(Vector3(20, 1.3, 0))
	var top := 0.0
	for i in 90:
		await get_tree().physics_frame
		top = maxf(top, c.global_position.y)
	_ok("bounce pads throw as high as before", absf(top - (0.3 + 0.85 + 17.0 * 17.0 / 60.0)) < 0.5, "%.2f m" % top)
	_ok("the camera hears about it", yard.jolts.has("bounce") and yard.jolts.has("dive"), str(yard.jolts.slice(0, 6)))

	# lean settles again
	await _at(Vector3(0, 0.9, 5))
	c.input.z = -1.0
	var most := 0.0
	for i in 40:
		await get_tree().physics_frame
		await get_tree().process_frame
		most = maxf(most, c.model.lean.length())
	c.input.z = 0.0
	await _steps(120)
	_ok("the body leans when it starts and stands still again", most > 0.08 and c.model.lean.length() < 0.03, "%.2f -> %.3f rad" % [most, c.model.lean.length()])

	# sounds: every name the game plays exists
	var missing := []
	for n in Sfx.SFX:
		if not Sfx.streams.has(n) or Sfx.streams[n].size() != Sfx.SFX[n]:
			missing.append(n)
	for n in Sfx.TRACKS:
		if not Sfx.music_streams.has(n) or not Sfx.music_streams[n].loop:
			missing.append(n)
	var re := RegEx.create_from_string("Sfx\\.(play|voice)\\(\"([a-z_]+)\"")
	for dir in ["res://scripts", "res://scripts/ui", "res://scripts/courses"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for m in re.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
					var n: String = ("v_" if m.get_string(1) == "voice" else "") + m.get_string(2)
					if not Sfx.SFX.has(n):
						missing.append(f + ":" + n)
	_ok("every sound exists", missing.is_empty(), str(missing))
	print("FEEL TEST ", "PASS" if failed == 0 else "%d FAILED" % failed)
	get_tree().quit(failed)

var head_at := Vector3.ZERO

func _process(_dt: float) -> void:
	if c and c.model:
		var skel := c.model.skeleton
		head_at = (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("head"))).origin

func _ok(what: String, good: bool, detail: String) -> void:
	if not good:
		failed += 1
	print("%s  %s  (%s)" % ["ok  " if good else "FAIL", what, detail])

func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _at(p: Vector3) -> void:
	c.reset_state()
	c.collision_layer = Kit.L_CHAR
	c.collision_mask = Kit.L_WORLD | Kit.L_CHAR | Kit.L_OBST
	c.pending_tp = p
	c.hit_immune = 0.0
	await _steps(12)

func _jump(hold: bool) -> float:
	await _at(Vector3(0, 0.9, 5))
	var y0 := c.global_position.y
	c.input.jump = true
	c.input.hold = true
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
		if i == 4:
			c.input.hold = hold
		top = maxf(top, c.global_position.y - y0)
	c.input.hold = true
	return top

func _tumble(press: bool) -> float:
	await _at(Vector3(0, 0.9, 15))
	c.knock(Vector3(0, 5, -9), true)
	var t := 0.0
	await _steps(2)
	while c.state == "tumble" and t < 5.0:
		if press:
			c.input.jump = true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t
