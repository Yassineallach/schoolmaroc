class_name BoardView
extends Control
## Draws a pane and turns touches into strokes.
##
## Tools: "both", "cut", "brush" and "note" change the board. "both" lays lead when the
## touch starts on a line and paints when it starts inside a cell. "pick" reports touches
## through [signal picked] for the editor. "" makes the view read-only.
## One finger draws. Two fingers move and zoom.

signal changed
signal touched  # a finger landed
signal lifted  # the last finger left, after any "changed"
signal picked(kind: String, at: Vector3i)  # "cell", "edge" (with direction) or "corner"

const SNAP := 0.6  # share of a cell the finger travels before the lead follows
const LINE_ZONE := 0.25  # this close to a line, in cells, a touch means the line
const CELL_ZONE := 0.4  # a stroke enters a cell this close to its middle
const AUTO := -1  # brush colours below zero
const ERASER := -2
const PAD := 0.3  # room round the pane for its frame and shadow, in cells
const SHADES := 5  # neighbouring pieces never share one of these
const PALM_MS := 300  # a second finger later than this into a stroke is a resting palm

var pane: Pane
var state: BoardState
var tool := ""
var pick_kind := "cell"
var colour := AUTO
var stamp := "×"
var show_shade := true
var live := true
var margin := 0.32  # empty border in cells

var _cell := 64.0
var _origin := Vector2.ZERO
var _base := 64.0  # cell size when the whole pane shows
var _zoom := 1.0
var _pan := Vector2.ZERO
var _whole: IconButton
var _bubble: Control
var _glass: ColorRect
var _paper: Control
var _shader: ShaderMaterial
var _tex := {}
var _shown: PackedColorArray  # what is on screen now, eased towards the target
var _lit: PackedFloat32Array
var _flash: PackedFloat32Array
var _target: PackedColorArray
var _target_lit: PackedFloat32Array
var _tone: PackedFloat32Array  # shade of the piece each cell is in, 0 to 1
var _done := false
var _broken := {}  # cell -> how strongly it is hatched
var _broken_edges := {}
var _broken_clues := {}
var _broken_corners := {}
var _mark_fade := 1.0
var _edge_grow: PackedFloat32Array
var _seen_cuts: PackedByteArray
var _shake := 0.0
var _shake_edge := -1
var _moving := false
var _sweep := -1.0

var _fingers := {}  # touch index -> position, -1 for the mouse
var _pinching := false
var _down := false
var _mode := ""  # what the stroke does: cut, brush, note, pick, or "" while undecided
var _press_ms := 0
var _at := Vector2.ZERO
var _dragged := false
var _press := Vector2.ZERO
var _tip := Vector2i.ZERO  # corner the lead stroke has reached
var _laying := -1  # 1 laying lead, 0 lifting it, -1 not decided
var _last_cell := -1
var _was_painted := false  # the pressed cell already had this paint
var _denied := -1
var _stale := false  # painted since the last refresh
var _tapped := -1  # cell and time of the last brush tap
var _tapped_ms := 0
var _hover := -1
var _cursor := -1  # keyboard position
var _read_edge := -1  # the line or point the reader spoke of last
var _read_spot := Vector2.ZERO
var _read_cell := -1  # the piece being painted by double taps holds this cell


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	accessibility_name = "Pane"
	_glass = ColorRect.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = preload("res://assets/shaders/glass.gdshader")
	_shader.set_shader_parameter("grain", Kit.GRAIN)
	_shader.set_shader_parameter("pad", PAD)
	_glass.material = _shader
	add_child(_glass)
	_paper = Control.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.draw.connect(_draw_leads)
	add_child(_paper)
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)
	resized.connect(_layout)
	focus_entered.connect(_paper.queue_redraw)
	focus_exited.connect(_paper.queue_redraw)


func show_pane(p: Pane, s: BoardState = null) -> void:
	# The editor shows the pane anew after every clue, and must not lose its place.
	if pane == null or pane.width != p.width or pane.height != p.height:
		_zoom = 1.0
		_pan = Vector2.ZERO
	pane = p
	state = s if s else BoardState.new(p)
	if s == null and p.solution.size() == p.height:
		state.cuts = p.solution_cuts()
	_shown.clear()
	_seen_cuts = state.cuts.duplicate()
	_edge_grow.resize(p.edges.size())
	_edge_grow.fill(1.0)
	_forget_marks()
	_fingers.clear()
	_pinching = false
	_down = false
	_cursor = -1
	_sweep = -1.0
	_layout()
	refresh(true)


func _layout() -> void:
	if pane == null or size.x <= 0:
		return
	_base = minf(size.x / (pane.width + margin * 2), size.y / (pane.height + margin * 2))
	_zoom = clampf(_zoom, 1.0, _most_zoom())
	_cell = _base * _zoom
	var full := Vector2(pane.width, pane.height) * _cell
	# Room to push the pane past the edge, so no cell stays under the button.
	var spare := ((full - size) / 2 + Vector2.ONE * 110).max(Vector2.ZERO) if _zoom > 1.0 else Vector2.ZERO
	_pan = _pan.clamp(-spare, spare)
	_origin = (size - full) / 2 + _pan
	clip_contents = _zoom > 1.0
	_place_whole_button()
	_glass.position = _origin - Vector2.ONE * PAD * _cell
	_glass.size = (Vector2(pane.width, pane.height) + Vector2.ONE * PAD * 2) * _cell
	var pixels := _cell * (get_viewport_transform().get_scale().x if is_inside_tree() else 1.0)
	_shader.set_shader_parameter("grid", Vector2(pane.width, pane.height))
	_shader.set_shader_parameter("cell", pixels)
	_shader.set_shader_parameter("level", Kit.grain_level(pixels))
	_shader.set_shader_parameter("dashes", 8.0 if _cell >= 75 else 6.0)
	_paper.queue_redraw()


func board_rect() -> Rect2:
	return Rect2(_origin, Vector2(pane.width, pane.height) * _cell)


func is_drawing() -> bool:
	return _down


func cell_size() -> float:
	return _cell


func _most_zoom() -> float:
	return clampf(200.0 / _base, 1.0, 3.0)


## Moves what is at "from" to "to" and scales the pane around it.
func zoom_about(from: Vector2, to: Vector2, factor: float) -> void:
	var held := (from - _origin) / _cell
	_zoom = clampf(_zoom * factor, 1.0, _most_zoom())
	if _zoom < 1.02:
		_zoom = 1.0
	_cell = _base * _zoom
	_pan = to - held * _cell - (size - Vector2(pane.width, pane.height) * _cell) / 2
	_layout()


func show_whole(secs := 0.2) -> void:
	secs = Kit.motion(secs)
	if _zoom == 1.0:
		return
	if secs == 0:
		_zoom = 1.0
		_layout()
		return
	var from := _zoom
	var start := _pan
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_method(func(k: float) -> void:
		_zoom = lerpf(from, 1.0, k)
		_pan = start * (1.0 - k)
		_layout(), 0.0, 1.0, secs)


func _place_whole_button() -> void:
	if _whole == null:
		if _zoom == 1.0:
			return
		_whole = IconButton.make("whole", "Show the whole pane", false)
		_whole._fill = Kit.STONE_UP
		_whole.mouse_filter = Control.MOUSE_FILTER_STOP  # or the board draws under it
		_whole.pressed.connect(show_whole)
		add_child(_whole)
	_whole.visible = _zoom > 1.0
	_whole.position = Vector2(size.x - 102 if Save.settings.left_handed else 6.0, size.y - 102)
	_whole.size = Vector2(96, 96)


## Recomputes what the glass should look like and eases towards it.
func refresh(instantly := false) -> void:
	_stale = false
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
		_target[i] = Kit.glass(c) if c >= 0 else Kit.CLEAR
		var fits := not live or not dull.has(owner[i])
		_target_lit[i] = 0.0 if c < 0 else (1.0 if fits else (0.4 if state.brushed.has(i) else 0.0))
	_tone = _shades(owner)
	for e in _seen_cuts.size():
		if state.cuts[e] and not _seen_cuts[e]:
			_edge_grow[e] = 0.0
	_seen_cuts = state.cuts.duplicate()
	# Colour lands in the same frame as the touch. New glass is bright for a moment.
	if _shown.size() == n:
		for i in n:
			if state.colours[i] >= 0 and not _shown[i].is_equal_approx(_target[i]):
				_flash[i] = 0.3
			_shown[i] = _target[i]
	if instantly or Save.settings.reduced_motion or _shown.size() != n:
		_shown = _target.duplicate()
		_lit = _target_lit.duplicate()
		_flash.resize(n)
		_flash.fill(0.0)
		_edge_grow.fill(1.0)
	_moving = true
	_upload()
	_paper.queue_redraw()


## A shade for each piece, kept while its first cell stays the same.
func _shades(owner: PackedInt32Array) -> PackedFloat32Array:
	var beside := {}
	for e in pane.edges.size():
		var a := owner[pane.edges[e].x]
		var b := owner[pane.edges[e].y]
		if a != b:
			beside.get_or_add(a, {})[b] = true
			beside.get_or_add(b, {})[a] = true
	var picked := {}
	var out := PackedFloat32Array()
	for i in owner.size():
		var r := owner[i]
		if not picked.has(r):
			var level := (i * 7 + 2) % SHADES
			var taken: Array = beside.get(r, {}).keys().map(func(n: int) -> int: return picked.get(n, -1))
			for _k in SHADES:
				if not taken.has(level):
					break
				level = (level + 2) % SHADES
			picked[r] = level
		out.append((picked[r] + 0.5) / SHADES)
	return out


## Finished lead turns to brass.
func set_done(on: bool) -> void:
	_done = on
	_shader.set_shader_parameter("solved", 1.0 if on else 0.0)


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


## Hatches the cells of every problem, strongly for a mistake and faintly for unfinished work.
func mark_problems(problems: Array) -> void:
	_forget_marks()
	for problem: Dictionary in problems:
		for i: int in problem.get("cells", []):
			_broken[i] = maxf(_broken.get(i, 0.0), 1.0 if problem.final else 0.35)
		for e: int in problem.get("edges", []):
			_broken_edges[e] = true
		if problem.has("clue"):
			_broken_clues[problem.clue] = true
		if problem.has("corner"):
			_broken_corners[problem.corner] = true
	_show_marks()


## Hatches the cells beside some lines, and whitens the lines.
func mark_edges(edges: Array) -> void:
	_forget_marks()
	for e: int in edges:
		_broken_edges[e] = true
		_broken[pane.edges[e].x] = 1.0
		_broken[pane.edges[e].y] = 1.0
	_show_marks()


func _show_marks() -> void:
	_mark_fade = 1.0 if Kit.motion(1) == 0 else 0.0
	_moving = true
	_upload()
	_paper.queue_redraw()


func _forget_marks() -> void:
	_broken.clear()
	_broken_edges.clear()
	_broken_clues.clear()
	_broken_corners.clear()


func clear_marks() -> void:
	if _broken.is_empty() and _broken_edges.is_empty() and _broken_corners.is_empty():
		return
	_forget_marks()
	_upload()
	_paper.queue_redraw()


## A band of light crosses the finished pane.
func celebrate() -> void:
	set_done(true)
	refresh()
	show_whole()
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
		_shader.set_shader_parameter("shake_by", sin(_shake * 18) * _shake)
	if not _moving:
		return
	_moving = false
	var k := minf(1.0, dt * 14)
	var fade := k * 0.4 if _sweep >= 0 else minf(1.0, dt * 20)
	if _mark_fade < 1.0:
		_mark_fade = minf(1.0, _mark_fade + dt * 4)
		_moving = true
		_paper.queue_redraw()
	for i in _shown.size():
		if absf(_lit[i] - _target_lit[i]) > 0.004 or _flash[i] > 0.004:
			_lit[i] = lerpf(_lit[i], _target_lit[i], k * 0.6)
			_flash[i] = lerpf(_flash[i], 0.0, fade)
			_moving = true
	for e in _edge_grow.size():
		if _edge_grow[e] < 1.0:
			_edge_grow[e] = minf(1.0, _edge_grow[e] + dt * 10)
			_moving = true
			_paper.queue_redraw()
	_upload()


func _upload() -> void:
	var images := {}
	for part: String in ["cells", "state", "across", "down"]:
		images[part] = Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBA8)
	for i in pane.cells.size():
		var at := pane.cells[i]
		images.cells.set_pixelv(at, Color(_shown[i], (state.colours[i] + 2) / 16.0))
		images.state.set_pixelv(at, Color(_lit[i], _flash[i], _broken.get(i, 0.0) * _mark_fade, _tone[i]))
	for e in pane.edges.size():
		var p := pane.edge_pos[e]
		var line := Color(_edge_grow[e] if state.cuts[e] else 0.0, _mark_fade if _broken_edges.has(e) else 0.0, 1.0 if state.joined.has(e) else 0.0, 1.0)
		(images.across if p.z == 0 else images.down).set_pixel(p.x, p.y, line)
	for part: String in images:
		var t: ImageTexture = _tex.get(part)
		if t == null or t.get_size() != Vector2(pane.width, pane.height):
			_tex[part] = ImageTexture.create_from_image(images[part])
			_shader.set_shader_parameter(part, _tex[part])
		else:
			t.update(images[part])
	_shader.set_shader_parameter("shade", 1.0 if show_shade else 0.0)
	_shader.set_shader_parameter("patterns", Save.settings.patterns)
	_shader.set_shader_parameter("strong", 1.0 if Save.settings.high_contrast else 0.0)


func set_shade(on: bool) -> void:
	show_shade = on
	_upload()
	_paper.queue_redraw()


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
	if not show_shade:
		# Without colours a link crosses the gap between joined cells.
		for e: int in state.joined:
			var ends := _edge_ends(e)
			var mid := (ends[0] + ends[1]) / 2
			var half := (ends[1] - ends[0]).orthogonal() * 0.15
			_paper.draw_line(mid - half, mid + half, Kit.LEAD, _cell * 0.075, true)
			_paper.draw_line(mid - half * 0.94, mid + half * 0.94, Kit.IVORY, _cell * 0.04, true)
	_draw_notes()
	for i: int in pane.cell_clue:
		var crowded := false
		for e: int in pane.cell_edges[i]:
			crowded = crowded or pane.edge_clue.has(e)
		Tokens.draw(_paper, pane.cell_clue[i], _corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, _cell * (0.72 if crowded else 1.0))
	for i: int in _broken_clues:
		_paper.draw_arc(_corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, _cell * 0.43, 0, TAU, 48, Color(Color.WHITE, _mark_fade), w * 0.5, true)
	for e: int in pane.edge_clue:
		var ends := _edge_ends(e)
		Tokens.draw(_paper, pane.edge_clue[e], (ends[0] + ends[1]) / 2, _cell)
	for v: Vector2i in pane.corner_clue:
		Tokens.draw(_paper, pane.corner_clue[v], _corner(v), _cell)
	for v: Vector2i in _broken_corners:
		_paper.draw_arc(_corner(v), _cell * 0.27, 0, TAU, 40, Color(Color.WHITE, _mark_fade), w * 0.5, true)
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


## The size of the piece being painted, clear of the fingertip.
func _draw_bubble() -> void:
	if not _down or _mode != "brush" or colour == ERASER or _last_cell < 0 or not Save.settings.count:
		return
	var text := str(state.group_size(_last_cell))
	var s := Kit.fs(46)
	var half := Vector2(s, s * 0.74)
	var at := _at + Vector2(0, -98 - half.y)
	if at.y < half.y + 6:
		at = _at + Vector2(-132 if _at.x > 190 else 132, 0)
	at = at.clamp(half + Vector2.ONE * 6, size - half - Vector2.ONE * 6)
	_bubble.draw_style_box(Kit.box(Kit.IVORY, Vector2.ZERO, Kit.LEAD, 4), Rect2(at - half, half * 2))
	var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	_bubble.draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.INK)


func _draw_pointer(w: float) -> void:
	if _down and _mode == "cut" and _dragged:
		_paper.draw_arc(_corner(_tip), _cell * 0.3, 0, TAU, 40, Kit.AMBER, w * 0.5, true)
	elif _hover >= 0:
		var ends := _edge_ends(_hover)
		_paper.draw_line(ends[0], ends[1], Color(Kit.AMBER, 0.85), w * 0.6)
	if _down and _mode == "brush" and _last_cell >= 0:
		# The cell under the finger, drawn from the lead inwards and fading out.
		var held := Rect2(_corner(pane.cells[_last_cell]), Vector2(_cell, _cell)).grow(-w * 0.5)
		for k in 5:
			_paper.draw_rect(held.grow(-_cell * 0.022 * (k + 0.5)), Color(1, 0.97, 0.88, 0.5 * (1.0 - k / 5.0)), false, _cell * 0.024)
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
	if event is InputEventScreenTouch:
		if event.canceled:
			_let_go()
		else:
			_finger(event.index, event.position, event.pressed)
		accept_event()
	elif event is InputEventScreenDrag:
		_finger_moved(event.index, event.position)
		accept_event()
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()  # the same finger, already seen as a touch
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_finger(-1, event.position, event.pressed)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not _down:
			zoom_about(event.position, event.position, 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15)
		accept_event()
	elif event is InputEventMouseMotion:
		if _fingers.has(-1):
			_finger_moved(-1, event.position)
		else:
			_point_at(_nearest_edge(event.position) if tool == "cut" or (tool == "both" and _on_line(event.position)) else -1)
	elif event is InputEventKey and event.pressed:
		_key(event)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and not _fingers.is_empty():
		_let_go()


func _point_at(e: int) -> void:
	if e != _hover:
		_hover = e
		_paper.queue_redraw()


func _finger(id: int, at: Vector2, down: bool) -> void:
	if down:
		if _fingers.is_empty():
			_fingers[id] = at
			_begin(at)
		elif _fingers.size() == 1:
			if not _pinching and _dragged and Time.get_ticks_msec() - _press_ms > PALM_MS:
				return
			_fingers[id] = at
			_drop_stroke()
			_pinching = true
		return
	if not _fingers.erase(id):
		return
	if not _pinching:
		_finish(at)
	if _fingers.is_empty():
		_pinching = false
		lifted.emit()


func _finger_moved(id: int, at: Vector2) -> void:
	if not _fingers.has(id):
		return
	var was: Vector2 = _fingers[id]
	_fingers[id] = at
	if not _pinching:
		_drag(at)
	elif _fingers.size() == 2:
		for other: int in _fingers:
			if other != id:
				var still: Vector2 = _fingers[other]
				zoom_about((was + still) / 2, (at + still) / 2, at.distance_to(still) / maxf(was.distance_to(still), 1.0))


func _let_go() -> void:
	_drop_stroke()
	_fingers.clear()
	_pinching = false
	lifted.emit()


## Takes back what the finger did since it landed.
func _drop_stroke() -> void:
	if not _down:
		return
	_down = false
	_hover = -1
	state.cancel()
	_seen_cuts = state.cuts.duplicate()
	refresh()
	_bubble.queue_redraw()


func _begin(at: Vector2) -> void:
	_down = true
	_dragged = false
	_press = at
	_at = at
	_press_ms = Time.get_ticks_msec()
	_tip = _nearest_corner(at)
	_laying = -1
	_denied = -1
	_last_cell = -1
	_cursor = -1
	_mode = tool
	clear_marks()
	touched.emit()
	if tool == "pick":
		return
	state.begin()
	if tool == "both":
		_mode = "" if _on_line(at) or _cell_at(at) < 0 else "brush"
	if _mode == "brush":
		_brush_down(at)
	elif _mode != "note":
		_hover = _nearest_edge(at)
	_paper.queue_redraw()


## Shares of a cell between a point and the nearest upright and level line.
func _line_gaps(at: Vector2) -> Vector2:
	var p := (at - _origin) / _cell
	return (p - p.round()).abs()


func _on_line(at: Vector2) -> bool:
	var gaps := _line_gaps(at)
	return minf(gaps.x, gaps.y) < LINE_ZONE


func _drag(at: Vector2) -> void:
	var from := _at
	_at = at
	if not _dragged:
		if at.distance_to(_press) < _cell * 0.35:
			return
		if _mode == "":
			_mode = _guess(at - _press)
			if _mode == "brush":
				_brush_down(_press)
		from = _press
	_dragged = true
	_hover = -1
	if _mode == "cut":
		_follow(at)
	elif _mode == "brush":
		var steps := ceili(from.distance_to(at) / (_cell * 0.15))
		for k in steps:
			_brush_to(from.lerp(at, (k + 1.0) / steps))
		if _stale:
			refresh()
		_bubble.queue_redraw()


## A drag along the line it started on means lead. A drag across it means the brush.
func _guess(way: Vector2) -> String:
	var gaps := _line_gaps(_press)
	var along_level := absf(way.x) >= absf(way.y)
	if _cell_at(_press) < 0 or (gaps.y if along_level else gaps.x) < LINE_ZONE:
		return "cut"
	return "brush"


func _brush_down(at: Vector2) -> void:
	_last_cell = _cell_at(at)
	if _last_cell < 0:
		return
	if colour == ERASER:
		_was_painted = false
		_wipe(_last_cell)
		refresh()
		return
	_was_painted = state.brushed.has(_last_cell) and colour in [AUTO, state.colours[_last_cell]]
	if not _was_painted:
		state.paint(_last_cell, colour)
		_painted()
		refresh()
	_bubble.queue_redraw()


func _brush_to(at: Vector2) -> void:
	var c := _cell_at(at)
	if c < 0 or c == _last_cell:
		return
	var off := (at - _origin) / _cell - Vector2(pane.cells[c]) - Vector2(0.5, 0.5)
	if maxf(absf(off.x), absf(off.y)) > CELL_ZONE:
		return
	if colour == ERASER:
		_last_cell = c
		_wipe(c)
		return
	if _last_cell < 0:
		_brush_down(at)
		return
	for _guard in 24:
		var next := _step_towards(c)
		if next < 0 or _last_cell == c:
			return
		if not state.extend(_last_cell, next):
			var e := state.edge_between(_last_cell, next)
			if e != _denied:
				_deny(e)
			_denied = e
			return
		_last_cell = next
		_denied = -1
		_painted()


## The next cell from the last painted one towards another. A slanted stroke prefers a
## cell it has already painted, then the longer way.
func _step_towards(goal: int) -> int:
	var gap := pane.cells[goal] - pane.cells[_last_cell]
	var ways: Array[Vector2i] = [Vector2i(signi(gap.x), 0), Vector2i(0, signi(gap.y))]
	if absi(gap.y) > absi(gap.x):
		ways.reverse()
	var g := state.groups()
	var best := -1
	for way in ways:
		var c: int = pane.index.get(pane.cells[_last_cell] + way, -1)
		if way != Vector2i.ZERO and c >= 0 and (best < 0 or (g[c] == g[_last_cell] and g[best] != g[c])):
			best = c
	return best


func _painted() -> void:
	Sound.play("paint")
	Sound.buzz(8)
	_stale = true


func _wipe(c: int) -> void:
	if state.colours[c] < 0 and not state.brushed.has(c):
		return
	state.wipe(c)
	Sound.play("note")
	_stale = true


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
	if on:
		_upload()
		_paper.queue_redraw()
	else:
		refresh()


func _deny(e: int) -> void:
	_shake_edge = e
	_shake = 0.0 if Save.settings.reduced_motion else 1.0
	_shader.set_shader_parameter("shake", Vector3(pane.edge_pos[e]))
	Sound.play("deny")
	Sound.buzz(30)
	_paper.queue_redraw()


func _finish(at: Vector2) -> void:
	_down = false
	_hover = -1
	_bubble.queue_redraw()
	if not _dragged:
		_tap(at)
	if tool == "pick":
		return
	_commit()
	_paper.queue_redraw()


func _commit() -> void:
	if _mode == "brush" and colour == AUTO and _last_cell >= 0 and state.brushed.has(_last_cell):
		state.part_colours(_last_cell)
	if state.commit():
		refresh()
		changed.emit()


func _tap(at: Vector2) -> void:
	match _mode:
		"":
			var e := _nearest_edge(at)
			if e >= 0:
				_change(e, not state.cuts[e])
			elif _cell_at(at) >= 0:
				_mode = "brush"
				_brush_down(at)
				_brush_tap()
		"cut":
			var e := _nearest_edge(at)
			if e >= 0:
				_change(e, not state.cuts[e])
		"brush":
			_brush_tap()
		"note":
			_note(at)
		"pick":
			_pick(at)


## A tap paints a cell, or clears it when it had that paint. Two quick taps paint
## everything the lead encloses.
func _brush_tap() -> void:
	if _last_cell < 0 or colour == ERASER:
		return
	var now := Time.get_ticks_msec()
	var twice := _tapped == _last_cell and now - _tapped_ms < 350
	_tapped = -1 if twice else _last_cell
	_tapped_ms = now
	var owner := pane.regions(state.cuts)
	if twice and owner.count(owner[_last_cell]) < owner.size():
		state.fill(_last_cell, colour)
		_painted()
	elif _was_painted:
		_wipe(_last_cell)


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


## Arrows move between cells. Shift and an arrow toggles the lead on that side, or paints
## across it with the brush. Enter or Space works like a tap. Plus and minus zoom.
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
			_key_line(pane.cell_edges[_cursor][d])
		else:
			var step: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][d]
			_cursor = pane.index.get(pane.cells[_cursor] + step, _cursor)
			Reader.say(cell_text(_cursor))
		_paper.queue_redraw()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _cursor >= 0 and not event.echo:
		accept_event()
		var centre := _corner(pane.cells[_cursor]) + Vector2(_cell, _cell) / 2
		if tool == "pick":
			_pick(centre)
			return
		_key_begin("note" if tool == "note" else "brush")
		if _mode == "brush":
			_brush_down(centre)
		_tap(centre)
		_commit()
		lifted.emit()
	elif event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		accept_event()
		var at := size / 2 if _cursor < 0 else _corner(pane.cells[_cursor]) + Vector2(_cell, _cell) / 2
		zoom_about(at, size / 2, 1 / 1.25 if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else 1.25)


func _key_begin(mode: String) -> void:
	clear_marks()
	touched.emit()
	_mode = mode
	_last_cell = -1
	state.begin()


func _key_line(e: int) -> void:
	if e < 0:
		return
	_key_begin("brush" if tool == "brush" else "cut")
	if _mode == "cut" or colour == ERASER:
		_change(e, _mode == "cut" and not state.cuts[e])
	else:
		_last_cell = _cursor
		var to := pane.edges[e].y if pane.edges[e].x == _cursor else pane.edges[e].x
		if not state.brushed.has(_cursor) or colour >= 0:
			state.paint(_cursor, colour)
		if state.extend(_cursor, to):
			_cursor = to
			_painted()
		else:
			_deny(e)
	_commit()
	lifted.emit()


## A cell in words: place, paint, lead, clues, note and mistake.
func cell_text(c: int) -> String:
	const SIDES: Array[String] = ["right", "below", "left", "above"]
	var out := PackedStringArray(["Row %d, column %d" % [pane.cells[c].y + 1, pane.cells[c].x + 1]])
	if state.colours[c] >= 0:
		var n := state.group_size(c)
		out.append("%s, piece of %d %s" % [Kit.glass_name(state.colours[c]), n, "cell" if n == 1 else "cells"])
	else:
		out.append("Blank")
	var lead := PackedStringArray()
	for d in 4:
		var e: int = pane.cell_edges[c][d]
		if e < 0 or state.cuts[e]:
			lead.append(SIDES[d])
	if not lead.is_empty():
		out.append("Lead " + ", ".join(lead))
	if pane.cell_clue.has(c):
		out.append(Tokens.words(pane.cell_clue[c]))
	for d in 4:
		if pane.edge_clue.has(pane.cell_edges[c][d]):
			out.append(Tokens.words(pane.edge_clue[pane.cell_edges[c][d]], SIDES[d]))
	for k: Array in [[Vector2i(0, 0), "top left"], [Vector2i(1, 0), "top right"], [Vector2i(0, 1), "bottom left"], [Vector2i(1, 1), "bottom right"]]:
		if pane.corner_clue.has(pane.cells[c] + k[0]):
			out.append("%s at the %s" % [Tokens.words(pane.corner_clue[pane.cells[c] + k[0]]), k[1]])
	if state.cell_notes.has(c):
		out.append("Note " + state.cell_notes[c])
	if _broken.get(c, 0.0) == 1.0:
		out.append("Marked as a mistake")
	return ". ".join(out)


func _edge_text(e: int) -> String:
	var p := pane.edge_pos[e]
	return "Line %s row %d, column %d. %s" % ["right of" if p.z == 0 else "below", p.y + 1, p.x + 1,
			"Fixed lead" if pane.locked.has(e) else ("Lead" if state.cuts[e] else "No lead")]


## What the reader says about a point on the screen, which read_act() then acts on.
func read_at(at: Vector2) -> String:
	_read_spot = at - global_position
	_read_edge = _nearest_edge(_read_spot) if tool == "cut" or (tool == "pick" and pick_kind == "edge") else -1
	var c := _cell_at(_read_spot)
	if c >= 0:
		_cursor = c
	_point_at(_read_edge)
	_paper.queue_redraw()
	if _read_edge >= 0:
		return _edge_text(_read_edge)
	return cell_text(c) if c >= 0 else "Outside the pane"


## Does what a finger would do there, and says how it went. Cells painted one after another
## join into one piece until the piece is used again.
func read_act() -> String:
	if tool == "pick":
		_pick(_read_spot)
		return ""
	if _read_edge >= 0:
		_key_begin("cut")
		var was := state.cuts[_read_edge]
		_change(_read_edge, not was)
		var stuck := state.cuts[_read_edge] == was
		_commit()
		lifted.emit()
		return "This lead is fixed" if stuck else _edge_text(_read_edge)
	var c := _cell_at(_read_spot)
	if c < 0 or tool in ["", "cut"]:
		return ""
	if tool == "note":
		_key_begin("note")
		_note(_read_spot)
		_commit()
		return cell_text(c)
	var g := state.groups()
	var on := _read_cell >= 0 and state.brushed.has(_read_cell) and colour != ERASER
	if on and g[_read_cell] == g[c]:
		_read_cell = -1
		return "Piece finished with %d cells" % state.group_size(c)
	_key_begin("brush")
	if colour == ERASER:
		_wipe(c)
	else:
		var from := -1
		var barred := false
		for d in 4:
			var j: int = pane.index.get(pane.cells[c] + [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP][d], -1)
			if on and j >= 0 and g[j] == g[_read_cell]:
				barred = barred or pane.locked.has(pane.cell_edges[c][d])
				from = j if not pane.locked.has(pane.cell_edges[c][d]) else from
		if from >= 0:
			state.extend(from, c)
		else:
			state.paint(c, colour)
		_painted()
		_read_cell = c
		if barred and from < 0:
			_commit()
			lifted.emit()
			return "Fixed lead is in between, so this is a new piece. " + cell_text(c)
	_commit()
	lifted.emit()
	return cell_text(c)
