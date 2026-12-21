class_name PaneCheck
## Rebuilds an untrusted pane dictionary from known fields only.

const FLAGS: Array[String] = ["boxy", "nonboxy", "rose", "solitude", "match", "mismatch", "sizesep", "bricky", "loopy"]


static func clean(data: Variant) -> Dictionary:
	if not data is Dictionary or not data.get("rows") is Array:
		return {}
	var rows: Array[String] = []
	var count := 0
	for r in data.rows:
		if not r is String or r.length() == 0 or r.length() > Pane.MAX_SIDE:
			return {}
		if not rows.is_empty() and r.length() != rows[0].length():
			return {}
		var row := ""
		for ch in r:
			row += "#" if ch == "#" else "."
			count += int(ch != "#")
		rows.append(row)
	if rows.is_empty() or rows.size() > Pane.MAX_SIDE or count < 2 or count > Pane.MAX_CELLS:
		return {}
	var out := {"rows": rows, "rules": [], "clues": [], "solution": []}
	out["title"] = str(data.get("title", "")).left(32).strip_edges()
	var bare := Pane.from_dict(out)
	if not bare.is_connected_board():
		return {}
	for r in _list(data.get("rules")):
		var rule := _rule(r)
		if not rule.is_empty():
			out.rules.append(rule)
	var taken := {}
	for c in _list(data.get("clues")):
		var clue := _clue(c, bare)
		if clue.is_empty():
			continue
		var spot := [clue.x, clue.y, clue.get("d", -2 if clue.t == "watch" else -1)]
		if not taken.has(spot):
			taken[spot] = true
			out.clues.append(clue)
	return out


static func _list(v: Variant) -> Array:
	return v if v is Array else []


static func _int(d: Dictionary, k: String, lo: int, hi: int) -> int:
	var v: Variant = d.get(k)
	if not (v is int or v is float) or not is_finite(float(v)) or int(v) < lo or int(v) > hi:
		return -999
	return int(v)


static func _shape(v: Variant) -> String:
	if not v is String or v.length() > 60:
		return ""
	var cells := Shapes.parse(v)
	return Shapes.to_text(cells) if cells.size() >= 1 and cells.size() <= 8 else ""


static func _rule(r: Variant) -> Dictionary:
	if not r is Dictionary or not r.get("t") is String:
		return {}
	var t: String = r.t
	if FLAGS.has(t):
		return {"t": t}
	if t in ["precision", "minimum", "maximum"]:
		var n := _int(r, "n", 1, Pane.MAX_CELLS)
		return {} if n < 0 else {"t": t, "n": n}
	if t == "range":
		var lo := _int(r, "lo", 1, Pane.MAX_CELLS)
		var hi := _int(r, "hi", 1, Pane.MAX_CELLS)
		return {} if lo < 0 or hi < lo else {"t": t, "lo": lo, "hi": hi}
	if t == "bank" or t == "mingle":
		var shapes: Array[String] = []
		for s in _list(r.get("shapes")).slice(0, 8):
			var text := _shape(s)
			if text != "":
				shapes.append(text)
		return {} if shapes.is_empty() else {"t": t, "shapes": shapes}
	return {}


static func _clue(c: Variant, pane: Pane) -> Dictionary:
	if not c is Dictionary or not c.get("t") is String:
		return {}
	var t: String = c.t
	var at := Vector2i(_int(c, "x", 0, Pane.MAX_SIDE), _int(c, "y", 0, Pane.MAX_SIDE))
	var out := {"t": t, "x": at.x, "y": at.y}
	if t == "watch":
		out["n"] = _int(c, "n", 1, 4)
		return out if out.n > 0 and not pane.corner_cells(at).is_empty() else {}
	if Pane.EDGE_CLUES.has(t):
		out["d"] = _int(c, "d", 0, 1)
		if not pane.edge_index.has(Vector3i(at.x, at.y, out.d)):
			return {}
		if t == "ineq":
			out["n"] = -1 if _int(c, "n", -1, 1) == -1 else 1
		elif t == "diff":
			out["n"] = _int(c, "n", 0, Pane.MAX_CELLS)
			if out.n < 0:
				return {}
		return out
	if not Pane.CELL_CLUES.has(t) or not pane.index.has(at):
		return {}
	if t == "poly":
		out["shape"] = _shape(c.get("shape"))
		return out if out.shape != "" else {}
	if t == "compass":
		var reach: Array[int] = []
		for n in _list(c.get("reach")).slice(0, 4):
			reach.append(maxi(-1, _int({"n": n}, "n", 0, Pane.MAX_CELLS)))
		out["reach"] = reach
		return out if reach.size() == 4 and reach.max() >= 0 else {}
	var top: int = {"area": Pane.MAX_CELLS, "palisade": 5, "symbol": 3}[t]
	out["n"] = _int(c, "n", 1 if t == "area" else 0, top)
	return out if out.n >= 0 else {}
