extends Node
## Plays the introduction like a new player would, with the stick and the buttons, and checks what the card says.
##   godot --headless --fixed-fps 60 --path . res://tests/school_test.tscn
##   godot --path . res://tests/school_test.tscn -- out.png        (also takes pictures; needs a renderer)

var main
var bad := 0
var pics := ""
var shot := 0

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false

func snap(what: String) -> void:
	if pics == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pics.get_basename() + "_" + what + ".png")

func words() -> String:
	var parts: Dictionary = main.ui.school.get_meta("parts")
	return "%s | %s | %s" % [parts.head.text, parts.word.text, parts.text.text.replace("\n", " ")]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pics = a[0]
	var kept: Dictionary = G.data.duplicate(true)
	G.data.progress = {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0, "learned": false}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await until(func(): return main.state == "menu", 10.0)
	await get_tree().create_timer(0.5).timeout
	check("a new player is offered the introduction", main.ui.current == "confirm")
	await snap("offer")
	var two: Array = main.ui.screens.confirm.get_meta("buttons")
	two[0].pressed.emit()
	check("it can be put off, and is not offered again", main.ui.current == "menu" and G.data.progress.learned)
	var touch: TouchControls = main.ui.controls
	touch.show_touch = true

	var goals: Dictionary = G.data.goals.duplicate(true)
	main.start_school()
	var c: Contestant = main.player
	var course = main.rnd.course
	check("starts at once, with a coach and nobody else", main.state == "round" and main.rnd.phase == "play" and main.rnd.contestants.size() == 2)
	var coach: Contestant = main.rnd.contestants[1]
	await get_tree().create_timer(0.6).timeout
	touch._layout()
	check("first only the stick is there", touch.hint == "stick" and touch.buttons.jump.rect.size.x == 0.0, words())
	await snap("run")
	# the coach waits for somebody who stands still
	await get_tree().create_timer(4.0).timeout
	check("the coach waits", course.lead == 0 and coach.global_position.z > -27.0, "at %.1f" % coach.global_position.z)

	var seen := {0: words()}
	var falls := 0
	var again := false
	var t := 0.0
	var last := 0
	var said := {}
	while main.rnd and main.rnd.phase == "play" and t < 90.0 and c.stats.falls < 12:
		var p := c.global_position
		var i: int = course.step
		if i != last:
			last = i
			await get_tree().create_timer(0.35).timeout
			seen[i] = words()
			await snap(["run", "jump", "dive", "climb", "dodge", "bounce"][i])
			# fall into the first gap on purpose, twice
			if i == 1:
				for n in 2:
					c.pending_tp = Vector3(0, -3, -27)
					await until(func(): return c.stats.falls > n and c.fall_t == 0.0 and c.global_position.y > 0.5, 4.0)
					await get_tree().create_timer(0.3).timeout
				falls = c.stats.falls
				again = main.ui.school.get_meta("parts").more.visible
				var back := coach.global_position.z
				await get_tree().create_timer(1.0).timeout
				check("after two falls the coach comes back and shows it again", back > -26.0 and course.lead == 1, "at %.1f" % back)
		if i == 5 and not said.has("all"):
			said.all = true
			touch._layout()
			check("in the end every button is there", touch.buttons.values().slice(0, 4).all(func(b): return b.rect.size.x > 0.0))
		# run like a player: with the stick, relative to the camera
		var go := Vector3(clampf(-p.x, -0.5, 0.5), 0, -1)
		touch.move = Vector2(go.x * main.cam.right().x + go.z * main.cam.right().y, go.x * main.cam.forward().x + go.z * main.cam.forward().y)
		# wait for the coach before the harder ones
		if i in [2, 3] and course.lead <= i and p.z < [0, 0, -45.0, -62.5][i] + 0.6 and coach.global_position.distance_to(p) < 6.0:
			touch.move = Vector2.ZERO
		if c.grounded:
			for e in [-25.2, -35.6, -51.7, -69.6]:
				if p.z < e and p.z > e - 1.2:
					touch.jump = true
		if i == 2 and not c.grounded and p.z < -54.0 and c.linear_velocity.y < 2.0:
			touch.dive = true
		touch.jump_held = true
		touch.grab = i == 3
		if OS.has_environment("WOB_DEBUG") and int(t * 60) % 30 == 0:
			print("  t=%.1f lesson %d you %.1v %s coach %.1v %s lead %d" % [t, i, p, c.state, coach.global_position, coach.state, course.lead])
		if i == 4 and p.z < -78 and c.grounded and c.state == "normal":
			var bar: Dictionary = main.rnd.kit.hazards[0]
			for tau in [0.08, 0.16, 0.24]:
				if Kit.occupies(bar, p + Vector3(0, -0.2, -8.0 * tau), main.rnd.kit_time() + tau, 0.65):
					touch.jump = true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	print("  %.0f s, %d falls, %d knocks, lesson %d, coach at lesson %d, falls of the coach %d" % [t, c.stats.falls, c.stats.knocks, course.step + 1, course.lead + 1, coach.stats.falls])
	for i in seen:
		print("  ", i + 1, "  ", seen[i])
	check("more help after a fall", again and falls >= 2)
	check("all six lessons can be done with the stick and the buttons", main.rnd.phase == "over" and c.status == "qualified" and seen.size() == 6)
	check("the coach manages every move", coach.stats.falls <= 1 and course.lead == 5, "lesson %d, %d falls" % [course.lead + 1, coach.stats.falls])
	await get_tree().create_timer(0.7).timeout
	await snap("done")
	await until(func(): return main.state == "menu", 6.0)
	await get_tree().create_timer(0.4).timeout
	check("then the first show is offered", main.ui.current == "confirm")
	await snap("ready")
	check("it counts for nothing", G.data.progress.xp == 0 and G.data.progress.shows == 0 and G.data.goals == goals)
	two[1].pressed.emit()
	check("and starts with one press", main.state == "intro" and main.rnd.contestants.size() == 32 and main.show.kind == "quick")

	# the words fit the keyboard and the gamepad too
	touch.show_touch = false
	main.start_school()
	var texts := []
	for pad in [false, true]:
		touch.pad = pad
		main.rnd.course.step = 2
		await get_tree().create_timer(0.4).timeout
		texts.append(words())
		await snap("pad" if pad else "keys")
	check("names the keys and the gamepad's buttons", "SHIFT" in texts[0] and "SPACE" in texts[0] and "A first, then X" in texts[1], str(texts))
	main.to_menu()
	check("skipping leads to the menu", main.state == "menu" and main.ui.current == "menu" and main.rnd == null)
	main.start_practice("whirly")
	main.intro_t = 0.02
	await until(func(): return main.state == "round", 3.0)
	touch.show_touch = true
	main.ui.update_hud(main.rnd, 0, 1, true)
	touch._layout()
	check("nothing of it stays behind in other rounds", not main.ui.school.visible and main.ui.top_row.visible and touch.hint == "" and touch.buttons.grab.rect.size.x > 0.0)
	G.data = kept
	G.write_save()
	print("SCHOOL TEST ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	get_tree().quit(0 if bad == 0 else 1)
