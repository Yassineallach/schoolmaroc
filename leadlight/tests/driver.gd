extends Node
## Test driver, added to the main scene by tests/drive.sh: runs a script of touches and saves screenshots.
## Steps come from the file named after "--script=" (see drive.sh): one JSON array per line: wait, shot, tap, at, drag, hold, pinch, swipe, solve, part, key, type, focus, fence, speed, uncap, fps, board, cost, back, eval.

var _steps: Array = []
var _held_at := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--script="):
			for line in FileAccess.get_file_as_string(a.substr(9)).split("\n", false):
				_steps.append(JSON.parse_string(line))
	_run.call_deferred()
	# A script error ends _run without quitting.
	get_tree().create_timer(70).timeout.connect(func() -> void:
		print("STOPPED before the last step")
		get_tree().quit())


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _move(at: Vector2, by := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(e, true)


func _spot(x: float, y: float) -> Vector2:
	var v := _board()
	return v.global_position + v.board_rect().position + Vector2(x, y) * v.cell_size()


## Goes in where Android's touches do, so the emulated mouse comes along too.
func _finger(id: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = get_viewport().get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _finger_to(id: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(e)


func _button(text: String) -> Button:
	var found: Button = null
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		var labels := [b.text, b.tooltip_text, b.accessibility_name, b.get("caption")]
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and labels.has(text):
			found = b
	return found


func _board() -> BoardView:
	var out: BoardView = null
	for b: BoardView in get_tree().root.find_children("*", "BoardView", true, false):
		if b.is_visible_in_tree() and b.mouse_filter == Control.MOUSE_FILTER_STOP and not b.is_queued_for_deletion():
			out = b
	return out


func _run() -> void:
	Engine.max_physics_steps_per_frame = 600  # or waiting takes longer on a slow screen
	await _wait(0.1 if OS.has_feature("movie") else 0.6)
	for s: Array in _steps:
		match s[0]:
			"wait":
				await _wait(s[1])
			"shot":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(s[1])
			"tap":
				var b := _button(s[1])
				if b == null:
					print("MISSING button ", s[1])
					continue
				var up: Node = b
				while up:
					up = up.get_parent()
					if up is ScrollContainer:
						up.ensure_control_visible(b)
						await _wait(0.05)
				var c := b.get_global_rect().get_center()
				if b.disabled or not get_viewport().get_visible_rect().has_point(c):
					print("UNREACHABLE button %s at %s" % [s[1], c])
				_touch(c, true)
				await _wait(0.05)
				_touch(c, false)
				await _wait(0.3)
				print("tapped ", s[1])
			"at":
				_touch(Vector2(s[1], s[2]), true)
				await _wait(0.05)
				_touch(Vector2(s[1], s[2]), false)
				await _wait(0.3)
			"drag":  # board coordinates in cells: x1 y1 x2 y2 ...
				var v := _board()
				var o := v.global_position + v.board_rect().position
				var u := v.board_rect().size.x / v.pane.width
				var at := o + Vector2(s[1], s[2]) * u
				_touch(at, true)
				for i in range(3, s.size(), 2):
					var to := o + Vector2(s[i], s[i + 1]) * u
					for k in 12:
						_move(at.lerp(to, (k + 1) / 12.0))
						await get_tree().process_frame
					at = to
				_touch(at, false)
				await _wait(0.15)
			"hold", "let":  # a real finger: hold x1 y1 x2 y2 ... in cells, until "let"
				if s[0] == "let":
					_finger(0, _held_at, false)
					await _wait(0.15)
					continue
				_held_at = _spot(s[1], s[2])
				_finger(0, _held_at, true)
				for i in range(3, s.size(), 2):
					var from := _held_at
					for k in 12:
						_held_at = from.lerp(_spot(s[i], s[i + 1]), (k + 1) / 12.0)
						_finger_to(0, _held_at)
						await get_tree().process_frame
			"pinch":  # two real fingers round a board point: x y, gap before, gap after, in canvas units
				var mid := _spot(s[1], s[2])
				for id in 2:
					_finger(id, mid + Vector2(s[3] / 2 * (id * 2 - 1), 0), true)
				for k in 15:
					for id in 2:
						_finger_to(id, mid + Vector2(lerpf(s[3], s[4], (k + 1) / 15.0) / 2 * (id * 2 - 1), 0))
					await get_tree().process_frame
				for id in 2:
					_finger(id, mid + Vector2(s[4] / 2 * (id * 2 - 1), 0), false)
				await _wait(0.2)
			"swipe":  # a finger dragged from x1 y1 to x2 y2, in canvas units
				Input.emulate_touch_from_mouse = true
				var a := Vector2(s[1], s[2])
				var b := Vector2(s[3], s[4])
				_touch(a, true)
				for k in 15:
					_move(a.lerp(b, (k + 1) / 15.0), (b - a) / 15.0)
					await get_tree().process_frame
				_touch(b, false)
				Input.emulate_touch_from_mouse = false
				await _wait(0.4)
			"solve":  # lays every missing lead with taps, but for the last ones when a number is given
				var v := _board()
				var left := int(s[1]) if s.size() > 1 else 0
				var want := v.pane.solution_cuts()
				var u := v.board_rect().size.x / v.pane.width
				for e in want.size():
					if v.state.cuts[e] == want[e]:
						continue
					if left > 0 and want.slice(e).count(1) - v.state.cuts.slice(e).count(1) <= left:
						break
					var p := v.pane.edge_pos[e]
					var mid := Vector2(p.x + 1, p.y + 0.5) if p.z == 0 else Vector2(p.x + 0.5, p.y + 1)
					var at := v.global_position + v.board_rect().position + mid * u
					_touch(at, true)
					_touch(at, false)
					await get_tree().process_frame
				if left == 0:
					await _wait(s[2] if s.size() > 2 else 0.2)
			"uncap":
				Engine.max_fps = 0
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			"fps":  # mean frame time over so many seconds
				var frames := Engine.get_process_frames()
				var begun := Time.get_ticks_usec()
				await _wait(s[1])
				print("frame time %.1f ms" % ((Time.get_ticks_usec() - begun) / 1000.0 / (Engine.get_process_frames() - frames)))
			"board":  # mean time to work out one frame of the board, in milliseconds
				var b := _board()
				var from := Time.get_ticks_usec()
				for _i in 200:
					b._moving = true
					b._process(0.0001)
				print("board of %d cells: %.2f ms" % [b.pane.cells.size(), (Time.get_ticks_usec() - from) / 200000.0])
			"cost":  # how much is drawn in a frame
				await RenderingServer.frame_post_draw
				var info := func(what: RenderingServer.RenderingInfo) -> int: return RenderingServer.get_rendering_info(what)
				print("cost %d draws, %d thousand triangles, %d MB" % [info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
						info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20])
			"speed":  # 0.1 is ten times slower
				Engine.time_scale = s[1]
			"fence":  # lays lead round one cell: x y
				var v := _board()
				for e: int in v.pane.cell_edges[v.pane.index[Vector2i(int(s[1]), int(s[2]))]]:
					if e >= 0 and not v.state.cuts[e]:
						var ends: Array[Vector2] = v._edge_ends(e)
						var at := v.global_position + (ends[0] + ends[1]) / 2
						_touch(at, true)
						_touch(at, false)
						await get_tree().process_frame
			"part":  # lays and paints the upper share of a pane, as if the player stopped there
				var v := _board()
				var want := v.pane.solution_cuts()
				var owner := v.pane.regions(want)
				var seen := {}
				v.state.begin()
				for i in owner.size():
					if v.pane.cells[i].y >= v.pane.height * float(s[1]):
						continue
					if seen.has(owner[i]):
						continue
					seen[owner[i]] = true
					v.state.paint(i, -1)
					var reach: Array[int] = [i]
					while not reach.is_empty():
						var c: int = reach.pop_back()
						for e: int in v.pane.cell_edges[c]:
							if e < 0 or want[e] or v.state.joined.has(e):
								continue
							var to := v.pane.edges[e].y if v.pane.edges[e].x == c else v.pane.edges[e].x
							if v.state.extend(c, to):
								reach.append(to)
				v.state.commit()
				v.refresh()
				v.changed.emit()
				v.lifted.emit()
				await _wait(1.4)
			"key":
				var e := InputEventKey.new()
				e.keycode = OS.find_keycode_from_string(s[1])
				e.physical_keycode = e.keycode
				e.shift_pressed = s.size() > 2
				e.pressed = true
				get_viewport().push_input(e, true)
				await _wait(0.1)
				var r: InputEventKey = e.duplicate()
				r.pressed = false
				get_viewport().push_input(r, true)
			"type":  # into the first visible text field
				for f: LineEdit in get_tree().root.find_children("*", "LineEdit", true, false):
					if f.is_visible_in_tree() and f.editable:
						f.grab_focus()
						f.text = s[1]
						f.text_changed.emit(s[1])
			"focus":
				var f := get_viewport().gui_get_focus_owner()
				print("focus ", f.accessibility_name if f is Button and f.accessibility_name else (f.text if f is Button else str(f)))
			"back":
				get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
				await _wait(0.3)
			"eval":
				var ex := Expression.new()
				ex.parse(s[1], ["main", "Save", "Levels", "board"])
				print(s[1], " = ", ex.execute([get_tree().root.get_node("Main"), get_node("/root/Save"), get_node("/root/Levels"), _board()], self))
	get_tree().quit()
