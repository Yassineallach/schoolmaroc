class_name Praise
extends Control
## What a piece gets for coming to fit: the lead round it lights up, and from the second in a row on
## a small paper tag rises from it with the length of the run.

const GOLD := Color("ffd27a")
const MOST := 12  # seams alight at once

var origin := Vector2.ZERO  # upper left corner of the pane, and the side of a cell
var cell := 100.0
var _seams: Array[Dictionary] = []
var _tag := {}
var _paper := Control.new()  # the tag, which does not shine


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.draw.connect(_draw_tag)
	add_child(_paper)


func _ready() -> void:
	set_process(count() > 0)  # a node starts to process as it enters the tree


func clear() -> void:
	_seams.clear()
	_tag = {}
	queue_redraw()
	_paper.queue_redraw()


func count() -> int:
	return _seams.size() + int(not _tag.is_empty())


## "lines" are closed outlines in cells, and "power" is 0 to 1.
func seam(lines: Array[PackedVector2Array], power: float, wait := 0.0) -> void:
	if Motion.still() or _seams.size() >= MOST:
		return
	_seams.append({"lines": lines, "power": power, "t": -wait})
	set_process(true)


## "at" is in cells.
func tag(at: Vector2, run: int, wait := 0.0) -> void:
	if Motion.still():
		return
	_tag = {"at": at, "text": "×%d" % run, "run": run, "t": -wait}
	set_process(true)


func _process(dt: float) -> void:
	for k in range(_seams.size() - 1, -1, -1):
		_seams[k].t += dt
		if _seams[k].t >= Motion.secs("seam"):
			_seams.remove_at(k)
	if not _tag.is_empty():
		_tag.t += dt
		if _tag.t >= Motion.secs("streak"):
			_tag = {}
	set_process(count() > 0)
	queue_redraw()
	_paper.queue_redraw()


func _draw() -> void:
	for s in _seams:
		if s.t < 0:
			continue
		var k := Motion.at("seam", s.t)
		# It starts on the lead and widens as it dies, like light that soaks into paper.
		var lit: float = (1.0 - k) * (0.55 + 0.45 * s.power)
		for line: PackedVector2Array in s.lines:
			var at := PackedVector2Array()
			for p in line.slice(0, -1):  # without the overshoot of the red pen
				at.append(origin + p * cell)
			draw_polyline(at, Color(GOLD, 0.30 * lit), cell * (0.16 + (0.22 + 0.12 * s.power) * k), true)
			draw_polyline(at, Color(GOLD, 0.55 * lit), cell * (0.10 + 0.08 * k), true)
			draw_polyline(at, Color(Color("fff8e4"), lit), cell * 0.045, true)


func _draw_tag() -> void:
	if _tag.is_empty() or _tag.t < 0:
		return
	var k: float = _tag.t / Motion.secs("streak")
	var s := Kit.fs(30 + 2 * mini(_tag.run, 8))
	var wide := Kit.bold.get_string_size(_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var half := Vector2(wide / 2 + s * 0.42, s * 0.66)
	var at: Vector2 = origin + _tag.at * cell - Vector2(0, cell * 0.25 + 46.0 * (1.0 - pow(1.0 - k, 3)))
	at = at.clamp(half + Vector2.ONE * 6, size - half - Vector2.ONE * 6)
	# It pops up wide, stands, and goes.
	var pop := Motion.at("tool", _tag.t)
	var by := 1.0 + 0.35 * Motion.swing(clampf(k / 0.5, 0, 1))
	var fade := 1.0 - smoothstep(0.72, 1.0, k)
	_paper.draw_set_transform(at, 0, Vector2(1.35 - 0.35 * pop, 0.45 + 0.55 * pop) * by * (0.9 + 0.1 * fade))
	var paper := Kit.IVORY if _tag.run < 5 else Kit.AMBER
	_paper.draw_style_box(Kit.box(Color(paper, fade), Vector2.ZERO), Rect2(-half, half * 2))
	_paper.draw_string(Kit.bold, Vector2(-wide / 2, s * 0.35), _tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(Kit.INK, fade))
	_paper.draw_set_transform(Vector2.ZERO)
