class_name BoardView
extends Control
## Draws a pane and turns touches into strokes.
##
## Tools: "cut", "join", "paint", "note" change the board. "pick" reports
## touches through [signal picked] for the editor. "" makes the view read-only.

signal changed
signal picked(kind: String, at: Vector3i)  # "cell", "edge" (with direction) or "corner"

const SNAP := 0.6  # share of a cell the finger travels before the lead follows

var pane: Pane
var state: BoardState
var tool := ""
var pick_kind := "cell"
var colour := 0
var stamp := "×"
var show_shade := true
var live := true
var margin := 0.32  # empty border in cells

var _cell := 64.0
var _origin := Vector2.ZERO
var _glass: ColorRect
var _paper: Control
var _shader: ShaderMaterial
var _tex := {}
var _shown: PackedColorArray  # what is on screen now, eased towards the target
var _lit: PackedFloat32Array
var _flash: PackedFloat32Array
var _target: PackedColorArray
var _target_lit: PackedFloat32Array
var _broken := {}  # cell -> how strongly it is hatched
var _broken_edges := {}
var _broken_clue := -1
var _edge_grow: PackedFloat32Array
var _seen_cuts: PackedByteArray
var _shake := 0.0
var _shake_edge := -1
var _moving := false
var _sweep := -1.0

var _down := false
var _dragged := false
var _press := Vector2.ZERO
var _tip := Vector2i.ZERO  # corner the lead stroke has reached
var _laying := -1  # 1 laying lead, 0 lifting it, -1 not decided
var _last_cell := -1
var _hover := -1
var _cursor := -1  # keyboard position


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	accessibility_name = "Pane"
	_glass = ColorRect.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = preload("res://assets/shaders/glass.gdshader")
	_glass.material = _shader
	add_child(_glass)
	_paper = Control.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.draw.connect(_draw_leads)
	add_child(_paper)
	resized.connect(_layout)
	focus_entered.connect(_paper.queue_redraw)
	focus_exited.connect(_paper.queue_redraw)


func show_pane(p: Pane, s: BoardState = null) -> void:
	pane = p
	state = s if s else BoardState.new(p)
	if s == null and p.solution.size() == p.height:
		state.cuts = p.solution_cuts()
	_shown.clear()
	_seen_cuts = state.cuts.duplicate()
	_edge_grow.resize(p.edges.size())
	_edge_grow.fill(1.0)
	_broken.clear()
	_broken_edges.clear()
	_broken_clue = -1
	_cursor = -1
	_sweep = -1.0
	_layout()
	refresh(true)


func _layout() -> void:
	if pane == null or size.x <= 0:
		return
	_cell = minf(size.x / (pane.width + margin * 2), size.y / (pane.height + margin * 2))
	_origin = (size - Vector2(pane.width, pane.height) * _cell) / 2
	_glass.position = _origin
	_glass.size = Vector2(pane.width, pane.height) * _cell
	_shader.set_shader_parameter("grid", Vector2(pane.width, pane.height))
	_paper.queue_redraw()


func board_rect() -> Rect2:
	return Rect2(_origin, Vector2(pane.width, pane.height) * _cell)


## Recomputes what the glass should look like and eases towards it.
func refresh(instantly := false) -> void:
	var n := pane.cells.size()
	var owner := pane.regions(state.cuts)
	var dull := {}
	if live:
		for problem in Checker.problems(pane, state.cuts, state.joined):
			for i: int in problem.cells:
				dull[owner[i]] = true
	_target.resize(n)
	_target_lit.resize(n)
	for i in n:
		var c := state.colours[i]
		_target[i] = Kit.GLASS[c] if c >= 0 else Kit.CLEAR
		_target_lit[i] = 1.0 if c >= 0 and (not live or not dull.has(owner[i])) else 0.0
	for e in _seen_cuts.size():
		if state.cuts[e] and not _seen_cuts[e]:
			_edge_grow[e] = 0.0
	_seen_cuts = state.cuts.duplicate()
	if instantly or Save.settings.reduced_motion or _shown.size() != n:
		_shown = _target.duplicate()
		_lit = _target_lit.duplicate()
		_flash.resize(n)
		_flash.fill(0.0)
		_edge_grow.fill(1.0)
	_moving = true
	_upload()
	_paper.queue_redraw()


## How many pieces obey their rules, how many there are, and whether one never can.
func tally() -> Dictionary:
	var owner := pane.regions(state.cuts)
	var total: int = Array(owner).max() + 1
	var bad := {}
	var stuck := false
	for problem in Checker.problems(pane, state.cuts, state.joined):
		stuck = stuck or problem.final
		for i: int in problem.cells:
			bad[owner[i]] = true
	return {"fit": total - bad.size(), "all": total, "stuck": stuck}


## A mistake is hatched strongly, an unfinished piece faintly.
func mark_problem(problem: Dictionary) -> void:
	clear_marks()
	_broken_clue = problem.get("clue", -1)
	for i: int in problem.get("cells", []):
		_broken[i] = 1.0 if problem.final else 0.35
	for e: int in problem.get("edges", []):
		_broken_edges[e] = true
	_upload()
	_paper.queue_redraw()


func clear_marks() -> void:
	if _broken.is_empty() and _broken_edges.is_empty():
		return
	_broken.clear()
	_broken_edges.clear()
	_broken_clue = -1
	_upload()
	_paper.queue_redraw()


## A band of light crosses the finished pane.
func celebrate() -> void:
	refresh()
	if Save.settings.reduced_motion:
		return
	for i in _flash.size():
		_flash[i] = 0.8
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_sweep = v
		_shader.set_shader_parameter("sweep", v), -0.2, 1.3, 0.9)


func _process(dt: float) -> void:
	if _shake > 0:
		_shake = maxf(0, _shake - dt * 6)
		_paper.queue_redraw()
	if not _moving:
		return
	_moving = false
	var k := minf(1.0, dt * 14)
	for i in _shown.size():
		if not _shown[i].is_equal_approx(_target[i]) or absf(_lit[i] - _target_lit[i]) > 0.004 or _flash[i] > 0.004:
			_shown[i] = _shown[i].lerp(_target[i], k)
			_lit[i] = lerpf(_lit[i], _target_lit[i], k * 0.6)
			_flash[i] = lerpf(_flash[i], 0.0, k * 0.4)
			_moving = true
	for e in _edge_grow.size():
		if _edge_grow[e] < 1.0:
			_edge_grow[e] = minf(1.0, _edge_grow[e] + dt * 10)
			_moving = true
			_paper.queue_redraw()
	_upload()


func _upload() -> void:
	var glass := Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBA8)
	var status := Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBA8)
	var leads := Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBA8)
	for i in pane.cells.size():
		var at := pane.cells[i]
		glass.set_pixelv(at, Color(_shown[i], 1.0))
		status.set_pixelv(at, Color(_lit[i], _flash[i], _broken.get(i, 0.0)))
		var s := Color(1, 1, 1, 1)
		for d in 4:
			var e: int = pane.cell_edges[i][d]
			s[d] = 1.0 if e < 0 or state.cuts[e] else 0.0
		leads.set_pixelv(at, s)
	for pair: Array in [["cells", glass], ["state", status], ["leads", leads]]:
		var t: ImageTexture = _tex.get(pair[0])
		if t == null or t.get_size() != Vector2(pane.width, pane.height):
			_tex[pair[0]] = ImageTexture.create_from_image(pair[1])
			_shader.set_shader_parameter(pair[0], _tex[pair[0]])
		else:
			t.update(pair[1])
	_shader.set_shader_parameter("shade", 1.0 if show_shade else 0.0)


func set_shade(on: bool) -> void:
	show_shade = on
	_upload()


func _corner(v: Vector2i) -> Vector2:
	return _origin + Vector2(v) * _cell


func _edge_ends(e: int) -> Array[Vector2]:
	var p := pane.edge_pos[e]
	if p.z == 0:
		return [_corner(Vector2i(p.x + 1, p.y)), _corner(Vector2i(p.x + 1, p.y + 1))]
	return [_corner(Vector2i(p.x, p.y + 1)), _corner(Vector2i(p.x + 1, p.y + 1))]


func _draw_leads() -> void:
	if pane == null:
		return
	var w := maxf(5.0, _cell * 0.105)
	var joints := {}
	for e in pane.edges.size():
		var ends := _edge_ends(e)
		if state.joined.has(e):
			# Only the ends of a joined line stay, so cells can still be counted. The link
			# across it goes once the pane is done.
			var stub := (ends[1] - ends[0]) * 0.13
			if tool != "":
				var mid := (ends[0] + ends[1]) / 2
				var half := (ends[1] - ends[0]).orthogonal() * 0.15
				_paper.draw_line(mid - half, mid + half, Kit.LEAD, _cell * 0.075, true)
				_paper.draw_line(mid - half * 0.94, mid + half * 0.94, Kit.IVORY, _cell * 0.04, true)
			for k in [[ends[0], stub], [ends[1], -stub]]:
				_paper.draw_line(k[0], k[0] + k[1], Color(Kit.IVORY, 0.42), maxf(1.5, _cell * 0.018))
		elif state.cuts[e] == 0 or _edge_grow[e] < 1.0:
			_paper.draw_dashed_line(ends[0], ends[1], Color(Kit.IVORY, 0.42), maxf(1.5, _cell * 0.018), _cell * 0.1)
	for pass_no in 2:
		for e in pane.edges.size():
			if state.cuts[e] == 0:
				continue
			var ends := _edge_ends(e)
			var off := Vector2.ZERO
			if e == _shake_edge:
				off = Vector2(sin(_shake * 18) * _shake * _cell * 0.08, 0)
			var a := ends[0] + off
			var b := ends[0].lerp(ends[1], _edge_grow[e]) + off
			if pass_no == 0:
				_paper.draw_line(a, b, Kit.LEAD, w)
				for q in [a, b]:
					joints[q] = true
			else:
				_paper.draw_line(a, b, Kit.LEAD_SHINE, maxf(1.0, w * 0.16))
	for i in pane.cells.size():
		var c := pane.cells[i]
		var tl := _corner(c)
		var s := _cell
		var sides := [[tl + Vector2(s, 0), tl + Vector2(s, s)], [tl + Vector2(0, s), tl + Vector2(s, s)],
				[tl, tl + Vector2(0, s)], [tl, tl + Vector2(s, 0)]]
		for d in 4:
			if pane.cell_edges[i][d] < 0:
				var out: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][d] * w * 0.5
				_paper.draw_line(sides[d][0] + out, sides[d][1] + out, Kit.LEAD, w * 1.7)
				_paper.draw_line(sides[d][0] + out, sides[d][1] + out, Kit.LEAD_SHINE, maxf(1.0, w * 0.16))
				for q in sides[d]:
					_paper.draw_circle(q + out, w * 0.85, Kit.LEAD)
	for q: Vector2 in joints:
		_paper.draw_circle(q, w * 0.72, Kit.LEAD, true, -1, true)
	for e: int in _broken_edges:
		var ends := _edge_ends(e)
		_paper.draw_line(ends[0], ends[1], Color.WHITE, w * 0.55)
	_draw_notes()
	for i: int in pane.cell_clue:
		var crowded := false
		for e: int in pane.cell_edges[i]:
			crowded = crowded or pane.edge_clue.has(e)
		Tokens.draw(_paper, pane.cell_clue[i], _corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, _cell * (0.72 if crowded else 1.0))
	if _broken_clue >= 0:
		_paper.draw_arc(_corner(pane.cells[_broken_clue]) + Vector2(_cell, _cell) / 2, _cell * 0.43, 0, TAU, 48, Color.WHITE, w * 0.5, true)
	for e: int in pane.edge_clue:
		var ends := _edge_ends(e)
		Tokens.draw(_paper, pane.edge_clue[e], (ends[0] + ends[1]) / 2, _cell)
	for v: Vector2i in pane.corner_clue:
		Tokens.draw(_paper, pane.corner_clue[v], _corner(v), _cell)
	_draw_pointer(w)


func _draw_notes() -> void:
	for i: int in state.cell_notes:
		var text: String = state.cell_notes[i]
		var s := maxi(10, int(_cell * 0.34))
		var tw := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		var at := _corner(pane.cells[i])
		at += Vector2(_cell * 0.2, _cell * 0.3) if pane.cell_clue.has(i) else Vector2(_cell * 0.5, _cell * 0.62)
		_paper.draw_string_outline(Kit.bold, at - Vector2(tw / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(4, s / 5), Kit.LEAD)
		_paper.draw_string(Kit.bold, at - Vector2(tw / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.IVORY)


func _draw_pointer(w: float) -> void:
	if _down and tool == "cut" and _dragged:
		_paper.draw_arc(_corner(_tip), _cell * 0.3, 0, TAU, 40, Kit.AMBER, w * 0.5, true)
	elif _hover >= 0:
		var ends := _edge_ends(_hover)
		_paper.draw_line(ends[0], ends[1], Color(Kit.AMBER, 0.85), w * 0.6)
	if has_focus() and _cursor >= 0:
		var at := _corner(pane.cells[_cursor])
		_paper.draw_rect(Rect2(at, Vector2(_cell, _cell)).grow(-w), Kit.LEAD, false, 9)
		_paper.draw_rect(Rect2(at, Vector2(_cell, _cell)).grow(-w), Color.WHITE, false, 4)


func _nearest_edge(at: Vector2) -> int:
	var p := (at - _origin) / _cell
	var best := -1
	var nearest := 0.55
	var c := Vector2i(p.floor())
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			for d in 2:
				var e: int = pane.edge_index.get(Vector3i(x, y, d), -1)
				if e < 0:
					continue
				var mid := Vector2(x + 1.0, y + 0.5) if d == 0 else Vector2(x + 0.5, y + 1.0)
				var gap := (p - mid).abs()
				var dist := gap.x + maxf(0, gap.y - 0.5) * 2 + gap.y * 0.2 if d == 0 else gap.y + maxf(0, gap.x - 0.5) * 2 + gap.x * 0.2
				if dist < nearest:
					nearest = dist
					best = e
	return best


func _cell_at(at: Vector2) -> int:
	return pane.index.get(Vector2i(((at - _origin) / _cell).floor()), -1)


func _nearest_corner(at: Vector2) -> Vector2i:
	var v := Vector2i(((at - _origin) / _cell).round())
	return v.clamp(Vector2i.ZERO, Vector2i(pane.width, pane.height))


## Edge between two neighbouring corners, or -1 along the frame.
func _edge_between(a: Vector2i, b: Vector2i) -> int:
	var lo := a.min(b)
	if a.x == b.x:
		return pane.edge_index.get(Vector3i(lo.x - 1, lo.y, 0), -1)
	return pane.edge_index.get(Vector3i(lo.x, lo.y - 1, 1), -1)


func _gui_input(event: InputEvent) -> void:
	if pane == null or tool == "":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		elif _down:
			_finish(event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		if _down:
			_drag(event.position)
		elif not DisplayServer.is_touchscreen_available():
			var h := _nearest_edge(event.position) if tool in ["cut", "join"] else -1
			if h != _hover:
				_hover = h
				_paper.queue_redraw()
	elif event is InputEventKey and event.pressed:
		_key(event)


func _begin(at: Vector2) -> void:
	_down = true
	_dragged = false
	_press = at
	_tip = _nearest_corner(at)
	_laying = -1
	_last_cell = _cell_at(at)
	_cursor = -1
	clear_marks()
	if tool == "pick":
		return
	state.begin()
	if tool == "cut":
		_hover = _nearest_edge(at)
	elif tool == "paint" and _last_cell >= 0:
		_paint(_last_cell)
	_paper.queue_redraw()


func _drag(at: Vector2) -> void:
	if not _dragged and at.distance_to(_press) < _cell * 0.35:
		return
	_dragged = true
	_hover = -1
	match tool:
		"cut":
			_follow(at)
		"join", "paint", "note":
			var c := _cell_at(at)
			if c < 0 or c == _last_cell:
				return
			if tool == "paint":
				_paint(c)
			elif tool == "join" and _last_cell >= 0:
				for e: int in pane.cell_edges[_last_cell]:
					if e >= 0 and (pane.edges[e].x == c or pane.edges[e].y == c):
						_join(e, true)
			_last_cell = c


## Walks the lead corner by corner after the finger.
func _follow(at: Vector2) -> void:
	for _guard in 24:
		var gap := (at - _corner(_tip)) / _cell
		var step := Vector2i.ZERO
		if absf(gap.x) >= absf(gap.y) and absf(gap.x) > SNAP:
			step.x = int(signf(gap.x))
		elif absf(gap.y) > SNAP:
			step.y = int(signf(gap.y))
		var next := _tip + step
		if step == Vector2i.ZERO or next.x < 0 or next.y < 0 or next.x > pane.width or next.y > pane.height:
			break
		var e := _edge_between(_tip, next)
		_tip = next
		if e >= 0:
			if _laying < 0:
				_laying = 0 if state.cuts[e] and not pane.locked.has(e) else 1
			_change(e, _laying == 1)
	_paper.queue_redraw()


func _change(e: int, on: bool) -> void:
	if bool(state.cuts[e]) == on:
		return
	if not state.set_cut(e, on):
		_deny(e)
		return
	if on:
		_edge_grow[e] = 1.0 if Save.settings.reduced_motion else 0.0
		_seen_cuts[e] = 1
		_moving = true
	Sound.play("cut" if on else "join")
	Sound.buzz(8)
	_upload()
	_paper.queue_redraw()


func _join(e: int, on: bool) -> void:
	if state.joined.has(e) == on:
		return
	if not state.set_joined(e, on):
		_deny(e)
		return
	Sound.play("join")
	Sound.buzz(8)
	_upload()
	_paper.queue_redraw()


func _deny(e: int) -> void:
	_shake_edge = e
	_shake = 0.0 if Save.settings.reduced_motion else 1.0
	Sound.play("deny")
	Sound.buzz(30)
	_paper.queue_redraw()


func _paint(c: int) -> void:
	if state.colours[c] != colour:
		state.paint(c, colour)
		Sound.play("paint")
		refresh()


func _finish(at: Vector2) -> void:
	_down = false
	_hover = -1
	if not _dragged:
		_tap(at)
	if tool == "pick":
		return
	if state.commit():
		refresh()
		changed.emit()
	_paper.queue_redraw()


func _tap(at: Vector2) -> void:
	match tool:
		"cut":
			var e := _nearest_edge(at)
			if e >= 0:
				_change(e, not state.cuts[e])
		"join":
			var e := _nearest_edge(at)
			if e >= 0:
				_join(e, not state.joined.has(e))
		"note":
			_note(at)
		"pick":
			_pick(at)


func _note(at: Vector2) -> void:
	var c := _cell_at(at)
	if c >= 0:
		if state.cell_notes.get(c, "") == stamp:
			state.cell_notes.erase(c)
		else:
			state.cell_notes[c] = stamp
	Sound.play("note")


func _pick(at: Vector2) -> void:
	match pick_kind:
		"cell":
			var p := Vector2i(((at - _origin) / _cell).floor())
			if Rect2i(0, 0, pane.width, pane.height).has_point(p):
				picked.emit("cell", Vector3i(p.x, p.y, 0))
		"edge":
			var e := _nearest_edge(at)
			if e >= 0:
				picked.emit("edge", pane.edge_pos[e])
		"corner":
			var v := _nearest_corner(at)
			picked.emit("corner", Vector3i(v.x, v.y, 0))


## Arrows move between cells. Shift and an arrow toggles the lead on that side, or the
## joined mark when Join is the tool.
## Enter or Space paints the piece.
func _key(event: InputEventKey) -> void:
	var dirs := {KEY_RIGHT: 0, KEY_DOWN: 1, KEY_LEFT: 2, KEY_UP: 3}
	if dirs.has(event.keycode):
		accept_event()
		if _cursor < 0:
			_cursor = 0
			_paper.queue_redraw()
			return
		var d: int = dirs[event.keycode]
		if event.shift_pressed and tool != "pick":
			var e: int = pane.cell_edges[_cursor][d]
			if e >= 0:
				clear_marks()
				state.begin()
				if tool == "join":
					_join(e, not state.joined.has(e))
				else:
					_change(e, not state.cuts[e])
				if state.commit():
					refresh()
					changed.emit()
		else:
			var step: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][d]
			_cursor = pane.index.get(pane.cells[_cursor] + step, _cursor)
		_paper.queue_redraw()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _cursor >= 0 and not event.echo:
		accept_event()
		var centre := _corner(pane.cells[_cursor]) + Vector2(_cell, _cell) / 2
		if tool == "pick":
			_pick(centre)
			return
		state.begin()
		if tool == "note":
			_note(centre)
		else:
			_paint(_cursor)
		if state.commit():
			refresh()
			changed.emit()
