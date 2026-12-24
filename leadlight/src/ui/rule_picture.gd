class_name RulePicture
## A small stained-glass picture of a rule. Sizes are shown on a grid: full colour for cells a
## piece must have, pale for those it may have. Other rules show a pane that obeys them.

const HUES: Array[int] = [2, 3, 1, 0, 5, 4, 7, 6]  # so that rules side by side differ

var _wide := 3
var _high := 2
var _cells := {}  # cell -> [glass or -1, share of its colour]
var _leads: Array = []  # pairs of corners
var _clues: Array = []  # [clue, place]


func _init(type: String, rule: Dictionary) -> void:
	var hue := RuleBook.ORDER.find(type)
	match type:
		"precision", "range", "minimum", "maximum":
			_sizes(type, rule, HUES[hue % 8])
		_:
			_pane(RuleBook.example(type, true), hue)


func _sizes(type: String, rule: Dictionary, glass: int) -> void:
	var must := int({"precision": rule.get("n", 1), "range": rule.get("lo", 1), "minimum": rule.get("n", 1), "maximum": 1}[type])
	var may := int({"precision": must, "range": rule.get("hi", 1), "minimum": must + 3, "maximum": rule.get("n", 1)}[type])
	_wide = 3 if may < 9 else 4
	_high = maxi(3, ceili((may + 1.0) / _wide))
	for i in _wide * _high:
		# To and fro, so that the cells always hang together.
		var y := i / _wide
		var at := Vector2i(i % _wide if y % 2 == 0 else _wide - 1 - i % _wide, y)
		_cells[at] = [glass if i < may else -1, 1.0 if i < must else 0.4]
	_outline(func(at: Vector2i) -> int: return 0 if not _cells.has(at) else (1 if _cells[at][0] < 0 else 2))


func _pane(p: Pane, hue: int) -> void:
	_wide = p.width
	_high = p.height
	var of := {}
	var ids := {}
	for at: Vector2i in p.cells:
		var id := p.solution[at.y].substr(at.x, 1)
		if not ids.has(id):
			ids[id] = ids.size()
		of[at] = ids[id] + 1
		_cells[at] = [HUES[(hue + ids[id] * 3) % 8], 1.0]
	_outline(func(at: Vector2i) -> int: return of.get(at, 0))
	for i: int in p.cell_clue:
		_clues.append([p.cell_clue[i], Vector2(p.cells[i]) + Vector2(0.5, 0.5)])
	for e: int in p.edge_clue:
		var line: Vector3i = p.edge_pos[e]
		_clues.append([p.edge_clue[e], Vector2(line.x, line.y) + (Vector2(1, 0.5) if line.z == 0 else Vector2(0.5, 1))])
	for v: Vector2i in p.corner_clue:
		_clues.append([p.corner_clue[v], Vector2(v)])


## Lead between any two cells that belong to different pieces.
func _outline(piece: Callable) -> void:
	for y in range(-1, _high):
		for x in range(-1, _wide):
			var at := Vector2i(x, y)
			if piece.call(at) != piece.call(at + Vector2i.RIGHT):
				_leads.append([Vector2(x + 1, y), Vector2(x + 1, y + 1)])
			if piece.call(at) != piece.call(at + Vector2i.DOWN):
				_leads.append([Vector2(x, y + 1), Vector2(x + 1, y + 1)])


func _unit(wide: float) -> float:
	return minf(wide / _wide, wide / maxf(_high, 1))


func high(wide: float) -> float:
	return _high * _unit(wide)


func _from(at: Vector2, wide: float) -> Vector2:
	return at + Vector2((wide - _wide * _unit(wide)) / 2, 0)


func draw_glass(ci: CanvasItem, at: Vector2, wide: float) -> void:
	var u := _unit(wide)
	var from := _from(at, wide)
	for c: Vector2i in _cells:
		if _cells[c][0] >= 0 and _cells[c][1] == 1.0:
			ci.draw_rect(Rect2(from + Vector2(c) * u, Vector2(u, u)), Kit.glass(_cells[c][0]))


func draw_ink(ci: CanvasItem, at: Vector2, wide: float) -> void:
	var u := _unit(wide)
	var from := _from(at, wide)
	for c: Vector2i in _cells:
		var r := Rect2(from + Vector2(c) * u, Vector2(u, u))
		if _cells[c][0] < 0 or _cells[c][1] < 1.0:
			ci.draw_rect(r, Color("faf6ec") if _cells[c][0] < 0 else Kit.glass(_cells[c][0]).lerp(Color("faf6ec"), 0.6))
		# Joined cells keep a tick at both ends of the line between them.
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if _cells.has(c + way):
				var a := r.position + Vector2(way) * u
				var along := Vector2(way.y, way.x) * u
				ci.draw_line(a, a + along * 0.2, Color(Kit.LEAD, 0.7), 1.2, true)
				ci.draw_line(a + along * 0.8, a + along, Color(Kit.LEAD, 0.7), 1.2, true)
	var thick := maxf(2.2, u * 0.085)
	for l: Array in _leads:
		var a: Vector2 = from + l[0] * u
		var b: Vector2 = from + l[1] * u
		var on := (b - a).normalized() * thick / 2
		ci.draw_line(a - on, b + on, Kit.LEAD, thick)
	for c: Array in _clues:
		var on_line: bool = c[0].t in ["gemini", "delta", "ineq", "diff", "watch"]
		Tokens.draw(ci, c[0], from + c[1] * u, u * (1.35 if on_line else 1.1))
