extends Node
## Somebody who presses everything: taps any button on the screen, plays with two thumbs, sends the app to the background,
## presses Back. Watches for states nobody gets out of.
##   godot --headless --fixed-fps 60 --path . res://tests/chaos_test.tscn -- [seconds] [seed]
var main
var bad := {}
var seen := {}
var dull := 0.0
var last := ""

func note(what: String, info := "") -> void:
	if not bad.has(what):
		bad[what] = [0, info]
		print("FAIL  %s  %s" % [what, info])
	bad[what][0] += 1

func send(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_tree().root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	var secs := float(a[0]) if a.size() > 0 else 300.0
	seed(int(a[1]) if a.size() > 1 else 3)
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE          # like in the game, where nothing above it runs on in a pause
	add_child(main)
	while main.state == "boot":
		await get_tree().process_frame
	main.ui.controls.show_touch = true
	var t := 0.0
	var size: Vector2 = main.ui.root.size
	var down := [false, false]
	var at := [Vector2.ZERO, Vector2.ZERO]
	while t < secs:
		for f in randi_range(2, 14):
			await get_tree().process_frame
			t += 1.0 / 60.0
			# no patience for the flights before a round and the waiting in it
			if main.state == "intro" and randf() < 0.01:
				main.intro_t = 0.02
		var ui = main.ui
		if ui.controls.enabled and ui.current == "" and randf() < 0.85:
			var i := randi() % 2
			if down[i]:
				if randf() < 0.5:
					var e := InputEventScreenDrag.new()
					e.index = i
					e.relative = Vector2(randf_range(-60, 60), randf_range(-60, 60))
					at[i] += e.relative
					e.position = get_tree().root.get_final_transform() * at[i]
					Input.parse_input_event(e)
				else:
					down[i] = false
					send(i, at[i], false)
			else:
				down[i] = true
				at[i] = Vector2(randf() * size.x, randf() * size.y)
				if randf() < 0.5:
					at[i] = ui.controls.buttons.values().pick_random().rect.get_center()
				send(i, at[i], true)
		else:
			for i in 2:
				if down[i]:
					down[i] = false
					send(i, at[i], false)
			var r := randf()
			if r < 0.03:
				main.notification([NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT].pick_random())
			elif r < 0.07:
				main._back()
			elif main.state != "round" or ui.current != "" or r < 0.12 or ui.spec_bar.visible or ui.hud.get_node("Elim").visible:
				var list: Array = []
				for b: BaseButton in ui.root.find_children("*", "BaseButton", true, false):
					if b.is_visible_in_tree() and not b.disabled and Rect2(Vector2.ZERO, size).has_point(b.get_global_rect().get_center()):
						list.append(b)
				if not list.is_empty():
					var b: BaseButton = list.pick_random()
					# seldom leave a show, or nobody would ever see the end of one
					if b is Button and b.text in ["QUIT SHOW", "LEAVE SHOW", "LEAVE"] and randf() < 0.8:
						continue
					var p := b.get_global_rect().get_center()
					send(0, p, true)
					await get_tree().process_frame
					send(0, p, false)
					await get_tree().process_frame
		# rounds end sooner or later; help a little
		if main.rnd and main.rnd.phase == "play" and randf() < 0.004:
			if randf() < 0.7:
				main.rnd.qualify(main.player)
			main.rnd.end()
		look()
	for s in seen:
		print("SEEN  %-28s %d" % [s, seen[s]])
	print("CHAOS ", "PASS" if bad.is_empty() else "FAIL %s" % bad)
	get_tree().paused = false
	get_tree().quit(1 if not bad.is_empty() else 0)

func look() -> void:
	var ui = main.ui
	var where := "%s/%s" % [main.state, ui.current]
	seen[where] = seen.get(where, 0) + 1
	dull = dull + 1 if where == last else 0
	last = where
	if ui.current == "confirm" and main.state == "menu" and ui.screens.confirm.find_children("*", "Button", true, false).any(func(b): return b.text == "LEAVE"):
		ui.screens.confirm.get_meta("no").call()          # this LEAVE would end the test
	if get_tree().paused and not ui.current in ["pause", "settings", "keys", "confirm"]:
		note("paused without a pause menu", where)
	if not get_tree().paused and ui.current == "pause":
		note("pause menu without a pause", where)
	if main.state in ["menu", "rewards"] and (main.rnd or main.scene):
		note("a round goes on behind the menu", where)
	if main.state in ["menu", "rewards"] and (Engine.time_scale != 1.0 or Engine.physics_ticks_per_second != 60):
		note("time runs wrong in the menu", "%s %s" % [Engine.time_scale, Engine.physics_ticks_per_second])
	if main.state != "round" and main.state != "intro" and ui.hud.visible:
		note("game buttons outside a round", where)
	if main.state == "round" and ui.current == "" and not ui.hud.visible:
		note("round without its display", where)
	if main.state == "round" and ui.current == "" and main.player.status == "active" and not ui.controls.enabled and main.rnd.phase == "play":
		note("still in, but the controls are off", where)
	if main.menu_stage.visible and main.state in ["round", "intro"]:
		note("the menu stage stands in the course", where)
	if main.state == "menu" and ui.current == "":
		note("menu without a screen", where)
	if dull > 900:
		note("nothing changes any more", where)
		dull = 0
	var p: Vector3 = main.player.global_position if main.player.is_inside_tree() else Vector3.ZERO
	if not p.is_finite() or p.length() > 2000.0:
		note("the player is nowhere", str(p))
