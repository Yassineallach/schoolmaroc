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
const Grid = preload("res://core/grid.gd")
const Run = preload("res://core/run.gd")
const Bot = preload("res://tests/bot.gd")

var failures := 0
var checks := 0
var covered: Array[String] = []
var suites_done := 0


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	test_expr()
	test_patterns(Hands.new(catalog))
	test_forms(Hands.new(catalog))
	test_rng()
	test_scoring(catalog)
	test_grid()
	test_run(catalog)
	test_stock(catalog)
	test_bosses_and_bags(catalog)
	if suites_done != 8:
		failures += 1
		printerr("FAIL: only %d of 8 suites ran to the end (script error above)" % suites_done)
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
	suites_done += 1


func test_patterns(h) -> void:
	var p := func(d): return h.detect_pattern(d)["pattern"]
	var cases := {
		"scatter": [[8, 9], [1, 2, 9]],
		"pair": [[4, 4], [4, 7, 4]],  # 3-cell x-y-x is only a Pair
		"two_pair": [[3, 6, 3, 6]],
		"distinct": [[1, 6, 9, 4]],
		"triple": [[4, 4, 4, 7], [1, 1, 1, 2]],
		"parity": [[2, 8, 6], [9, 1, 5, 7]],
		"sequence": [[3, 5, 4], [6, 7, 8, 9, 5]],
		"prime_set": [[2, 7, 5], [3, 3, 5]],
		"full_house": [[4, 4, 6, 4, 6]],
		"progression": [[1, 3, 5], [9, 6, 3]],
		"palindrome": [[8, 1, 1, 8], [3, 5, 7, 5, 3]],
		"quad": [[6, 6, 6, 6], [5, 5, 5, 5, 8]],
		"geometric": [[1, 2, 4, 8], [9, 3, 1]],
		"quint": [[9, 9, 9, 9, 9]],
	}
	for id in cases:
		for d in cases[id]:
			eq(p.call(d), id, "pattern %s" % str(d))
		covered.append(id)
	# Rank order: higher pattern wins, lower ones are still "contained"
	var r: Dictionary = h.detect_pattern([4, 4, 6, 4, 6])
	eq(r["contains"].has("pair") and r["contains"].has("triple") and r["contains"].has("two_pair"), true, "full house contains pair, two pair, triple")
	eq(p.call([1, 1, 1]), "parity", "1-1-1 is not geometric (ratio 1): all odd, so Parity")
	eq(p.call([5, 5, 5]), "prime_set", "5-5-5: Prime Set outranks Triple and Parity")
	eq(p.call([2, 4, 6]), "progression", "2-4-6 progression beats parity")
	eq(p.call([1, 2, 3]), "sequence", "1-2-3 sequence (step 1 is not a progression)")
	suites_done += 1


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
	# Automatic detection: the player never picks a hand; the line's digits and operators decide.
	var a1: Dictionary = h.analyze([2, 3, 4], ["*", "*"])
	eq([a1["pattern"], a1["form"], a1["unique"], a1["traits"].has("pure multiplication"), a1["traits"].has("all unique")],
		["sequence", "product", true, true, true], "detect 2×3×4: Sequence + Product, unique, pure ×")
	var a2: Dictionary = h.analyze([2, 3, 4], ["*", "+"])
	eq([a2["pattern"], a2["form"], a2["op_types"], a2["traits"].has("mixed: multiplication and addition"), a2["traits"].has("multiplication and division first")],
		["sequence", "blend", ["*", "+"], true, true], "detect 2×3+4: Sequence + Blend, mixed × and +, precedence noted")
	var a3: Dictionary = h.analyze([3, 3, 3], ["+", "+"])
	eq([a3["pattern"], a3["form"], a3["repeated"], a3["contains"], a3["traits"].has("pure addition")],
		["prime_set", "sum", {3: 3}, ["parity", "triple", "pair"], true], "detect 3+3+3: Prime Set (3 is prime) outranks Parity and Triple; both still contained")
	var a3b: Dictionary = h.analyze([4, 4, 4], ["+", "+"])
	eq([a3b["pattern"], a3b["form"], a3b["contains"]], ["parity", "sum", ["triple", "pair"]], "detect 4+4+4: Parity (all even) outranks the easy Triple")
	var a4: Dictionary = h.analyze([2, 9, 5], ["-", "+"])
	eq([a4["pattern"], a4["contains"], a4["unique"]], ["scatter", [], true], "detect 2−9+5: no Pattern → Scatter")
	var a5: Dictionary = h.analyze([7, 7, 2, 2, 7], ["+", "*", "-", "/"])
	eq([a5["pattern"], a5["form"], a5["contains"]], ["prime_set", "spectrum", ["full_house", "triple", "two_pair", "pair"]], "detect 7,7,2,2,7: Prime Set outranks Full House; contains listed highest first")
	# Hierarchy: higher rank never has a lower base on either axis, so the highest match is also the best base
	var mono := true
	for k in range(1, h.patterns.size()):
		mono = mono and int(h.patterns[k]["chips"]) >= int(h.patterns[k - 1]["chips"]) and int(h.patterns[k]["mult"]) >= int(h.patterns[k - 1]["mult"])
	eq(mono, true, "Pattern hierarchy: base Chips and Mult never fall as rank rises")
	eq([h.rank_of("scatter"), h.rank_of("geometric") == h.patterns.size() - 1, h.rank_of("quint") < h.rank_of("prime_set")], [0, true, true], "Pattern ranks: Scatter lowest, Geometric highest, repeated digits ranked low")
	suites_done += 1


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
	suites_done += 1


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
	suites_done += 1


func test_grid() -> void:
	var counts := {}
	var bad_len := 0
	var orphan := 0
	var wrong_target := 0
	var out_of_range := 0
	for ante in [1, 3, 6]:
		for i in 30:
			var g = Grid.generate(Rng.new("G%d-%d" % [ante, i]), ante)
			var n: int = g.lines.size()
			counts[n] = counts.get(n, 0) + 1
			if n < 8 or n > 14:
				out_of_range += 1
			for c in g.white_cells():
				if g.lines_at(c).is_empty():
					orphan += 1
			for li in n:
				var l: Dictionary = g.lines[li]
				if l["cells"].size() < 2 or l["cells"].size() > Grid.MAX_RUN:
					bad_len += 1
				var digits := []
				for c in l["cells"]:
					digits.append(g.solution[c])
				var r := Expr.evaluate(digits, l["solution_ops"])
				if not (r["ok"] and r["value"] == l["target"] and l["target"] > 0):
					wrong_target += 1
				if not g.is_block(l["clue"]):
					wrong_target += 1
	print("  grid line counts: ", counts)
	eq(out_of_range <= 3, true, "grid: line count 8–14 in at least 87 of 90 grids (%d outside)" % out_of_range)
	eq(bad_len, 0, "grid: every line has 2–5 cells")
	eq(orphan, 0, "grid: every white cell is in a line")
	eq(wrong_target, 0, "grid: hidden fill solves every target; clues sit in blocks")

	# Junctions: playing one line locks its tiles into the crossing line.
	var g = Grid.generate(Rng.new("JUNCTION"), 1)
	var across := -1
	var down := -1
	var shared := Vector2i(-1, -1)
	for li in g.lines.size():
		if g.lines[li]["dir"] != "across":
			continue
		for c in g.lines[li]["cells"]:
			for lj in g.lines_at(c):
				if lj != li:
					across = li; down = lj; shared = c
		if across >= 0:
			break
	eq(across >= 0, true, "grid: has a crossing")
	var placed := {}
	for c in g.lines[across]["cells"]:
		placed[c] = {"value": g.solution[c]}
	var ops: Array = g.lines[across]["solution_ops"]
	eq(g.check(across, placed, ops)["hit"], true, "grid: hidden solution hits the target")
	var wrong := ops.duplicate()
	wrong[0] = "+" if ops[0] != "+" else "-"
	eq(g.check(across, placed, wrong)["hit"] == (Expr.evaluate(g.check(across, placed, wrong)["tiles"].map(func(t): return t["value"]), wrong)["value"] == g.lines[across]["target"]), true, "grid: hit means value equals target")
	g.commit(across, placed)
	eq(g.is_open(across), false, "grid: played line is closed")
	eq(g.check(across, placed, ops)["ok"], false, "grid: cannot play a line twice")
	var di: int = g.lines[down]["cells"].find(shared)
	eq(g.locked_in(down).has(di), true, "grid: junction tile locked in the crossing line")
	eq(g.check(down, {shared: {"value": 1}}, [])["ok"], false, "grid: cannot place on a locked cell")
	# The crossing line is still solvable with its own hidden digits as the pool
	var pool := []
	for c in g.lines[down]["cells"]:
		if c != shared:
			pool.append(g.solution[c])
	eq(g.solvable_with(down, pool), true, "grid: crossing line solvable around the junction")
	eq(g.solvable_with(down, []), g.lines[down]["cells"].size() == 1, "grid: empty pool cannot fill a line")
	# Save/load round trip through JSON
	var g2 = Grid.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq([g2.size, g2.lines.size(), g2.tiles.size(), g2.lines[down]["target"], g2.locked_in(down).keys()],
		[g.size, g.lines.size(), g.tiles.size(), g.lines[down]["target"], g.locked_in(down).keys()], "grid: save/load round trip")
	eq([g2.specials, g2.digits], [g.specials, g.digits], "grid: special cells and digits survive save/load")
	# Restricted digits and banned operators shape the hidden fill
	var gr = Grid.generate(Rng.new("RESTRICT"), 3, [2, 4, 8], ["/", "-"])
	var digits_ok := true
	for c in gr.solution:
		digits_ok = digits_ok and [2, 4, 8].has(gr.solution[c])
	var ops_ok := true
	for l in gr.lines:
		ops_ok = ops_ok and not l["solution_ops"].any(func(o): return o in ["/", "-"])
	eq([digits_ok, ops_ok], [true, true], "grid: hidden fill uses only allowed digits and operators")
	eq(gr.specials.size(), 2, "grid: Ante 3 has 2 special cells")
	var before: int = gr.lines[0]["target"]
	var changed := false
	for i in 5:
		gr.rewrite_target(Rng.new("RW%d" % i), 0)
		changed = changed or gr.lines[0]["target"] != before
	eq(changed, true, "grid: rewrite gives a new target")
	suites_done += 1


func test_run(catalog: Dictionary) -> void:
	var r = Run.new_run(catalog, "RUN1")
	eq([r.phase, r.ante, r.money, r.params["rewrites"], r.allowed_digits], ["blind_select", 1, 4, 4, Run.ALL_DIGITS], "run: new run with Standard Rules (+1 Rewrite)")
	eq(r.requirement_for(1, 0), 300, "run: Ante 1 Minor Challenge = 300")
	eq(r.requirement_for(2, 1), 1050, "run: Ante 2 Major Challenge = 700 × 1.5")
	eq(Registry.is_implemented("bosses", r.boss_id), true, "run: Boss is an implemented one")
	r.start_blind()
	eq([r.phase, r.plays_left, r.rewrites_left, r.entries.size(), r.grid.specials.size()], ["round", 4, 4, 0, 1], "run: Challenge starts with an empty grid and 1 special cell")
	# Errors leave state unchanged
	eq(r.submit(0)["ok"], false, "run: empty line rejected")
	eq(r.set_digit(Vector2i(0, 0), 5)["ok"], false, "run: cannot write into a clue block")
	var li := 0
	var cells: Array = r.grid.lines[li]["cells"]
	eq(r.set_digit(cells[0], 0)["ok"], false, "run: 0 is not an allowed digit")
	# Write digits, change one, read back
	for c in cells:
		r.set_digit(c, 1)
	r.set_digit(cells[0], 7)
	eq([r.digit_at(cells[0]), r.digit_at(cells[1])], [7, 1], "run: a written digit can be changed before submitting")
	r.clear_digit(cells[1])
	eq([r.digit_at(cells[1]), r.preview(li)["filled"]], [-1, cells.size() - 1], "run: clearing a cell empties it")
	# Digits that no operator combination brings to the target are a miss and cannot be submitted
	for d in r.rules["digits"]:
		for c in cells:
			if not r.is_locked(c):
				r.set_digit(c, d)
		if not r.best_ops(li)["found"]:
			eq([r.line_status(li), r.submit(li)["ok"]], ["miss", false], "run: digits no operators can fit are a miss and cannot be submitted")
			break
	# Write only the hidden fill's digits: the operators are found automatically
	for i in cells.size():
		r.set_digit(cells[i], r.grid.solution[cells[i]])
	var best: Dictionary = r.best_ops(li)
	eq([best["found"], best["ways"] >= 1, r.line_status(li)], [true, true, "hit"], "run: operators are detected from the digits alone")
	var nums0 := []
	for c in cells:
		nums0.append(r.digit_at(c))
	var ways := 0
	for seq in Grid._op_seqs(cells.size() - 1):
		if not seq.any(func(o): return r.rules["banned_ops"].has(o)) and Expr.evaluate(nums0, seq)["value"] == r.grid.lines[li]["target"] and Expr.evaluate(nums0, seq)["ok"]:
			ways += 1
	eq(best["ways"], ways, "run: every operator combination is tried")
	eq(r.ops_for(li), best["ops"], "run: the line uses the best combination")
	var pv: Dictionary = r.preview(li)
	eq([pv["hit"], pv.has("pattern"), pv.get("estimate", 0) > 0], [true, true, true], "run: preview shows a hit, its hand and an estimate")
	var est: int = pv["estimate"]
	var money_before: int = r.money
	eq(pv["estimate"], best["score"], "run: the preview estimate is the best combination's score")
	var res: Dictionary = r.submit(li)
	eq([res["ok"], res["score"], r.plays_left, r.score], [true, est, 3, est], "run: submit scores the estimated amount and uses a Play")
	eq([r.grid.is_open(li), r.entries.has(cells[0]), r.is_locked(cells[0])], [false, false, true], "run: submitted digits lock into the grid")
	var digit_sum := 0
	for c in cells:
		digit_sum += r.grid.solution[c]
	eq([res["breakdown"]["digits"], res["value"], res["value"] == res["target"], res.has("analysis")], [digit_sum, res["target"], true, true], "run: result carries the breakdown, value and analysis")
	eq(r.set_digit(cells[0], 3)["ok"], false, "run: a locked digit cannot change")
	eq(r.money >= money_before, true, "run: no money lost on a normal submit")
	# Rewrite: new target on an open line, costs a Rewrite
	var open: Array = r.open_lines()
	var rw: Dictionary = r.rewrite(open[0])
	eq([rw["ok"], r.rewrites_left], [true, 3], "run: Rewrite spends one")
	eq(r.rewrite(li)["ok"], false, "run: cannot Rewrite a submitted line")
	# Rewritten target is still reachable from locked digits plus the hidden fill
	var g = r.grid
	var nums := []
	for c in g.lines[open[0]]["cells"]:
		nums.append(int(g.tiles[c]["value"]) if g.tiles.has(c) else g.solution[c])
	eq(Expr.evaluate(nums, g.lines[open[0]]["solution_ops"])["value"], g.lines[open[0]]["target"], "run: rewritten target stays solvable")
	# Held special cells: a digit in an Iron cell outside the line gives ×1.5
	var h = Run.new_run(catalog, "HELD")
	h.start_blind()
	var sc: Vector2i = h.grid.specials.keys()[0]
	h.grid.specials[sc] = {"coating": "iron_c"}
	var other := -1
	for k in h.grid.lines.size():
		if not h.grid.lines[k]["cells"].has(sc):
			other = k
			break
	var ocells: Array = h.grid.lines[other]["cells"]
	for i in ocells.size():
		h.set_digit(ocells[i], h.grid.solution[ocells[i]])
	var m0: float = h.preview(other)["est_mult"]
	h.set_digit(sc, h.rules["digits"][0])
	eq([h.held_cells(other), h.preview(other)["est_mult"]], [[sc], m0 * 1.5], "run: a digit held in an Iron cell gives ×1.5 Mult")
	# Best combination: 4 2 2 → 8 can be 4+2+2 (Sum) or 4+2×2 (Blend); the higher scorer wins
	var bc = Run.new_run(catalog, "BEST")
	bc.start_blind()
	bc.rules["banned_ops"] = []
	bc.rules["digits"] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	var b3 := -1
	for k in bc.grid.lines.size():
		if bc.grid.lines[k]["cells"].size() == 3:
			b3 = k
			break
	if b3 >= 0:
		var bcells: Array = bc.grid.lines[b3]["cells"]
		for c in bcells:
			bc.grid.tiles.erase(c)
			bc.grid.specials.erase(c)
		bc.grid.lines[b3]["target"] = 8
		for i in 3:
			bc.set_digit(bcells[i], [4, 2, 2][i])
		var bb: Dictionary = bc.best_ops(b3)
		var sum_s: int = bc.scoring.score_line({"tiles": [{"value": 4}, {"value": 2}, {"value": 2}], "ops": ["+", "+"], "held": []}, {}, [], null, bc.bag, bc._run_ctx(3), Rng.load_from(bc.rng.save()))["score"]
		var mix_s: int = bc.scoring.score_line({"tiles": [{"value": 4}, {"value": 2}, {"value": 2}], "ops": ["+", "*"], "held": []}, {}, [], null, bc.bag, bc._run_ctx(3), Rng.load_from(bc.rng.save()))["score"]
		eq([bb["ways"], bb["ops"], bb["score"]], [2, ["+", "+"] if sum_s >= mix_s else ["+", "*"], max(sum_s, mix_s)], "run: the highest-scoring operator combination is chosen")
		var bres: Dictionary = bc.submit(b3)
		eq([bres["ok"], bres["ops"], bres["ways"]], [true, bb["ops"], 2], "run: submit plays the chosen combination")
	else:
		eq(true, false, "run: a 3-cell line exists for the best-combination test")
	# Save mid-round, reload, and play on identically
	var a = Run.new_run(catalog, "SAVE")
	for i in 6:
		Bot.step(a)
	var b = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(a.to_dict())))
	for i in 12:
		Bot.step(a)
		Bot.step(b)
	eq(JSON.stringify(b.to_dict()), JSON.stringify(a.to_dict()), "run: save/load mid-run continues identically")
	# Celestials level hands
	var c = Run.new_run(catalog, "CEL")
	var ok := true
	for cel in catalog["celestials"]:
		var key: String = Run.celestial_key(cel["id"])
		var kind_ok: bool = (key.begins_with("pattern:") and c.scoring.hands.pattern_def(key.trim_prefix("pattern:")).size() > 0) or (key.begins_with("form:") and c.scoring.hands.form_def(key.trim_prefix("form:")).size() > 0)
		c.consumables = [{"id": cel["id"], "kind": "celestial"}]
		c.use_consumable(0)
		ok = ok and kind_ok and c.levels.get(key, 1) == 2
		covered.append(cel["id"])
	eq(ok, true, "run: every Planet and Moon levels its hand")
	# Full runs by the bot: never stuck in an invalid phase, always ends
	var outcomes := {}
	for seed in ["B1", "B2", "B3"]:
		var x = Run.new_run(catalog, seed)
		var steps := 0
		while Bot.step(x) and steps < 2000:
			steps += 1
		outcomes[seed] = "%s ante %d" % [x.phase, x.ante]
		eq(x.phase in ["lost", "won"], true, "run: bot run %s ends (%s after %d steps)" % [seed, x.phase, steps])
	print("  bot runs: ", outcomes)
	suites_done += 1


## Starts the Challenge if needed and checks the hidden fill only uses `digits`.
func _grid_uses(x, digits: Array) -> bool:
	if x.phase == "blind_select":
		x.start_blind()
	for c in x.grid.solution:
		if not digits.has(x.grid.solution[c]):
			return false
	return true


func boss(catalog: Dictionary, id: String):
	for e in catalog["bosses"]:
		if e["id"] == id:
			return Registry.make("bosses", e)


## The round's digit supply limits repeats but always covers the hidden fill.
func test_stock(catalog: Dictionary) -> void:
	var covered := true
	var capped := true
	for k in 30:
		var r = Run.new_run(catalog, "STOCK%d" % k)
		r.start_blind()
		var need := {}
		for c in r.grid.solution:
			if not r.grid.tiles.has(c):
				need[r.grid.solution[c]] = need.get(r.grid.solution[c], 0) + 1
		for d in r.rules["digits"]:
			if r.stock[d] < need.get(d, 0) + (1 if need.has(d) else 0):
				covered = false
			if not need.has(d) and r.stock[d] > 4:
				capped = false
	eq([covered, capped], [true, true], "stock: covers the hidden fill +1 spare; unused digits get only a few copies")
	var r = Run.new_run(catalog, "STOCKX")
	r.start_blind()
	var d: int = r.rules["digits"][0]
	var n: int = r.stock[d]
	var free: Array = r.grid.white_cells().filter(func(c): return not r.is_locked(c))
	for i in n:
		r.set_digit(free[i], d)
	eq([r.digits_left(d), r.set_digit(free[n], d)["ok"]], [0, false], "stock: a digit cannot be written more times than its stock")
	eq(r.set_digit(free[0], d)["ok"], true, "stock: rewriting the same digit in a cell is free")
	r.clear_digit(free[0])
	eq([r.digits_left(d), r.set_digit(free[n], d)["ok"]], [1, true], "stock: erasing a digit returns its copy")
	for c in free:
		r.clear_digit(c)
	# Submitting spends the copies for the rest of the round
	var li: int = r.open_lines()[0]
	var cells: Array = r.grid.lines[li]["cells"]
	var before := {}
	for c in cells:
		if not r.is_locked(c):
			r.set_digit(c, r.grid.solution[c])
			before[r.grid.solution[c]] = r.digits_left(r.grid.solution[c])
	var res: Dictionary = r.submit(li)
	var same := true
	for dd in before:
		if r.digits_left(dd) != before[dd]:
			same = false
	eq([res["ok"], same], [true, true], "stock: submitted digits stay spent")
	var b = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(r.to_dict())))
	eq([b.stock, b.spent], [r.stock, r.spent], "stock: survives save and load")
	# A new round deals a fresh supply
	r.score = r.requirement
	r._check_round_end()
	r.cash_out()
	r.leave_shop()
	r.start_blind()
	eq(r.spent, {}, "stock: each round starts with a fresh supply")


func test_bosses_and_bags(catalog: Dictionary) -> void:
	var s = Scoring.new(catalog)
	var base := {"plays": 4, "rewrites": 3, "banned_ops": []}
	var expect_rules := {"integer": ["banned_ops", ["/"]], "absolute": ["banned_ops", ["-"]], "prohibition": ["banned_ops", ["*"]],
		"abstainer": ["banned_ops", ["+"]], "shackle": ["ban_random_digit", true], "drought": ["rewrites", 0], "singular": ["plays", 1]}
	for id in expect_rules:
		var r := base.duplicate(true)
		boss(catalog, id).modify_rules(r)
		eq(r[expect_rules[id][0]], expect_rules[id][1], "boss %s rule" % id)
		covered.append(id)
	var ctx := func(tiles: Array, ops: Array, run := {"entered": 3, "round_patterns": []}):
		return s.make_ctx({"tiles": tiles, "ops": ops}, run)
	var v := func(id, c): return boss(catalog, id).validate_line(c)
	eq(v.call("long_line", ctx.call([1, 2], ["+"], {"entered": 2, "round_patterns": []})) != "", true, "long_line rejects 2 written digits")
	eq(v.call("long_line", ctx.call([1, 2, 3], ["+", "+"])), "", "long_line accepts 3")
	eq([v.call("purist_boss", ctx.call([4, 4], ["+"])) != "", v.call("purist_boss", ctx.call([4, 5], ["+"]))], [true, ""], "purist_boss")
	eq([v.call("prime_master", ctx.call([4, 6], ["+"])) != "", v.call("prime_master", ctx.call([4, 7], ["+"]))], [true, ""], "prime_master")
	eq([v.call("examiner", ctx.call([1, 2, 3], ["+", "+"])) != "", v.call("examiner", ctx.call([1, 2, 3], ["+", "*"]))], [true, ""], "examiner")
	eq([v.call("obelus_boss", ctx.call([8, 2], ["*"])) != "", v.call("obelus_boss", ctx.call([8, 2], ["/"]))], [true, ""], "obelus_boss")
	eq([v.call("ordinal", ctx.call([3, 3], ["+"])) != "", v.call("ordinal", ctx.call([1, 4, 9], ["+", "+"]))], [true, ""], "ordinal")
	var played_pair := {"entered": 2, "round_patterns": ["pair"]}
	eq([v.call("injective", ctx.call([4, 4], ["+"], played_pair)) != "", v.call("injective", ctx.call([4, 5], ["+"], played_pair))], [true, ""], "injective")
	eq([v.call("constant", ctx.call([4, 5], ["+"], played_pair)) != "", v.call("constant", ctx.call([6, 6], ["+"], played_pair))], [true, ""], "constant")
	# Halving: Pair (10×2) + Simple (0×0) → 5 × 1; tiles 4+4
	var h: Dictionary = s.score_line({"tiles": [4, 4], "ops": ["+"]}, {}, [], boss(catalog, "halving_boss"))
	eq([h["chips"], h["mult"]], [5 + 8, 1], "halving_boss")
	eq(s.score_line({"tiles": [8, 2, 2], "ops": ["/", "/"]}, {}, [], boss(catalog, "divider"))["mult"], 2 * (3 + 3), "divider ×2 on Quotient (Parity + Quotient)")
	eq(s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], boss(catalog, "divider"))["mult"], 0.5, "divider ×0.5 with +")
	eq(s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], boss(catalog, "repeater_boss"))["mult"], 0.5, "repeater_boss halves distinct")
	eq(boss(catalog, "toll").on_play(ctx.call([1, 2, 3], ["+", "+"]))["dollars"], -3, "toll $1 per written digit")
	eq(boss(catalog, "eraser").on_play({})["rewrite_random"], 2, "eraser")
	eq(boss(catalog, "reducer").on_play({})["level_down"], true, "reducer")
	for id in ["long_line", "purist_boss", "prime_master", "examiner", "obelus_boss", "ordinal", "injective", "constant",
			"halving_boss", "divider", "repeater_boss", "toll", "eraser", "reducer"]:
		covered.append(id)
	# Eraser and Reducer inside a real round
	var r = Run.new_run(catalog, "BOSS")
	r.boss_id = "reducer"; r.boss = boss(catalog, "reducer"); r.blind = 2
	r.levels["pattern:scatter"] = 3
	r.start_blind()
	var out := {}
	r._boss_after_play({"level_down": true}, "scatter", out)
	eq([r.levels["pattern:scatter"], out.get("level_down")], [2, "scatter"], "reducer lowers the played Pattern")
	var targets: Array = r.grid.lines.map(func(l): return l["target"])
	out = {}
	r._boss_after_play({"rewrite_random": 2, "dollars": -2}, "pair", out)
	eq([out.get("rewritten", []).size(), r.money], [2, 2], "eraser rewrites 2 lines, toll costs money")
	# Shackle inside a real round: one digit removed, the grid built without it
	var sh = Run.new_run(catalog, "SHACKLE")
	sh.boss_id = "shackle"; sh.boss = boss(catalog, "shackle"); sh.blind = 2
	sh.start_blind()
	var used := {}
	for c in sh.grid.solution:
		used[sh.grid.solution[c]] = true
	eq([sh.rules["digits"].size(), used.keys().all(func(d): return sh.rules["digits"].has(d))], [8, true], "shackle bans one digit; the hidden fill avoids it")
	# Bound: requirement from its ×4 multiplier
	r.boss_id = "bound"
	eq(r.requirement_for(1, 2), 1200, "bound: Boss requirement ×4")
	covered.append("bound")

	# Bags
	var bag_check := {
		"draft": func(x): return x.params["rewrites"] == 4,
		"proof": func(x): return x.params["plays"] == 5,
		"capital": func(x): return x.money == 14,
		"abstract": func(x): return x.params["mod_slots"] == 6 and x.params["plays"] == 3,
		"wide": func(x): return x.params["rewrites"] == 5 and x.params["mod_slots"] == 4,
		"composite": func(x): return x.allowed_digits == [1, 4, 6, 8, 9] and _grid_uses(x, [1, 4, 6, 8, 9]),
		"binary": func(x): return x.allowed_digits == [1, 2, 4, 8] and _grid_uses(x, [1, 2, 4, 8]),
		"random": func(x):
			x.start_blind()
			return x.rules["digits"].size() == 6 and _grid_uses(x, x.rules["digits"]),
		"repetition": func(x): return x.allowed_digits == [1, 3, 5, 7, 9] and x.levels["pattern:pair"] == 2 and x.levels["pattern:quad"] == 2,
		"multiplication": func(x): return x.levels["form:product"] == 3 and x.params["banned_ops"] == ["/"],
		"addition": func(x): return x.levels["form:sum"] == 3,
		"equilibrium": func(x): return x.params["req_mult"] == 2.0 and x.requirement_for(1, 0) == 600,
		"efficiency": func(x): return x.params["money_per_play"] == 2 and x.params["money_per_rewrite"] == 1 and x.params["no_interest"],
		"purist": func(x): return true,
	}
	for id in bag_check:
		eq(bag_check[id].call(Run.new_run(catalog, "BAG", id)), true, "bag %s" % id)
		covered.append(id)
	var bags := {}
	for id in ["addition", "equilibrium", "purist"]:
		bags[id] = Run.new_run(catalog, "BAG", id).bag
	# Addition: Sum (L1 0×0) + Sequence 30×4 on 1,2,3; +2 Mult for two + signs
	eq(s.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [], null, bags["addition"])["mult"], 4 + 2, "addition: +1 Mult per +")
	var eqm: Dictionary = s.score_line({"tiles": [8, 9], "ops": ["+"]}, {}, [], null, bags["equilibrium"])
	eq([eqm["chips"], eqm["mult"]], [11, 11], "equilibrium: Chips and Mult become their mean (22, 1 → 11)")
	eq(s.score_line({"tiles": [4, 4], "ops": ["+"]}, {}, [], null, bags["purist"])["mult"], 1.0, "purist: repeats ×0.5")
	eq(s.score_line({"tiles": [1, 6, 9, 4], "ops": ["+", "+", "+"]}, {}, [], null, bags["purist"])["mult"], 4.0, "purist: Distinct ×2")
	# Every script on disk belongs to a catalog entry
	for kind in ["bosses", "bags"]:
		var key := "bags" if kind == "bags" else "bosses"
		for id in Registry.implemented_ids(kind):
			eq(catalog[key].any(func(e): return e["id"] == id), true, "%s script %s has a catalog entry" % [kind, id])
	suites_done += 1
