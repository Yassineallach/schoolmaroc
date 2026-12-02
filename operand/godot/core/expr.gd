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


## Readable form for the live readout, e.g. "3 × 4 + 5".
static func to_text(nums: Array, ops: Array) -> String:
	var glyph := {ADD: "+", SUB: "−", MUL: "×", DIV: "÷"}
	var s := str(nums[0]) if not nums.is_empty() else ""
	for i in ops.size():
		s += " %s %s" % [glyph.get(ops[i], "?"), str(nums[i + 1]) if i + 1 < nums.size() else "□"]
	return s


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "value": 0, "error": msg, "rounded": false}
