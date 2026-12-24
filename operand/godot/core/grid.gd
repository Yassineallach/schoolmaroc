## Kakuro-style grid (docs/02-design.md §4).
## Coordinates are Vector2i(col, row). Row 0 and column 0 are always blocks: they hold the
## clues of lines that start at the edge. A line is a maximal run of white cells, read
## left→right (across) or top→bottom (down). Its clue sits in the block just before it.
## One grid serves a whole Ante: its three Challenges play on it in turn, and lines and locked
## digits carry over. Layouts come from data/layouts.json (tools/enumerate-layouts.mjs): 12–14
## lines of 3–4 cells, so every line can make a hand.
## Targets come from a hidden fill with no digit repeated in any line (the Kakuro rule) in which
## every line makes a digit Pattern, so every line can be solved consistently and with a hand.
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
var layout := -1              # index in the layout library (-1: random layout)
var blocks := {}              # Vector2i → true
var solution := {}            # Vector2i → int (hidden fill)
var tiles := {}               # Vector2i → tile Dictionary, for cells locked in by a submitted line
var specials := {}            # Vector2i → {coating?, finish?, mark?}: special cells the digit entered there takes on
var digits: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9]   # digits the hidden fill may use
var banned_ops: Array = []    # operators hidden solutions may not use
var max_run := MAX_RUN         # longest line: MAX_RUN, or fewer when few digits are allowed
var read_tol := 0             # near-miss tolerance in force (Estimation, Rounding): set by the run
var read_loose := false       # brackets or Floor Function in force: exact search would under-count
var lines: Array = []         # [{dir, cells: Array[Vector2i], clue, target, done, solution_ops}]
## Staged grids (docs/02-design.md §4): an Ante's grid is larger than what is in play and stays in
## fog; lines are revealed area by area, each new one crossing a line already revealed. A line
## that is not revealed is not open. Unstaged grids (tests, tools) have every line revealed.
var staged := false
var revealed := {}            # line index → true


## Ante grids: 6×6 for Antes 1–2, 7×7 from Ante 3. Staged grids are 9×9 (23–31 lines).
static func size_for_ante(ante: int, staged_grid := false) -> int:
	if staged_grid:
		return STAGED_SIZE
	return 6 if ante <= 2 else 7


const STAGED_SIZE := 9


static var _library := {}


## Layouts for an n×n grid: [{lines, cells, blocks: [[x, y], …]}].
static func layouts(n: int) -> Array:
	if _library.is_empty():
		_library = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
	return _library.get(str(n), [])


## Special cells: what a cell can carry, with weights. Coatings and marks act on the digit
## entered there; Iron and Gilded also act while the cell holds a digit that is not yet submitted.
const SPECIAL_WEIGHTS := [
	[{"coating": "weighted"}, 18], [{"coating": "charged"}, 18], [{"coating": "iron_c"}, 10],
	[{"coating": "crystal_c"}, 6], [{"mark": "gold_m"}, 10], [{"mark": "echo_m"}, 8],
	[{"finish": "etched"}, 12], [{"finish": "prismatic"}, 10], [{"finish": "fractal"}, 4],
]


## Builds an Ante's grid from the "grid" RNG stream: a layout from the library whose lines fit
## the allowed digits, then hidden fills and targets, rerolled until quality() is full (or the
## best of 30 tries). `allowed` limits the hidden fill to the run's digits and `banned` keeps
## forbidden operators out of hidden solutions, so every target can be hit under the rules.
static func generate(rng, ante: int, allowed: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9], banned: Array = [], staged_grid := false):
	var g = load("res://core/grid.gd").new()
	g.digits = allowed.duplicate()
	g.banned_ops = banned.duplicate()
	g.max_run = clampi(allowed.size(), 2, MAX_RUN)
	g.staged = staged_grid
	var n := size_for_ante(ante, staged_grid)
	if staged_grid and allowed.size() < 6:
		n = size_for_ante(ante)   # few digits (Binary Rules): a 9×9 fill takes far too long; a used-up grid is replaced
	var lib := layouts(n)
	for attempt in 40:
		var i: int = rng.randi_in("grid", 0, lib.size() - 1)
		g._apply_layout(n, lib[i]["blocks"])
		g.layout = i
		if g.lines.all(func(l): return l["cells"].size() <= g.max_run):
			break
		g.layout = -1
	if g.layout < 0:
		# Too few allowed digits for the library's 4-cell lines: a random layout with shorter lines.
		for attempt in 200:
			g._layout(rng, n)
			if g.lines.size() >= 8:
				break
	var best_q := -1
	var best := {}
	for attempt in 30:
		g._fill(rng, true)
		var q: int = g.quality()
		if q > best_q:
			best_q = q
			best = {"solution": g.solution.duplicate(), "lines": g.lines.duplicate(true)}
		if q >= QUALITY_FULL or g._work >= WORK_MAX:
			break
	g.solution = best["solution"]
	g.lines = best["lines"]
	g._place_specials(rng, ante)
	return g


func _apply_layout(n: int, blk: Array) -> void:
	size = n
	width = n
	height = n
	blocks.clear()
	tiles.clear()
	_at = {}
	for b in blk:
		blocks[Vector2i(int(b[0]), int(b[1]))] = true
	_make_lines()


func _make_lines() -> void:
	lines.clear()
	for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
		for run in _runs(dir):
			if run.size() >= 2:
				lines.append({"dir": "across" if dir.x == 1 else "down", "cells": run,
					"clue": run[0] - dir, "target": 0, "done": false, "solution_ops": []})


# ── Hand availability (docs/02-design.md §4) ────────────────────────────────────

const QUALITY_FULL := 3


## How good the hidden fill is for making hands, 0–3: one point each for every line of the fill
## making a digit Pattern; 3+ different Patterns across the fill (or as many as the allowed digits
## can make on these lines); some line whose digits reach its target with a single operator type.
## Read from the hidden fill, so each point is a hand the player can really make.
func quality() -> int:
	var allowed := Reach.allowed_mask(banned_ops)
	var union := {}
	var all_hands := true
	var pure := banned_ops.size() >= 4
	for l in lines:
		var ds: Array = l["cells"].map(func(c): return solution.get(c, 0))
		if ds.size() > 4 or ds.has(0):
			all_hands = false
			continue
		var ps: Array = Reach.patterns(ds)
		if ps.is_empty():
			all_hands = false
		for p in ps:
			union[p] = true
		if not pure:
			for t in Reach.candidates(ds.size(), l["target"]):
				if t[0] == ds and Reach.has_pure(t[1], allowed):
					pure = true
	return (1 if all_hands else 0) + (1 if union.size() >= min(3, _possible_patterns()) else 0) + (1 if pure else 0)


## How many different digit Patterns the allowed digits can make on this grid's line lengths.
func _possible_patterns() -> int:
	var key := "%s|%s" % [str(digits), str(lines.map(func(l): return l["cells"].size()).filter(func(k): return k <= 4))]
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


## Digit tuples that can still be played on a line: they hit its target with allowed digits and
## operators, match its locked digits, and repeat no locked digit of a crossing line.
## `any_target` lists every tuple that fits the locked digits instead (used by Rewrite).
func line_candidates(li: int, any_target := false) -> Array:
	var cells: Array = lines[li]["cells"]
	var k := cells.size()
	if k > 4:
		return []
	var allowed := Reach.allowed_mask(banned_ops)
	var src: Array
	if any_target:
		src = Reach.all_tuples(k)
	else:
		src = []
		for dt in range(-read_tol, read_tol + 1):
			src += Reach.candidates(k, int(lines[li]["target"]) + dt)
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
	if not is_open(li):
		return false
	if line_loose(li):
		# Long lines, and lines read with brackets or rounded ÷, are not searched (too many candidates); a quick necessary check instead:
		# enough allowed digits, unused by the line's locked digits, to fill its empty cells.
		var locked := []
		var empty := 0
		for c in lines[li]["cells"]:
			if tiles.has(c):
				locked.append(int(tiles[c]["value"]))
			else:
				empty += 1
		return digits.filter(func(d): return not locked.has(d)).size() >= empty
	return not line_candidates(li).is_empty()


## Lines the exact search cannot judge: long ones, lines read with brackets or rounded ÷, and lines
## with a Zero cell (its digit counts as 0).
func line_loose(li: int) -> bool:
	return lines[li]["cells"].size() > 4 or read_loose or lines[li]["cells"].any(is_zero)


## The digit in this cell counts as 0: a Zero cell, or a digit locked in while it was one.
func is_zero(c: Vector2i) -> bool:
	return (tiles[c] if tiles.has(c) else specials.get(c, {})).get("coating", "") == "zero"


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
		if asg.has(c):
			if asg[c] != x:
				return false
			continue
		if not digits.has(x):
			return false
		for o in _lines_through(c):
			for oc in lines[o]["cells"]:
				if oc != c and asg.get(oc, -1) == x:
					return false
	return true


var _at := {}


func _lines_through(c: Vector2i) -> Array:
	if _at.is_empty():
		for i in lines.size():
			for cc in lines[i]["cells"]:
				if not _at.has(cc):
					_at[cc] = []
				_at[cc].append(i)
	return _at.get(c, [])


## 1 special cell on Ante 1, one more every 2 Antes, at most 4, per 30 white cells (so a staged
## grid's revealed area has about as many as a small grid). Stream "special".
func _place_specials(rng, ante: int) -> void:
	specials.clear()
	var per: int = min(1 + (ante - 1) / 2, 4)
	add_specials(rng, maxi(per, int(round(per * white_cells().size() / 30.0))) if staged else per)


## Adds `count` more special cells on empty white cells (Working / Extended Memory).
func add_specials(rng, count: int) -> void:
	var cells := white_cells().filter(func(c): return not specials.has(c))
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
	_prefix_sets = {}
	for attempt in 50:
		solution.clear()
		var cells := white_cells()
		_steps = 0
		_hand_lines = hand_lines and attempt < 40 and _work < WORK_MAX
		if not _fill_from(rng, cells, 0):
			continue
		var all_ok := true
		for line in lines:
			if not _pick_target(rng, line):
				all_ok = false
				break
		if all_ok:
			return


## A fill that goes wrong early can take minutes to prove it, so a hand fill starts over soon, and
## once a grid has cost this much the best one so far is used (few digits: Random, Composite Rules).
const STEPS_HANDS := 1500
const WORK_MAX := 12000
var _work := 0
var _steps := 0
var _hand_lines := false


## Backtracking fill: each cell gets a random digit not already used in either of its lines.
func _fill_from(rng, cells: Array, k: int) -> bool:
	if k == cells.size():
		return true
	_steps += 1
	_work += 1
	if _steps > (STEPS_HANDS if _hand_lines else 20000):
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


var _prefix_sets := {}      # line length → the starts of hands the allowed digits can make


func _prefixes_for(k: int) -> Dictionary:
	if not _prefix_sets.has(k):
		_prefix_sets[k] = Reach.hand_prefixes(k, digits)
	return _prefix_sets[k]


## False when a line through c can no longer make a Pattern: its filled cells (a prefix, since
## cells are filled in reading order) are not the start of any Pattern-making tuple.
func _lines_make_hands(c: Vector2i) -> bool:
	for li in _lines_through(c):
		var cells: Array = lines[li]["cells"]
		if cells.size() > 4:
			continue
		var code := 0
		for o in cells:
			if not solution.has(o):
				break
			code = code * 10 + solution[o]
		if not _prefixes_for(cells.size()).has(code):
			return false
	return true


## Random operators over the hidden digits until the value is a valid target.
## `avoid` is a target to steer away from (used by rewrite_target). Stream defaults to "grid".
func _pick_target(rng, line: Dictionary, avoid := -1, stream := "grid") -> bool:
	var ds := []
	for c in line["cells"]:
		ds.append(0 if is_zero(c) else (int(tiles[c]["value"]) if tiles.has(c) else solution[c]))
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
## fit the locked digits and keep every crossing open line playable (preferring digits that make
## a Pattern); the hidden fill is updated to match and the target is built from those digits, so
## the line can always be hit even after the player locked in digits of their own.
func rewrite_target(rng, line_idx: int) -> void:
	var mine := line_candidates(line_idx, true)
	for i in range(mine.size() - 1, 0, -1):
		var j: int = rng.randi_in("rewrite", 0, i)
		var t = mine[i]
		mine[i] = mine[j]
		mine[j] = t
	var hands := mine.filter(func(t): return not Reach.patterns(t[0]).is_empty())
	var plain := mine.filter(func(t): return Reach.patterns(t[0]).is_empty())
	var cells: Array = lines[line_idx]["cells"]
	var crossing := {}
	for c in cells:
		if not tiles.has(c):
			for o in _lines_through(c):
				if o != line_idx and is_open(o):
					crossing[o] = line_candidates(o)
	var chosen = null
	var fallback = null
	for t in hands + plain:
		var asg := _tile_values()
		for j in cells.size():
			asg[cells[j]] = t[0][j]
		if fallback == null:
			fallback = t
		if crossing.keys().all(func(o): return crossing[o].any(func(u): return _fits(o, u[0], asg))):
			chosen = t
			break
	if chosen == null:
		chosen = fallback
	if chosen != null:
		for j in cells.size():
			if not tiles.has(cells[j]):
				solution[cells[j]] = chosen[0][j]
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
	return not lines[line_idx]["done"] and is_revealed(line_idx)


func is_revealed(line_idx: int) -> bool:
	return not staged or revealed.has(line_idx)


## Unrevealed, unplayed lines that cross a revealed line: where the area can grow.
func frontier() -> Array:
	var out := []
	for i in lines.size():
		if revealed.has(i) or lines[i]["done"]:
			continue
		for c in lines[i]["cells"]:
			if _lines_through(c).any(func(o): return revealed.has(o)):
				out.append(i)
				break
	return out


## Reveals up to n lines, one at a time so the area stays connected: each new line crosses one
## already revealed, preferring lines that cross a played line (their junction digit is the
## player's own answer). The first line of a fresh grid is the one nearest the centre. Returns the
## revealed indices.
func reveal(rng, n: int) -> Array:
	var got := []
	if not staged:
		return got
	for k in n:
		var pick := -1
		if revealed.is_empty():
			var mid := Vector2((width + 1) / 2.0, (height + 1) / 2.0)
			var best := INF
			for i in lines.size():
				var cs: Array = lines[i]["cells"]
				var cen := (Vector2(cs[0]) + Vector2(cs[-1])) / 2.0
				var dd: float = cen.distance_to(mid) + rng.randf_in("grid") * 0.5
				if dd < best:
					best = dd
					pick = i
		else:
			var fr := frontier()
			if fr.is_empty():
				break
			var played := fr.filter(func(i): return lines[i]["cells"].any(func(c): return tiles.has(c)))
			var pool: Array = played if not played.is_empty() else fr
			pick = pool[rng.randi_in("grid", 0, pool.size() - 1)]
		revealed[pick] = true
		got.append(pick)
	return got


## Cells of revealed lines: what the player sees (every white cell when not staged).
func visible_cells() -> Array:
	if not staged:
		return white_cells()
	var seen := {}
	for i in revealed:
		for c in lines[i]["cells"]:
			seen[c] = true
	return seen.keys()


func is_visible(c: Vector2i) -> bool:
	if not staged:
		return not is_block(c)
	for i in _lines_through(c):
		if revealed.has(i):
			return true
	return false


## The part of the grid to draw: the revealed cells and their clue cells, with one cell of fog
## around them (it may lie past the grid's edge, so the edge never shows).
func view_rect() -> Rect2i:
	if not staged:
		return Rect2i(0, 0, width + 1, height + 1)
	var cs := visible_cells()
	if cs.is_empty():
		return Rect2i(0, 0, width + 1, height + 1)
	var lo: Vector2i = cs[0]
	var hi: Vector2i = cs[0]
	for c in cs:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	lo -= Vector2i(1, 1)          # clue cells
	hi += Vector2i(1, 1)          # one cell of fog past the far edge
	return Rect2i(lo, hi - lo + Vector2i(1, 1))


## Tiles in cell order for a line, combining junction tiles and the player's placement
## (cell → tile). Returns null if any cell is still empty.
func line_tiles(line_idx: int, placed: Dictionary):
	var out := []
	for c in lines[line_idx]["cells"]:
		if tiles.has(c):
			var t: Dictionary = tiles[c].duplicate()
			t["junction"] = true          # locked by an earlier line (The Memory reads this)
			out.append(t)
		elif placed.has(c):
			out.append(placed[c])
		else:
			return null
	return out


## Checks a full line against its target. `placed` must not cover junction cells.
## `opts` (Expr.solve): brackets 0/1/2, tol (near-miss); floor_division as before.
func check(line_idx: int, placed: Dictionary, ops: Array, floor_division := false, opts := {}) -> Dictionary:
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
	if opts.is_empty():
		var r := Expr.evaluate(nums, ops, floor_division)
		r["hit"] = r["ok"] and r["value"] == lines[line_idx]["target"]
		r["off"] = 0
		r["tiles"] = ts
		return r
	var o: Dictionary = opts.duplicate()
	o["floor"] = floor_division
	var sr := Expr.solve(nums, ops, int(lines[line_idx]["target"]), o)
	sr["tiles"] = ts
	return sr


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
	var d := {"staged": staged, "revealed": revealed.keys(), "size": size, "width": width, "height": height, "layout": layout, "blocks": blocks.keys().map(enc), "solution": [], "tiles": [], "lines": [],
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
	g.layout = int(d.get("layout", -1))
	g.staged = d.get("staged", false)
	for i in d.get("revealed", []):
		g.revealed[int(i)] = true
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
