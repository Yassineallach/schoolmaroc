class_name Solver
## Counts the solutions of a pane, stopping at two.
##
## Lists every piece that could legally sit on the board, then covers the board
## with them, always branching on the cell with the fewest options. Regions are
## 64-bit masks, which is why a pane holds at most 64 cells.

enum Result { NONE, UNIQUE, MANY, TOO_BIG }

var pane: Pane
var result := Result.NONE
var solution: PackedInt32Array  # piece number per cell
var cancelled := false

var _budget_ms: int
var _deadline := 0
var _out_of_time := false
var _n := 0
var _bit_cell := {}
var _near: PackedInt64Array
var _lo := 1
var _hi := 64
var _area: PackedInt32Array
var _shape: Array[String] = []
var _symbols: Array[int] = []  # one mask per symbol kind
var _any_symbol := 0
var _bank := {}
var _need_key := false
var _pieces: Array = []  # [mask, cells, size, key, neighbour mask]
var _found := 0
var _owner: PackedInt32Array


func _init(p: Pane, budget_ms := 8000) -> void:
	pane = p
	_budget_ms = budget_ms


func run() -> Result:
	_deadline = Time.get_ticks_msec() + _budget_ms
	_prepare()
	_list_pieces()
	if not _out_of_time:
		_owner.resize(_n)
		_owner.fill(-1)
		var live: Array[int] = []
		live.assign(range(_pieces.size()))
		_cover(live, _n, 0)
	if _found >= 2:
		result = Result.MANY
	elif _out_of_time:
		result = Result.TOO_BIG
	else:
		result = Result.UNIQUE if _found == 1 else Result.NONE
	return result


func _late() -> bool:
	if not _out_of_time and (cancelled or Time.get_ticks_msec() > _deadline):
		_out_of_time = true
	return _out_of_time


func _prepare() -> void:
	_n = pane.cells.size()
	_area.resize(_n)
	_near.resize(_n)
	for i in _n:
		_bit_cell[1 << i] = i
		_shape.append("")
		for e: int in pane.cell_edges[i]:
			if e >= 0:
				_near[i] |= 1 << (pane.edges[e].x + pane.edges[e].y - i)
	var kinds := {}
	for i: int in pane.cell_clue:
		var c: Dictionary = pane.cell_clue[i]
		match c.t:
			"area":
				_area[i] = int(c.n)
			"poly":
				var cells := Shapes.parse(c.shape)
				_shape[i] = Shapes.key(cells)
				_area[i] = cells.size()
				_need_key = true
			"symbol":
				kinds[int(c.n)] = kinds.get(int(c.n), 0) | (1 << i)
				_any_symbol |= 1 << i
	_symbols.assign(kinds.values())
	_hi = _n
	if pane.rule("precision"):
		_lo = int(pane.rule("precision").n)
		_hi = _lo
	if pane.rule("range"):
		_lo = maxi(_lo, int(pane.rule("range").lo))
		_hi = mini(_hi, int(pane.rule("range").hi))
	if pane.rule("bank"):
		for s in pane.rule("bank").shapes:
			_bank[Shapes.key(Shapes.parse(s))] = true
	if pane.rule("mingle"):
		var pairs := Shapes.joined_pairs(pane.rule("mingle").shapes)
		if _bank.is_empty():
			_bank = pairs
		else:
			for k in _bank.keys():
				if not pairs.has(k):
					_bank.erase(k)
			if _bank.is_empty():
				_hi = 0
	if not _bank.is_empty():
		var small := 99
		var large := 0
		for k: String in _bank:
			small = mini(small, k.count("X"))
			large = maxi(large, k.count("X"))
		_lo = maxi(_lo, small)
		_hi = mini(_hi, large)
		_need_key = true
	for t in ["match", "mismatch"]:
		_need_key = _need_key or not pane.rule(t).is_empty()
	for e: int in pane.edge_clue:
		_need_key = _need_key or pane.edge_clue[e].t in ["gemini", "delta"]


func _list_pieces() -> void:
	if pane.rule("boxy"):
		_list_rectangles()
		return
	var banned := 0
	for i in _n:
		banned |= 1 << i
		var first: Array[int] = [i]
		if _can_grow(1 << i, first):
			_grow(1 << i, first, _near[i] & ~banned, banned)
		if _out_of_time:
			return


func _list_rectangles() -> void:
	for start in _n:
		var o := pane.cells[start]
		for h in range(1, pane.height - o.y + 1):
			for w in range(1, pane.width - o.x + 1):
				if w * h > _hi:
					break
				var mask := 0
				var cells: Array[int] = []
				for y in h:
					for x in w:
						var i: int = pane.index.get(o + Vector2i(x, y), -1)
						if i >= 0:
							mask |= 1 << i
							cells.append(i)
				if cells.size() < w * h:
					break
				if _can_grow(mask, cells):
					_keep(mask, cells)


func _grow(mask: int, cells: Array[int], frontier: int, banned: int) -> void:
	_keep(mask, cells)
	if cells.size() >= _hi or _late():
		return
	while frontier != 0:
		var bit := frontier & -frontier
		frontier &= ~bit
		banned |= bit
		var i: int = _bit_cell[bit]
		cells.append(i)
		if _can_grow(mask | bit, cells):
			_grow(mask | bit, cells, (frontier | _near[i]) & ~banned, banned)
		cells.pop_back()


static func _single(m: int) -> bool:
	return m & (m - 1) == 0


## False when the piece breaks something that adding cells cannot repair.
func _can_grow(mask: int, cells: Array[int]) -> bool:
	if pane.rule("solitude") and not _single(mask & _any_symbol):
		return false
	if pane.rule("rose"):
		for s in _symbols:
			if not _single(mask & s):
				return false
	var want := 0
	for i in cells:
		if _area[i] == 0:
			continue
		if (want != 0 and want != _area[i]) or cells.size() > _area[i]:
			return false
		want = _area[i]
	for e: int in pane.edge_clue:
		if (mask >> pane.edges[e].x) & 1 and (mask >> pane.edges[e].y) & 1:
			return false
	return true


func _keep(mask: int, cells: Array[int]) -> void:
	var size := cells.size()
	if size < _lo or size > _hi or (pane.rule("match") and _n % size != 0):
		return
	if pane.rule("rose"):
		for s in _symbols:
			if mask & s == 0:
				return
	var near := 0
	for i in cells:
		near |= _near[i]
		if _area[i] != 0 and _area[i] != size:
			return
		var c: Dictionary = pane.cell_clue.get(i, {})
		if c and c.t == "palisade" and _palisade(i, mask) != int(c.n):
			return
	var key := ""
	if _need_key:
		var spots: Array[Vector2i] = []
		for i in cells:
			spots.append(pane.cells[i])
		key = Shapes.key(spots)
		if not _bank.is_empty() and not _bank.has(key):
			return
		for i in cells:
			if _shape[i] != "" and _shape[i] != key:
				return
	_pieces.append([mask, cells.duplicate(), size, key, near & ~mask])


func _palisade(cell: int, mask: int) -> int:
	var closed := 0
	for d in 4:
		var e: int = pane.cell_edges[cell][d]
		if e < 0 or not (mask >> (pane.edges[e].x + pane.edges[e].y - cell)) & 1:
			closed |= 1 << d
	if closed == 5 or closed == 10:
		return 3
	return [0, 1, 2, 4, 5][(closed & 1) + (closed >> 1 & 1) + (closed >> 2 & 1) + (closed >> 3 & 1)]


func _cover(live: Array[int], left: int, depth: int) -> void:
	if _found >= 2 or _late():
		return
	if left == 0:
		_found += 1
		if _found == 1:
			solution = _owner.duplicate()
		return
	var options := PackedInt32Array()
	options.resize(_n)
	for p in live:
		for i: int in _pieces[p][1]:
			options[i] += 1
	var target := -1
	for i in _n:
		if _owner[i] < 0 and (target < 0 or options[i] < options[target]):
			target = i
	if options[target] == 0:
		return
	for p in live:
		var piece: Array = _pieces[p]
		if not (piece[0] >> target) & 1:
			continue
		for i: int in piece[1]:
			_owner[i] = depth
		if _corners_ok(piece[1]):
			var next: Array[int] = []
			for q in live:
				if piece[0] & _pieces[q][0] == 0 and _fits_beside(piece, _pieces[q]):
					next.append(q)
			_cover(next, left - int(piece[2]), depth + 1)
		for i: int in piece[1]:
			_owner[i] = -1
		if _found >= 2 or _out_of_time:
			return


func _fits_beside(p: Array, q: Array) -> bool:
	if pane.rule("match") and p[3] != q[3]:
		return false
	if pane.rule("mismatch") and p[3] == q[3]:
		return false
	if pane.rule("sizesep") and p[2] == q[2] and p[4] & q[0] != 0:
		return false
	for e: int in pane.edge_clue:
		var ends := pane.edges[e]
		var a := p
		var b := q
		if (q[0] >> ends.x) & 1 and (p[0] >> ends.y) & 1:
			a = q
			b = p
		elif not ((p[0] >> ends.x) & 1 and (q[0] >> ends.y) & 1):
			continue
		var c: Dictionary = pane.edge_clue[e]
		match c.t:
			"gemini":
				if a[3] != b[3]:
					return false
			"delta":
				if a[3] == b[3]:
					return false
			"ineq":
				if (a[2] - b[2]) * int(c.n) <= 0:
					return false
			"diff":
				if absi(a[2] - b[2]) != int(c.n):
					return false
	return true


func _corners_ok(cells: Array) -> bool:
	var bricky := not pane.rule("bricky").is_empty()
	if not bricky and pane.corner_clue.is_empty():
		return true
	for i: int in cells:
		for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var at := pane.cells[i] + (o as Vector2i)
			var clue: Dictionary = pane.corner_clue.get(at, {})
			if not bricky and clue.is_empty():
				continue
			var q := pane.corner_cells(at)
			if q.is_empty():
				continue
			var a := _owner[q[0]]
			var b := _owner[q[1]]
			var c := _owner[q[2]]
			var d := _owner[q[3]]
			if a < 0 or b < 0 or c < 0 or d < 0:
				continue
			if bricky and a != b and c != d and a != c and b != d:
				return false
			if clue and {a: 1, b: 1, c: 1, d: 1}.size() != int(clue.n):
				return false
	return true
