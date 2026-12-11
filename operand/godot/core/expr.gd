## Expression evaluation for a grid line.
## A line is digits in cell order with one operator between each adjacent pair.
## Rules (docs/02-design.md §5): × and ÷ bind tighter than + and −; equal precedence
## evaluates left to right; every ÷ must divide exactly; intermediates may be negative.
extends RefCounted

const ADD := "+"
const SUB := "-"
const MUL := "*"
const DIV := "/"
const ALL_OPS: Array[String] = [ADD, SUB, MUL, DIV]


## Returns {"ok": bool, "value": int, "error": String}.
## `floor_division` implements the Floor Function modifier (inexact ÷ rounds down).
static func evaluate(nums: Array, ops: Array, floor_division := false) -> Dictionary:
	if nums.is_empty():
		return _fail("empty line")
	if ops.size() != nums.size() - 1:
		return _fail("need %d operators, got %d" % [nums.size() - 1, ops.size()])

	# Pass 1: fold × and ÷ into terms. Pass 2: apply + and − left to right.
	var terms: Array[int] = [int(nums[0])]
	var signs: Array[String] = []
	var rounded := false
	for i in ops.size():
		var op: String = ops[i]
		var n := int(nums[i + 1])
		match op:
			MUL:
				terms[-1] *= n
			DIV:
				if n == 0:
					return _fail("division by zero")
				var t := terms[-1]
				if t % n != 0:
					if not floor_division:
						return _fail("%d ÷ %d is not exact" % [t, n])
					rounded = true
				terms[-1] = floori(float(t) / n)
			ADD, SUB:
				signs.append(op)
				terms.append(n)
			_:
				return _fail("unknown operator '%s'" % op)

	var value := terms[0]
	for i in signs.size():
		value = value + terms[i + 1] if signs[i] == ADD else value - terms[i + 1]
	return {"ok": true, "value": value, "error": "", "rounded": rounded}


## Every way a line can be read, then the best for `target`:
##   opts.brackets 0 none, 1 one pair of parentheses (Brackets, Parenthesis), 2 any (Nested Brackets)
##   opts.floor    inexact ÷ rounds down (Floor Function)
##   opts.tol      a value within ±tol of the target is accepted (Estimation, Error Bound, Rounding)
## Returns {"ok", "value", "hit", "off" (distance from the target), "text" (with any brackets),
## "bracketed", "rounded", "error"}. An exact hit always wins over a near one, and a plain
## reading over a bracketed one.
static func solve(nums: Array, ops: Array, target: int, opts := {}) -> Dictionary:
	var floor_div: bool = opts.get("floor", false)
	var plain := evaluate(nums, ops, floor_div)
	var cands := []
	if plain["ok"]:
		cands.append({"value": plain["value"], "text": to_text(nums, ops), "bracketed": false, "rounded": plain["rounded"]})
	var level: int = opts.get("brackets", 0)
	if level == 1:
		for i in nums.size():
			for j in range(i + 1, nums.size()):
				if i == 0 and j == nums.size() - 1:
					continue
				var inner := evaluate(nums.slice(i, j + 1), ops.slice(i, j), floor_div)
				if not inner["ok"]:
					continue
				var rest_n: Array = nums.slice(0, i) + [inner["value"]] + nums.slice(j + 1)
				var rest_o: Array = ops.slice(0, i) + ops.slice(j)
				var outer := evaluate(rest_n, rest_o, floor_div)
				if outer["ok"]:
					var txt := ""
					for k in range(0, i):
						txt += "%s %s " % [str(nums[k]), _glyph(ops[k])]
					txt += "(" + to_text(nums.slice(i, j + 1), ops.slice(i, j)) + ")"
					for k in range(j, ops.size()):
						txt += " %s %s" % [_glyph(ops[k]), str(nums[k + 1])]
					cands.append({"value": outer["value"], "text": txt, "bracketed": true, "rounded": inner["rounded"] or outer["rounded"]})
	elif level >= 2:
		for v in _trees(nums, ops, 0, nums.size() - 1, floor_div, {}):
			cands.append(v)
	if cands.is_empty():
		var why := plain.duplicate()
		why["hit"] = false
		why["off"] = 1 << 30
		return why
	var tol: int = opts.get("tol", 0)
	var best: Dictionary = {}
	for c in cands:
		var off: int = absi(int(c["value"]) - target)
		var better: bool = best.is_empty() or off < best["off"] or (off == best["off"] and not c["bracketed"] and best["bracketed"])
		if better:
			best = c.duplicate()
			best["off"] = off
	best["ok"] = true
	best["error"] = ""
	best["hit"] = best["off"] <= tol
	return best


## All values of nums[a..b] over every full bracketing: [{value, text, bracketed, rounded}].
static func _trees(nums: Array, ops: Array, a: int, b: int, floor_div: bool, memo: Dictionary) -> Array:
	var key := "%d,%d" % [a, b]
	if memo.has(key):
		return memo[key]
	var out := []
	if a == b:
		out = [{"value": int(nums[a]), "text": str(nums[a]), "bracketed": false, "rounded": false}]
	else:
		var seen := {}
		for k in range(a, b):
			for l in _trees(nums, ops, a, k, floor_div, memo):
				for r in _trees(nums, ops, k + 1, b, floor_div, memo):
					var res := _apply(int(l["value"]), ops[k], int(r["value"]), floor_div)
					if not res["ok"]:
						continue
					var lt: String = l["text"] if k == a else "(" + l["text"] + ")"
					var rt: String = r["text"] if k + 1 == b else "(" + r["text"] + ")"
					var v: int = res["value"]
					if seen.has(v):
						continue
					seen[v] = true
					out.append({"value": v, "text": "%s %s %s" % [lt, _glyph(ops[k]), rt], "bracketed": k != a or k + 1 != b or b - a > 1, "rounded": l["rounded"] or r["rounded"] or res["rounded"]})
	memo[key] = out
	return out


static func _apply(x: int, op: String, y: int, floor_div: bool) -> Dictionary:
	match op:
		ADD: return {"ok": true, "value": x + y, "rounded": false}
		SUB: return {"ok": true, "value": x - y, "rounded": false}
		MUL: return {"ok": true, "value": x * y, "rounded": false}
		DIV:
			if y == 0:
				return {"ok": false}
			if x % y != 0:
				if not floor_div:
					return {"ok": false}
				return {"ok": true, "value": floori(float(x) / y), "rounded": true}
			return {"ok": true, "value": x / y, "rounded": false}
	return {"ok": false}


static func _glyph(op: String) -> String:
	return {ADD: "+", SUB: "−", MUL: "×", DIV: "÷"}.get(op, "?")


## Readable form for the live readout, e.g. "3 × 4 + 5".
static func to_text(nums: Array, ops: Array) -> String:
	var glyph := {ADD: "+", SUB: "−", MUL: "×", DIV: "÷"}
	var s := str(nums[0]) if not nums.is_empty() else ""
	for i in ops.size():
		s += " %s %s" % [glyph.get(ops[i], "?"), str(nums[i + 1]) if i + 1 < nums.size() else "□"]
	return s


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "value": 0, "error": msg, "rounded": false}
