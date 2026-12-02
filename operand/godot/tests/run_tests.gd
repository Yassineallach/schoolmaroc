## Headless test runner.
##   godot --headless --path godot --script res://tests/run_tests.gd
## Exits 1 if any check fails. Each passing suite records the catalog ids it covers in
## test/tested.json (via the catalog builder), so the checklist can count them.
extends SceneTree

const Expr = preload("res://core/expr.gd")
const Hands = preload("res://core/hands.gd")

var failures := 0
var checks := 0
var covered: Array[String] = []


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	test_expr()
	test_patterns(Hands.new(catalog))
	test_forms(Hands.new(catalog))
	print("%d checks, %d failures" % [checks, failures])
	if failures == 0:
		var f := FileAccess.open("res://tests/tested.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(covered, " ") + "\n")
	quit(1 if failures > 0 else 0)


func eq(actual, expected, label: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		printerr("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func test_expr() -> void:
	var v := func(n, o): return Expr.evaluate(n, o)["value"]
	var ok := func(n, o): return Expr.evaluate(n, o)["ok"]
	# Examples from the brief
	eq(v.call([2, 3, 4], ["+", "+"]), 9, "2+3+4")
	eq(v.call([2, 3, 4], ["*", "+"]), 10, "2×3+4")
	eq(v.call([2, 3, 4], ["*", "*"]), 24, "2×3×4")
	eq(v.call([4, 3, 2], ["*", "/"]), 6, "4×3÷2")
	# Precedence and left-to-right
	eq(v.call([2, 3, 4], ["+", "*"]), 14, "2+3×4")
	eq(v.call([8, 4, 2], ["/", "*"]), 4, "8÷4×2")
	eq(v.call([8, 4, 2], ["/", "/"]), 1, "8÷4÷2")
	eq(v.call([9, 5, 3], ["-", "-"]), 1, "9−5−3")
	eq(v.call([2, 9, 3], ["-", "*"]), -25, "negative result allowed")
	eq(v.call([1, 9, 9], ["-", "+"]), 1, "negative intermediate")
	eq(v.call([3, 4, 5], ["*", "+"]), 17, "worked example")
	# Invalid expressions
	eq(ok.call([7, 2], ["/"]), false, "inexact division rejected")
	eq(ok.call([6, 4, 2], ["/", "*"]), false, "6÷4 rejected even if ×2 would fix it")
	eq(ok.call([5, 0], ["/"]), false, "division by zero")
	eq(ok.call([5, 2], []), false, "operator count")
	eq(Expr.evaluate([7, 2], ["/"], true)["value"], 3, "floor division")
	eq(Expr.to_text([3, 4, 5], ["*", "+"]), "3 × 4 + 5", "readout")


func test_patterns(h) -> void:
	var p := func(d): return h.detect_pattern(d)["pattern"]
	var cases := {
		"scatter": [[8, 9], [1, 2, 9]],
		"pair": [[4, 4], [4, 7, 4]],  # 3-cell x-y-x is only a Pair
		"two_pair": [[3, 6, 3, 6]],
		"distinct": [[1, 6, 9, 4]],
		"triple": [[4, 4, 4, 6], [1, 1, 1]],
		"parity": [[2, 8, 6], [9, 1, 5, 7]],
		"sequence": [[3, 5, 4], [6, 7, 8, 9, 5]],
		"prime_set": [[2, 7, 5], [3, 3, 5]],
		"full_house": [[4, 4, 6, 4, 6]],
		"progression": [[1, 3, 5], [9, 6, 3]],
		"palindrome": [[8, 1, 1, 8], [3, 5, 7, 5, 3]],
		"quad": [[5, 5, 5, 5]],
		"geometric": [[1, 2, 4, 8], [9, 3, 1]],
		"quint": [[7, 7, 7, 7, 7]],
	}
	for id in cases:
		for d in cases[id]:
			eq(p.call(d), id, "pattern %s" % str(d))
		covered.append(id)
	# Rank order: higher pattern wins, lower ones are still "contained"
	var r: Dictionary = h.detect_pattern([4, 4, 6, 4, 6])
	eq(r["contains"].has("pair") and r["contains"].has("triple") and r["contains"].has("two_pair"), true, "full house contains pair, two pair, triple")
	eq(p.call([1, 1, 1]), "triple", "1-1-1 is not geometric (ratio 1)")
	eq(p.call([5, 5, 5]), "prime_set", "5-5-5: Prime Set outranks Triple and Parity")
	eq(p.call([2, 4, 6]), "progression", "2-4-6 progression beats parity")
	eq(p.call([1, 2, 3]), "sequence", "1-2-3 sequence (step 1 is not a progression)")


func test_forms(h) -> void:
	var cases := {
		"simple": [["/"]], "sum": [["+", "+"]], "difference": [["-", "-", "-"]],
		"product": [["*", "*"]], "quotient": [["/", "/"]], "blend": [["*", "+"]],
		"triad": [["+", "-", "*"]], "spectrum": [["+", "-", "*", "/"]],
	}
	for id in cases:
		for ops in cases[id]:
			eq(h.detect_form(ops), id, "form %s" % str(ops))
		covered.append(id)
	eq(h.detect_form(["+", "*"], true), "sum", "smear: + and × are one type")
