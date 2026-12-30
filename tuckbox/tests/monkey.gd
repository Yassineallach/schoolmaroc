extends SceneTree
## Presses anything, anywhere, in any order, and watches for things that cannot be right.
##   godot --headless --fixed-fps 60 --path . --script tests/monkey.gd -- SEED [SECONDS] [all|fresh|ending|maker|ads]
## "ads" brings in fake ones that load, fail, open and close as they please.
## Look for "WRONG" and "SCRIPT ERROR" in what it prints.

const KEYS: Array[Key] = [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_ENTER, KEY_ESCAPE, KEY_Z, KEY_Y, KEY_R, KEY_H, KEY_TAB, KEY_SPACE]
const PAD: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_LEFT_SHOULDER,
		JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]

var _main: Control
var _progress: Node
var _luck := RandomNumberGenerator.new()
var _did: Array[String] = []  # the last few things done
var _wrong := {}
var _seen := {}
var _steps := 0
var _fake: Object  # the ads
var _stuck_for := 0.0
var _ad_at := -INF  # the last frame with an ad
var _ended := {}  # how ads went -> how often


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_luck.seed = int(args[0])
	var ends := Time.get_ticks_msec() + int(args[1] if args.size() > 1 else "50") * 1000
	_progress = root.get_node("Progress")
	_progress.path = "user://test_monkey_%s.cfg" % args[0]
	for field in ["_solved", "_resume", "_earned", "_helped"]:
		_progress.set(field, {})
	_progress.open_all = args.size() < 3 or args[2] != "fresh"
	_progress.speed = 4
	var mine: GDScript = load("res://src/core/mine.gd")
	mine.path = "user://test_mine_monkey_%s.cfg" % args[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mine.path))
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(20)
	var always: String = args[2] if args.size() > 2 else ""
	if always == "ads":
		_bring_ads()
	while Time.get_ticks_msec() < ends:
		if always == "ads" and _steps % 40 == 0 and not _main._menu and not _main._moving and not paused:
			var levels: Array = load("res://src/core/catalog.gd").levels(1)
			var i := _luck.randi() % levels.size()
			_main._open_game(1, i, Rect2())
			await _frames(30)
			if _luck.randf() < 0.7 and _main._screen.get("puzzle") and _main._screen.puzzle.move_count() == 0:
				_main._screen._play_out(levels[i].solution)
				await _frames(200)
		if _steps % 60 == 0 and always in ["ending", "maker"] and not _main._menu and not _main._moving:
			if always == "ending":
				_main._open_ending()
			else:
				_main._open_editor("" if _luck.randf() < 0.5 or load("res://src/core/mine.gd").ids().is_empty() else load("res://src/core/mine.gd").ids()[0])
		await _act()
		_steps += 1
		if _luck.randf() < 0.5:
			await _frames(_luck.randi_range(1, 30))
		if _steps % 6 == 0:
			await _look()
	print("%d things done, %d kinds of wrong, seen %s" % [_steps, _wrong.size(), _seen])
	if _fake:
		print("ads: %s, asked for %s times, at most %d at once" % [_ended, _fake.requests.values().map(func(a: Array) -> int: return a.size()), _fake.most_open])
	quit(1 if _wrong else 0)


func _bring_ads() -> void:
	_fake = load("res://tests/fake_ads.gd").new()
	_fake.clock = load("res://tests/fake_ads.gd").Clock.new()
	_fake.auto = ""
	var all: Array[String] = ["puzzle_done", "world_done", "full_solution", "quiet_hour"]
	for level: Dictionary in load("res://src/core/catalog.gd").levels(0):
		_progress._solved[level.id] = 9
	root.get_node("Ads").begin(_fake, _fake.clock, all)
	process_frame.connect(_ad_network)


## Once a frame: answer a request, or let the ad on the screen do something.
func _ad_network() -> void:
	var ads := root.get_node("Ads")
	_fake.clock.pass_time(1.0 / 60.0)
	ads._diary._first_seen = 0.0
	if not ads.is_showing():
		_stuck_for = 0.0
		_expect(not paused, "the game stands still without an ad")
		if _luck.randf() < 0.01:  # let the limits go
			ads._diary._since = -INF
			ads._diary._rewarded_ticks = -INF
			ads._diary._rewarded_at = 0.0
			ads._diary._rounds = 50
			ads._diary._shown = 0
			ads._diary._between_today = 0
			ads._diary._rewarded_today = 0
			ads._diary._rewards_today = {}
	for placement: String in _fake.open:
		if _fake.open[placement] > 0 and _luck.randf() < 0.05:
			_fake.answer(placement, _luck.randf() < 0.8)
	if not ads.is_showing():
		return
	_stuck_for += 1.0 / 60.0
	_ad_at = Engine.get_process_frames()
	_expect(paused, "the game goes on under an ad")
	_expect(_stuck_for < 60.0, "stuck on an ad")
	if _stuck_for > 1.0 / 60.0:
		return
	# A new one. Write down what it will do.
	var placement: String = ads._showing
	var ends := _luck.randi() % 6
	var name: String = ["closes", "earns and closes", "closes and then earns", "fails", "never opens", "opens and vanishes"][ends]
	_ended[name] = _ended.get(name, 0) + 1
	_play_ad(placement, [["shown", "closed"], ["shown", "earned", "closed"], ["shown", "closed", "earned"], ["show_failed"], [], ["shown"]][ends], ends == 5)


func _play_ad(placement: String, news: Array, vanishes: bool) -> void:
	for word: String in news:
		await _frames(_luck.randi_range(1, 60))
		_fake.tell(word, placement)
	if vanishes:
		await _frames(30)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)


func _note(what: String) -> void:
	_did.push_back(what)
	if _did.size() > 14:
		_did.pop_front()


func _act() -> void:
	var pick := _luck.randf()
	if pick < 0.42:
		var buttons := _buttons(root)
		if buttons:
			var b: Control = buttons[_luck.randi() % buttons.size()]
			_note("tap " + (b.accessibility_name if b.accessibility_name else str(b.get("text"))))
			await _tap(b.get_global_rect().get_center(), _luck.randi_range(1, 4))
	elif pick < 0.62:
		var from := Vector2(_luck.randf(), _luck.randf()) * root.get_visible_rect().size
		var to: Vector2 = from + [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][_luck.randi() % 4] * _luck.randf_range(60, 200)
		_note("swipe %s %s" % [from.round(), to.round()])
		_finger(from, true)
		await _frames(1)
		_drag(from, to)
		await _frames(_luck.randi_range(1, 25))
		_finger(to, false)
	elif pick < 0.67:
		var at := Vector2(_luck.randf(), _luck.randf()) * root.get_visible_rect().size
		_note("tap %s" % at.round())
		await _tap(at, 2)
	elif pick < 0.87:
		var key := KEYS[_luck.randi() % KEYS.size()]
		_note("key " + OS.get_keycode_string(key))
		for down in [true, false]:
			var event := InputEventKey.new()
			event.keycode = key
			event.physical_keycode = key
			event.pressed = down
			root.push_input(event)
			await _frames(_luck.randi_range(1, 3))
	elif pick < 0.95:
		var button := PAD[_luck.randi() % PAD.size()]
		_note("pad %d" % button)
		for down in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = button
			event.pressed = down
			root.push_input(event)
			await _frames(1)
	elif pick < 0.97:
		_note("Android back")
		_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	elif pick < 0.985:
		_note("to the background and back")
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		await _frames(3)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	else:
		var sizes: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1784, 824), Vector2i(1366, 1024)]
		var size := sizes[_luck.randi() % 3]
		_note("size %s" % size)
		root.size = size


## Give things time to come to rest, then see that they make sense.
func _look() -> void:
	await _frames(70)
	if _fake and Engine.get_process_frames() - _ad_at < 60:
		return  # an ad is there, or the game has only just gone on after it
	var screen: Control = _main._screen
	var kind: String = screen.get_script().get_global_name()
	_seen[kind] = _seen.get(kind, 0) + 1
	_expect(not _main._moving, "the screens are still changing")
	_expect(_main.get_children().filter(func(n: Node) -> bool: return n.has_method("free_spot")).size() == 1, "an old screen is still there")
	_expect(is_equal_approx(screen.modulate.a, 1.0) and screen.scale.is_equal_approx(Vector2.ONE), "the screen is not at its full size")
	_expect(screen.paused == (_main._menu != null), "paused without a menu, or the other way round")
	var view := root.get_visible_rect().grow(1.0)
	var scrolled := _in_scroll(root)
	for b in _buttons(root):
		if not scrolled.has(b):
			_expect(view.encloses(b.get_global_rect()), "%s: %s is partly off the screen" % [kind, b.accessibility_name if b.accessibility_name else b.text])
	if kind == "GameScreen":
		_game(screen, view)
	elif kind == "EditorScreen":
		_expect(_contents(load("res://src/core/draft.gd").from_text(screen.draft.to_text("x"))) == _contents(screen.draft), "the draft does not survive being written down")
		_expect(screen.draft.things.all(func(t: RefCounted) -> bool:
			var side: int = screen.draft.sizes.get("OABCD"[t.at.x], 0)
			return t.at.y >= 0 and t.at.z >= 0 and t.at.y < side and t.at.z < side), "something lies outside its room")


func _contents(draft: RefCounted) -> Array:
	var things: Array = draft.things.map(func(t: RefCounted) -> String:
		return "%s %s %s %s %s %s %s" % [t.at, t.kind, t.room, t.eyes or t.kind == "stubborn", t.flip, t.player, t.bottom])
	things.sort()
	var goals := []
	for cell: Vector3i in draft.goals:
		goals.push_back("%s %s" % [cell, draft.goals[cell]])
	goals.sort()
	return [draft.sizes, draft.walls, goals, things, draft.rules, draft.title]


func _game(game: Control, view: Rect2) -> void:
	if game.board.is_animating() or game.paused:
		return
	_expect(game.done == game._solved_box.visible, "solved without the panel, or the other way round")
	if game.done:
		_expect(game.puzzle.is_solved(), "it says solved, but it is not")
		_expect(view.encloses(game._solved_box.get_global_rect()), "the solved panel is partly off the screen")
		return
	_expect(game.puzzle.move_count() == 0 or not game.puzzle.is_solved(), "solved, but nobody noticed")
	_expect(game.puzzle.move_count() <= game.puzzle.past().size() + game.puzzle._skipped, "the move count is off")
	var hint: Rect2 = game._hint_box.get_global_rect()
	if game._hint_box.visible:
		_expect(view.encloses(hint), "the hint is partly off the screen")
		_expect(not game._plate.visible or not game._plate.get_global_rect().grow(-1.0).intersects(hint), "the hint lies over the title")
		for b: Control in game._pad:
			_expect(not b.visible or not b.get_global_rect().intersects(hint), "the hint lies over the arrows")
	for b: Control in game._pad:
		_expect(not b.visible or not game._plate.visible or not b.get_global_rect().intersects(game._plate.get_global_rect()), "the title lies over the arrows")


func _expect(ok: bool, what: String) -> void:
	if not ok and not _wrong.has(what):
		_wrong[what] = true
		print("WRONG: %s, after %s" % [what, ", ".join(_did)])


func _buttons(node: Node) -> Array[Control]:
	var out: Array[Control] = []
	for child in node.get_children():
		if child is CanvasItem and not child.visible or child.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if (child is BaseButton and not child.disabled or child is Slider) and child.mouse_filter != Control.MOUSE_FILTER_IGNORE and child.focus_mode != Control.FOCUS_ACCESSIBILITY or child is BaseButton and child.mouse_filter == Control.MOUSE_FILTER_PASS and _luck.randf() < 0.3 and root.get_visible_rect().has_point(child.get_global_rect().get_center()) and not child.disabled:
			out.push_back(child)
		out.append_array(_buttons(child))
	return out


func _in_scroll(node: Node, inside := false) -> Dictionary:
	var out := {}
	for child in node.get_children():
		if inside or child is BaseButton and child.mouse_filter == Control.MOUSE_FILTER_PASS:
			out[child] = true
		out.merge(_in_scroll(child, inside or child is ScrollContainer))
	return out


func _tap(at: Vector2, frames: int) -> void:
	_finger(at, true)
	await _frames(frames)
	_finger(at, false)
	await _frames(1)


func _finger(at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	root.push_input(touch, true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = down
	root.push_input(click, true)


func _drag(from: Vector2, to: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.position = to
	drag.relative = to - from
	root.push_input(drag, true)
	var mouse := InputEventMouseMotion.new()
	mouse.position = to
	mouse.global_position = to
	mouse.relative = to - from
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mouse, true)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
