## A random tapper on the real interface: presses visible buttons and tokens, types digits
## (often the solution, so runs move on), and checks after every tap that the state is sane.
##   godot --path . res://tests/monkey.tscn -- <seed> <seconds> [ads]
## "ads": with a pretend ad SDK whose ads load, fail, open and close at random.
## Prints FAULT lines; script errors show in the engine log.
extends Node

const Layout = preload("res://tests/layout_check.gd")

var ui
var rng := RandomNumberGenerator.new()
var trail: Array = []
var faults := {}
var taps := 0
var phases := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[0]) if a.size() > 0 else 1
	var secs := float(a[1]) if a.size() > 1 else 45.0
	Game.settings["intro_done"] = true
	Game.settings["speed"] = 4.0
	Game.run = null
	ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	await get_tree().create_timer(0.5).timeout
	if a.size() > 2 and a[2] == "ads":
		_fake = preload("res://tests/fake_ads.gd").new()
		Ads.start(_fake, "user://ads_monkey.json")
		Ads.set_process(true)
	var end := Time.get_ticks_msec() + int(secs * 1000)
	var busy_since := 0
	while Time.get_ticks_msec() < end:
		if ui.busy or _wiping():
			if busy_since == 0:
				busy_since = Time.get_ticks_msec()
			if Time.get_ticks_msec() - busy_since > 25000:
				_fault("busy for ever")
				break
			await get_tree().process_frame
			continue
		busy_since = 0
		_act()
		for i in 3:
			await get_tree().process_frame
		_check()
	if _fake != null:
		print("ADS shown: ", _fake.shows, ", requests: ", _fake.requests.values().map(func(r): return r.size()), ", two at once: ", _fake.overlapped)
	print("MONKEY seed %d: %d taps, phases %s, %d faults" % [rng.seed, taps, phases, faults.size()])
	get_tree().quit()


var _fake = null


func _act() -> void:
	if _fake != null:
		_fake.time += rng.randi() % 60000
		_fake.fill = rng.randf() < 0.8
		_fake.outcome = ["watch", "early", "fail", "silent", "lost"][rng.randi() % 5]
		Ads.limits.data["first_open"] = 0.0
		Ads.limits.data["day"] = ""
		Ads.limits.session_shown = 0
		if Ads.showing():
			Ads._notification(NOTIFICATION_APPLICATION_RESUMED)
			_fake.time += 9000
			Ads.tick()
			if Ads.showing() or get_tree().paused:
				_fault("stuck in an ad")
	var run = Game.run
	phases[run.phase if run else "menu"] = int(phases.get(run.phase if run else "menu", 0)) + 1
	if run and run.phase == "round" and ui.overlay == null and ui.targeting.is_empty() and rng.randf() < 0.6:
		var open: Array = run.open_lines()
		if not open.is_empty():
			if rng.randf() < 0.4:
				ui._select_line(open[rng.randi() % open.size()])
			if ui.sel_line >= 0:
				for c in run.grid.lines[ui.sel_line]["cells"]:
					if not run.grid.tiles.has(c):
						ui.sel_cell = c
						ui.do_action({"type": "write", "digit": run.grid.solution[c]})
			if run.money < 5000 and rng.randf() < 0.05:
				run.money += 40          # enough to try the shops
			if rng.randf() < 0.1:
				run.score = maxi(run.score, run.requirement - 1)   # let Challenges be won
			_note("submit")
			ui.do_action({"type": "submit"})
			taps += 1
			return
	var from: Node = ui.overlay if ui.overlay != null else ui
	if ui.overlay != null and rng.randf() < 0.35:
		for b in ui.overlay.find_children("*", "Button", true, false):
			if b.text in ["Back", "Skip"] and not b.disabled:
				_note("button '%s'" % b.text)
				b.pressed.emit()
				return
	var list: Array = []
	_collect(from, list)
	if list.is_empty():
		_fault("nothing to tap in %s" % (run.phase if run else "menu"))
		return
	var n: Control = list[rng.randi() % list.size()]
	taps += 1
	if n is Button:
		_note("button '%s'" % n.text.replace("\n", " "))
		n.pressed.emit()
	else:
		_note("token %s '%s'" % [n.kind, n.title])
		n.tapped.emit(n)


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem and not c.visible:
			continue
		if c is Button and not c.disabled and c.text not in ["QUIT", "Quit"]:
			out.append(c)
		elif c.has_signal("tapped") and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(c)
		_collect(c, out)


func _note(what: String) -> void:
	trail.append(what)
	if trail.size() > 8:
		trail.pop_front()
	print("TAP ", what)


func _fault(what: String) -> void:
	if not faults.has(what):
		faults[what] = true
		print("FAULT ", what, "   after: ", trail)


func _check() -> void:
	var run = Game.run
	if run == null:
		return
	if run.modifiers.size() > 0 and run.relic_count() > run.params["mod_slots"]:
		_fault("more Relics than slots: %d/%d" % [run.relic_count(), run.params["mod_slots"]])
	if run.money < 0 and not run.has_relic("negative_balance"):
		_fault("money below zero")
	if run.phase == "round" and not ui.busy:
		if run.plays_left < 0 or run.rewrites_left < 0:
			_fault("negative Plays or Rewrites")
	# Save and load must give the same run.
	if taps % 25 == 0:
		var a: Dictionary = run.to_dict()
		var back = run.get_script().from_dict(Game.catalog, JSON.parse_string(JSON.stringify(a)))
		if back == null:
			_fault("a save did not load")
		else:
			_diff(a, back.to_dict(), run.phase)


## The first few places where two saves differ: values, or whole numbers that became decimals.
func _diff(a, b, path: String) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				_fault("save loses %s.%s" % [path, k])
			else:
				_diff(a[k], b[k], "%s.%s" % [path, k])
	elif a is Array and b is Array:
		if a.size() != b.size():
			_fault("save changes the length of %s" % path)
			return
		for i in a.size():
			_diff(a[i], b[i], path + "[]")
	elif a is int and b is float:
		_fault("save turns a whole number into a decimal: %s" % path)
	elif (a is String or a is StringName) and (b is String or b is StringName):
		if str(a) != str(b):
			_fault("save changes %s" % path)
	elif typeof(a) == typeof(b) and a != b:
		_fault("save changes %s: %s -> %s" % [path, a, b])


func _wiping() -> bool:
	for c in ui.get_children():
		if c is CanvasLayer and c.layer == 45:
			return true
	return false
