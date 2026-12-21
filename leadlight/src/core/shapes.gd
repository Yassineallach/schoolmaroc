class_name Shapes
## Polyomino helpers. Two pieces count as the same shape when one can be turned
## or flipped into the other.

static var _keys := {}
static var _joined := {}
static var _gate := Mutex.new()  # the solver runs on its own thread


static func parse(text: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rows := text.split("/")
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "X":
				out.append(Vector2i(x, y))
	return out


static func to_text(cells: Array[Vector2i]) -> String:
	var c := _normalise(cells)
	var w := 0
	var h := 0
	for p in c:
		w = maxi(w, p.x + 1)
		h = maxi(h, p.y + 1)
	var rows := PackedStringArray()
	for y in h:
		var row := ""
		for x in w:
			row += "X" if c.has(Vector2i(x, y)) else "."
		rows.append(row)
	return "/".join(rows)


## Canonical text of the shape, equal for every turn and flip of it.
static func key(cells: Array[Vector2i]) -> String:
	var plain := to_text(cells)
	_gate.lock()
	var best: String = _keys.get(plain, "")
	_gate.unlock()
	if best != "":
		return best
	for t in 8:
		var text := to_text(turned(cells, t))
		if best == "" or text < best:
			best = text
	_gate.lock()
	_keys[plain] = best
	_gate.unlock()
	return best


static func turned(cells: Array[Vector2i], t: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in cells:
		var q := Vector2i(-p.x, p.y) if t & 4 else p
		for _r in t & 3:
			q = Vector2i(-q.y, q.x)
		out.append(q)
	return out


## Cells lying further right, down, left and up than the given one.
static func reach(cells: Array[Vector2i], from: Vector2i) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for p in cells:
		out[0] += int(p.x > from.x)
		out[1] += int(p.y > from.y)
		out[2] += int(p.x < from.x)
		out[3] += int(p.y < from.y)
	return out


static func _normalise(cells: Array[Vector2i]) -> Array[Vector2i]:
	var lo := Vector2i(999, 999)
	for p in cells:
		lo = lo.min(p)
	var out: Array[Vector2i] = []
	for p in cells:
		out.append(p - lo)
	return out


## Keys of every outline made by joining two shapes from the list edge to edge.
## Kept between calls, because it is slow and the board asks after every stroke.
static func joined_pairs(texts: Array) -> Dictionary:
	var name := ",".join(texts)
	_gate.lock()
	var kept: Dictionary = _joined.get(name, {})
	_gate.unlock()
	if kept.is_empty():
		kept = _join_all(texts)
		_gate.lock()
		_joined[name] = kept
		_gate.unlock()
	return kept.duplicate()


static func _join_all(texts: Array) -> Dictionary:
	var found := {}
	for a_text in texts:
		var a := parse(a_text)
		for b_text in texts:
			for t in 8:
				var b := _normalise(turned(parse(b_text), t))
				for dx in range(-6, 7):
					for dy in range(-6, 7):
						var shape := _join(a, b, Vector2i(dx, dy))
						if not shape.is_empty():
							found[key(shape)] = true
	return found


static func _join(a: Array[Vector2i], b: Array[Vector2i], off: Vector2i) -> Array[Vector2i]:
	var touching := false
	var out: Array[Vector2i] = a.duplicate()
	for p in b:
		var q := p + off
		if a.has(q):
			return []
		for d in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			if a.has(q + d):
				touching = true
		out.append(q)
	if not touching:
		return []
	return out
