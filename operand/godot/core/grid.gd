## Kakuro-style grid (docs/02-design.md §4).
## Coordinates are Vector2i(col, row). Row 0 and column 0 are always blocks: they hold the
## clues of lines that start at the edge. A line is a maximal run of 2–5 white cells (never
## longer than the number of allowed digits, since a digit appears once per line),
## read left→right (across) or top→bottom (down). Its clue sits in the block just before it.
## Targets come from a hidden random fill with no digit repeated in any line (the Kakuro rule),
## so every line can be solved consistently.
## Pure data: serialises with to_dict()/from_dict().
extends RefCounted

const Expr = preload("res://core/expr.gd")

const MAX_RUN := 5
const MAX_TARGET := 999
## Operator weights for hidden solutions: about a third of targets lean on × or ÷.
const OP_WEIGHTS := {"+": 40, "-": 25, "*": 25, "/": 10}

var size := 0                 # playable cells per side; the array is (size+1)²
var blocks := {}              # Vector2i → true
var solution := {}            # Vector2i → int (hidden fill)
var tiles := {}               # Vector2i → tile Dictionary, for cells locked in by a submitted line
var specials := {}            # Vector2i → {coating?, finish?, mark?}: special cells the digit entered there takes on
var digits: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9]   # digits the hidden fill may use
var banned_ops: Array = []    # operators hidden solutions may not use
var max_run := MAX_RUN         # longest line: MAX_RUN, or fewer when few digits are allowed
var lines: Array = []         # [{dir, cells: Array[Vector2i], clue, target, done, solution_ops}]


## Playable size by Ante: 5×5 for Antes 1–2, 6×6 for 3–5, 7×7 from 6.
static func size_for_ante(ante: int) -> int:
	return 5 if ante <= 2 else (6 if ante <= 5 else 7)


## Special cells: what a cell can carry, with weights. Coatings and marks act on the digit
## entered there; Iron and Gilded also act while the cell holds a digit that is not yet submitted.
const SPECIAL_WEIGHTS := [
	[{"coating": "weighted"}, 18], [{"coating": "charged"}, 18], [{"coating": "iron_c"}, 10],
	[{"coating": "crystal_c"}, 6], [{"mark": "gold_m"}, 10], [{"mark": "echo_m"}, 8],
	[{"finish": "etched"}, 12], [{"finish": "prismatic"}, 10], [{"finish": "fractal"}, 4],
]


## Builds a grid from the "grid" RNG stream. Retries layouts until it has 8–14 lines.
## `allowed` limits the hidden fill to the run's digits and `banned` keeps forbidden operators
## out of hidden solutions, so every target can be hit under the round's rules.
static func generate(rng, ante: int, allowed: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9], banned: Array = []):
	var g = load("res://core/grid.gd").new()
	g.digits = allowed.duplicate()
	g.banned_ops = banned.duplicate()
	g.max_run = clampi(allowed.size(), 2, MAX_RUN)
	var n := size_for_ante(ante)
	for attempt in 200:
		g._layout(rng, n)
		if g.lines.size() >= 8 and g.lines.size() <= 14:
			break
	g._fill(rng)
	g._place_specials(rng, ante)
	return g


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
	return c.x <= 0 or c.y <= 0 or c.x > size or c.y > size or blocks.has(c)


func white_cells() -> Array:
	var out := []
	for y in range(1, size + 1):
		for x in range(1, size + 1):
			if not blocks.has(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


# ── Layout ──────────────────────────────────────────────────────────────────────

func _layout(rng, n: int) -> void:
	size = n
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
	lines.clear()
	for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
		for run in _runs(dir):
			if run.size() >= 2:
				lines.append({"dir": "across" if dir.x == 1 else "down", "cells": run,
					"clue": run[0] - dir, "target": 0, "done": false, "solution_ops": []})


## All maximal white runs in a direction.
func _runs(dir: Vector2i) -> Array:
	var out := []
	for i in range(1, size + 1):
		var run := []
		for j in range(1, size + 2):
			var c := Vector2i(j, i) if dir.x == 1 else Vector2i(i, j)
			if j <= size and not is_block(c):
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

func _fill(rng) -> void:
	for attempt in 50:
		solution.clear()
		var cells := white_cells()
		_steps = 0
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
		if _fill_from(rng, cells, k + 1):
			return true
	solution.erase(c)
	return false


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


## Gives an unplayed line a new target. The new target is built from the digits already locked
## into its junctions plus the hidden fill, so it can still be hit. Stream "rewrite".
func rewrite_target(rng, line_idx: int) -> void:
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
	var d := {"size": size, "blocks": blocks.keys().map(enc), "solution": [], "tiles": [], "lines": [],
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
