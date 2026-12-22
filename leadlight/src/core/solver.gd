class_name Solver
## Counts the solutions of a pane, stopping at two.
##
## Lists every piece that could legally sit on the board, then covers the board
## with them, always branching on the cell with the fewest options. A region is a
## pair of 64-bit masks: cells 0 to 63 in "lo" and 64 to 127 in "hi".

enum Result { NONE, UNIQUE, MANY, TOO_BIG }

var pane: Pane
var result := Result.NONE
var solution: PackedInt32Array  # piece number per cell
var cancelled := false

var _budget_ms: int
var _deadline := 0
var _out_of_time := false
var _n := 0
var _bit_lo := {}  # mask with one bit -> cell
var _bit_hi := {}
var _near_lo: PackedInt64Array
var _near_hi: PackedInt64Array
var _lo := 1
var _hi := 128
var _tied: Array = []  # per cell: the cells that always go with it, as [lo, hi, cells, neighbours lo, neighbours hi]
var _area: PackedInt32Array
var _shape: Array[String] = []
var _symbol: PackedInt32Array  # symbol kind per cell, or -1
var _kinds := 0  # how many kinds the pane uses
var _single := false  # Solitude: one clue in every piece
var _compasses := false
var _signs: Array = []  # per sign on a lead: [clue, cell, cell, both as lo, both as hi]
var _points: Array = []  # per cell: the corners it touches, for Bricky and Loopy
var _bank := {}
var _need_key := false
var _pieces: Array = []  # [lo, hi, cells, size, key, neighbours lo, neighbours hi]
var _found := 0
var _match := false
var _mismatch := false
var _sizesep := false
var _mingle := false
var _owner: PackedInt32Array


func _init(p: Pane, budget_ms := 8000) -> void:
	pane = p
	_budget_ms = budget_ms


func run() -> Result:
	_deadline = Time.get_ticks_msec() + _budget_ms
	_prepare()
	_owner.resize(_n)
	_owner.fill(-1)
	_list_pieces()
	if not _out_of_time:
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
	_area.fill(0)
	_near_lo.resize(_n)
	_near_lo.fill(0)
	_near_hi.resize(_n)
	_near_hi.fill(0)
	for e: int in pane.edge_clue:
		var ends := pane.edges[e]
		var both := [0, 0]
		for i in [ends.x, ends.y]:
			both[i >> 6] |= 1 << (i & 63)
		_signs.append([pane.edge_clue[e], ends.x, ends.y, both[0], both[1]])
	_symbol.resize(_n)
	_symbol.fill(-1)
	for i in _n:
		if i < 64:
			_bit_lo[1 << i] = i
		else:
			_bit_hi[1 << (i - 64)] = i
		_shape.append("")
		for e: int in pane.cell_edges[i]:
			if e >= 0:
				var j := pane.edges[e].x + pane.edges[e].y - i
				if j < 64:
					_near_lo[i] |= 1 << j
				else:
					_near_hi[i] |= 1 << (j - 64)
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
				_symbol[i] = int(c.n)
				kinds[int(c.n)] = true
			"compass":
				_compasses = true
	_kinds = kinds.size()
	_hi = _n
	_match = not pane.rule("match").is_empty()
	_mismatch = not pane.rule("mismatch").is_empty()
	_sizesep = not pane.rule("sizesep").is_empty()
	_mingle = not pane.rule("mingle").is_empty()
	_single = not pane.rule("solitude").is_empty()
	if pane.rule("precision"):
		_lo = int(pane.rule("precision").n)
		_hi = _lo
	if pane.rule("range"):
		_lo = maxi(_lo, int(pane.rule("range").lo))
		_hi = mini(_hi, int(pane.rule("range").hi))
	if pane.rule("minimum"):
		_lo = maxi(_lo, int(pane.rule("minimum").n))
	if pane.rule("maximum"):
		_hi = mini(_hi, int(pane.rule("maximum").n))
	if pane.rule("bricky") or pane.rule("loopy"):
		for i in _n:
			_points.append([])
		for p in pane.corners:
			for i: int in p.cells:
				_points[i].append(p)
	if pane.rule("bank"):
		for s in pane.rule("bank").shapes:
			_bank[Shapes.key(Shapes.parse(s))] = true
	if not _bank.is_empty():
		var small := 99
		var large := 0
		for k: String in _bank:
			small = mini(small, k.count("X"))
			large = maxi(large, k.count("X"))
		_lo = maxi(_lo, small)
		_hi = mini(_hi, large)
		_need_key = true
	for t in ["match", "mismatch", "mingle"]:
		_need_key = _need_key or not pane.rule(t).is_empty()
	for e: int in pane.edge_clue:
		_need_key = _need_key or pane.edge_clue[e].t in ["gemini", "delta"]


func _list_pieces() -> void:
	if pane.rule("boxy"):
		_list_rectangles()
		return
	_tie()
	var ban_lo := 0
	var ban_hi := 0
	for i in _n:
		if _tied[i][2][0] != i:
			continue
		var lo: int = _tied[i][0]
		var hi: int = _tied[i][1]
		ban_lo |= lo
		ban_hi |= hi
		var first: Array[int] = []
		first.assign(_tied[i][2])
		if _can_grow(lo, hi, first):
			_grow(lo, hi, first, _tied[i][3] & ~ban_lo, _tied[i][4] & ~ban_hi, ban_lo, ban_hi)
		if _out_of_time:
			return


## Under Loopy no lead can end at a straight stretch of the frame, so the two cells there
## always share a piece. Growing such groups whole keeps the list of pieces short.
func _tie() -> void:
	var group := range(_n)
	if pane.rule("loopy"):
		for p in pane.corners:
			if p.frame != 2 or p.edges.size() != 1:
				continue
			var a: int = group[pane.edges[p.edges[0]].x]
			var b: int = group[pane.edges[p.edges[0]].y]
			for i in _n:
				if group[i] == maxi(a, b):
					group[i] = mini(a, b)
	_tied.resize(_n)
	for i in _n:
		if group[i] != i:
			_tied[i] = _tied[group[i]]
			continue
		var t := [0, 0, [] as Array[int], 0, 0]
		for j in range(i, _n):
			if group[j] == i:
				t[j >> 6] |= 1 << (j & 63)
				t[2].append(j)
				t[3] |= _near_lo[j]
				t[4] |= _near_hi[j]
		_tied[i] = t


func _list_rectangles() -> void:
	for start in _n:
		var o := pane.cells[start]
		for h in range(1, pane.height - o.y + 1):
			for w in range(1, pane.width - o.x + 1):
				if w * h > _hi:
					break
				var lo := 0
				var hi := 0
				var cells: Array[int] = []
				for y in h:
					for x in w:
						var i: int = pane.index.get(o + Vector2i(x, y), -1)
						if i >= 0:
							cells.append(i)
							if i < 64:
								lo |= 1 << i
							else:
								hi |= 1 << (i - 64)
				if cells.size() < w * h:
					break
				if _can_grow(lo, hi, cells):
					_keep(lo, hi, cells)


func _grow(lo: int, hi: int, cells: Array[int], next_lo: int, next_hi: int, ban_lo: int, ban_hi: int) -> void:
	_keep(lo, hi, cells)
	if cells.size() >= _hi or _late():
		return
	while next_lo != 0 or next_hi != 0:
		var i := 0
		var to_lo := lo
		var to_hi := hi
		if next_lo != 0:
			var bit := next_lo & -next_lo
			i = _bit_lo[bit]
		else:
			var bit := next_hi & -next_hi
			i = _bit_hi[bit]
		var t: Array = _tied[i]
		ban_lo |= t[0]
		ban_hi |= t[1]
		next_lo &= ~ban_lo
		next_hi &= ~ban_hi
		to_lo |= t[0]
		to_hi |= t[1]
		var had := cells.size()
		cells.append_array(t[2])
		if _can_grow(to_lo, to_hi, cells):
			_grow(to_lo, to_hi, cells, (next_lo | t[3]) & ~ban_lo, (next_hi | t[4]) & ~ban_hi, ban_lo, ban_hi)
		cells.resize(had)


static func _has(lo: int, hi: int, cell: int) -> bool:
	return ((lo >> cell) & 1 if cell < 64 else (hi >> (cell - 64)) & 1) == 1


## False when the piece breaks something that adding cells cannot repair.
func _can_grow(lo: int, hi: int, cells: Array[int]) -> bool:
	if _single and _clues_in(cells) > 1:
		return false
	if _kinds > 0 and pane.rule("rose"):
		var seen := 0
		for i in cells:
			if _symbol[i] < 0:
				continue
			if seen & (1 << _symbol[i]):
				return false
			seen |= 1 << _symbol[i]
	var want := 0
	for i in cells:
		if _area[i] == 0:
			continue
		if (want != 0 and want != _area[i]) or cells.size() > _area[i]:
			return false
		want = _area[i]
	for s: Array in _signs:
		if lo & s[3] == s[3] and hi & s[4] == s[4]:
			return false
	return not _compasses or _compass_ok(cells, false)


func _clues_in(cells: Array[int]) -> int:
	var n := 0
	for i in cells:
		n += int(pane.cell_clue.has(i))
	return n


func _compass_ok(cells: Array[int], finished: bool) -> bool:
	var spots: Array[Vector2i] = []
	for i in cells:
		var c: Dictionary = pane.cell_clue.get(i, {})
		if c.is_empty() or c.t != "compass":
			continue
		if spots.is_empty():
			for j in cells:
				spots.append(pane.cells[j])
		var have := Shapes.reach(spots, pane.cells[i])
		for d in 4:
			var want := int(c.reach[d])
			if want >= 0 and (have[d] > want or (finished and have[d] != want)):
				return false
	return true


func _keep(lo: int, hi: int, cells: Array[int]) -> void:
	var size := cells.size()
	if size < _lo or size > _hi or (pane.rule("match") and _n % size != 0):
		return
	if _single and _clues_in(cells) != 1:
		return
	if pane.rule("rose"):
		var seen := {}
		for i in cells:
			if _symbol[i] >= 0:
				seen[_symbol[i]] = true
		if seen.size() < _kinds:
			return
	var beside_lo := 0
	var beside_hi := 0
	var box := Rect2i(pane.cells[cells[0]], Vector2i.ONE)
	for i in cells:
		beside_lo |= _near_lo[i]
		beside_hi |= _near_hi[i]
		box = box.merge(Rect2i(pane.cells[i], Vector2i.ONE))
		if _area[i] != 0 and _area[i] != size:
			return
		var c: Dictionary = pane.cell_clue.get(i, {})
		if c and c.t == "palisade" and _palisade(i, lo, hi) != int(c.n):
			return
	if pane.rule("nonboxy") and box.get_area() == size:
		return
	if _compasses and not _compass_ok(cells, true):
		return
	if not _points.is_empty():
		for i in cells:
			_owner[i] = 0
		var fine := _points_ok(cells)
		for i in cells:
			_owner[i] = -1
		if not fine:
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
	_pieces.append([lo, hi, cells.duplicate(), size, key, beside_lo & ~lo, beside_hi & ~hi])


## Bricky and Loopy around the given cells. A placed piece is complete, so a line
## between a placed and an empty cell is lead. Between two empty cells it is unknown.
func _points_ok(cells: Array) -> bool:
	for i: int in cells:
		for p: Dictionary in _points[i]:
			var lines: int = p.frame
			for e: int in p.edges:
				var a := _owner[pane.edges[e].x]
				var b := _owner[pane.edges[e].y]
				if a < 0 and b < 0:
					lines = 0
					break
				lines += int(a != b)
			if (lines == 4 and pane.rule("bricky")) or (lines % 2 == 1 and pane.rule("loopy")):
				return false
	return true


func _palisade(cell: int, lo: int, hi: int) -> int:
	var closed := 0
	for d in 4:
		var e: int = pane.cell_edges[cell][d]
		if e < 0 or not _has(lo, hi, pane.edges[e].x + pane.edges[e].y - cell):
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
		for i: int in _pieces[p][2]:
			options[i] += 1
	var target := -1
	for i in _n:
		if _owner[i] < 0 and (target < 0 or options[i] < options[target]):
			target = i
	if options[target] == 0:
		return
	for p in live:
		var piece: Array = _pieces[p]
		if not _has(piece[0], piece[1], target):
			continue
		for i: int in piece[2]:
			_owner[i] = depth
		if _corners_ok(piece[2]):
			var next: Array[int] = []
			var lo: int = piece[0]
			var hi: int = piece[1]
			var signs := _signs_on(lo, hi)
			for q in live:
				var other: Array = _pieces[q]
				if lo & other[0] == 0 and hi & other[1] == 0 and _fits_beside(piece, other, signs):
					next.append(q)
			_cover(next, left - int(piece[3]), depth + 1)
		for i: int in piece[2]:
			_owner[i] = -1
		if _found >= 2 or _out_of_time:
			return


## Signs with one side on this piece: [clue, far side as lo, far side as hi, 1 or -1].
## The last tells whether the piece is on the first side of the sign or the second.
func _signs_on(lo: int, hi: int) -> Array:
	var out: Array = []
	for s: Array in _signs:
		if _has(lo, hi, s[1]):
			out.append([s[0], s[3] & ~lo, s[4] & ~hi, 1])
		elif _has(lo, hi, s[2]):
			out.append([s[0], s[3] & ~lo, s[4] & ~hi, -1])
	return out


func _fits_beside(p: Array, q: Array, signs: Array) -> bool:
	if _match and p[4] != q[4]:
		return false
	if _mismatch and p[4] == q[4]:
		return false
	if ((_sizesep and p[3] == q[3]) or (_mingle and p[4] == q[4])) and (p[5] & q[0] != 0 or p[6] & q[1] != 0):
		return false
	for s: Array in signs:
		if q[0] & s[1] == 0 and q[1] & s[2] == 0:
			continue
		var gap: int = (p[3] - q[3]) * s[3]
		match s[0].t:
			"gemini":
				if p[4] != q[4]:
					return false
			"delta":
				if p[4] == q[4]:
					return false
			"ineq":
				if gap * int(s[0].n) <= 0:
					return false
			"diff":
				if absi(gap) != int(s[0].n):
					return false
	return true


func _corners_ok(cells: Array) -> bool:
	if not _points.is_empty() and not _points_ok(cells):
		return false
	if pane.corner_clue.is_empty():
		return true
	for i: int in cells:
		for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var at := pane.cells[i] + (o as Vector2i)
			var clue: Dictionary = pane.corner_clue.get(at, {})
			if clue.is_empty():
				continue
			var meeting := {}
			for j in pane.corner_cells(at):
				meeting[_owner[j]] = true
			if not meeting.has(-1) and meeting.size() != int(clue.n):
				return false
	return true
