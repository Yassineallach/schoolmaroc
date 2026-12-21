extends SceneTree
## Feeds touches to the board view and checks what they do.
## Run: godot --headless -s tests/touch.gd
## The view is loaded by path because the autoloads it uses start after this script.

const CELL := 100.0

var failed := 0
var passed := 0
var view: Control
var save: Node
var changes := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _run() -> void:
	await process_frame
	save = root.get_node("Save")
	save.path = "user://touch_test.json"
	save.settings.sounds = 0.0
	save.settings.reduced_motion = true
	brush_and_lead()
	taps()
	fingers()
	keys()
	print("touch: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


## A 5 x 4 pane at 100 units a cell, with its first cell at the view's corner.
func _open(tool: String, rows := [".....", ".....", ".....", "....."], clues := []) -> BoardState:
	if view:
		view.free()
	view = load("res://src/ui/board_view.gd").new()
	view.margin = 0.0
	root.add_child(view)
	view.size = Vector2(rows[0].length(), rows.size()) * CELL
	var p := Pane.from_dict({"rows": rows, "rules": [], "clues": clues})
	var s := BoardState.new(p)
	view.show_pane(p, s)
	view.tool = tool
	changes = 0
	view.changed.connect(func() -> void: changes += 1)
	return s


func _touch(id: int, x: float, y: float, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = Vector2(x, y) * CELL
	e.pressed = down
	view._gui_input(e)


func _move(id: int, x: float, y: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = Vector2(x, y) * CELL
	view._gui_input(e)


func _stroke(points: Array, steps := 8) -> void:
	_touch(0, points[0], points[1], true)
	for i in range(2, points.size(), 2):
		for k in steps:
			var t := (k + 1.0) / steps
			_move(0, lerpf(points[i - 2], points[i], t), lerpf(points[i - 1], points[i + 1], t))
	_touch(0, points[-2], points[-1], false)


func _tap(x: float, y: float) -> void:
	_touch(0, x, y, true)
	_touch(0, x, y, false)


func brush_and_lead() -> void:
	var s := _open("both")
	_touch(0, 0.5, 0.5, true)
	check(s.colours[0] >= 0 and view._shown[0] == load("res://src/ui/kit.gd").GLASS[s.colours[0]], "paint lands with the touch")
	_touch(0, 0.5, 0.5, false)
	s = _open("both")
	_stroke([0.5, 0.5, 2.5, 0.5, 2.5, 1.5])
	check(s.group_size(0) == 4 and not s.cuts.has(1), "a drag from inside a cell paints")
	check(changes == 1, "one stroke is one step")
	s = _open("both")
	_stroke([2.05, 0.0, 2.05, 4.0])
	check(s.cuts.count(1) == 4 and s.brushed.is_empty(), "a drag along a line lays lead")
	_stroke([2.05, 0.4, 2.05, 3.9])
	check(s.cuts.count(1) == 0, "the same drag lifts it")
	s = _open("both")
	_stroke([0.85, 0.5, 2.5, 0.5])
	check(s.group_size(0) == 3 and not s.cuts.has(1), "a drag that starts beside a line and crosses it paints")
	s = _open("brush")
	_stroke([0.9, 0.05, 0.9, 1.5])
	check(s.group_size(0) == 2 and not s.cuts.has(1), "the brush never lays lead by itself")
	s = _open("cut")
	_stroke([2.4, 0.5, 2.4, 2.5])
	check(s.cuts.count(1) > 0 and s.brushed.is_empty(), "the lead tool never paints")
	s = _open("brush")
	_stroke([0.5, 0.5, 4.5, 0.5], 1)
	check(s.group_size(0) == 5, "a fast stroke skips no cell")
	s = _open("brush")
	_stroke([0.5, 0.5, 2.5, 2.5], 30)
	check(s.group_size(0) == 5, "a slanted stroke stays one piece")
	s = _open("brush")
	_stroke([0.5, 0.5, 1.5, 0.5, 1.5, 1.05, 2.5, 1.05, 2.5, 0.5])
	check(not s.brushed.has(6), "brushing past a cell's edge does not paint it")
	s = _open("brush", ["...", ".#.", "..."])
	_stroke([0.5, 1.5, 2.5, 1.5])
	check(s.group_size(3) == 1 and s.brushed.size() == 1, "the brush does not jump a hole")
	s = _open("brush", ["....."], [{"t": "delta", "x": 1, "y": 0, "d": 0}])
	_stroke([0.5, 0.5, 4.5, 0.5])
	check(s.group_size(0) == 2 and s.brushed.size() == 2, "the brush stops at a clue's lead")


func taps() -> void:
	var s := _open("both")
	_tap(1.5, 1.5)
	check(s.brushed.has(6) and s.brushed.size() == 1, "a tap in a cell paints it")
	view._tapped = -1
	_tap(1.5, 1.5)
	check(s.brushed.is_empty() and s.colours[6] == -1, "a second tap clears it")
	_tap(2.0, 1.5)
	check(s.cuts.count(1) == 1, "a tap on a line lays lead")
	_tap(1.8, 1.5)
	check(s.cuts.count(1) == 0, "a tap near the line is enough to lift it")
	_tap(0.05, 1.5)
	check(s.brushed.has(5), "a tap beside the frame paints the cell")
	s = _open("both")
	_stroke([1.0, 0.0, 1.0, 1.0, 0.0, 1.0])
	_stroke([4.0, 0.0, 4.0, 4.0])
	_tap(4.5, 1.5)
	_tap(4.5, 1.5)
	check(s.group_size(9) == 4 and s.colours[4] == s.colours[19], "two quick taps fill the piece")
	s = _open("brush")
	_tap(1.5, 1.5)
	_tap(1.5, 1.5)
	check(s.brushed.is_empty(), "two quick taps on an undivided pane never fill it")
	view.colour = 3
	_stroke([0.5, 0.5, 1.5, 0.5])
	view.colour = 5
	_tap(0.5, 0.5)
	check(s.colours[0] == 5 and s.colours[1] == 5, "a tap with another colour recolours the piece")
	view.colour = view.ERASER
	_stroke([0.5, 0.5, 1.5, 0.5])
	check(s.brushed.is_empty() and s.joined.is_empty(), "the eraser clears a stroke")


func fingers() -> void:
	var s := _open("brush")
	_touch(0, 0.5, 0.5, true)
	_touch(1, 3.5, 0.5, true)
	check(s.brushed.is_empty(), "a second finger takes the paint back")
	for k in 10:
		_move(1, 3.5 + k * 0.1, 0.5)
	check(view._zoom > 1.2, "spreading two fingers zooms")
	check(view._whole.visible and view._whole.mouse_filter == Control.MOUSE_FILTER_STOP, "the whole-pane button keeps its touches")
	var zoom: float = view._zoom
	var origin: Vector2 = view._origin
	for k in 10:
		_move(0, 0.5 - k * 0.05, 0.5)
		_move(1, 4.4 - k * 0.05, 0.5)
	check(absf(view._zoom - zoom) < 0.1 and view._origin.x < origin.x - 20, "two fingers move the pane")
	_touch(1, 4.0, 0.5, false)
	_move(0, 2.5, 2.5)
	check(s.brushed.is_empty(), "the finger that stays does not draw")
	_touch(0, 2.5, 2.5, false)
	check(changes == 0 and not s.can_undo(), "zooming is not a step")
	var at: Vector2 = view._corner(Vector2i(2, 2)) + Vector2.ONE * view.cell_size() / 2
	_tap(at.x / CELL, at.y / CELL)
	check(s.brushed.has(12) and s.brushed.size() == 1, "touches land right while zoomed")
	view.zoom_about(Vector2.ZERO, Vector2(5000, 5000), 1.0)
	check(view.board_rect().intersects(Rect2(Vector2.ZERO, view.size)), "the pane cannot be pushed away")
	view.zoom_about(view.size / 2, view.size / 2, 0.01)
	check(view._zoom == 1.0 and view._origin == Vector2.ZERO, "pinching in shows the whole pane")
	s = _open("brush")
	_stroke([0.5, 0.5, 1.5, 0.5])
	_touch(0, 0.5, 1.5, true)
	_move(0, 1.5, 1.5)
	view._press_ms -= 1000
	_touch(1, 4.5, 3.5, true)
	_move(0, 2.5, 1.5)
	_touch(1, 4.5, 3.5, false)
	_touch(0, 2.5, 1.5, false)
	check(s.group_size(5) == 3, "a resting palm does not stop a stroke")
	_touch(0, 3.5, 3.5, true)
	view._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not s.brushed.has(18) and view._fingers.is_empty(), "leaving the app drops the stroke")
	var echo := InputEventMouseButton.new()
	echo.device = InputEvent.DEVICE_ID_EMULATION
	echo.button_index = MOUSE_BUTTON_LEFT
	echo.pressed = true
	echo.position = Vector2(3.5, 3.5) * CELL
	view._gui_input(echo)
	check(not s.brushed.has(18), "the emulated mouse is not a second finger")


func keys() -> void:
	var s := _open("brush")
	var press := func(code: Key, shift := false) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		e.shift_pressed = shift
		view._gui_input(e)
	press.call(KEY_RIGHT)
	press.call(KEY_ENTER)
	check(s.brushed.has(0), "Enter paints a cell")
	press.call(KEY_RIGHT, true)
	press.call(KEY_DOWN, true)
	check(s.group_size(0) == 3 and s.brushed.has(6), "Shift and arrows paint on")
	view.tool = "both"
	press.call(KEY_RIGHT, true)
	check(s.cuts[s.edge_between(6, 7)] == 1, "Shift and an arrow lays lead")
	press.call(KEY_EQUAL)
	check(view._zoom > 1.0, "plus zooms")
	view.show_pane(Pane.from_dict({"rows": Array(view.pane.rows)}))
	check(view._zoom > 1.0, "showing the same outline again keeps the zoom")
	view.show_pane(Pane.from_dict({"rows": ["..", ".."]}))
	check(view._zoom == 1.0, "another outline starts whole")
