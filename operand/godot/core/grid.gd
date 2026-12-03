## Kakuro-style grid (docs/02-design.md §4).
## Coordinates are Vector2i(col, row). Row 0 and column 0 are always blocks: they hold the
## clues of lines that start at the edge. A line is a maximal run of white cells, read
## left→right (across) or top→bottom (down). Its clue sits in the block just before it.
## Each Challenge is one small shape (a 3×3 or 3×4 or 4×4 frame, or a full 3×3 block for
## Bosses) whose lines all have 3+ cells, so every line can make a hand, and every line is played.
## Targets come from a hidden random fill with no digit repeated in any line (the Kakuro rule),
## so every line can be solved consistently. Generation rerolls targets until the hands are
## varied (quality()).
## Pure data: serialises with to_dict()/from_dict().
extends RefCounted

const Expr = preload("res://core/expr.gd")
const Reach = preload("res://core/reach.gd")

const MAX_RUN := 5
const MAX_TARGET := 999
## Operator weights for hidden solutions: about a third of targets lean on × or ÷.
const OP_WEIGHTS := {"+": 40, "-": 25, "*": 25, "/": 10}

var size := 0                 # max(width, height), kept for older saves
var width := 0                # playable columns; the array is (width+1) × (height+1)
var height := 0               # playable rows
var shape := ""               # key of SHAPES
var blocks := {}              # Vector2i → true
var solution := {}            # Vector2i → int (hidden fill)
var tiles := {}               # Vector2i → tile Dictionary, for cells locked in by a submitted line
var specials := {}            # Vector2i → {coating?, finish?, mark?}: special cells the digit entered there takes on
var digits: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9]   # digits the hidden fill may use
var banned_ops: Array = []    # operators hidden solutions may not use
var max_run := MAX_RUN         # longest line: MAX_RUN, or fewer when few digits are allowed
var lines: Array = []         # [{dir, cells: Array[Vector2i], clue, target, done, solution_ops}]


## Shapes: [rows, cols, hollow]. A hollow shape is a frame: only its outer ring is white,
## so it has 4 lines (top, bottom, left, right) sharing the 4 corners.
const SHAPES := {
	"frame_3x3": [3, 3, true],    # 8 cells, 4 lines of 3
	"frame_3x4": [3, 4, true],    # 10 cells, 2 lines of 4 + 2 of 3
	"frame_4x4": [4, 4, true],    # 12 cells, 4 lines of 4
	"block_3x3": [3, 3, false],   # 9 cells, 6 lines of 3 (Bosses: every cell is a junction)
}


## Small and Big Challenges grow with the Ante; Bosses are always the full 3×3 block.
static func shape_for(ante: int, blind: int) -> String:
	if blind == 2:
		return "block_3x3"
	if ante <= 2:
		return "frame_3x3"
	if ante <= 5:
		return "frame_3x3" if blind == 0 else "frame_3x4"
	return "frame_3x4" if blind == 0 else "frame_4x4"


## Special cells: what a cell can carry, with weights. Coatings and marks act on the digit
## entered there; Iron and Gilded also act while the cell holds a digit that is not yet submitted.
const SPECIAL_WEIGHTS := [
	[{"coating": "weighted"}, 18], [{"coating": "charged"}, 18], [{"coating": "iron_c"}, 10],
	[{"coating": "crystal_c"}, 6], [{"mark": "gold_m"}, 10], [{"mark": "echo_m"}, 8],
	[{"finish": "etched"}, 12], [{"finish": "prismatic"}, 10], [{"finish": "fractal"}, 4],
]


## Builds a grid from the "grid" RNG stream: the shape for this Ante and Challenge, then
## hidden fills and targets, rerolled until quality() is full (or the best of 30 tries).
## `allowed` limits the hidden fill to the run's digits and `banned` keeps forbidden operators
## out of hidden solutions, so every target can be hit under the round's rules.
static func generate(rng, ante: int, allowed: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9], banned: Array = [], blind := 0):
	var g = load("res://core/grid.gd").new()
	g.digits = allowed.duplicate()
	g.banned_ops = banned.duplicate()
	g.max_run = clampi(allowed.size(), 2, MAX_RUN)
	var sh := shape_for(ante, blind)
	if SHAPES[sh][1] > g.max_run or SHAPES[sh][0] > g.max_run:
		sh = "frame_3x3" if blind != 2 else "block_3x3"
	g._shape_layout(sh)
	var best_q := -1
	var best := {}
	for attempt in 30:
		g._fill(rng, true)
		var q: int = g.quality()
		if q > best_q:
			best_q = q
			best = {"solution": g.solution.duplicate(), "lines": g.lines.duplicate(true)}
		if q >= QUALITY_FULL:
			break
	g.solution = best["solution"]
	g.lines = best["lines"]
	g._place_specials(rng, ante)
	return g


func _shape_layout(sh: String) -> void:
	shape = sh
	height = SHAPES[sh][0]
	width = SHAPES[sh][1]
	size = max(width, height)
	blocks.clear()
	tiles.clear()
	_at = {}
	if SHAPES[sh][2]:
		for y in range(2, height):
			for x in range(2, width):
				blocks[Vector2i(x, y)] = true
	_make_lines()


func _make_lines() -> void:
	lines.clear()
	for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
		for run in _runs(dir):
			if run.size() >= 2:
				lines.append({"dir": "across" if dir.x == 1 else "down", "cells": run,
					"clue": run[0] - dir, "target": 0, "done": false, "solution_ops": []})


# ── Hand availability (docs/02-design.md §4) ────────────────────────────────────

const QUALITY_FULL := 4


## How good the clues are for making hands, 0–4: one point each for
## no line stuck on Scatter; 3+ different digit hands available across the grid (or as many as
## the allowed digits can make on these lines); some line able to use a single operator type;
## (frames only) every line able to make a digit hand in the same solution. Availability counts
## the crossings: a hand is available on a line only if the whole grid can be completed around it.
## Each check stops as soon as it is settled.
func quality() -> int:
	var allowed := Reach.allowed_mask(banned_ops)
	var cands := []
	for li in lines.size():
		cands.append(line_candidates(li) if is_open(li) else null)
	var hand_cands := cands.map(func(c): return null if c == null else c.filter(func(t): return not Reach.patterns(t[0]).is_empty()))
	var q := 0
	# Every line can make some hand (in a full solution)
	var stuck := false
	var union := {}
	for li in lines.size():
		if cands[li] == null:
			continue
		var found := false
		for t in hand_cands[li]:
			if complete(cands, {li: t[0]}) != null:
				found = true
				for p in Reach.patterns(t[0]):
					union[p] = true
				break
		if not found:
			stuck = true
	q += 0 if stuck else 1
	# Variety of digit hands
	var want: int = min(3, _possible_patterns())
	if union.size() < want:
		for li in lines.size():
			if cands[li] == null or union.size() >= want:
				continue
			for t in hand_cands[li]:
				var ps: Array = Reach.patterns(t[0])
				if not ps.any(func(p): return not union.has(p)):
					continue
				if complete(cands, {li: t[0]}) != null:
					for p in ps:
						union[p] = true
					if union.size() >= want:
						break
	q += 1 if union.size() >= want else 0
	# A single-operator line somewhere
	var pure := banned_ops.size() >= 4
	for li in lines.size():
		if pure:
			break
		if cands[li] == null:
			continue
		for t in cands[li]:
			if Reach.has_pure(t[1], allowed) and complete(cands, {li: t[0]}) != null:
				pure = true
				break
	q += 1 if pure else 0
	# Frames: every line a hand at once
	q += 1 if not SHAPES.get(shape, [0, 0, true])[2] or complete(hand_cands, {}) != null else 0
	return q


## How many different digit Patterns the allowed digits can make on this grid's line lengths.
func _possible_patterns() -> int:
	var key := "%s|%s" % [str(digits), str(lines.map(func(l): return l["cells"].size()))]
	if _possible_cache.has(key):
		return _possible_cache[key]
	var ps := {}
	var lens := {}
	for l in lines:
		lens[l["cells"].size()] = true
	for k in lens:
		for t in Reach.all_tuples(k):
			if t[0].all(func(x): return digits.has(x)):
				for p in Reach.patterns(t[0]):
					ps[p] = true
	_possible_cache[key] = ps.size()
	return ps.size()


static var _possible_cache := {}


## For each open line: the digit Patterns and whether a single-operator Form can be made there
## in some complete solution of the grid (locked digits included). Plus "all_hands": whether every
## open line can make a digit Pattern in one and the same solution.
func hand_report() -> Dictionary:
	var allowed := Reach.allowed_mask(banned_ops)
	var cands := []
	for li in lines.size():
		cands.append(line_candidates(li) if is_open(li) else null)
	var out := []
	for li in lines.size():
		var pats := {}
		var pure := false
		if cands[li] != null:
			for t in cands[li]:
				var ps: Array = Reach.patterns(t[0])
				var p_new := ps.any(func(p): return not pats.has(p))
				var f_new: bool = not pure and Reach.has_pure(t[1], allowed)
				if not p_new and not f_new:
					continue
				if complete(cands, {li: t[0]}) == null:
					continue
				for p in ps:
					pats[p] = true
				pure = pure or Reach.has_pure(t[1], allowed)
		out.append({"patterns": pats.keys(), "pure": pure})
	var hand_cands := cands.map(func(c): return null if c == null else c.filter(func(t): return not Reach.patterns(t[0]).is_empty()))
	return {"lines": out, "all_hands": complete(hand_cands, {}) != null}


## Digit tuples that can still be played on a line: they hit its target with allowed digits and
## operators, match its locked digits, and repeat no locked digit of a crossing line.
## `any_target` lists every tuple that fits the locked digits instead (used by Rewrite).
func line_candidates(li: int, any_target := false) -> Array:
	var cells: Array = lines[li]["cells"]
	var k := cells.size()
	if k > 4:
		return []
	var allowed := Reach.allowed_mask(banned_ops)
	var src: Array = Reach.all_tuples(k) if any_target else Reach.candidates(k, lines[li]["target"])
	var out := []
	var locked := _tile_values()
	for t in src:
		if not any_target and t[1] & allowed == 0:
			continue
		if _fits(li, t[0], locked):
			out.append(t)
	return out


## True when some digits can still hit the line's target around its locked digits.
func line_playable(li: int) -> bool:
	return is_open(li) and (lines[li]["cells"].size() > 4 or not line_candidates(li).is_empty())


func _tile_values() -> Dictionary:
	var v := {}
	for c in tiles:
		v[c] = int(tiles[c]["value"])
	return v


func _fits(li: int, d: Array, asg: Dictionary) -> bool:
	var cells: Array = lines[li]["cells"]
	for j in cells.size():
		var c: Vector2i = cells[j]
		var x: int = d[j]
		if not digits.has(x):
			return false
		if asg.has(c):
			if asg[c] != x:
				return false
			continue
		for o in _lines_through(c):
			for oc in lines[o]["cells"]:
				if oc != c and asg.get(oc, -1) == x:
					return false
	return true


## A full assignment (cell → digit, locked digits included) that gives every line with a candidate
## list one of its candidates, with `fixed` lines (index → digits) placed first; null if none.
func complete(cands: Array, fixed: Dictionary):
	var asg := _tile_values()
	for li in fixed:
		if not _fits(li, fixed[li], asg):
			return null
		var cells: Array = lines[li]["cells"]
		for j in cells.size():
			asg[cells[j]] = fixed[li][j]
	var order := []
	for li in lines.size():
		if cands[li] != null and not fixed.has(li):
			order.append(li)
	order.sort_custom(func(a, b): return cands[a].size() < cands[b].size())
	return asg if _complete_from(cands, order, 0, asg) else null


func _complete_from(cands: Array, order: Array, k: int, asg: Dictionary) -> bool:
	if k == order.size():
		return true
	var li: int = order[k]
	var cells: Array = lines[li]["cells"]
	for t in cands[li]:
		if not _fits(li, t[0], asg):
			continue
		var set_cells := []
		for j in cells.size():
			if not asg.has(cells[j]):
				asg[cells[j]] = t[0][j]
				set_cells.append(cells[j])
		if _complete_from(cands, order, k + 1, asg):
			return true
		for c in set_cells:
			asg.erase(c)
	return false


var _at := {}


func _lines_through(c: Vector2i) -> Array:
	if _at.is_empty():
		for i in lines.size():
			for cc in lines[i]["cells"]:
				if not _at.has(cc):
					_at[cc] = []
				_at[cc].append(i)
	return _at.get(c, [])


## 1 special cell on Ante 1, one more every 2 Antes, at most 4. Stream "special".
func _place_specials(rng, ante: int) -> void:
	specials.clear()
	var cells := white_cells()
	var count: int = min(1 + (ante - 1) / 2, 4)
	var total := 0
	for sw in SPECIAL_WEIGHTS:
		total += sw[1]
	for k in count:
		if cells.is_empty():
			return
		var c: Vector2i = rng.pick("special", cells)
		cells.erase(c)
		var roll: int = rng.randi_in("special", 1, total)
		for sw in SPECIAL_WEIGHTS:
			roll -= sw[1]
			if roll <= 0:
				specials[c] = sw[0].duplicate()
				break


func is_block(c: Vector2i) -> bool:
	return c.x <= 0 or c.y <= 0 or c.x > width or c.y > height or blocks.has(c)


func white_cells() -> Array:
	var out := []
	for y in range(1, height + 1):
		for x in range(1, width + 1):
			if not blocks.has(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


# ── Layout ──────────────────────────────────────────────────────────────────────

## Random symmetric layout of an n×n grid (the original large grids; kept for tests and tools).
func _layout(rng, n: int) -> void:
	size = n
	width = n
	height = n
	_at = {}
	blocks.clear()
	tiles.clear()
	# Random blocks with 180° rotational symmetry, as in printed Kakuro.
	var density := 0.22
	for y in range(1, n + 1):
		for x in range(1, n + 1):
			var c := Vector2i(x, y)
			var m := Vector2i(n + 1 - x, n + 1 - y)
			if (y < m.y or (y == m.y and x <= m.x)) and rng.randf_in("grid") < density:
				blocks[c] = true
				blocks[m] = true
	# Split runs longer than MAX_RUN.
	for pass_i in 3:
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			for run in _runs(dir):
				if run.size() > max_run:
					blocks[run[run.size() / 2]] = true
	# A cell in no line (run of 1 both ways) becomes a block.
	var changed := true
	while changed:
		changed = false
		for c in white_cells():
			if _run_len(c, Vector2i(1, 0)) < 2 and _run_len(c, Vector2i(0, 1)) < 2:
				blocks[c] = true
				changed = true
	_make_lines()


## All maximal white runs in a direction.
func _runs(dir: Vector2i) -> Array:
	var out := []
	var outer := height if dir.x == 1 else width
	var inner := width if dir.x == 1 else height
	for i in range(1, outer + 1):
		var run := []
		for j in range(1, inner + 2):
			var c := Vector2i(j, i) if dir.x == 1 else Vector2i(i, j)
			if j <= inner and not is_block(c):
				run.append(c)
			else:
				if not run.is_empty():
					out.append(run)
				run = []
	return out


func _run_len(c: Vector2i, dir: Vector2i) -> int:
	var n := 1
	var p := c - dir
	while not is_block(p):
		n += 1
		p -= dir
	p = c + dir
	while not is_block(p):
		n += 1
		p += dir
	return n


# ── Targets ─────────────────────────────────────────────────────────────────────

## Hidden fill, then a target per line. With `hand_lines`, every line of the hidden fill makes a
## digit Pattern, so every clue can be answered with a hand (falls back to any fill if none is found).
func _fill(rng, hand_lines := false) -> void:
	for attempt in 50:
		solution.clear()
		var cells := white_cells()
		_steps = 0
		_hand_lines = hand_lines and attempt < 40
		if not _fill_from(rng, cells, 0):
			continue
		var all_ok := true
		for line in lines:
			if not _pick_target(rng, line):
				all_ok = false
				break
		if all_ok:
			return


var _steps := 0
var _hand_lines := false


## Backtracking fill: each cell gets a random digit not already used in either of its lines.
func _fill_from(rng, cells: Array, k: int) -> bool:
	if k == cells.size():
		return true
	_steps += 1
	if _steps > 20000:
		return false
	var c: Vector2i = cells[k]
	var used := {}
	for li in lines_at(c):
		for o in lines[li]["cells"]:
			if solution.has(o):
				used[solution[o]] = true
	var options := digits.filter(func(d): return not used.has(d))
	for i in range(options.size() - 1, 0, -1):
		var j: int = rng.randi_in("grid", 0, i)
		var t = options[i]
		options[i] = options[j]
		options[j] = t
	for d in options:
		solution[c] = d
		if _hand_lines and not _lines_make_hands(c):
			continue
		if _fill_from(rng, cells, k + 1):
			return true
	solution.erase(c)
	return false


## True unless a line through c is now complete in the hidden fill without making a Pattern.
func _lines_make_hands(c: Vector2i) -> bool:
	for li in _lines_through(c):
		var ds := []
		for o in lines[li]["cells"]:
			if not solution.has(o):
				break
			ds.append(solution[o])
		if ds.size() == lines[li]["cells"].size() and Reach.patterns(ds).is_empty():
			return false
	return true


## Random operators over the hidden digits until the value is a valid target.
## `avoid` is a target to steer away from (used by rewrite_target). Stream defaults to "grid".
func _pick_target(rng, line: Dictionary, avoid := -1, stream := "grid") -> bool:
	var ds := []
	for c in line["cells"]:
		ds.append(int(tiles[c]["value"]) if tiles.has(c) else solution[c])
	var fallback := {}
	for attempt in 40:
		var ops := []
		for i in ds.size() - 1:
			ops.append(_weighted_op(rng, stream))
		var r := Expr.evaluate(ds, ops)
		if r["ok"] and r["value"] > 0 and r["value"] <= MAX_TARGET:
			if r["value"] == avoid:
				fallback = {"target": r["value"], "ops": ops}
				continue
			line["target"] = r["value"]
			line["solution_ops"] = ops
			return true
	if not fallback.is_empty():
		line["target"] = fallback["target"]
		line["solution_ops"] = fallback["ops"]
		return true
	# Fall back to the first allowed operator, then to sums.
	for op in ["+", "*", "-", "/"]:
		if banned_ops.has(op) and op != "+":
			continue
		var same := []
		for i in ds.size() - 1:
			same.append(op)
		var r := Expr.evaluate(ds, same)
		if r["ok"] and r["value"] > 0 and r["value"] <= MAX_TARGET:
			line["target"] = r["value"]
			line["solution_ops"] = same
			return true
	return true


func _weighted_op(rng, stream := "grid") -> String:
	var total := 0
	for op in OP_WEIGHTS:
		if not banned_ops.has(op):
			total += OP_WEIGHTS[op]
	if total == 0:
		return "+"
	var roll: int = rng.randi_in(stream, 1, total)
	for op in OP_WEIGHTS:
		if banned_ops.has(op):
			continue
		roll -= OP_WEIGHTS[op]
		if roll <= 0:
			return op
	return "+"


## Gives an unplayed line a new target (stream "rewrite"). New digits for the line are chosen to
## fit the locked digits and, when possible, to keep every other open line solvable as well; the
## hidden fill is updated to match and the target is built from those digits, so the line can
## always be hit even after the player locked in digits of their own.
func rewrite_target(rng, line_idx: int) -> void:
	var mine := line_candidates(line_idx, true)
	for i in range(mine.size() - 1, 0, -1):
		var j: int = rng.randi_in("rewrite", 0, i)
		var t = mine[i]
		mine[i] = mine[j]
		mine[j] = t
	var cands := []
	for li in lines.size():
		cands.append(line_candidates(li) if is_open(li) and li != line_idx else null)
	var others_ok: bool = complete(cands, {}) != null
	var asg = null
	for t in mine:
		if others_ok:
			asg = complete(cands, {line_idx: t[0]})
		elif _fits(line_idx, t[0], _tile_values()):
			asg = {}
			var cells: Array = lines[line_idx]["cells"]
			for j in cells.size():
				asg[cells[j]] = t[0][j]
		if asg != null:
			break
	if asg != null:
		for c in asg:
			if not tiles.has(c):
				solution[c] = asg[c]
	_pick_target(rng, lines[line_idx], lines[line_idx]["target"], "rewrite")


# ── Play ────────────────────────────────────────────────────────────────────────

## Lines through a cell (0, 1 or 2).
func lines_at(c: Vector2i) -> Array:
	var out := []
	for i in lines.size():
		if lines[i]["cells"].has(c):
			out.append(i)
	return out


## Cells of a line already filled by an earlier line (junctions): index in line → tile.
func locked_in(line_idx: int) -> Dictionary:
	var out := {}
	var cells: Array = lines[line_idx]["cells"]
	for i in cells.size():
		if tiles.has(cells[i]):
			out[i] = tiles[cells[i]]
	return out


func is_open(line_idx: int) -> bool:
	return not lines[line_idx]["done"]


## Tiles in cell order for a line, combining junction tiles and the player's placement
## (cell → tile). Returns null if any cell is still empty.
func line_tiles(line_idx: int, placed: Dictionary):
	var out := []
	for c in lines[line_idx]["cells"]:
		if tiles.has(c):
			out.append(tiles[c])
		elif placed.has(c):
			out.append(placed[c])
		else:
			return null
	return out


## Checks a full line against its target. `placed` must not cover junction cells.
func check(line_idx: int, placed: Dictionary, ops: Array, floor_division := false) -> Dictionary:
	if not is_open(line_idx):
		return {"ok": false, "error": "line already played"}
	for c in placed:
		if tiles.has(c):
			return {"ok": false, "error": "cell is locked"}
		if not lines[line_idx]["cells"].has(c):
			return {"ok": false, "error": "tile outside the line"}
	var ts = line_tiles(line_idx, placed)
	if ts == null:
		return {"ok": false, "error": "line not full"}
	var nums := []
	for t in ts:
		nums.append(0 if t.get("coating", "") == "zero" else int(t["value"]))
	var r := Expr.evaluate(nums, ops, floor_division)
	r["hit"] = r["ok"] and r["value"] == lines[line_idx]["target"]
	r["tiles"] = ts
	return r


## Locks a played line's tiles into the grid. Returns the indices of lines this completed
## as a side effect (none: crossing lines still need their own Play).
func commit(line_idx: int, placed: Dictionary) -> void:
	for c in placed:
		tiles[c] = placed[c]
	lines[line_idx]["done"] = true


func is_complete() -> bool:
	for l in lines:
		if not l["done"]:
			return false
	return true


## Can this line still be hit with digits from `pool` (an Array of ints, each usable once)?
## Junction tiles are fixed. Used for hints, dead-line detection and tests.
func solvable_with(line_idx: int, pool: Array, banned_ops := []) -> bool:
	return not solve_with(line_idx, pool, banned_ops).is_empty()


var _budget := 0


## One way to hit the target: {"digits": {cell index → digit} for free cells, "ops": [...]},
## or {} if none. Brute force; lines are at most 5 cells.
## `budget` caps expression evaluations (0 = no cap) so callers like the bot stay fast.
func solve_with(line_idx: int, pool: Array, banned_ops := [], budget := 0) -> Dictionary:
	_budget = budget if budget > 0 else 1 << 40
	var cells: Array = lines[line_idx]["cells"]
	var locked := locked_in(line_idx)
	var nums := []
	nums.resize(cells.size())
	var free := []
	for i in cells.size():
		if locked.has(i):
			nums[i] = int(locked[i]["value"])
		else:
			free.append(i)
	var op_seqs := _op_seqs(cells.size() - 1).filter(func(s): return not s.any(func(o): return banned_ops.has(o)))
	var found := _search(nums, free, 0, pool.duplicate(), op_seqs, lines[line_idx]["target"])
	if found.is_empty():
		return {}
	var digits := {}
	for i in free:
		digits[i] = nums[i]
	return {"digits": digits, "ops": found}


func _search(nums: Array, free: Array, k: int, pool: Array, op_seqs: Array, target: int) -> Array:
	if k == free.size():
		for ops in op_seqs:
			_budget -= 1
			if _budget < 0:
				return []
			var r := Expr.evaluate(nums, ops)
			if r["ok"] and r["value"] == target:
				return ops
		return []
	var tried := {}
	for i in pool.size():
		var d: int = pool[i]
		if tried.has(d) or nums.has(d):   # a digit appears once per line
			continue
		tried[d] = true
		nums[free[k]] = d
		pool.remove_at(i)
		var found := _search(nums, free, k + 1, pool, op_seqs, target)
		pool.insert(i, d)
		nums[free[k]] = null
		if not found.is_empty():
			nums[free[k]] = d
			return found
	return []


static func _op_seqs(k: int) -> Array:
	var out := [[]]
	for i in k:
		var next := []
		for s in out:
			for op in Expr.ALL_OPS:
				next.append(s + [op])
		out = next
	return out


# ── Save ────────────────────────────────────────────────────────────────────────

func to_dict() -> Dictionary:
	var enc := func(c: Vector2i): return [c.x, c.y]
	var d := {"size": size, "width": width, "height": height, "shape": shape, "blocks": blocks.keys().map(enc), "solution": [], "tiles": [], "lines": [],
		"specials": [], "digits": digits, "banned_ops": banned_ops}
	for c in specials:
		d["specials"].append([c.x, c.y, specials[c]])
	for c in solution:
		d["solution"].append([c.x, c.y, solution[c]])
	for c in tiles:
		d["tiles"].append([c.x, c.y, tiles[c]])
	for l in lines:
		d["lines"].append({"dir": l["dir"], "cells": l["cells"].map(enc), "clue": enc.call(l["clue"]),
			"target": l["target"], "done": l["done"], "solution_ops": l["solution_ops"]})
	return d


static func from_dict(d: Dictionary):
	var g = load("res://core/grid.gd").new()
	var dec := func(a): return Vector2i(int(a[0]), int(a[1]))
	g.size = int(d["size"])
	g.width = int(d.get("width", g.size))
	g.height = int(d.get("height", g.size))
	g.shape = d.get("shape", "")
	for b in d["blocks"]:
		g.blocks[dec.call(b)] = true
	for s in d["solution"]:
		g.solution[dec.call(s)] = int(s[2])
	for t in d["tiles"]:
		g.tiles[dec.call(t)] = t[2]
	for sp in d.get("specials", []):
		g.specials[dec.call(sp)] = sp[2]
	g.digits = d.get("digits", g.digits).map(func(x): return int(x))
	g.banned_ops = d.get("banned_ops", [])
	for l in d["lines"]:
		g.lines.append({"dir": l["dir"], "cells": l["cells"].map(dec), "clue": dec.call(l["clue"]),
			"target": int(l["target"]), "done": l["done"], "solution_ops": l["solution_ops"]})
	return g
