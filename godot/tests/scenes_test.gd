extends Node
## Plays the scenes between the rounds: pictures at the given times, or only the checks.
##   godot --path . res://tests/scenes_test.tscn -- out.png stand 0.5,2,4,7 32      (stand, out or crown; number of racers)
##   godot --headless --fixed-fps 60 --path . res://tests/scenes_test.tscn

var main
var bad := 0
var played := ""                # another round to come from: the scene stays in its world

func check(what: String, good: bool, detail := "") -> void:
	bad += 0 if good else 1
	print("%s  %s  %s" % ["ok  " if good else "FAIL", what, detail])

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(11)
	played = a[4] if a.size() > 4 else ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.state == "boot":
		await get_tree().process_frame
	await get_tree().process_frame
	if a.size() >= 3:
		await _pictures(a[0], a[1], a[2].split(","), int(a[3]) if a.size() > 3 else 32)
	else:
		await _checks()
	get_tree().quit(bad)

## A round that has just ended. what: stand (the player is through), out, or crown (the player won the final).
func _over(what: String, n: int) -> void:
	main._start({"kind": "classic", "practice": false, "plan": [{"id": (played if played != "" else "whirly") if what != "crown" else "summit", "target": maxi(1, int(n * 0.6)), "final": what == "crown"}, {"id": "summit", "target": 1, "final": true}]})
	main.autoplay = true
	var r: Round = main.rnd
	for c: Contestant in r.contestants.duplicate():
		if r.contestants.size() > n and c != main.player:
			r.contestants.erase(c)
			c.hide_out()
	r.phase = "play"
	main._begin_play()
	r.phase = "play"
	await get_tree().physics_frame
	var list: Array = r.contestants.filter(func(c): return c != main.player)
	if what != "out":
		list.push_front(main.player)
	else:
		list.push_back(main.player)
	for c in list:
		if r.qualified.size() < r.target:
			r.qualify(c)
		elif c.status == "active":
			r.eliminate(c, true)
	r.phase = "over"
	var t0 := Time.get_ticks_usec()
	main._on_round_end()
	print("SCENE %s set up in %.0f ms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])

func _pictures(out: String, what: String, times: PackedStringArray, n: int) -> void:
	await _over(what if what != "rewards" else "stand", maxi(n, 8))
	var sheet: Image
	var cols := mini(4, times.size())
	if what == "rewards":
		main.show.won = n == 1
		main.to_rewards()
	var t0: float = main.clock
	for i in times.size():
		while (main.scene.t if main.scene else main.clock - t0) < float(times[i]):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if times.size() > 2:
			im.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		if sheet == null:
			sheet = Image.create(im.get_width() * cols, im.get_height() * ceili(times.size() / float(cols)), false, Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i % cols * im.get_width(), i / cols * im.get_height()))
	sheet.save_png(out)
	print("SCENE pictures %s, %d draw calls, %d thousand triangles" % [out, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func _wait(seconds: float) -> void:
	var t0: float = main.scene.t
	while main.scene and main.scene.t - t0 < seconds:
		await get_tree().process_frame

## Everybody has their own model back, the right way up and visible.
func _whole(list: Array) -> bool:
	return list.all(func(c): return c.model.get_parent() == c and c.model.visible and c.model.position.length() < 0.6)

func _in_view(p: Vector3) -> bool:
	if main.cam.is_position_behind(p):
		return false
	var at: Vector2 = main.cam.unproject_position(p) / get_viewport().get_visible_rect().size
	return at.x > 0.03 and at.x < 0.97 and at.y > 0.03 and at.y < 0.97

func _checks() -> void:
	for n in [32, 20, 7, 2]:
		await _over("stand", n)
		var sc: Interlude = main.scene
		var all: Array = main.show.all
		var out: Array = sc.cast.filter(func(a): return a.out)
		check("%d racers: everybody is on the stand" % n, sc.cast.size() == n and out.size() == n - main.rnd.qualified.size(), "%d out" % out.size())
		var close := INF
		for i in n:
			for j in i:
				close = minf(close, sc.cast[i].home.distance_to(sc.cast[j].home))
		check("%d racers: nobody stands in anybody" % n, close > 1.3, "%.2f m" % close)
		await _wait(2.9)
		var seen: int = sc.cast.filter(func(a): return _in_view(a.m.global_position)).size()
		check("%d racers: all in the picture" % n, seen == n, str(seen))
		await _wait(sc.done_at - sc.t + 2.0)
		check("%d racers: the plates throw off the right ones" % n, sc.told and sc.left == main.rnd.qualified.size() and out.all(func(a): return a.m.position.y > a.home.y + 1.0) and sc.cast.all(func(a): return a.out or a.m.position == a.home), "%d left after %.1f s" % [sc.left, sc.done_at])
		check("%d racers: the player is in the picture at the end" % n, _in_view(main.player.model.global_position))
		check("the title is up", main.ui.screens.results.get_meta("parts").head.modulate.a == 1.0)
		main.results_continue()
		check("%d racers: everybody has their body back" % n, main.scene == null and _whole(all) and main.state == "intro", main.state)
		main.to_menu()

	# out: the camera goes with the parachute
	await _over("out", 32)
	await _wait(12.0)
	check("out: the player hangs under the parachute, in the picture", main.player.model.position.y > 5.0 and _in_view(main.player.model.global_position), "%.1f m up" % main.player.model.position.y)
	main.results_continue()
	check("out: on to the rewards", main.state == "rewards" and main.scene == null and _whole(main.show.all))
	main.play_again()
	check("a new show starts from there", main.state == "intro" and main.rnd.contestants.size() == 32 and _whole(main.rnd.contestants))

	# pressing on at once
	await _over("stand", 32)
	main.results_continue()
	check("skipping at once", main.state == "intro" and main.scene == null and _whole(main.show.all))
	await _over("stand", 32)
	await _wait(3.6)
	main.to_menu()
	check("leaving in the middle", main.state == "menu" and main.scene == null)

	# the winner
	await _over("crown", 6)
	var s2: Interlude = main.scene
	check("the winner's scene has everybody", s2.kind == "crown" and s2.cast.size() == 6 and s2.friends.size() == 5)
	var lost := 0
	while s2.t < Interlude.CATCH + 1.5:
		await get_tree().process_frame
		if s2.t > Interlude.ERUPT and not _in_view(main.player.model.global_position):
			lost += 1
	check("the camera never loses the winner", lost == 0, "%d pictures" % lost)
	var gap := s2.trophy.global_position.distance_to(Interlude.over_hands(main.player.model))
	check("the trophy is in the hands", s2.caught and gap < 0.2 and _in_view(s2.trophy.global_position), "%.2f m" % gap)
	var jump := 0.0
	var before: Vector3 = main.cam.global_position
	for i in 600:
		await get_tree().process_frame
		jump = maxf(jump, before.distance_to(main.cam.global_position))
		before = main.cam.global_position
	check("the camera moves calmly afterwards", jump < 0.12, "%.3f m per picture" % jump)
	main.to_rewards()
	await get_tree().create_timer(0.5).timeout
	check("the hero shows the trophy at the rewards", main.menu_trophy != null and main.menu_trophy.visible)
	main.to_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	check("and puts it away in the menu", not main.menu_trophy.visible)

	# reduced motion: still pictures
	var was = G.data.settings.reduce_motion
	G.data.settings.reduce_motion = true
	await _over("stand", 32)
	var spots := {}
	while main.scene.t < 9.0:
		await get_tree().process_frame
		spots[main.cam.global_position.snappedf(0.5)] = true
	check("reduced motion: the camera only cuts", spots.size() <= 8, "%d places" % spots.size())
	G.data.settings.reduce_motion = was
	main.to_menu()
	print("SCENES TEST ", "PASS" if bad == 0 else "%d FAILED" % bad)
