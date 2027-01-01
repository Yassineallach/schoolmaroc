extends Node
## What fingers and the phone itself do to the running game: several fingers at once, a finger that was down before the
## controls appeared, taps in the pause menu, the Back button, the app sent to the background, clicking twice.
##   godot --headless --fixed-fps 60 --path . res://tests/hands_test.tscn

var main
var bad := 0

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call():
			return true
		await get_tree().process_frame
	return false

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func touch(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await frames(2)

func drag(i: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * at
	e.relative = by
	Input.parse_input_event(e)
	await frames(2)

func tap(i: int, at: Vector2) -> void:
	await touch(i, at, true)
	await touch(i, at, false)

func play(id := "whirly", kind := {}) -> void:
	main._start({"kind": "classic", "practice": false, "plan": [{"id": id, "target": 20, "final": false}, {"id": "summit", "target": 1, "final": true}]}.merged(kind, true))

func go() -> void:
	main.intro_t = 0.02
	await until(func(): return main.state == "round", 3.0)
	main.rnd.countdown = 0.05
	await until(func(): return main.rnd.phase == "play", 3.0)

func mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func find(text: String, under: Node) -> Button:
	for b: Button in under.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var saved: Dictionary = G.data.duplicate(true)
	G.data.progress.learned = true
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE          # like in the game, where nothing above it runs on in a pause
	add_child(main)
	await until(func(): return main.state == "menu", 5.0)
	var ui = main.ui
	var con: TouchControls = ui.controls
	con.show_touch = true

	# a thumb that rests on the stick while the course is still being shown
	play()
	await frames(5)
	await touch(0, Vector2(150, 560), true)
	await go()
	await drag(0, Vector2(150, 480), Vector2(0, -80))
	check("a thumb that was down before GO steers", con.move.y > 0.5, str(con.move))
	await touch(0, Vector2(150, 480), false)
	check("and lets go again", con.move == Vector2.ZERO, str(con.move))

	# the pause button while the other thumb steers
	await touch(0, Vector2(150, 560), true)
	await drag(0, Vector2(150, 480), Vector2(0, -80))
	await tap(1, mid(ui.pause_btn))
	check("the pause button works with a thumb on the stick", get_tree().paused and ui.current == "pause")
	await touch(0, Vector2(150, 480), false)
	if not get_tree().paused:
		main.pause()
	await frames(3)

	# taps in the pause menu are not meant for the racer
	await tap(0, con.buttons.jump.rect.get_center())
	await tap(0, con.buttons.dive.rect.get_center())
	await touch(0, Vector2(150, 560), true)
	check("the pause menu keeps the controls quiet", not con.jump and not con.dive and con.stick_touch < 0, "jump %s dive %s stick %d" % [con.jump, con.dive, con.stick_touch])
	await touch(0, Vector2(150, 560), false)
	await tap(0, mid(find("RESUME", ui.screens.pause)))
	check("RESUME goes on", not get_tree().paused and main.state == "round")
	await touch(0, Vector2(150, 560), true)
	await drag(0, Vector2(150, 480), Vector2(0, -80))
	check("the stick works after the pause", con.move.y > 0.5)
	await touch(0, Vector2(150, 480), false)

	# two buttons at once
	await touch(0, con.buttons.grab.rect.get_center(), true)
	await touch(1, con.buttons.jump.rect.get_center(), true)
	check("two buttons at once", con.grab and con.jump_held)
	await touch(0, Vector2(900, 300), false)
	await touch(1, Vector2(900, 300), false)
	check("letting go somewhere else still lets go", not con.grab and not con.jump_held)

	# the app goes to the background and comes back
	main.notification(NOTIFICATION_APPLICATION_PAUSED)
	await frames(3)
	check("the game pauses in the background", get_tree().paused and ui.current == "pause")
	# Back: from the pause back into the game, and from the game into the pause
	check("the phone's Back button does not close the game", not get_tree().quit_on_go_back)
	main._back()
	await frames(2)
	check("Back in the pause goes on", not get_tree().paused)
	main._back()
	await frames(2)
	check("Back in a round pauses", get_tree().paused)
	main.resume()

	# quitting near the end: no hurried music in the menu
	main.show.practice = true
	Sfx.hurry(true)
	main.pause()
	main.quit_show()
	await frames(3)
	check("the music is calm again in the menu", Sfx.want_tempo == 1.0)

	# every screen: Back always leads somewhere and ends in the menu
	for n in ["goals", "shows", "practice", "settings", "keys", "league", "cabinet", "customize"]:
		main.to_menu()
		if n == "customize":
			main.open_customize()
		elif n == "settings":
			ui.open_settings("menu")
		else:
			ui.show_screen(n)
		var steps := 0
		while ui.current != "menu" and steps < 4:
			main._back()
			await frames(2)
			steps += 1
		check("Back leads from %s to the menu" % n, ui.current == "menu", "%d steps" % steps)

	# a double tap on a button that ends something
	play()
	await frames(3)
	await go()
	main.show.idx = 0
	main.rnd.eliminate(main.player)
	main.rnd.end()
	await until(func(): return main.state == "results", 6.0)
	var shows: int = G.data.progress.shows
	var b := find("SEE REWARDS", ui.screens.results)
	check("results offer the rewards", b != null)
	await tap(0, mid(b))
	check("whoever still hammers on JUMP does not skip the results", main.state == "results", main.state)
	await frames(70)
	for i in 4:
		await tap(0, mid(b) if is_instance_valid(b) else Vector2(1100, 640))
	check("a double tap counts one show and stays on the rewards", G.data.progress.shows == shows + 1 and main.state == "rewards", "%d %s" % [G.data.progress.shows - shows, main.state])
	main._back()
	await frames(3)
	check("Back leads from the rewards to the menu", ui.current == "menu")
	main._back()
	await frames(3)
	check("Back in the menu asks first", ui.current == "confirm")
	main._back()
	await frames(3)
	check("and Back again stays", ui.current == "menu")

	# a phone with a hole for the camera on the left
	ui._keep_clear(Vector4(80, 0, 40, 20))
	play()
	await go()
	await frames(3)
	check("buttons stay clear of the camera hole", ui.pause_btn.get_global_rect().position.x >= 80.0 and con.get_global_transform() * con.buttons.jump.rect.end <= ui.get_viewport().get_visible_rect().size - Vector2(40, 20), str(ui.pause_btn.get_global_rect()))
	check("dark backgrounds still reach the edges", ui.screens.pause.get_child(0).get_global_rect().position.is_zero_approx() and ui.tags.get_global_rect().position.is_zero_approx())
	await touch(0, con.get_global_transform() * con.buttons.jump.rect.get_center(), true)
	check("buttons are hit where they are drawn", con.jump_held)
	await touch(0, Vector2(900, 300), false)
	ui._keep_clear()
	main.to_menu()

	G.data = saved
	G.write_save()
	print("HANDS ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().paused = false
	get_tree().quit(1 if bad else 0)
