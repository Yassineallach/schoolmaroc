class_name Corrections
extends Control
## What a red pen writes on a pane: a line round a piece, a cross beside a clue or on lead, a
## ring round a corner. The marks come one after another and stay, and the glass shows through.

const INSET := 0.13  # from the middle of the lead to the line round a piece, in cells

var origin := Vector2.ZERO  # upper left corner of the pane, and the side of a cell
var cell := 100.0
var _marks: Array[Dictionary] = []
var _for := 0.0  # seconds since the first mark came
var _gone := -1.0  # seconds since they began to fade, or -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## A mark has "lines", closed outlines in cells, and "crosses" and "rings", points in cells.
## "faint" is for work that is only unfinished.
func write(marks: Array[Dictionary]) -> void:
	_marks = marks
	_for = 0.0
	_gone = -1.0
	queue_redraw()


func count() -> int:
	return _marks.size()


func is_leaving() -> bool:
	return _gone >= 0


func leave() -> void:
	if _gone < 0 and not _marks.is_empty():
		_gone = 0.0


## True while the pen moves or the ink fades.
func advance(dt: float) -> bool:
	if _marks.is_empty():
		return false
	queue_redraw()
	if _gone >= 0:
		_gone += dt
		if _gone >= Motion.secs("rub_out"):
			_marks = []
			return false
		return true
	_for += dt
	return _for < wait_of(_marks.size() - 1) + Motion.secs("pen")


static func wait_of(place: int) -> float:
	return Motion.late(place, Motion.MARK_GAP, Motion.MARK_ALL)


## How much of a mark is drawn, and how strong its ink is.
func look(place: int) -> Vector2:
	var k := Motion.at("pen", _for - wait_of(place))
	var out := Vector2(1.0, k) if Motion.still() else Vector2(k, 1.0)
	return Vector2(out.x, out.y * (1.0 - Motion.at("rub_out", _gone))) if _gone >= 0 else out


func _draw() -> void:
	for k in _marks.size():
		var m := _marks[k]
		var l := look(k)
		if l.x <= 0 or l.y <= 0:
			continue
		var alpha := l.y * (0.5 if m.get("faint", false) else 1.0)
		var wide := maxf(2.6, cell * 0.036)
		for line: PackedVector2Array in m.get("lines", []):
			_pen(line, l.x, alpha, wide)
		for at: Vector2 in m.get("rings", []):
			var round := PackedVector2Array()
			for s in 33:
				round.append(at + Vector2.from_angle(-0.9 - TAU * s / 31.0) * (0.36 + 0.0012 * s))
			_pen(round, l.x, alpha, wide)
		for at: Vector2 in m.get("crosses", []):
			Pen.cross(self, origin + at * cell, maxf(7.0, cell * 0.105), l.x, alpha)


## Red on a pale edge, so that it reads on any glass.
func _pen(line: PackedVector2Array, share: float, alpha: float, wide: float) -> void:
	var on := PackedVector2Array()
	for p in line:
		on.append(origin + p * cell)
	Pen.stroke(self, on, share, Color(Kit.IVORY, alpha), wide * 2.0)
	Pen.stroke(self, on, share, Color(Pen.RED, alpha), wide)


## Closed lines just inside the edge of some cells, one for each part and for each hole.
static func outlines(cells: Array[Vector2i], inset := INSET) -> Array[PackedVector2Array]:
	var have := {}
	for c in cells:
		have[c] = true
	# Every side without a neighbour, clockwise, by the corner it starts from.
	var sides := {}
	for c in cells:
		for s: Array in [[Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 1)],
				[Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 1)], [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, 0)]]:
			if not have.has(c + s[0]):
				sides.get_or_add(c + s[1], []).append(c + s[2])
	var out: Array[PackedVector2Array] = []
	while not sides.is_empty():
		var start: Vector2i = sides.keys()[0]
		var at := start
		var way := Vector2i.ZERO
		var turns: Array[Array] = []  # corner, way in, way out
		var first := Vector2i.ZERO
		while true:
			var to: Vector2i = sides[at][0]
			for t: Vector2i in sides[at]:
				# Where two cells touch by a corner, the line stays with its own cell.
				if t - at == Vector2i(-way.y, way.x):
					to = t
			sides[at].erase(to)
			if sides[at].is_empty():
				sides.erase(at)
			if way == Vector2i.ZERO:
				first = to - at
			elif to - at != way:
				turns.append([at, way, to - at])
			way = to - at
			at = to
			if at == start:
				break
		if way != first:
			turns.append([start, way, first])
		var line := PackedVector2Array()
		for t in turns:
			var a := Vector2(t[1])
			var b := Vector2(t[2])
			line.append(Vector2(t[0]) + (Vector2(-a.y, a.x) + Vector2(-b.y, b.x)) * inset)
		line.append(line[0])
		line.append(line[0].move_toward(line[1], 0.12))  # the pen overshoots a little
		out.append(line)
	return out
