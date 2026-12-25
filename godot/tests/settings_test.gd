extends Node
## Checks key changes, reduced motion and the show director.
## godot --headless --path godot res://tests/settings_test.tscn

var bad := 0

func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	bad += 0 if ok else 1

func press(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code as Key
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame

func _ready() -> void:
	UIKit.load_fonts()
	var before: Dictionary = G.data.duplicate(true)
	var pad := TouchControls.new()
	add_child(pad)
	G.set_setting("keys", {})
	await press(KEY_SPACE)
	check(pad.jump, "space jumps by default")
	pad.reset()
	G.set_key("jump", KEY_J)
	await press(KEY_SPACE)
	check(not pad.jump, "space no longer jumps after the change")
	await press(KEY_J)
	check(pad.jump, "J jumps after the change")
	G.set_key("dive", KEY_J)
	check(G.key_for("jump") == KEY_SHIFT and G.key_for("dive") == KEY_J, "taking a used key swaps the two")
	G.write_save()
	G.load_save()
	check(G.key_for("dive") == KEY_J, "keys survive saving and loading")

	G.set_setting("large_text", true)
	G.data.settings.large_text = false
	G.load_save()
	check(G.setting("large_text"), "large text survives saving and loading")
	G.set_setting("large_text", false)

	var cam := FollowCam.new()
	add_child(cam)
	G.set_setting("reduce_motion", true)
	cam.shake(1.0)
	check(cam.shake_amt == 0.0, "reduced motion stops the camera shake")
	cam.start_flyover([Vector3(0, 9, 30), Vector3(0, 9, 0), Vector3(0, 9, -30)] as Array[Vector3], 4.0)
	var p := cam.global_position
	cam.follow(1.0, Vector3.ZERO)
	check(cam.global_position.distance_to(p) < 0.1, "reduced motion keeps the intro camera still")
	G.set_setting("reduce_motion", false)
	cam.shake(1.0)
	check(cam.shake_amt == 1.0, "shake works with reduced motion off")

	var seen := {}
	for kind in G.SHOWS:
		var ok := true
		for i in 500:
			var plan := G.plan_show(kind)
			var used := {}
			var last := ""
			for k in plan.size():
				var id: String = plan[k].id
				var fam: String = Courses.info(id).type
				seen[id] = true
				ok = ok and not used.has(id) and (k == plan.size() - 1) == (fam == "final")
				if G.SHOWS[kind].weights.size() > 1:
					ok = ok and fam != last
				if fam != "final":
					ok = ok and G.SHOWS[kind].weights.has(fam)
				used[id] = true
				last = fam
		check(ok, "500 plans of the %s follow the rules" % kind)
	check(seen.size() == Courses.all().size(), "all %d rounds come up in some show" % Courses.all().size())
	G.data = before
	G.write_save()
	print("RESULT ", "PASS" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(bad)
