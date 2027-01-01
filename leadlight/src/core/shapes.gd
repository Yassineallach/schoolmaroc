class_name Shapes
## Polyomino helpers. Two pieces count as the same shape when one can be turned
## or flipped into the other.

static var _keys := {}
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
