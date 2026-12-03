## Headless test runner.
##   godot --headless --path godot --script res://tests/run_tests.gd
## Exits 1 if any check fails. Each passing suite records the catalog ids it covers in
## test/tested.json (via the catalog builder), so the checklist can count them.
extends SceneTree

const Expr = preload("res://core/expr.gd")
const Hands = preload("res://core/hands.gd")
const Scoring = preload("res://core/scoring.gd")
const Rng = preload("res://core/rng.gd")
const Registry = preload("res://content/registry.gd")

var failures := 0
var checks := 0
var covered: Array[String] = []


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	test_expr()
	test_patterns(Hands.new(catalog))
	test_forms(Hands.new(catalog))
	test_rng()
	test_scoring(catalog)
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


func mod(catalog: Dictionary, id: String):
	for e in catalog["modifiers"]:
		if e["id"] == id:
			return Registry.make("modifiers", e)
	push_error("no modifier " + id)


func test_rng() -> void:
	var a = Rng.new("SEED42")
	var b = Rng.new("SEED42")
	var xs := []
	var ys := []
	for i in 5:
		xs.append(a.randi_in("grid", 1, 9))
	b.randi_in("shop", 1, 100)  # drawing from another stream must not shift "grid"
	for i in 5:
		ys.append(b.randi_in("grid", 1, 9))
	eq(xs, ys, "rng: streams are independent and reproducible")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(a.save()))
	var c = Rng.load_from(saved)
	eq(c.randi_in("grid", 1, 1000000), a.randi_in("grid", 1, 1000000), "rng: state survives JSON save/load")
	eq(Rng.new("A").randi_in("grid", 1, 1000000) != Rng.new("B").randi_in("grid", 1, 1000000), true, "rng: different seeds differ")
	var deck := range(1, 10)
	Rng.new("X").shuffle("draw", deck)
	var sorted_deck := deck.duplicate()
	sorted_deck.sort()
	eq(sorted_deck, range(1, 10), "rng: shuffle is a permutation")


func test_scoring(catalog: Dictionary) -> void:
	var s = Scoring.new(catalog)
	var line := {"tiles": [3, 4, 5], "ops": ["*", "+"]}
	# Worked example, docs/02-design.md §8
	var r: Dictionary = s.score_line(line, {}, [mod(catalog, "fibonacci"), mod(catalog, "successor"), mod(catalog, "factor")])
	eq([r["pattern"], r["form"]], ["sequence", "blend"], "worked example hand")
	eq([r["chips"], r["mult"], r["score"]], [47, 36, 1692], "worked example 3×4+5 = 1,692")
	# No modifiers: base 35×5 plus tile chips
	eq(s.score_line(line)["score"], 47 * 5, "plain line")
	# Levels: Sequence level 3 adds 2×(30, 3)
	eq(s.score_line(line, {"pattern:sequence": 3})["score"], (47 + 60) * (5 + 6), "pattern level 3")
	# Modifier order matters: +12 then ×3 vs ×3 then +12
	var a: Dictionary = s.score_line(line, {}, [mod(catalog, "successor"), mod(catalog, "order")])
	var b: Dictionary = s.score_line(line, {}, [mod(catalog, "order"), mod(catalog, "successor")])
	eq([a["mult"], b["mult"]], [51.0, 27.0], "order of + and × Mult")
	# Retrigger: Leading Digit scores the first tile 3 times; Identity on a 1
	var r2: Dictionary = s.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [mod(catalog, "leading_digit"), mod(catalog, "identity")])
	# Sequence (30×4) + Sum (0×0); tile 1 ×3: 3×(1+20) chips, 3×4 mult; tiles 2, 3: +5 chips
	eq([r2["chips"], r2["mult"]], [30 + 63 + 5, 4 + 12], "Leading Digit retriggers + Identity")
	# Coatings, marks, finishes
	var r3: Dictionary = s.score_line({"tiles": [{"value": 9, "coating": "weighted"}, {"value": 8, "coating": "charged", "mark": "echo_m"}], "ops": ["+"],
		"held": [{"value": 2, "coating": "iron_c"}]})
	# Scatter (5×1) + Simple (0×0); 9+30 chips; 8 twice: +16 chips, +8 mult; held Iron ×1.5
	eq([r3["chips"], r3["mult"]], [5 + 39 + 16, (1 + 8) * 1.5], "Weighted, Charged, Echo Mark, Iron held")
	var r4: Dictionary = s.score_line({"tiles": [{"value": 6, "finish": "etched"}, {"value": 7, "finish": "prismatic"}, {"value": 4, "coating": "crystal_c", "finish": "fractal"}], "ops": ["-", "-"]})
	# 6,7,4 = Scatter (5×1) + Difference (10×1): chips 15+6+50+7+4 = 82; mult (2+10)×2×1.5 = 36
	eq([r4["pattern"], r4["form"], r4["chips"], r4["mult"]], ["scatter", "difference", 82, 36.0], "Etched, Prismatic, Crystal, Fractal")
	var r5: Dictionary = s.score_line({"tiles": [{"value": 5, "coating": "zero"}, 5], "ops": ["+"]})
	eq([r5["pattern"], r5["chips"]], ["scatter", 5 + 50 + 5], "Zero tile ignored by Patterns, +50 Chips")
	eq(s.score_line({"tiles": [{"value": 3, "mark": "gold_m"}, 4], "ops": ["+"]})["dollars"], 3, "Gold Mark pays $3")
	# A Modifier's own finish wraps its effect
	var succ = mod(catalog, "successor")
	succ.state["finish"] = "fractal"
	eq(s.score_line(line, {}, [succ])["mult"], (5 + 12) * 1.5, "Modifier finish ×1.5 after its effect")
	for id in ["fibonacci", "successor", "factor", "order", "leading_digit", "identity",
			"weighted", "charged", "iron_c", "zero", "etched", "prismatic", "fractal", "echo_m", "gold_m"]:
		covered.append(id)
	# Every modifier script on disk must load and belong to a catalog entry
	for id in Registry.implemented_ids("modifiers"):
		eq(mod(catalog, id) != null, true, "modifier script %s has a catalog entry" % id)
