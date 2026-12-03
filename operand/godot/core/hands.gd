## Automatic hand detection (docs/02-design.md §7). The player never picks a hand: the line's
## digits and operators are read and classified, like poker hands are recognised from cards.
## Two axes: the Pattern comes from the digits in cell order, the Form from the operators.
## A digit appears at most once per line (the Kakuro rule), so Patterns describe what the digits
## are like (parity, run, step, primes, ratio), never repeats.
## Hierarchy: Patterns are listed lowest rank first and the highest matching one is the line's
## Pattern; every other matching Pattern is "contained" (Relics can still trigger on it).
## Forms never overlap, so exactly one applies. Base values grow with rank on both axes.
## Numbers (chips, mult, min length, rank order) live in data/catalog.json. The rules live
## here, keyed by id, so a new hand is one data entry plus one rule function.
extends RefCounted

const PRIMES := [2, 3, 5, 7]

var patterns: Array = []  # catalog entries, lowest rank first
var forms: Array = []


func _init(catalog: Dictionary) -> void:
	patterns = catalog["patterns"]
	forms = catalog["forms"]


## Returns {"pattern": id, "contains": [ids...]} for the digits of a scored line.
## Zero tiles are excluded by the caller; `digits` keeps cell order.
func detect_pattern(digits: Array) -> Dictionary:
	var matched: Array[String] = []
	for p in patterns:
		if digits.size() >= int(p["min_len"]) and _matches(p["id"], digits):
			matched.append(p["id"])
	var best: String = matched[-1] if not matched.is_empty() else "scatter"
	return {"pattern": best, "contains": matched}


## `smear` implements the Smear modifier: + and × count as one type, − and ÷ as another.
func detect_form(ops: Array, smear := false) -> String:
	if ops.size() == 1:
		return "simple"
	var types := {}
	for op in ops:
		var t: String = op
		if smear:
			t = "+" if op in ["+", "*"] else "-"
		types[t] = true
	if types.size() > 1:
		return "mixed"
	return {"+": "sum", "-": "difference", "*": "product", "/": "quotient"}[types.keys()[0]]


const OP_NAMES := {"+": "addition", "-": "subtraction", "*": "multiplication", "/": "division"}
const OP_SIGNS := {"+": "+", "-": "−", "*": "×", "/": "÷"}


## Full analysis of a line for the readout and the detection reveal:
## {pattern, form, contains (other matching Patterns, high to low), rank (Pattern rank, 0 = lowest),
##  numbers, ops, op_types (in order of first use), repeated {digit: count}, unique, traits [text]}.
func analyze(digits: Array, ops: Array, smear := false) -> Dictionary:
	var pat := detect_pattern(digits)
	var form := detect_form(ops, smear)
	var counts := _counts(digits)
	var repeated := {}
	for d in counts:
		if counts[d] > 1:
			repeated[d] = counts[d]
	var op_types: Array = []
	for o in ops:
		if not op_types.has(o):
			op_types.append(o)
	var traits: Array = ["%d numbers" % digits.size()]
	if repeated.is_empty():
		traits.append("all unique")
	else:
		var parts := []
		for d in repeated:
			parts.append("%d ×%d" % [d, repeated[d]])
		traits.append("repeated " + ", ".join(parts))
	if digits.size() >= 2:
		if digits.all(func(x): return x % 2 == 0):
			traits.append("all even")
		elif digits.all(func(x): return x % 2 == 1):
			traits.append("all odd")
		if digits.all(func(x): return x in PRIMES):
			traits.append("all prime")
	if digits.size() >= 3:
		if repeated.is_empty() and digits.max() - digits.min() == digits.size() - 1:
			traits.append("consecutive")
		if _constant_step(digits):
			traits.append("constant step %d" % (digits[1] - digits[0]))
		if _constant_ratio(digits) or _constant_ratio(_reversed(digits)):
			traits.append("constant ratio")
	if op_types.size() == 1:
		traits.append("pure " + OP_NAMES[op_types[0]])
	elif op_types.size() > 1:
		if op_types.size() == 2:
			traits.append("mixed: " + " and ".join(op_types.map(func(o): return OP_NAMES[o])))
		else:
			traits.append("mixed: %d operations" % op_types.size())
		if op_types.any(func(o): return o in ["*", "/"]) and op_types.any(func(o): return o in ["+", "-"]):
			traits.append("multiplication and division first")
	var contains: Array = pat["contains"].filter(func(id): return id != pat["pattern"] and id != "scatter")
	contains.reverse()
	return {"pattern": pat["pattern"], "form": form, "contains": contains, "rank": rank_of(pat["pattern"]),
		"numbers": digits, "ops": ops, "op_types": op_types, "repeated": repeated,
		"unique": repeated.is_empty(), "traits": traits}


## Position of a Pattern in the hierarchy (0 = Scatter, the lowest).
func rank_of(id: String) -> int:
	for i in patterns.size():
		if patterns[i]["id"] == id:
			return i
	return 0


func pattern_def(id: String) -> Dictionary:
	for p in patterns:
		if p["id"] == id:
			return p
	return {}


func form_def(id: String) -> Dictionary:
	for f in forms:
		if f["id"] == id:
			return f
	return {}


func _matches(id: String, d: Array) -> bool:
	match id:
		"scatter":
			return true
		"parity":
			return d.all(func(x): return x % 2 == 0) or d.all(func(x): return x % 2 == 1)
		"sequence":
			return _counts(d).size() == d.size() and d.max() - d.min() == d.size() - 1
		"progression":
			return _constant_step(d)
		"prime_set":
			return d.all(func(x): return x in PRIMES)
		"geometric":
			return _constant_ratio(d) or _constant_ratio(_reversed(d))
	push_warning("no rule for pattern '%s'" % id)
	return false


func _counts(d: Array) -> Dictionary:
	var c := {}
	for x in d:
		c[x] = c.get(x, 0) + 1
	return c


func _constant_step(d: Array) -> bool:
	var step: int = d[1] - d[0]
	if absi(step) < 2:
		return false
	for i in range(1, d.size()):
		if d[i] - d[i - 1] != step:
			return false
	return true


func _constant_ratio(d: Array) -> bool:
	if d[0] == 0 or d[1] % d[0] != 0:
		return false
	var r: int = d[1] / d[0]
	if r < 2:
		return false
	for i in range(1, d.size()):
		if d[i] != d[i - 1] * r:
			return false
	return true


func _reversed(d: Array) -> Array:
	var r := d.duplicate()
	r.reverse()
	return r
