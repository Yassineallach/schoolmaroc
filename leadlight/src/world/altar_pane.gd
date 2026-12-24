class_name AltarPane
## A pane as it lies on its altar: its real outline, with the colours and leads it has so far.

const ROOM := Vector2(0.94, 0.8)  # what an altar holds, frame and all
const TILT := 0.6  # towards the path
const RIM := 0.09  # the frame outside the outline, in cells
const LEAD := 0.065  # half a lead inside it
const LINE := 0.012  # half a line where no lead lies
const FRAME := Color("4a5668")  # as the lead on the bench looks in its light

static var _kept := {}  # id -> [what it was made from, MeshKit]


## Size of one cell in the world.
static func cell(p: Pane) -> float:
	return minf(ROOM.x / (p.rows[0].length() + RIM * 2), ROOM.y / (p.rows.size() + RIM * 2))


static func extent(p: Pane) -> Vector2:
	return (Vector2(p.rows[0].length(), p.rows.size()) + Vector2.ONE * RIM * 2) * cell(p)


## Changes whenever the pane looks different.
static func stamp(id: String) -> int:
	var b: Dictionary = Save.boards.get(id, {})
	return [Save.is_solved(id), Save.settings.palette, b.get("glass", ""), b.get("cuts", ""), b.get("colours", [])].hash()


## Lies about the origin, tilted. The mesh is kept, so do not change it.
static func kit(id: String) -> MeshKit:
	var made := stamp(id)
	if not _kept.has(id) or _kept[id][0] != made:
		_kept[id] = [made, _make(Levels.panes[id], Save.boards.get(id, {}))]
	return _kept[id][1]


static func forget(ids: Array[String]) -> void:
	for id in ids:
		_kept.erase(id)


## Panes are read here without their cells worked out, which would take too long for a whole island.
static func _make(p: Pane, board: Dictionary) -> MeshKit:
	var high := p.rows.size()
	var wide := p.rows[0].length()
	var order := {}  # cell -> its number
	for y in high:
		for x in wide:
			if p.rows[y][x] != "#":
				order[Vector2i(x, y)] = order.size()
	var tints := _tints(p, board, order)
	var leads := _leads(p, board, order)
	var out := MeshKit.new()
	var u := cell(p)
	var tilt := Basis(Vector3.RIGHT, TILT)
	var up := tilt * Vector3.UP
	var put := func(x0: float, y0: float, x1: float, y1: float, z: float, c: Color) -> void:
		var q: Array[Vector3] = []
		for v: Vector2 in [Vector2(x0, y1), Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1)]:
			q.append(tilt * Vector3((v.x - wide / 2.0) * u, z, (v.y - high / 2.0) * u))
		for k: int in [0, 1, 2, 0, 2, 3]:
			out.point(q[k], up, c)
	for y in high:
		var from := -1
		for x in wide + 1:
			var glass := x < wide and p.rows[y][x] != "#"
			if glass and from < 0:
				from = x
			elif not glass and from >= 0:
				put.call(from - RIM, y - RIM, x + RIM, y + 1 + RIM, 0.0, FRAME)
				from = -1
	for at: Vector2i in order:
		var n: int = order[at]
		var side := func(way: Vector2i, line: Vector3i) -> float:
			return LEAD if not order.has(at + way) or leads.has(line) else 0.0
		put.call(at.x + side.call(Vector2i.LEFT, Vector3i(at.x - 1, at.y, 0)), at.y + side.call(Vector2i.UP, Vector3i(at.x, at.y - 1, 1)),
				at.x + 1 - side.call(Vector2i.RIGHT, Vector3i(at.x, at.y, 0)), at.y + 1 - side.call(Vector2i.DOWN, Vector3i(at.x, at.y, 1)), 0.012,
				Kit.glass(tints[n]) if tints[n] >= 0 else Kit.CLEAR)
	# A line runs on across the glass until lead or the frame ends it.
	for d in 2:
		var on := Vector2i.DOWN if d == 0 else Vector2i.RIGHT
		var over := Vector2i.RIGHT if d == 0 else Vector2i.DOWN
		for at: Vector2i in order:
			if not _open(at, d, order, leads) or _open(at - on, d, order, leads):
				continue
			var end := at
			while _open(end + on, d, order, leads):
				end += on
			var a := Vector2(at + over) + Vector2(on) * LEAD
			var b := Vector2(end + over + on) - Vector2(on) * LEAD
			var half := Vector2(over) * LINE
			put.call(a.x - half.x, a.y - half.y, b.x + half.x, b.y + half.y, 0.018, Kit.CLEAR.darkened(0.42))
	return out


## Whether glass runs on over the line at the right (0) or the bottom (1) of a cell.
static func _open(at: Vector2i, d: int, order: Dictionary, leads: Dictionary) -> bool:
	return order.has(at) and order.has(at + (Vector2i.RIGHT if d == 0 else Vector2i.DOWN)) and not leads.has(Vector3i(at.x, at.y, d))


static func _tints(p: Pane, board: Dictionary, order: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(order.size())
	out.fill(-1)
	var text := str(board.get("glass", ""))
	var saved: Array = board.get("colours", [])
	for at: Vector2i in order:
		var n: int = order[at]
		if text.length() == out.size():
			out[n] = clampi(text.unicode_at(n) - 97, 0, Kit.GLASSES - 1)
		elif saved.size() == out.size():
			out[n] = clampi(int(saved[n]), -1, Kit.GLASSES - 1)
		elif Save.is_solved(p.id) and p.solution.size() == p.rows.size():
			out[n] = p.solution[at.y].unicode_at(at.x) % Kit.GLASSES
	return out


## Lines with lead on them, numbered as in Pane.edges.
static func _leads(p: Pane, board: Dictionary, order: Dictionary) -> Dictionary:
	var out := {}
	var cuts := str(board.get("cuts", ""))
	var done := Save.is_solved(p.id) and cuts == "" and p.solution.size() == p.rows.size()
	var e := 0
	for at: Vector2i in order:
		for d in 2:
			var other := at + (Vector2i.RIGHT if d == 0 else Vector2i.DOWN)
			if order.has(other):
				if p.solution[at.y][at.x] != p.solution[other.y][other.x] if done else e < cuts.length() and cuts[e] == "1":
					out[Vector3i(at.x, at.y, d)] = true
				e += 1
	return out
