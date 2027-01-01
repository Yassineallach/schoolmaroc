class_name BoardView
extends Control
## Draws a pane and turns touches into strokes.
##
## Tools: "both", "cut", "brush" and "note" change the board. "both" lays lead when the
## touch starts on a line and paints when it starts inside a cell. "pick" reports touches
## through [signal picked] for the editor. "tint" recolours pieces of a finished pane. ""
## makes the view read-only.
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
const BELLS: Array[int] = [-12, -8, -5, -3, 0, 2, 4, 7, 9, 12, 16]  # notes of the pieces, the largest lowest
const PAD := 0.3  # room round the pane for its frame and shadow, in cells
const SHADES := 5  # neighbouring pieces never share one of these
const MILESTONES: Array[int] = [3, 6, 10, 15, 21]  # runs at which every piece that fits answers
const PALM_MS := 300  # a second finger later than this into a stroke is a resting palm

var pane: Pane
var state: BoardState
var tool := ""
var pick_kind := "cell"
var colour := AUTO
var stamp := "×"
var show_shade := true
var live := true
var margin := 0.38  # empty border in cells

var _cell := 64.0
var _origin := Vector2.ZERO
var _base := 64.0  # cell size when the whole pane shows
var _zoom := 1.0
var _pan := Vector2.ZERO
var _whole: IconButton
var _bubble: Control
var _glass: ColorRect
var _paper: Control
var _ink: Corrections
var bits: Splinters
var praise: Praise
var _shader: ShaderMaterial
var _tex := {}
var _shown: PackedColorArray
var _shown_kind: PackedInt32Array  # palette numbers on screen, -1 for clear
var _old: PackedColorArray  # what each cell held before that
var _old_kind: PackedInt32Array
var _poured: PackedFloat32Array  # seconds since the glass changed, below 0 while it waits its turn
var _fill: PackedFloat32Array  # seconds a cell takes when colour runs on from cell to cell
var _side: PackedFloat32Array  # where the new glass runs in from, as the shader counts it
var _entry := Vector2i.ZERO  # the way the brush went into the last cell
var _entered := {}  # cells painted since the last refresh -> the way in, and their turn
var _heat: PackedFloat32Array  # seconds since lead was laid at each corner
var _gleam: PackedFloat32Array  # seconds since light began to cross each cell's piece
var _gleam_way: PackedVector2Array  # where that light starts and ends
var _dull := {}  # pieces that break or lack something
var _proud := {}  # pieces that have had their gleam
var _run_of := 0  # pieces that came to fit one after another, without a mistake or an undo
var _chimes: Array[Vector2] = []  # seconds to wait and step of the scale
var _lit: PackedFloat32Array
var _target_lit: PackedFloat32Array
var _tone: PackedFloat32Array  # shade of the piece each cell is in, 0 to 1
var _done := false
var _broken := {}  # cell -> 1 for a mistake, less for unfinished work
var _broken_edges := {}
var _marked := false  # false while old marks fade out
var _lead: PackedFloat32Array  # length of each lead on screen, before easing
var _tie: PackedFloat32Array  # the same for the dashes of joined cells
var _backwards: PackedByteArray  # lead that grows from the lower or right end
var _refused := INF  # seconds since fixed lead was touched
var _moving := false
var _since := -1.0  # seconds since the pane was solved, or -1
var _wave := {}  # piece -> second at which the shimmer reaches it
var _rung := {}
var _owner: PackedInt32Array
var _spot := Vector2.ZERO  # the last change, in cells: the solder starts here
var _due: PackedFloat32Array  # when the solder reaches each corner
var _sparked := {}
var _laid := INF  # seconds since the pane came onto the bench
var _flown := false  # it came with the camera, so it does not land
var _by_camera := 1.0  # its size while the camera is still on the way
var _heave := INF  # and since it was solved
var _hit := Vector2.ZERO  # the last blow the pane took, in pixels
var _hit_for := INF  # and seconds since
var _lies := Vector2.ZERO  # where the camera holds it
var _snap := INF  # and since the lead took another corner
var _run := 0  # leads laid in this stroke
var _bubble_size := 0
var _bubble_for := INF
var _bubble_at := Vector2.ZERO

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
	accessibility_name = Words.of("Pane")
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
	_ink = Corrections.new()
	add_child(_ink)
	praise = Praise.new()
	add_child(praise)
	bits = Splinters.new()
	add_child(bits)
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)
	offset_transform_enabled = true
	offset_transform_visual_only = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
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
	_backwards.resize(p.edges.size())
	_backwards.fill(0)
	_spot = Vector2(p.width, p.height) / 2
	_forget_marks()
	_ink.write([] as Array[Dictionary])
	_fingers.clear()
	_pinching = false
	_down = false
	_cursor = -1
	_end_glow()
	_laid = INF
	_heave = INF
	_hit_for = INF
	praise.clear()
	bits.clear()
	_chimes.clear()
	_layout()
	refresh(true)
	remember()


## The pane comes to lie on the bench and its clues are put on, from the upper left to the
## lower right. The first touch finds everything in its place.
func arrive(from_altar := false) -> void:
	if Motion.still():
		return
	_laid = 0.0
	_flown = from_altar
	_moving = true
	_pose()
	_paper.queue_redraw()


## Lies where the pane on the altar shows: its middle in this control, and the size of a cell.
func lie_at(middle: Vector2, cell: float) -> void:
	_by_camera = cell / _cell
	_lies = middle - board_rect().get_center()
	_pose()


func _pose() -> void:
	var by := 1.0 if _flown else lerpf(0.9, 1.0, Motion.at("land", _laid))
	offset_transform_scale = Vector2.ONE * _by_camera * (by + 0.05 * Motion.swing(Motion.at("heave", _heave)))
	offset_transform_position = _lies + _hit * 1.6 * Motion.swing(Motion.at("knock", _hit_for))


## A blow that the pane gives way to for a moment, by so many pixels.
func knock(by: Vector2) -> void:
	if Motion.still():
		return
	_hit = by
	_hit_for = 0.0
	_moving = true


## The size of a clue while the pane is laid out.
func _popped(at: Vector2) -> float:
	if _laid == INF:
		return 1.0
	return Motion.at("clue", _laid - 0.08 - Motion.late(roundi(at.x + at.y), Motion.CLUE_GAP, Motion.CLUE_ALL))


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
	_shader.set_shader_parameter("dashes", 7.0 if _cell >= 75 else 6.0)
	_paper.queue_redraw()
	_ink.origin = _origin
	_ink.cell = _cell
	praise.origin = _origin
	praise.cell = _cell
	_ink.queue_redraw()


## The size of the pane without its zoom.
func whole_size() -> Vector2:
	return Vector2(pane.width, pane.height) * _base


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


func show_whole() -> void:
	if _zoom == 1.0:
		return
	var from := _zoom
	var start := _pan
	Motion.play(self, "whole", func(k: float) -> void:
		_zoom = lerpf(from, 1.0, k)
		_pan = start * (1.0 - k)
		_layout())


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
	_owner = owner
	_target_lit.resize(n)
	if _shown.size() != n:
		instantly = true
		for list: PackedFloat32Array in [_poured, _fill, _side, _lit, _gleam]:
			list.resize(n)
		_gleam.fill(INF)
		_gleam_way.resize(n)
		_shown.resize(n)
		_old.resize(n)
		_old_kind.resize(n)
		_heat.resize((pane.width + 1) * (pane.height + 1))
		_heat.fill(INF)
		_shown_kind.resize(n)
		_lead.resize(pane.edges.size())
		_tie.resize(pane.edges.size())
	var new_glass := PackedInt32Array()
	for i in n:
		var c := state.colours[i]
		# Colour lands in the same frame as the touch.
		var next := Kit.glass(c) if c >= 0 else Kit.CLEAR
		if not next.is_equal_approx(_shown[i]):
			_old[i] = _shown[i]
			_old_kind[i] = _shown_kind[i]
			new_glass.append(i)
		_shown_kind[i] = c
		_shown[i] = next
		var fits := not live or not dull.has(owner[i])
		_target_lit[i] = 0.0 if c < 0 else (1.0 if fits else (0.4 if state.brushed.has(i) else 0.0))
	var far := 0
	var first := 99  # colour starts in the nearest cell at once
	for i in new_glass:
		far = maxi(far, _steps_to(i))
		first = mini(first, _steps_to(i))
	for i in new_glass:
		_pour(i, first, far)
	_entered.clear()
	_tone = _shades(owner)
	_dull = dull
	if instantly:
		_poured.fill(INF)
		_lit = _target_lit.duplicate()
		for e in _lead.size():
			_lead[e] = state.cuts[e]
			_tie[e] = 1.0 if state.joined.has(e) else 0.0
	_advance(0.0)
	_moving = true
	_upload()
	_paper.queue_redraw()


## Colour runs through a piece from the finger on. A cell that the brush enters fills from that side.
func _pour(i: int, first: int, far: int) -> void:
	var way := Vector2(pane.cells[i]) + Vector2(0.5, 0.5) - _spot
	if _entered.has(i):
		way = Vector2(_entered[i].x, _entered[i].y)
	if far > first:
		# The front is an arc: the next cell begins once its middle is across, so it never breaks.
		var gap := minf(Motion.FLOOD_GAP, Motion.FLOOD_ALL / (far - first))
		_fill[i] = gap / 0.79
		_poured[i] = 0.02 - (_steps_to(i) - first) * gap
	else:
		_fill[i] = 0.0
		_poured[i] = 0.03
	if way.length() < 0.1:
		_side[i] = 0
	elif absf(way.x) >= absf(way.y):
		_side[i] = 1 if way.x > 0 else 2
	else:
		_side[i] = 3 if way.y > 0 else 4


## How many cells the colour crosses before it comes to this one.
func _steps_to(i: int) -> int:
	if _entered.has(i):
		return _entered[i].z
	var way := (Vector2(pane.cells[i]) + Vector2(0.5, 0.5) - _spot).abs()
	return roundi(way.x + way.y)


func _reveal(i: int) -> float:
	if _fill[i] > 0 and not Motion.still():
		return clampf(_poured[i] / _fill[i], 0, 1)
	return Motion.at("pour", _poured[i])


## The pieces that are closed, whole and obey every rule, by their cells. Blank ones only count
## while they are small, or what is left of the pane would pass for one.
func _fitting() -> Dictionary:
	var out := {}
	if not live:
		return out
	var parts := {}
	for i in _owner.size():
		if not _dull.has(_owner[i]):
			parts.get_or_add(_owner[i], PackedInt32Array()).append(i)
	for r: int in parts:
		var cells: PackedInt32Array = parts[r]
		var blank := 0
		for i in cells:
			blank += int(state.colours[i] < 0)
		if (blank == 0 or (blank == cells.size() and blank * 3 <= _owner.size())) and cells.size() < _owner.size():
			out[cells] = true
	return out


## Takes the pieces that fit for known, so that only later ones gleam.
func remember() -> void:
	_proud = _fitting()
	_run_of = 0


## Light crosses each piece that has come to fit, with the next note of a scale. One after another
## they make a run, and the longer it is, the more light comes off them.
func _praise() -> void:
	var now := _fitting()
	var more := now.size() - _proud.size()  # a piece that only changed its shape adds nothing
	if more < 0:
		_run_of = 0
	var was := _run_of
	var step := now.size()
	for cells: PackedInt32Array in now:
		step -= int(not _proud.has(cells))
	var wait := 0.0
	for cells: PackedInt32Array in now:
		if not _proud.has(cells):
			_cross(cells, wait)
			_chimes.append(Vector2(wait + 0.04, step))
			if more > 0 and _run_of - was < more:
				_run_of += 1
				_light_up(cells, _run_of, wait)
			step += 1
			wait += 0.09
	if wait > 0:
		Sound.buzz(mini(20 + 3 * maxi(0, _run_of - 1), 38))
	if _run_of > was:
		if _run_of > 1:
			Sound.shimmer(_run_of - 2)
			praise.tag(_highest(now, _proud), _run_of)
		if MILESTONES.any(func(n: int) -> bool: return was < n and _run_of >= n):
			for cells: PackedInt32Array in now:
				if _proud.has(cells):
					_cross(cells, 0.18)
	_proud = now


## The lead round a piece shines and chips of its light rise, more of them the longer the run.
func _light_up(cells: PackedInt32Array, run: int, wait := 0.0) -> void:
	var at: Array[Vector2i] = []
	for i in cells:
		at.append(pane.cells[i])
	praise.seam(Corrections.outlines(at, 0.0), minf(1.0, run / 6.0), wait)
	var n := mini(5 + 2 * run, 19)
	for k in n:
		var i := cells[k * cells.size() / n]
		bits.glints(_corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, 1, _light_of(i), _cell)


## The colour of the light that comes off a cell.
func _light_of(i: int) -> Color:
	return Kit.glass(state.colours[i]).lightened(0.3) if state.colours[i] >= 0 else Praise.GOLD


## The top of the newest pieces, in cells.
func _highest(now: Dictionary, before: Dictionary) -> Vector2:
	var best := Vector2(0, INF)
	for cells: PackedInt32Array in now:
		if not before.has(cells):
			for i in cells:
				var p := Vector2(pane.cells[i]) + Vector2(0.5, 0.0)
				if p.y < best.y:
					best = p
	return best


## A piece that was set in from outside comes to its place.
func present(cells: PackedInt32Array) -> void:
	_cross(cells, 0.0)
	_light_up(cells, 4)
	_chimes.append(Vector2(0.0, 4))
	_chimes.append(Vector2(0.09, 7))
	knock(Vector2(0, 5))


## Sends a gleam over some cells after a while.
func _cross(cells: PackedInt32Array, wait: float) -> void:
	if Motion.still():
		return
	var way := Vector2(INF, -INF)
	for i in cells:
		var at := pane.cells[i].x * 0.8 - pane.cells[i].y * 0.6
		way = Vector2(minf(way.x, at - 0.8), maxf(way.y, at + 1.2))
	for i in cells:
		_gleam[i] = -wait
		_gleam_way[i] = way
	_moving = true


## Everything on the pane is right: one gleam over all of it.
func approve() -> void:
	_cross(PackedInt32Array(range(pane.cells.size())), 0.0)
	for k in 3:
		_chimes.append(Vector2(0.09 * k, 2 * k))
	praise.seam(_frame(), 0.6)
	_moving = true


## The seam round the whole pane.
func _frame() -> Array[PackedVector2Array]:
	return Corrections.outlines(pane.cells, 0.0)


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
			if taken.has(level):
				level = _make_way(r, beside, picked)
			picked[r] = level
	for r in owner:
		out.append((picked[r] + 0.5) / SHADES)
	return out


## Frees a shade for a piece whose neighbours have them all, by giving some of those another one.
func _make_way(r: int, beside: Dictionary, picked: Dictionary) -> int:
	for level in SHADES:
		var moved := picked.duplicate()
		for n: int in beside[r]:
			if picked.get(n, -1) != level:
				continue
			for other in SHADES:
				if other != level and not beside[n].keys().any(func(m: int) -> bool: return moved.get(m, -1) == other):
					moved[n] = other
					break
		if not beside[r].keys().any(func(n: int) -> bool: return moved.get(n, -1) == level):
			picked.merge(moved, true)
			return level
	return 0


## Finished lead turns to brass.
## The light that falls through the pane, a pixel per cell.
func colours_image() -> Image:
	var out := Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGB8)
	for i in pane.cells.size():
		out.set_pixelv(pane.cells[i], Kit.glass(state.colours[i]) if state.colours[i] >= 0 else Kit.CLEAR)
	return out


func set_done(on: bool) -> void:
	_done = on
	_shader.set_shader_parameter("solved", 1.0 if on else 0.0)
	if not on:
		_end_glow()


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


## Marks one problem after another in red, and leaves the glass to be seen. A problem with a clue
## gets a cross beside it, any other one on its piece. Returns the second at which each rule gets
## its first mark.
func mark_problems(problems: Array) -> Dictionary:
	_forget_marks()
	_run_of = 0
	var marks: Array[Dictionary] = []
	var used := {}
	var turn := {}
	for problem: Dictionary in problems:
		if not turn.has(problem.rule):
			turn[problem.rule] = Corrections.wait_of(marks.size())
		for i: int in problem.get("cells", []):
			_broken[i] = maxf(_broken.get(i, 0.0), 1.0 if problem.final else 0.35)
		marks.append(_correction(problem, used))
	_write(marks)
	return turn


func _correction(problem: Dictionary, used: Dictionary) -> Dictionary:
	var m := {"faint": not problem.final, "lines": [], "crosses": [], "rings": []}
	if problem.has("corner"):
		var v: Vector2i = problem.corner
		m.rings.append(Vector2(v))
		m.crosses.append(Vector2(v) + Vector2(0.33 if v.x < pane.width else -0.33, -0.33 if v.y > 0 else 0.33))
		return m
	var parts := {}
	for i: int in problem.get("cells", []):
		parts.get_or_add(_owner[i], []).append(i)
	for r: int in parts:
		if not used.has(parts[r]):  # two rules that one piece breaks share the line round it
			used[parts[r]] = true
			var at: Array[Vector2i] = []
			for i: int in parts[r]:
				at.append(pane.cells[i])
			if at.size() > 1:  # round a single cell it would look like a button
				m.lines.append_array(Corrections.outlines(at))
			if not problem.has("clue") and not problem.has("edges"):
				m.crosses.append(_free_place(parts[r], used))
	if problem.has("clue") and not used.has(problem.clue):
		used[problem.clue] = true
		m.crosses.append(Vector2(pane.cells[problem.clue]) + Vector2(0.83, 0.18))
	for e: int in problem.get("edges", []):
		_broken_edges[e] = true
		m.crosses.append(_beside_edge(e))
	return m


## A cross for a whole piece stands near its middle, in a cell without a clue if there is one.
func _free_place(cells: Array, used: Dictionary) -> Vector2:
	var middle := Vector2.ZERO
	for i: int in cells:
		middle += Vector2(pane.cells[i]) / cells.size()
	var best: int = cells[0]
	var least := INF
	for i: int in cells:
		var far := middle.distance_to(pane.cells[i]) + (20.0 if pane.cell_clue.has(i) else 0.0) + (40.0 if used.has(i) else 0.0)
		if far < least:
			least = far
			best = i
	used[best] = true
	return Vector2(pane.cells[best]) + (Vector2(0.83, 0.18) if pane.cell_clue.has(best) else Vector2(0.5, 0.5))


func _beside_edge(e: int) -> Vector2:
	var p := pane.edge_pos[e]
	var along := 0.86 if pane.edge_clue.has(e) else 0.5
	return Vector2(p.x + 1, p.y + along) if p.z == 0 else Vector2(p.x + along, p.y + 1)


## A cross on each of some lines, which turn white.
func mark_edges(edges: Array) -> void:
	_forget_marks()
	_run_of = 0
	var marks: Array[Dictionary] = []
	for e: int in edges:
		_broken_edges[e] = true
		_broken[pane.edges[e].x] = 1.0
		_broken[pane.edges[e].y] = 1.0
		marks.append({"crosses": [_beside_edge(e)]})
	_write(marks)


func _write(marks: Array[Dictionary]) -> void:
	_marked = true
	_ink.write(marks)
	_moving = true
	_upload()


func _forget_marks() -> void:
	_marked = false
	_broken.clear()
	_broken_edges.clear()


## The marks leave with the next touch.
func clear_marks() -> void:
	if not _marked:
		return
	_marked = false
	_ink.leave()
	_moving = true


## In the frame of the last touch every glass is whole, the lead is brass and all of the pane
## flares. Then solder runs along the seams from that touch, and the pieces light up one after
## another from top to bottom, each with its bell.
func celebrate() -> void:
	set_done(true)
	refresh()
	show_whole()
	_poured.fill(INF)
	_lit = _target_lit.duplicate()
	for e in _lead.size():
		_lead[e] = state.cuts[e]
	_laid = INF
	_heave = 0.0
	_chimes.clear()
	_since = 0.0
	_moving = true
	var top := {}  # piece -> its highest cell, then the one farthest left
	for i in _owner.size():
		var rank := pane.cells[i].y * 100 + pane.cells[i].x
		top[_owner[i]] = mini(top.get(_owner[i], rank), rank)
	var order := top.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return top[a] < top[b])
	_wave = {}
	_rung = {}
	var gap := minf(Motion.WAVE_GAP, Motion.WAVE_ALL / maxi(1, order.size() - 1))
	for k in order.size():
		_wave[order[k]] = 0.16 + k * gap
	for r: int in order:
		var cells := PackedInt32Array()
		for i in _owner.size():
			if _owner[i] == r:
				cells.append(i)
		_cross(cells, _wave[r])
	if not Motion.still():
		Sound.play("solder")
	Sound.buzz(40)
	_run_solder()
	_flare()
	_upload()


## Seconds until the solder reaches each corner, by the shortest way along the seams.
func _run_solder() -> void:
	var wide := pane.width + 1
	var far := PackedFloat32Array()
	far.resize(wide * (pane.height + 1))
	far.fill(-1.0)
	var ways := {}  # corner -> corners it shares a seam with
	for y in pane.height + 1:
		for x in wide:
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var a := Vector2i(x, y)
				var b := a + step
				if b.x > pane.width or b.y > pane.height:
					continue
				var one: int = pane.index.get(a, -1)
				var two: int = pane.index.get(a - Vector2i(step.y, step.x), -1)
				var e := _edge_between(a, b)
				if (one >= 0) != (two >= 0) or (e >= 0 and state.cuts[e]):
					ways.get_or_add(a, []).append(b)
					ways.get_or_add(b, []).append(a)
	var longest := 1.0
	while not ways.is_empty():
		# Seams that hang together with nothing reached yet start by their distance.
		var start: Vector2i = ways.keys()[0]
		for v: Vector2i in ways:
			if _spot.distance_squared_to(v) < _spot.distance_squared_to(start):
				start = v
		far[start.y * wide + start.x] = 0.0 if longest == 1.0 else _spot.distance_to(start)
		var line: Array[Vector2i] = [start]
		while not line.is_empty():
			var v: Vector2i = line.pop_front()
			for w: Vector2i in ways[v]:
				if far[w.y * wide + w.x] < 0:
					far[w.y * wide + w.x] = far[v.y * wide + v.x] + 1.0
					longest = maxf(longest, far[w.y * wide + w.x])
					line.append(w)
		for v: Vector2i in ways.keys():
			if far[v.y * wide + v.x] >= 0:
				ways.erase(v)
	var per := minf(Motion.secs("solder") / longest, 0.12)
	for i in far.size():
		far[i] = far[i] * per if far[i] >= 0 else 99.0
	_due = far
	_sparked = {}
	var map := Image.create_from_data(wide, pane.height + 1, false, Image.FORMAT_RF, far.to_byte_array())
	_shader.set_shader_parameter("seams", ImageTexture.create_from_image(map))
	_shader.set_shader_parameter("per_cell", per)
	_shader.set_shader_parameter("running", 0.0 if Motion.still() else 1.0)


func _end_glow() -> void:
	_since = -1.0
	_wave = {}
	_shader.set_shader_parameter("clock", -1.0)


func _glow(dt: float) -> void:
	var up := _swelling()
	_since += dt
	_flare()
	_throw_sparks()
	var big := _wave.keys()  # the largest piece first, and the later one of two alike
	big.sort_custom(func(a: int, b: int) -> bool:
		var by := _owner.count(a) - _owner.count(b)
		return by > 0 or (by == 0 and _wave[a] < _wave[b]))
	var last := 0.0
	for k in big.size():
		last = maxf(last, _wave[big[k]])
		if _since >= _wave[big[k]] and not _rung.has(big[k]):
			_rung[big[k]] = true
			var most := mini(big.size(), BELLS.size()) - 1
			var skip := (BELLS.size() - 1 - most) / 2
			Sound.ring(BELLS[skip + roundi(float(k) / maxi(1, big.size() - 1) * most)])
			_burst(big[k])
			if _rung.size() == big.size():
				praise.seam(_frame(), 1.0, 0.12)
	if _since > maxf(last + Motion.secs("shimmer"), up + Motion.secs("glow_down")) + 0.3:
		_end_glow()


## Chips of light leave a piece as its bell rings.
func _burst(r: int) -> void:
	var cells: Array[int] = []
	for i in _owner.size():
		if _owner[i] == r:
			cells.append(i)
	var n := clampi(60 / _wave.size(), 2, 6)
	for k in n:
		var i := cells[k * cells.size() / n]
		bits.glints(_corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, 1, _light_of(i), _cell)


func _swelling() -> float:
	return Motion.secs("glow_up") if Motion.still() else 0.0


## All seams together are brightest at once and then die down.
func _flare() -> void:
	var up := _swelling()
	_shader.set_shader_parameter("clock", _since)
	_shader.set_shader_parameter("swell", Motion.at("glow_up", _since) if _since < up else 1.0 - Motion.at("glow_down", _since - up))


## The running solder spits where seams meet.
func _throw_sparks() -> void:
	var each := clampi(100 / maxi(1, _due.size()), 1, 4)
	for i in _due.size():
		if _due[i] <= _since and not _sparked.has(i):
			_sparked[i] = true
			bits.sparks(_corner(Vector2i(i % (pane.width + 1), i / (pane.width + 1))), each, _cell * 3.6)


## Extra light on a cell: new glass settling, or the shimmer passing.
func _shine(i: int) -> float:
	var out := 0.3 * (1.0 - Motion.at("settle", _poured[i])) if _poured[i] >= 0 else 0.0
	if _since >= 0 and not Motion.still():
		var t: float = (_since - _wave.get(_owner[i], INF)) / Motion.secs("shimmer")
		if t > 0 and t < 1:
			out = maxf(out, 0.6 * sin(PI * t))
		out = maxf(out, 0.7 * (1.0 - Motion.at("flash", _since)))
	return out


func _process(dt: float) -> void:
	if _refused < Motion.secs("refuse"):
		_refused += dt
		_shader.set_shader_parameter("glint", 1.0 - Motion.at("refuse", _refused))
	_follow_bubble(dt)
	if _snap < Motion.secs("bump"):
		_snap += dt
		_paper.queue_redraw()
	if not _moving:
		return
	_moving = false
	if _laid != INF or _heave != INF or _hit_for != INF:
		_laid += dt
		_heave += dt
		_hit_for += dt
		if _hit_for > Motion.secs("knock"):
			_hit_for = INF
		if _laid > 1.0:  # the last clue lies long before
			_laid = INF
		if _heave > Motion.secs("heave"):
			_heave = INF
		_pose()
		_paper.queue_redraw()
		_moving = true
	for k in range(_chimes.size() - 1, -1, -1):
		_chimes[k].x -= dt
		if _chimes[k].x <= 0:
			Sound.clink(int(_chimes[k].y))
			_chimes.remove_at(k)
		_moving = true
	if _since >= 0:
		_glow(dt)
		_moving = true
	if _ink.advance(dt):
		_moving = true
	elif not _marked:
		_forget_marks()
	if _advance(dt):
		_moving = true
	_upload()


## Moves everything on the pane on by some seconds. True while something is still moving.
func _advance(dt: float) -> bool:
	var busy := false
	var fits := Motion.secs("fits")
	for i in _shown.size():
		_poured[i] += dt
		_gleam[i] += dt
		_lit[i] = move_toward(_lit[i], _target_lit[i], dt / fits) if fits > 0 else _target_lit[i]
		busy = busy or _lit[i] != _target_lit[i] or _poured[i] < Motion.secs("settle") or _gleam[i] < Motion.secs("gleam")
	for i in _heat.size():
		_heat[i] += dt
		busy = busy or _heat[i] < Motion.secs("cool")
	for part: Array in [[_lead, "lead"], [_tie, "join"]]:
		var whole := Motion.secs(part[1])
		var length: PackedFloat32Array = part[0]
		for e in length.size():
			var goal := 1.0 if (state.cuts[e] if part[1] == "lead" else state.joined.has(e)) else 0.0
			if length[e] == 0.0 and goal == 1.0 and part[1] == "lead":
				_warm_up(e)
			if length[e] != goal:
				length[e] = move_toward(length[e], goal, dt / whole) if whole > 0 else goal
				busy = busy or length[e] != goal
		if part[1] == "lead":
			_lead = length
		else:
			_tie = length
	return busy


## New lead is hot at both ends, and cools from there.
func _warm_up(e: int) -> void:
	var p := pane.edge_pos[e]
	var wide := pane.width + 1
	var b := (p.y + 1) * wide + p.x + 1
	_heat[b] = 0.0
	_heat[b - wide if p.z == 0 else b - 1] = 0.0


func _upload() -> void:
	var images := {}
	for part: String in ["cells", "before", "state", "across", "down"]:
		images[part] = Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBA8)
	images.feel = Image.create_empty(pane.width, pane.height, false, Image.FORMAT_RGBAF)
	var warm := PackedFloat32Array()
	for t in _heat:
		warm.append(1.0 - Motion.at("cool", t))
	images.warm = Image.create_from_data(pane.width + 1, pane.height + 1, false, Image.FORMAT_RF, warm.to_byte_array())
	for i in pane.cells.size():
		var at := pane.cells[i]
		images.cells.set_pixelv(at, Color(_shown[i], (_shown_kind[i] + 2) / 16.0))
		images.before.set_pixelv(at, Color(_old[i], (_old_kind[i] + 2) / 16.0))
		var gleams := _gleam[i] >= 0 and _gleam[i] < Motion.secs("gleam")
		var gleam := lerpf(_gleam_way[i].x, _gleam_way[i].y, Motion.at("gleam", _gleam[i])) if gleams else -99.0
		images.feel.set_pixelv(at, Color(_reveal(i), _side[i], gleam))
		images.state.set_pixelv(at, Color(_lit[i], _shine(i), 0.0, _tone[i]))
	for e in pane.edges.size():
		var p := pane.edge_pos[e]
		var line := Color(_eased(_lead[e]), 1.0 if _broken_edges.has(e) else 0.0, _eased(_tie[e]), 0.7 if _backwards[e] else 1.0)
		(images.across if p.z == 0 else images.down).set_pixel(p.x, p.y, line)
	for part: String in images:
		var t: ImageTexture = _tex.get(part)
		if t == null or t.get_size() != Vector2(images[part].get_size()):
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


static func _eased(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3)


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
		_clue(pane.cell_clue[i], _corner(pane.cells[i]) + Vector2(_cell, _cell) / 2, 0.72 if crowded else 1.0)
	for e: int in pane.edge_clue:
		var ends := _edge_ends(e)
		_clue(pane.edge_clue[e], (ends[0] + ends[1]) / 2)
	for v: Vector2i in pane.corner_clue:
		_clue(pane.corner_clue[v], _corner(v))
	_draw_pointer(w)


func _clue(clue: Dictionary, at: Vector2, by := 1.0) -> void:
	by *= _popped((at - _origin) / _cell)
	if by > 0.05:
		Tokens.draw(_paper, clue, at, _cell * by)


func _draw_notes() -> void:
	for i: int in state.cell_notes:
		var text: String = state.cell_notes[i]
		var s := maxi(10, int(_cell * 0.34))
		var tw := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		var at := _corner(pane.cells[i])
		at += Vector2(_cell * 0.2, _cell * 0.3) if pane.cell_clue.has(i) else Vector2(_cell * 0.5, _cell * 0.62)
		_paper.draw_string_outline(Kit.bold, at - Vector2(tw / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(4, s / 5), Kit.LEAD)
		_paper.draw_string(Kit.bold, at - Vector2(tw / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.IVORY)


func _bubble_shows() -> bool:
	return _down and _mode == "brush" and colour != ERASER and _last_cell >= 0 and Save.settings.count


## The bubble trails the finger a little and answers every new cell.
func _follow_bubble(dt: float) -> void:
	if not _bubble_shows():
		_bubble_size = 0
		return
	var n := state.group_size(_last_cell)
	if _bubble_size == 0 or Motion.still():
		_bubble_at = _at
	if n != _bubble_size:
		_bubble_size = n
		_bubble_for = 0.0
	elif _bubble_for > Motion.secs("count") and _bubble_at.distance_to(_at) < 0.5:
		return
	_bubble_for += dt
	_bubble_at = _bubble_at.lerp(_at, 1.0 - exp(-dt * 26.0))
	_bubble.queue_redraw()


## The size of the piece being painted, clear of the fingertip.
func _draw_bubble() -> void:
	if not _bubble_shows():
		return
	var finger := _bubble_at if _bubble_size else _at
	var text := str(state.group_size(_last_cell))
	var s := Kit.fs(46)
	var half := Vector2(s, s * 0.74)
	var at := finger + Vector2(0, -98 - half.y)
	if at.y < half.y + 6:
		at = finger + Vector2(-132 if finger.x > 190 else 132, 0)
	at = at.clamp(half + Vector2.ONE * 6, size - half - Vector2.ONE * 6)
	_bubble.draw_set_transform(at, 0, Vector2.ONE * (1.0 + 0.3 * Motion.swing(Motion.at("count", _bubble_for))))
	at = Vector2.ZERO
	_bubble.draw_style_box(Kit.box(Kit.IVORY, Vector2.ZERO, Kit.LEAD, 4), Rect2(at - half, half * 2))
	var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	_bubble.draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.INK)


func _draw_pointer(w: float) -> void:
	if _down and _mode == "cut" and _dragged:
		var ring := 0.3 + 0.16 * Motion.swing(Motion.at("bump", _snap))
		_paper.draw_arc(_corner(_tip), _cell * ring, 0, TAU, 40, Kit.AMBER, w * 0.5, true)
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
	_run = 0
	_entry = Vector2i.ZERO
	if _laid != INF:
		_laid = INF
		_pose()
	_mode = tool
	clear_marks()
	touched.emit()
	if tool in ["pick", "tint"]:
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
		_entry = pane.cells[next] - pane.cells[_last_cell]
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
	Sound.play("paint", 1.0, -3.0)
	Sound.buzz(8)
	_stale = true
	if _last_cell >= 0:
		_spot = Vector2(pane.cells[_last_cell]) + Vector2(0.5, 0.5)
		_entered[_last_cell] = Vector3i(_entry.x, _entry.y, _entered.size())
		# The piece can be counted by ear.
		Sound.clink(state.group_size(_last_cell) - 1, -14.0)


func _wipe(c: int) -> void:
	if state.colours[c] < 0 and not state.brushed.has(c):
		return
	if state.colours[c] >= 0:
		bits.slivers(_corner(pane.cells[c]) + Vector2(_cell, _cell) / 2, 5, Kit.glass(state.colours[c]), _cell * 0.3)
	_spot = Vector2(pane.cells[c]) + Vector2(0.5, 0.5)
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
		_snap = 0.0
		if e >= 0:
			if _laying < 0:
				_laying = 0 if state.cuts[e] and not pane.locked.has(e) else 1
			_change(e, _laying == 1, step.x + step.y < 0)
	_paper.queue_redraw()


## Lead grows the way the finger goes. Lifted lead shrinks after the finger.
func _change(e: int, on: bool, backwards := false) -> void:
	if bool(state.cuts[e]) == on:
		return
	_backwards[e] = 1 if backwards == on else 0
	_spot = Vector2(pane.edge_pos[e].x, pane.edge_pos[e].y) + (Vector2(1, 0.5) if pane.edge_pos[e].z == 0 else Vector2(0.5, 1))
	if not state.set_cut(e, on):
		_deny(e)
		return
	Sound.play("cut" if on else "join", 1.0 + 0.045 * mini(_run, 10))
	Sound.buzz(8)
	_run += 1
	if on:
		var ends := _edge_ends(e)
		if _closes(e):
			Sound.play("shut", 1.0 + 0.03 * mini(_run, 6))
			Sound.buzz(20)
			bits.sparks((ends[0] + ends[1]) / 2, 6, _cell * 4.0)
		if backwards:
			ends.reverse()
		bits.sparks(ends[1], 4, _cell * 3.0, (ends[0] - ends[1]).normalized())
		_advance(0.0)
		_moving = true
		_upload()
		_paper.queue_redraw()
	else:
		refresh()


## Whether this lead has just parted what hung together until now.
func _closes(e: int) -> bool:
	var owner := pane.regions(state.cuts)
	return owner[pane.edges[e].x] != owner[pane.edges[e].y]


## The lead is nailed down, so the pane takes the push.
func _deny(e: int) -> void:
	_refused = 0.0
	var way := Vector2.RIGHT if pane.edge_pos[e].z == 0 else Vector2.DOWN
	var from := (_edge_ends(e)[0] + _edge_ends(e)[1]) / 2 - _press
	knock(way * (4.0 if from.dot(way) >= 0 else -4.0))
	_shader.set_shader_parameter("refused", Vector3(pane.edge_pos[e]))
	Sound.play("deny")
	Sound.buzz(30)
	_paper.queue_redraw()


func _finish(at: Vector2) -> void:
	_down = false
	_hover = -1
	_bubble.queue_redraw()
	if not _dragged:
		_tap(at)
	if tool in ["pick", "tint"]:
		return
	_commit()
	_paper.queue_redraw()


func _commit() -> void:
	if _mode == "brush" and colour == AUTO and _last_cell >= 0 and state.brushed.has(_last_cell):
		state.part_colours(_last_cell)
	if state.commit():
		refresh()
		changed.emit()
		if not _done:
			_praise()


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
		"tint":
			_tint(_cell_at(at))


## Gives a piece of a finished pane the next colour that none of its neighbours has.
func _tint(c: int) -> void:
	if c < 0:
		return
	var near := state.neighbours_colours(_owner, _owner[c])
	for k in range(1, Kit.GLASSES):
		var next := (state.colours[c] + k) % Kit.GLASSES
		if near.has(next):
			continue
		for i in _owner.size():
			if _owner[i] == _owner[c]:
				state.colours[i] = next
		_spot = Vector2(pane.cells[c]) + Vector2(0.5, 0.5)
		_entry = Vector2i.ZERO
		Sound.play("paint")
		Sound.buzz(8)
		refresh()
		changed.emit()
		return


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
		if event.shift_pressed and not tool in ["pick", "tint"]:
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
		if tool == "tint":
			_tint(_cursor)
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
	_run = 0
	_entry = Vector2i.ZERO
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
	const CORNERS := {Vector2i(0, 0): "top left", Vector2i(1, 0): "top right", Vector2i(0, 1): "bottom left", Vector2i(1, 1): "bottom right"}
	var out := PackedStringArray([Words.fill("Row {row}, column {column}", {"row": pane.cells[c].y + 1, "column": pane.cells[c].x + 1})])
	if state.colours[c] >= 0:
		out.append(Words.count("{glass}, piece of {n} cell|{glass}, piece of {n} cells", state.group_size(c), {"glass": Kit.glass_name(state.colours[c])}))
	else:
		out.append(Words.of("Blank"))
	var lead := PackedStringArray()
	for d in 4:
		var e: int = pane.cell_edges[c][d]
		if e < 0 or state.cuts[e]:
			lead.append(Words.of(SIDES[d]))
	if not lead.is_empty():
		out.append(Words.fill("Lead {sides}", {"sides": ", ".join(lead)}))
	if pane.cell_clue.has(c):
		out.append(Tokens.words(pane.cell_clue[c]))
	for d in 4:
		if pane.edge_clue.has(pane.cell_edges[c][d]):
			out.append(Tokens.words(pane.edge_clue[pane.cell_edges[c][d]], SIDES[d]))
	for k: Vector2i in CORNERS:
		if pane.corner_clue.has(pane.cells[c] + k):
			out.append("%s, %s" % [Tokens.words(pane.corner_clue[pane.cells[c] + k]), Words.of(CORNERS[k])])
	if state.cell_notes.has(c):
		out.append(Words.fill("Note {mark}", {"mark": state.cell_notes[c]}))
	if _marked and _broken.get(c, 0.0) == 1.0:
		out.append(Words.of("Marked as a mistake"))
	return Words.sentences(out)


func _edge_text(e: int) -> String:
	var p := pane.edge_pos[e]
	return Words.sentences([Words.fill("Line right of row {row}, column {column}" if p.z == 0 else "Line below row {row}, column {column}", {"row": p.y + 1, "column": p.x + 1}),
			Words.of("Fixed lead" if pane.locked.has(e) else ("Lead" if state.cuts[e] else "No lead"))])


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
	return cell_text(c) if c >= 0 else Words.of("Outside the pane")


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
		return Words.of("This lead is fixed") if stuck else _edge_text(_read_edge)
	var c := _cell_at(_read_spot)
	if c < 0 or tool in ["", "cut"]:
		return ""
	if tool == "tint":
		_tint(c)
		return cell_text(c)
	if tool == "note":
		_key_begin("note")
		_note(_read_spot)
		_commit()
		return cell_text(c)
	var g := state.groups()
	var on := _read_cell >= 0 and state.brushed.has(_read_cell) and colour != ERASER
	if on and g[_read_cell] == g[c]:
		_read_cell = -1
		return Words.count("Piece finished with {n} cell|Piece finished with {n} cells", state.group_size(c))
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
			return Words.of("Fixed lead is in between, so this is a new piece.") + " " + cell_text(c)
	_commit()
	lifted.emit()
	return cell_text(c)
