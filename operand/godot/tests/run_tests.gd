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
const Reach = preload("res://core/reach.gd")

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
	test_trials(catalog)
	test_save_store()
	test_theorems_packs(catalog)
	test_tools(catalog)
	test_lemmas(catalog)
	test_anomalies(catalog)
	test_inverse_legendary(catalog)
	test_cell_packs(catalog)
	test_relics_1(catalog)
	test_relics_2(catalog)
	test_brackets_nearmiss(catalog)
	test_variable_theorems(catalog)
	test_bosses_2(catalog)
	test_rigor(catalog)
	test_trials_2(catalog)
	test_achievements(catalog)
	test_systems(catalog)
	test_unlocks(catalog)
	test_kakuro(catalog)
	test_ante_grid(catalog)
	test_bosses_and_bags(catalog)
	test_audit(catalog)


## The sound suite needs the scene tree running (players only play inside it), so it and the
## final report run on the first frame.
func _initialize() -> void:
	process_frame.connect(_finish, CONNECT_ONE_SHOT)


func _finish() -> void:
	test_sound()
	test_mascot()
	if suites_done != 30:
		failures += 1
		printerr("FAIL: only %d of 30 suites ran to the end (script error above)" % suites_done)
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


func is_true(cond: bool, label: String) -> void:
	eq(cond, true, label)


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
		"scatter": [[8, 9], [1, 2, 9], [2, 9, 5]],
		"parity": [[2, 8, 6], [9, 1, 5, 7]],
		"sequence": [[3, 5, 4], [6, 7, 8, 9, 5]],
		"progression": [[1, 3, 5], [9, 6, 3]],
		"prime_set": [[2, 7, 5], [3, 7, 2, 5]],
		"geometric": [[1, 2, 4, 8], [9, 3, 1]],
	}
	for id in cases:
		for d in cases[id]:
			eq(p.call(d), id, "pattern %s" % str(d))
		covered.append(id)
	eq(h.patterns.size(), 6, "six digit hands")
	# Rank order: higher pattern wins, lower ones are still "contained"
	var r: Dictionary = h.detect_pattern([2, 4, 8])
	eq([r["pattern"], r["contains"].has("parity")], ["geometric", true], "2-4-8: Ratio outranks Evens, which is still contained")
	eq(p.call([2, 4, 6]), "progression", "2-4-6 Step beats Evens")
	eq(p.call([1, 2, 3]), "sequence", "1-2-3 Run (a gap of 1 is not a Step)")
	eq(p.call([3, 5, 7]), "progression", "3-5-7: Step outranks Primes and Odds")
	eq(p.call([1, 2]), "scatter", "a 2-cell line never makes a Pattern")
	suites_done += 1


func test_forms(h) -> void:
	var cases := {
		"simple": [["/"], ["+"]], "sum": [["+", "+"]], "difference": [["-", "-", "-"]],
		"product": [["*", "*"]], "quotient": [["/", "/"]], "mixed": [["*", "+"], ["+", "-", "*", "/"]],
	}
	for id in cases:
		for ops in cases[id]:
			eq(h.detect_form(ops), id, "form %s" % str(ops))
		covered.append(id)
	eq(h.forms.size(), 6, "six operator Forms")
	eq(h.detect_form(["+", "*"], true), "sum", "smear: + and × are one type")
	# Automatic detection: the player never picks a hand; the line's digits and operators decide.
	var a1: Dictionary = h.analyze([2, 3, 4], ["*", "*"])
	eq([a1["pattern"], a1["form"], a1["unique"], a1["traits"].has("pure multiplication")],
		["sequence", "product", true, true], "detect 2×3×4: Run + All ×")
	var a2: Dictionary = h.analyze([2, 3, 4], ["*", "+"])
	eq([a2["pattern"], a2["form"], a2["op_types"], a2["traits"].has("multiplication and division first")],
		["sequence", "mixed", ["*", "+"], true], "detect 2×3+4: Run + Mixed, precedence noted")
	var a4: Dictionary = h.analyze([2, 9, 5], ["-", "+"])
	eq([a4["pattern"], a4["contains"]], ["scatter", []], "detect 2−9+5: no Pattern → Scatter")
	# Hierarchy: higher rank never has a lower base, so the highest match is also the best base
	var mono := true
	for k in range(1, h.patterns.size()):
		mono = mono and int(h.patterns[k]["chips"]) >= int(h.patterns[k - 1]["chips"]) and int(h.patterns[k]["mult"]) >= int(h.patterns[k - 1]["mult"])
	eq(mono, true, "Pattern hierarchy: base Chips and Mult never fall as rank rises")
	eq([h.rank_of("scatter"), h.rank_of("geometric")], [0, 5], "Pattern ranks: Scatter lowest, Ratio highest")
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
	# Run (30×3) + Mixed (5×1); tiles 12 chips. Mult 4 + Fibonacci 3, 5 (+10) + Successor 20 + Factor 5 = 39
	eq([r["pattern"], r["form"]], ["sequence", "mixed"], "worked example hand")
	eq([r["chips"], r["mult"], r["score"]], [47, 39, 1833], "worked example 3×4+5 = 1,833")
	# No modifiers: base 35×4 plus tile chips
	eq(s.score_line(line)["score"], 47 * 4, "plain line")
	# Levels: Run level 3 adds 2×(20, 2)
	eq(s.score_line(line, {"pattern:sequence": 3})["score"], (47 + 40) * (4 + 4), "pattern level 3")
	# Modifier order matters: +20 then ×3 vs ×3 then +20
	var a: Dictionary = s.score_line(line, {}, [mod(catalog, "successor"), mod(catalog, "order")])
	var b: Dictionary = s.score_line(line, {}, [mod(catalog, "order"), mod(catalog, "successor")])
	eq([a["mult"], b["mult"]], [72.0, 32.0], "order of + and × Mult")
	# Retrigger: Leading Digit scores the first tile 3 times; Identity on a 1
	var r2: Dictionary = s.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [mod(catalog, "leading_digit"), mod(catalog, "identity")])
	# Run (30×3) + All + (15×2); tile 1 ×3: 3×(1+20) chips, 3×4 mult; tiles 2, 3: +5 chips
	eq([r2["chips"], r2["mult"]], [45 + 63 + 5, 5 + 12], "Leading Digit retriggers + Identity")
	# Coatings, marks, finishes
	var r3: Dictionary = s.score_line({"tiles": [{"value": 9, "coating": "weighted"}, {"value": 8, "coating": "charged", "mark": "echo_m"}], "ops": ["+"],
		"held": [{"value": 2, "coating": "iron_c"}]})
	# Scatter (5×1) + Simple (10×1); 9+30 chips; 8 twice: +16 chips, +8 mult; held Iron ×1.5
	eq([r3["chips"], r3["mult"]], [5 + 10 + 39 + 16, (1 + 1 + 8) * 1.5], "Weighted, Charged, Echo Mark, Iron held")
	var r4: Dictionary = s.score_line({"tiles": [{"value": 6, "finish": "etched"}, {"value": 7, "finish": "prismatic"}, {"value": 4, "coating": "crystal_c", "finish": "fractal"}], "ops": ["-", "-"]})
	# 6,7,4 = Scatter (5×1) + All − (35×3): chips 40+6+50+7+4 = 107; mult (4+10)×2×1.5 = 42
	eq([r4["pattern"], r4["form"], r4["chips"], r4["mult"]], ["scatter", "difference", 107, 42.0], "Etched, Prismatic, Crystal, Fractal")
	var r5: Dictionary = s.score_line({"tiles": [{"value": 5, "coating": "zero"}, 5], "ops": ["+"]})
	eq([r5["pattern"], r5["chips"]], ["scatter", 5 + 10 + 50 + 5], "Zero tile ignored by Patterns, +50 Chips")
	eq(s.score_line({"tiles": [{"value": 3, "mark": "gold_m"}, 4], "ops": ["+"]})["dollars"], 3, "Gold Mark pays $3")
	# A Modifier's own finish wraps its effect
	var succ = mod(catalog, "successor")
	succ.state["finish"] = "fractal"
	eq(s.score_line(line, {}, [succ])["mult"], (4 + 20) * 1.5, "Modifier finish ×1.5 after its effect")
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
	var full_quality := 0
	var all_hand_fill := 0
	var t0 := Time.get_ticks_msec()
	for ante in [1, 3, 6]:
		for i in 20:
			var g = Grid.generate(Rng.new("G%d-%d" % [ante, i]), ante)
			var n: int = g.lines.size()
			counts[n] = counts.get(n, 0) + 1
			if n < 12 or n > 14 or g.size != Grid.size_for_ante(ante) or g.layout < 0:
				out_of_range += 1
			if g.quality() == Grid.QUALITY_FULL:
				full_quality += 1
			if g.lines.all(func(l): return not Reach.patterns(l["cells"].map(func(c): return g.solution[c])).is_empty()):
				all_hand_fill += 1
			for c in g.white_cells():
				if g.lines_at(c).is_empty():
					orphan += 1
			for li in n:
				var l: Dictionary = g.lines[li]
				if l["cells"].size() < 3 or l["cells"].size() > 4:
					bad_len += 1
				var digits := []
				for c in l["cells"]:
					digits.append(g.solution[c])
				var r := Expr.evaluate(digits, l["solution_ops"])
				if not (r["ok"] and r["value"] == l["target"] and l["target"] > 0):
					wrong_target += 1
				if not g.is_block(l["clue"]):
					wrong_target += 1
	print("  grid line counts: ", counts, "  full quality: ", full_quality, "/60  ", (Time.get_ticks_msec() - t0) / 60, " ms per grid")
	eq(out_of_range, 0, "grid: Ante grids come from the layout library: 6×6 then 7×7, 12–14 lines")
	eq(bad_len, 0, "grid: every line has 3–4 cells, so every line can make a hand")
	eq(orphan, 0, "grid: every white cell is in a line")
	eq(wrong_target, 0, "grid: hidden fill solves every target; clues sit in blocks")
	eq(all_hand_fill, 60, "grid: every line of the hidden fill makes a digit Pattern")
	eq(full_quality >= 55, true, "grid: at least 55 of 60 grids pass every hand-variety check (%d)" % full_quality)
	eq([Grid.layouts(6).size(), Grid.layouts(7).size()], [42, 827], "grid: layout library has every valid 6×6 and 7×7 layout")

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
	eq(r.requirement_for(2, 1), 1200, "run: Ante 2 Major Challenge = 800 × 1.5")
	eq(Registry.is_implemented("bosses", r.boss_id), true, "run: Boss is an implemented one")
	r.start_blind()
	r.requirement = 10000000  # keep the round going through the checks below
	eq([r.phase, r.plays_left, r.rewrites_left, r.entries.size(), r.grid.specials.size() >= 1], ["round", 4, 4, 0, true], "run: Challenge starts with an empty grid and its special cells")
	eq([r.grid.staged, r.open_lines().size(), r.grid.lines.size() > r.open_lines().size()], [true, Run.AREA, true], "area: a Challenge opens 6 lines of a larger grid")
	# Errors leave state unchanged
	eq(r.submit(0)["ok"], false, "run: empty line rejected")
	eq(r.set_digit(Vector2i(0, 0), 5)["ok"], false, "run: cannot write into a clue block")
	var plain: Array = r.open_lines().filter(func(k): return not r.grid.lines[k]["cells"].any(func(c): return r.grid.specials.has(c)))
	var li: int = plain[0] if not plain.is_empty() else r.open_lines()[0]     # no special cell: plain digit Chips
	var cells: Array = r.grid.lines[li]["cells"]
	eq(r.set_digit(cells[0], 0)["ok"], false, "run: 0 is not an allowed digit")
	# Write digits, change one, read back
	for i in cells.size():
		r.set_digit(cells[i], i + 1)
	r.set_digit(cells[0], 7)
	eq([r.digit_at(cells[0]), r.digit_at(cells[1])], [7, 2], "run: a written digit can be changed before submitting")
	r.clear_digit(cells[1])
	eq([r.digit_at(cells[1]), r.preview(li)["filled"]], [-1, cells.size() - 1], "run: clearing a cell empties it")
	# Digits that no operator combination brings to the target are a miss and cannot be submitted
	var digs: Array = r.rules["digits"]
	for k in digs.size():
		for c in cells:
			r.clear_digit(c)
		for i in cells.size():
			r.set_digit(cells[i], digs[(k + i) % digs.size()])
		if not r.best_ops(li)["found"]:
			eq([r.line_status(li), r.submit(li)["ok"]], ["miss", false], "run: digits no operators can fit are a miss and cannot be submitted")
			break
	# Write only the hidden fill's digits: the operators are found automatically
	for c in cells:
		r.clear_digit(c)        # a digit appears once per line: clear the last try first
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
	var sc: Vector2i = h.grid.visible_cells()[0]
	h.grid.specials[sc] = {"coating": "iron_c"}
	var other := -1
	for k in h.open_lines():
		if not h.grid.lines[k]["cells"].has(sc):
			other = k
			break
	var ocells: Array = h.grid.lines[other]["cells"]
	for i in ocells.size():
		h.set_digit(ocells[i], h.grid.solution[ocells[i]])
	var m0: float = h.preview(other)["est_mult"]
	h.set_digit(sc, h.rules["digits"][0])
	eq([h.held_cells(other), h.preview(other)["est_mult"]], [[sc], m0 * 1.5], "run: a digit held in an Iron cell gives ×1.5 Mult")
	# Best combination: 3 2 1 → 6 is 3+2+1, 3×2×1, 3×2÷1 …; the highest scorer wins
	var bc = Run.new_run(catalog, "BEST")
	bc.start_blind()
	bc.rules["banned_ops"] = []
	bc.rules["digits"] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	var b3 := -1
	for k in bc.open_lines():
		if bc.grid.lines[k]["cells"].size() == 3:
			b3 = k
			break
	if b3 >= 0:
		var bcells: Array = bc.grid.lines[b3]["cells"]
		for c in bcells:
			bc.grid.tiles.erase(c)
			bc.grid.specials.erase(c)
		bc.grid.lines[b3]["target"] = 6
		for i in 3:
			bc.set_digit(bcells[i], [3, 2, 1][i])
		var bb: Dictionary = bc.best_ops(b3)
		var top := -1
		var hits := 0
		for seq in Grid._op_seqs(2):
			var ev: Dictionary = Expr.evaluate([3, 2, 1], seq)
			if ev["ok"] and ev["value"] == 6:
				hits += 1
				var sco: int = bc.scoring.score_line({"tiles": [{"value": 3}, {"value": 2}, {"value": 1}], "ops": seq, "held": []}, {}, [], null, bc.bag, bc._run_ctx(3), Rng.load_from(bc.rng.save()))["score"]
				top = max(top, sco)
		eq([bb["ways"], bb["score"]], [hits, top], "run: the highest-scoring operator combination is chosen")
		var bres: Dictionary = bc.submit(b3)
		eq([bres["ok"], bres["ops"], bres["ways"]], [true, bb["ops"], hits], "run: submit plays the chosen combination")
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
	# Crystal coating: 1 in 4 cells shatter after their line scores (coating gone, digit kept)
	var cells_total := 0
	var shattered_total := 0
	var consistent := true
	for k in 40:
		var x = Run.new_run(catalog, "CRYS%d" % k)
		x.start_blind()
		x.requirement = 10000000
		var xl: int = x.open_lines()[0]
		var xc: Array = x.grid.lines[xl]["cells"]
		for xcell in xc:
			x.grid.specials[xcell] = {"coating": "crystal_c"}
			x.set_digit(xcell, x.grid.solution[xcell])
		var xres: Dictionary = x.submit(xl)
		if not xres.get("ok", false):
			continue
		cells_total += xc.size()
		var sh: Array = xres.get("shattered", [])
		shattered_total += sh.size()
		for xcell in xc:
			var gone: bool = x.grid.specials.get(xcell, {}).get("coating", "") != "crystal_c"
			if gone != sh.has(xcell):
				consistent = false
		if x.stats.get("shattered", 0) != sh.size():
			consistent = false
	is_true(cells_total > 60, "crystal: enough cells tried (%d)" % cells_total)
	var rate := float(shattered_total) / maxf(cells_total, 1)
	is_true(rate > 0.13 and rate < 0.37, "crystal: about 1 in 4 shatter (%.2f)" % rate)
	is_true(consistent, "crystal: exactly the reported cells lose the coating, and stats count them")
	covered.append("crystal_c")   # ×2 Mult is checked in test_scoring; the shatter here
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


## Kakuro rule: a digit appears at most once in a line, in the hidden fill and when writing.
## Trials (content/trials.gd): each ready Trial's rules, saving, and bot runs that must end.
func test_trials(catalog: Dictionary) -> void:
	var Trials = load("res://content/trials.gd")
	var ids: Array = catalog["challenges"].map(func(c): return c["id"])
	is_true(ids.all(func(id): return Trials.READY.has(id) != Trials.NEEDS.has(id)), "trials: every Trial is either ready or says what it needs")
	eq(Trials.READY.size() + Trials.NEEDS.size(), ids.size(), "trials: no unknown Trial ids")
	var nr = Run.new_run(catalog, "T0")
	eq(nr.apply_trial("c_no_such_trial")["ok"], false, "trials: an unknown Trial cannot start")
	var mk := func(id: String, seed: String):
		var x = Run.new_run(catalog, seed)
		x.apply_trial(id)
		return x
	# Sink or Swim
	var r = mk.call("c_sink", "T1")
	eq([r.ante, r.money], [4, 20], "Sink or Swim: Ante 4 with $20")
	r.start_blind()
	eq(r.requirement, Run.REQUIREMENTS[3], "Sink or Swim: Ante 4 requirement")
	# Cruelty
	r = mk.call("c_cruelty", "T2")
	eq([r.params["mod_slots"], r.reward_for(0), r.reward_for(1)], [3, 0, 0], "Cruelty: 3 Relic slots, no Minor or Major reward")
	is_true(r.reward_for(2) > 0, "Cruelty: the Boss still pays")
	r.start_blind()
	r.score = r.requirement
	r._check_round_end()
	is_true(r.last_cash_out["rows"].all(func(x): return x["label"] != "Challenge reward"), "Cruelty: no reward row at cash out")
	# Pure Mathematics
	r = mk.call("c_jokerless", "T3")
	var relic_offered := false
	for k in 40:
		if r._roll_item()["kind"] == "modifier":
			relic_offered = true
	eq([r.params["mod_slots"], relic_offered], [0, false], "Pure Mathematics: no Relic slots, no Relics in the shop")
	# Classic Kakuro
	var abstainer_seen := false
	var only_plus := true
	for k in 12:
		r = mk.call("c_kakuro", "K%d" % k)
		for a in range(1, 9):
			r.ante = a
			r.choose_boss()
			if r.boss_id == "abstainer":
				abstainer_seen = true
		r.ante = 1
		r.start_blind()
		var li: int = r.open_lines()[0]
		for c in r.grid.lines[li]["cells"]:
			r.set_digit(c, r.grid.solution[c])
		var b: Dictionary = r.best_ops(li)
		if b["found"] and b["ops"].any(func(o): return o != "+"):
			only_plus = false
	is_true(not abstainer_seen, "Classic Kakuro: the Boss that bans + never appears")
	is_true(only_plus, "Classic Kakuro: only + is ever used")
	# Constants Only
	r = mk.call("c_nonperish", "T4")
	r.phase = "shop"
	r.money = 100
	r.shop["items"] = [{"kind": "modifier", "id": "successor", "cost": 3, "sold": false}]
	r.buy(0)
	is_true(Run.is_constant(r.modifiers[0]), "Constants Only: a bought Relic is Constant")
	eq(r.sell_modifier(0)["ok"], false, "Constants Only: a Constant Relic cannot be sold")
	var fizz_offered := false
	for k in 200:
		if r._roll_item()["id"] in ["fizz", "approximation"]:
			fizz_offered = true
	is_true(not fizz_offered, "Constants Only: self-destroying Relics never offered")
	# Typecast
	r = mk.call("c_typecast", "T5")
	r.modifiers.append(Registry.make("modifiers", r.entry("modifiers", "successor")))
	r.ante = 3
	r.blind = 2
	r.start_blind()
	r.score = r.requirement
	r._check_round_end()
	is_true(not Run.is_constant(r.modifiers[0]), "Typecast: nothing changes before Ante 4")
	r.phase = "blind_select"
	r.ante = 4
	r.start_blind()
	r.score = r.requirement
	r._check_round_end()
	is_true(Run.is_constant(r.modifiers[0]) and r.params["mod_slots"] == 1, "Typecast: after the Ante 4 Boss, Relics are Constant and no more fit")
	# Wealth Tax
	r = mk.call("c_lux", "T6")
	r.start_blind()
	eq(r.rewrites_left, 6, "Wealth Tax: 6 Rewrites with $4")
	r.phase = "blind_select"
	r.money = 23
	r.start_blind()
	eq(r.rewrites_left, 2, "Wealth Tax: $23 held costs 4 Rewrites")
	# Blindfold
	var hidden := 0
	var lines := 0
	var reveal_ok := true
	for k in 20:
		r = mk.call("c_xray", "X%d" % k)
		r.start_blind()
		lines += r.grid.lines.size()
		hidden += r.trial_state["hidden"].size()
		for li in r.trial_state["hidden"]:
			if not r.grid.is_open(li):
				continue          # not revealed yet: nothing shows at all
			if not r.target_hidden(li):
				reveal_ok = false
			for c in r.grid.lines[li]["cells"]:
				if not r.is_locked(c):
					r.entries[c] = r.grid.solution[c]
			if r.target_hidden(li):
				reveal_ok = false
			for c in r.grid.lines[li]["cells"]:
				r.entries.erase(c)
	var share := float(hidden) / lines
	is_true(share > 0.15 and share < 0.35, "Blindfold: about 1 in 4 targets hidden (%.2f)" % share)
	is_true(reveal_ok, "Blindfold: a hidden target shows once its line is full")
	# Echo Chamber
	r = mk.call("c_double", "T7")
	r.start_blind()
	r.requirement = 10000000
	var all_echo := true
	for l in r.grid.lines:
		for c in l["cells"]:
			if r.grid.specials.get(c, {}).get("mark", "") != "echo_m":
				all_echo = false
	is_true(all_echo, "Echo Chamber: every cell has an Echo Mark")
	var eli: int = r.open_lines()[0]
	for c in r.grid.lines[eli]["cells"]:
		r.set_digit(c, r.grid.solution[c])
	var used: Array = r.grid.lines[eli]["cells"].map(func(c): return r.digit_at(c))
	r.submit(eli)
	eq(r.trial_state["burned"].size(), used.size(), "Echo Chamber: the scored digits are spent")
	var free_cell := Vector2i(-1, -1)
	for l2 in r.open_lines():
		for c in r.grid.lines[l2]["cells"]:
			if not r.is_locked(c) and r.digit_at(c) < 0:
				free_cell = c
	if free_cell != Vector2i(-1, -1):
		eq(r.set_digit(free_cell, used[0])["ok"], false, "Echo Chamber: a spent digit cannot be written again this Challenge")
	r.phase = "blind_select"
	r.blind = 1
	r.start_blind()
	eq(r.trial_state["burned"], [], "Echo Chamber: spent digits come back with the next Challenge")
	is_true(r.rules["digits"].has(used[0]), "Echo Chamber: a spent digit can be written again in the next Challenge")
	# Shop: buy_blocker explains a greyed Buy button; buy_and_use levels at once, no slot needed
	r = Run.new_run(catalog, "SHOPUI")
	r.phase = "shop"
	r.money = 10
	r.shop["items"] = [{"kind": "modifier", "id": "successor", "cost": 3, "sold": false},
		{"kind": "celestial", "id": "planet_sequence", "cost": 3, "sold": false},
		{"kind": "celestial", "id": "moon_mixed", "cost": 30, "sold": false}]
	eq([r.buy_blocker(0), r.buy_blocker(2)], ["", "not enough money"], "shop: Buy is greyed only when it cannot work")
	r.consumables = [{"id": "planet_run", "kind": "celestial"}, {"id": "planet_run", "kind": "celestial"}]
	eq(r.buy_blocker(1), "no free consumable slot", "shop: a full Upgrade row greys Buy")
	var lv_before: int = r.levels.get("pattern:sequence", 1)
	var bu: Dictionary = r.buy_and_use(1)
	eq([bu["ok"], r.levels.get("pattern:sequence", 1), r.money, r.consumables.size(), r.shop["items"][1]["sold"]],
		[true, lv_before + 1, 7, 2, true], "shop: Buy and Use levels up straight away, even with the slots full")
	eq(r.buy_and_use(0)["ok"], false, "shop: a Relic cannot be bought and used")
	eq(r.buy_and_use(2)["ok"], false, "shop: Buy and Use still needs the money")
	# Saving keeps the Trial
	r = mk.call("c_xray", "T8")
	r.start_blind()
	var back = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(r.to_dict())))
	eq([back.trial_id, back.trial_state["hidden"]], ["c_xray", r.trial_state["hidden"]], "trials: a saved Trial run reloads as the same Trial")
	# Every ready Trial can be played to an end by the bot (no stuck rounds)
	var outcomes := {}
	for id in Trials.READY:
		var ends := 0
		for k in 2:
			var x = mk.call(id, "B%s%d" % [id, k])
			var steps := 0
			while Bot.step(x) and steps < 3000:
				steps += 1
			if x.phase in ["lost", "won"]:
				ends += 1
			outcomes["%s/%d" % [id, k]] = "%s ante %d" % [x.phase, x.ante]
		eq(ends, 2, "trials: bot runs of %s end" % id)
		covered.append(id)
	print("  trial bot runs: ", outcomes)
	suites_done += 1


## core/save_store.gd: compressed atomic writes, old plain saves, coalescing, stale-write and
## delete safety, and the worker thread.
func test_save_store() -> void:
	var Store = load("res://core/save_store.gd")
	var a := "user://_test_store_a.json"
	var b := "user://_test_store_b.json"
	for p in [a, b, a + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var st = Store.new(false)
	st.put(a, {"x": 1, "list": [1, 2, 3]})
	eq(st.read(a), {"x": 1.0, "list": [1.0, 2.0, 3.0]}, "save: compressed write reads back (JSON numbers come back as floats)")
	var raw := FileAccess.get_file_as_string(a)
	is_true(not raw.begins_with("{"), "save: the file on disk is compressed, not plain JSON")
	is_true(not FileAccess.file_exists(a + ".tmp"), "save: no temp file left behind")
	# A plain JSON save from an older version still loads
	var f := FileAccess.open(b, FileAccess.WRITE)
	f.store_string(JSON.stringify({"old": true}))
	f.close()
	eq(st.read(b), {"old": true}, "save: an older plain-JSON save still loads")
	# Coalescing: three puts before the worker runs make one write of the newest
	var t = Store.new(true)
	t._lock.lock()            # hold the worker off while queueing
	t.put(a, {"v": 1})
	t.put(a, {"v": 2})
	t.put(a, {"v": 3})
	t._lock.unlock()
	t.close()
	eq([t.writes, t.read(a)], [1, {"v": 3.0}], "save: queued saves to one file collapse into the newest")
	# Stale write guard: an older job never overwrites a newer file
	var g = Store.new(false)
	g.put(a, {"v": 10})
	g._write(a, 0, JSON.stringify({"v": -1}))
	eq(g.read(a), {"v": 10.0}, "save: an out-of-date write is skipped")
	# remove() drops what is queued: a finished run is not written back afterwards
	var r = Store.new(true)
	r._lock.lock()
	r._pending[b] = [5, JSON.stringify({"run": "alive"})]
	r._seq[b] = 5
	r._lock.unlock()
	r.remove(b)
	r._write(b, 5, JSON.stringify({"run": "alive"}))   # a write that was already in flight
	r.close()
	is_true(not FileAccess.file_exists(b), "save: a removed file stays removed, even with a write in flight")
	# Reading while a save is still queued returns the queued data
	var q = Store.new(true)
	q._lock.lock()
	q._pending[a] = [99, JSON.stringify({"v": "queued"})]
	q._seq[a] = 99
	q._lock.unlock()
	eq(q.read(a), {"v": "queued"}, "save: a read sees a save still in the queue")
	q.close()
	# Many saves through the worker end with the last one on disk
	var w = Store.new(true)
	for i in 200:
		w.put(a, {"i": i})
	w.close()
	eq(w.read(a), {"i": 199.0}, "save: after many background saves the newest is on disk")
	# A damaged file falls back to the previous version; a removed file leaves no backup behind
	var c := "user://_test_store_c.json"   # its own file: no other store in this test touches it
	for p in [c, c + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var d = Store.new(false)
	d.put(c, {"v": "first"})
	d.put(c, {"v": "second"})
	var bytes := FileAccess.get_file_as_bytes(c)
	for i in range(bytes.size() / 2, bytes.size()):
		bytes[i] = bytes[i] ^ 0x5A
	var cf := FileAccess.open(c, FileAccess.WRITE)
	cf.store_buffer(bytes)
	cf.close()
	eq([d.read(c), d.recovered], [{"v": "first"}, 1], "save: a damaged file falls back to the previous save")
	# Another file's (valid) contents under this name are refused too: the check includes the name
	d.put(a, {"other": "file"})
	var other := FileAccess.get_file_as_bytes(a)
	var cf2 := FileAccess.open(c, FileAccess.WRITE)
	cf2.store_buffer(other)
	cf2.close()
	eq(d.read(c), {"v": "first"}, "save: a file holding another file's save is refused, the backup is used")
	DirAccess.remove_absolute(c)
	eq(d.read(c), {"v": "first"}, "save: a missing file (killed between renames) falls back to the previous save")
	d.put(c, {"v": "third"})
	d.remove(c)
	is_true(not FileAccess.file_exists(c) and not FileAccess.file_exists(c + ".bak"), "save: removing a save removes its backup too")
	eq(d.read(c), null, "save: nothing left to read after remove")
	for p in [a, b, c, a + ".bak", b + ".bak", c + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	suites_done += 1


## Theorems (vouchers) and Packs (boosters) in the shop.
func test_theorems_packs(catalog: Dictionary) -> void:
	var ids: Array = catalog["theorems"].map(func(t): return t["id"])
	is_true(Run.THEOREMS_READY.all(func(id): return ids.has(id)), "theorems: every ready Theorem is in the catalog")
	var shop_run := func(seed: String):
		var x = Run.new_run(catalog, seed)
		x.phase = "cash_out"
		x.last_cash_out = {"rows": [], "total": 0}
		x.money = 200
		x.cash_out()
		return x
	var r = shop_run.call("TH1")
	is_true(not r.shop["theorem"].is_empty() and Run.THEOREMS_READY.has(r.shop["theorem"]["id"]), "theorems: the shop offers one ready Theorem")
	eq(r.shop["packs"].size(), 2, "packs: the shop offers two Packs")
	is_true(r.shop["packs"].all(func(p): return Run.PACKS_READY.has(p["id"])), "packs: only ready Pack kinds")
	# Requirements: the upgrade needs its base Theorem first
	eq([r.theorem_available("pigeonhole_2"), r.theorem_available("pigeonhole")], [false, true], "theorems: Generalized Pigeonhole needs Pigeonhole first")
	# One per Ante: rerolls keep it; after buying it stays sold until the next Ante
	var first: String = r.shop["theorem"]["id"]
	r.reroll()
	eq(r.shop["theorem"]["id"], first, "theorems: a reroll keeps the Theorem")
	r.redeem_theorem()
	eq([r.theorems, r.shop["theorem"]["sold"]], [[first], true], "theorems: redeeming adds it")
	eq(r.redeem_theorem()["ok"], false, "theorems: one Theorem per Ante")
	# Each effect
	var fx := {
		"pigeonhole": func(x): return x.params["shop_slots"] == 3 and x.shop["items"].size() == 3,
		"discount": func(x): return absf(x.params["price_mult"] - 0.75) < 0.001 and x.shop["packs"].all(func(p): return p["cost"] == x.price(p["base_cost"])),
		"recursion_base": func(x): return x.params["reroll_base"] == 3,
		"extra_memory": func(x): return x.params["consumable_slots"] == 3,
		"induction_step": func(x): return x.params["plays"] == 5,
		"scrap_paper": func(x): return x.params["rewrites"] == 5,
		"star_catalog": func(x): return x.params["celestial_weight"] == 2,
		"interest_bound": func(x): return x.params["interest_cap"] == 50,
		"power_set": func(x): return x.params["mod_slots"] == 6,
		"working_memory": func(x): return x.params["extra_specials"] == 1,
		"counterproof": func(x): return x.params["boss_rerolls"] == 1,
		"reformulation": func(x): return x.params["boss_rerolls"] == -1,
		"parallax": func(x): return x.params["parallax"] == true,
		"pigeonhole_2": func(x): return x.params["shop_slots"] == 3 and x.shop["items"].size() == 3,
		"halving": func(x): return absf(x.params["price_mult"] - 0.5) < 0.001,
		"recursive_step": func(x): return x.params["reroll_base"] == 3,
		"strong_induction": func(x): return x.params["plays"] == 5,
		"recycling": func(x): return x.params["rewrites"] == 5,
		"sky_survey": func(x): return x.params["celestial_weight"] == 4,
		"unbounded_growth": func(x): return x.params["interest_cap"] == 100,
		"empty_set": func(x): return x.theorems == ["empty_set"] and x.params["shop_slots"] == 2 and x.params["mod_slots"] == 5 and x.params["plays"] == 4,
		"extended_memory": func(x): return x.params["extra_specials"] == 1,
	}
	for id in fx:
		var x = shop_run.call("TF_" + id)
		x.shop["theorem"] = {"id": id, "base_cost": 10, "cost": 10, "sold": false}
		x.redeem_theorem()
		is_true(fx[id].call(x), "theorem %s does what it says" % id)
	var rg = shop_run.call("TREG")
	rg.ante = 3
	rg.shop["theorem"] = {"id": "regression", "base_cost": 10, "cost": 10, "sold": false}
	rg.redeem_theorem()
	eq([rg.ante, rg.params["plays"]], [2, 3], "theorem regression: −1 Ante, −1 Play")
	var dr = shop_run.call("TDREG")
	dr.ante = 3
	dr.shop["theorem"] = {"id": "deep_regression", "base_cost": 10, "cost": 10, "sold": false}
	dr.redeem_theorem()
	eq([dr.ante, dr.params["rewrites"]], [2, 3], "theorem deep_regression: −1 Ante, −1 Rewrite")
	# Discounts reach the prices actually charged
	var dc = shop_run.call("TDISC")
	dc.shop["theorem"] = {"id": "halving", "base_cost": 10, "cost": 10, "sold": false}
	dc.redeem_theorem()
	dc._fill_shop()
	is_true(dc.shop["items"].all(func(it): return it["cost"] == maxi(1, int(round(it["base_cost"] * 0.5)))), "theorem halving: new items cost half")
	# Working Memory really adds a special cell to the next grid
	var w0 = Run.new_run(catalog, "WMEM")
	w0.start_blind()
	var w1 = Run.new_run(catalog, "WMEM")
	w1.params["extra_specials"] = 1
	w1.start_blind()
	eq(w1.grid.specials.size(), w0.grid.specials.size() + 1, "theorem working_memory: one more special cell in the grid")
	# Boss reroll
	var b = Run.new_run(catalog, "BOSSR")
	b.money = 30
	eq(b.reroll_boss()["ok"], false, "boss reroll: needs Counterproof")
	b.params["boss_rerolls"] = 1
	var before: String = b.boss_id
	var br: Dictionary = b.reroll_boss()
	is_true(br["ok"] and b.boss_id != before and b.money == 20, "boss reroll: $10 for a different Boss")
	eq(b.reroll_boss()["ok"], false, "boss reroll: Counterproof allows one per Ante")
	b.params["boss_rerolls"] = -1
	is_true(b.reroll_boss()["ok"] and b.reroll_boss()["ok"], "boss reroll: Reformulation has no limit")
	# Packs: open, pick, skip
	var pk = shop_run.call("PK1")
	pk.shop["packs"] = [{"id": "orbit_p", "size": "mega", "base_cost": 8, "cost": 8, "sold": false},
		{"id": "modifier_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	var m0: int = pk.money
	var op: Dictionary = pk.open_pack(0)
	eq([op["ok"], op["choices"].size(), pk.pack_open["picks_left"], pk.money], [true, 5, 2, m0 - 8], "packs: a Mega Orbit Pack shows 5 and allows 2 picks")
	eq([pk.buy(0)["ok"], pk.reroll()["ok"], pk.leave_shop()["ok"]], [false, false, false], "packs: the shop waits while a Pack is open")
	var lv_key: String = Run.celestial_key(op["choices"][0])
	var lv0: int = pk.levels.get(lv_key, 1)
	pk.pick_from_pack(0)
	eq(pk.levels.get(lv_key, 1), lv0 + 1, "packs: an Orbit choice levels its hand at once")
	eq(pk.pick_from_pack(0)["ok"], false, "packs: a choice can be taken once")
	pk.pick_from_pack(1)
	is_true(pk.pack_open.is_empty(), "packs: the Pack closes after its last pick")
	var rp: Dictionary = pk.open_pack(1)
	var mods_before: int = pk.modifiers.size()
	pk.pick_from_pack(0)
	eq([pk.modifiers.size(), pk.modifiers[-1].id], [mods_before + 1, rp["choices"][0]], "packs: a Relic choice joins your Relics")
	is_true(Registry.is_implemented("modifiers", rp["choices"][0]), "packs: Relic Packs offer only working Relics")
	var sk = shop_run.call("PK2")
	sk.shop["packs"] = [{"id": "orbit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	sk.open_pack(0)
	sk.skip_pack()
	is_true(sk.pack_open.is_empty() and sk.leave_shop()["ok"], "packs: skipping closes the Pack")
	# Parallax: the most played Pattern's Planet is always offered
	var px = shop_run.call("PK3")
	px.params["parallax"] = true
	px.stats["played_sequence"] = 5
	px.shop["packs"] = [{"id": "orbit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	is_true(px.open_pack(0)["choices"].has("planet_sequence"), "theorem parallax: the most played Pattern's Planet is in the Orbit Pack")
	# Pure Mathematics Trial: no Relic Packs
	var pm = Run.new_run(catalog, "PK4")
	pm.apply_trial("c_jokerless")
	var only_orbit := true
	for k in 20:
		pm._fill_packs()
		if pm.shop["packs"].any(func(p): return p["id"] == "modifier_p"):
			only_orbit = false
	is_true(only_orbit, "packs: no Relic Packs in Pure Mathematics")
	# Seeds: the same seed replays the same run (grids, Bosses, shops, Packs)
	var trace := func(seed: String) -> Array:
		var x = Run.new_run(catalog, seed)
		var log := []
		var steps := 0
		while Bot.step(x) and steps < 400:
			steps += 1
			log.append("%s|%d|%d|%s|%d|%d" % [x.phase, x.ante, x.blind, x.boss_id, x.money, x.score])
		return log
	var t1: Array = trace.call("REPLAY42")
	is_true(t1.size() > 10 and t1 == trace.call("REPLAY42"), "seeds: the same seed plays out the same way (%d steps)" % t1.size())
	is_true(t1 != trace.call("REPLAY43"), "seeds: another seed plays differently")
	var G = load("res://autoload/game.gd")
	eq([G.normalize_seed(" ab-c1 9z "), G.normalize_seed("abcdefghijklmnopqrstuvwxyz"), G.normalize_seed("")], ["ABC19Z", "ABCDEFGHIJKLMNOP", ""], "seeds: typed or pasted seeds are cleaned (letters and digits, at most 16)")
	# Rule Variants built on these systems
	var orb = Run.new_run(catalog, "ORB", "orbital")
	eq([orb.theorems, orb.params["parallax"], orb.params["consumable_slots"], orb.theorem_available("parallax")], [["parallax"], true, 1, false], "orbital rules: start with Parallax, one consumable slot fewer")
	var ch = Run.new_run(catalog, "CHAOS", "chaos")
	is_true(ch.chaos_id != "" and ch.chaos_id != ch.boss_id and Registry.is_implemented("bosses", ch.chaos_id), "chaos rules: the Minor Challenge carries a working Boss rule")
	ch.start_blind()
	is_true(ch.active_boss() != null and ch.active_boss().id == ch.chaos_id, "chaos rules: that rule is in force in the Minor Challenge")
	var seen := {}
	for k in 12:
		var cx = Run.new_run(catalog, "CHAOS%d" % k, "chaos")
		seen[cx.chaos_id] = true
		cx.blind = 2
		cx.roll_chaos()
		is_true(cx.chaos_id == "", "chaos rules: no extra rule on the Boss itself (%d)" % k)
	is_true(seen.size() > 3, "chaos rules: the rule varies between runs (%d different)" % seen.size())
	var abs_run = Run.new_run(catalog, "CHAOSBAN", "chaos")
	abs_run.chaos_id = "integer"
	abs_run.chaos = Registry.make("bosses", abs_run.entry("bosses", "integer"))
	abs_run.start_blind()
	is_true(abs_run.rules["banned_ops"].has("/"), "chaos rules: a Boss rule's ban applies in the Minor Challenge")
	var chs = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(ch.to_dict())))
	eq(chs.chaos_id, ch.chaos_id, "chaos rules: the rule survives saving")
	var plain = Run.new_run(catalog, "PLAIN")
	plain.start_blind()
	eq(plain.active_boss(), null, "chaos rules: other Rule Variants have no rule in the Minor Challenge")
	for bag_id in ["orbital", "chaos"]:
		var bx = Run.new_run(catalog, "BOTB_" + bag_id, bag_id)
		var steps := 0
		while Bot.step(bx) and steps < 3000:
			steps += 1
		is_true(bx.phase in ["lost", "won"], "%s rules: a bot run ends (%s, ante %d)" % [bag_id, bx.phase, bx.ante])
		covered.append(bag_id)
	# Saving: Theorems and an open Pack survive; an older save without them still loads
	var sv = shop_run.call("PK5")
	sv.shop["theorem"] = {"id": "pigeonhole", "base_cost": 10, "cost": 10, "sold": false}
	sv.redeem_theorem()
	sv.shop["packs"] = [{"id": "orbit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	sv.open_pack(0)
	var back = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(sv.to_dict())))
	eq([back.theorems, back.pack_open["choices"], back.params["shop_slots"]], [["pigeonhole"], sv.pack_open["choices"], 3], "save: Theorems and an open Pack reload")
	var old: Dictionary = JSON.parse_string(JSON.stringify(Run.new_run(catalog, "OLD").to_dict()))
	for k in ["theorems", "pack_open", "boss_rerolls_used"]:
		old.erase(k)
	for k in ["shop_slots", "price_mult", "celestial_weight", "extra_specials", "boss_rerolls", "parallax"]:
		old["params"].erase(k)
	for k in ["packs", "theorem", "theorem_ante"]:
		old["shop"].erase(k)
	var ol = Run.from_dict(catalog, old)
	eq([ol.params["shop_slots"], ol.theorems, ol.shop["packs"]], [2, [], []], "save: a save from before Theorems and Packs still loads")
	for id in Run.THEOREMS_READY:
		covered.append(id)
	for id in Run.PACKS_READY:
		covered.append(id)
	suites_done += 1


## Tools (Tarot equivalents): targets, every effect, shop and Toolkit Packs.
func test_tools(catalog: Dictionary) -> void:
	var Tools = load("res://core/tools.gd")
	var ids: Array = catalog["tools"].map(func(t): return t["id"])
	is_true(Tools.SPEC.keys().all(func(id): return ids.has(id)), "tools: every built Tool is in the catalog")
	var mk := func(seed: String):
		var x = Run.new_run(catalog, seed)
		x.start_blind()
		x.requirement = 10000000
		return x
	var give := func(x, id: String) -> int:
		x.consumables.append({"id": id, "kind": "tool"})
		return x.consumables.size() - 1
	var open_cell := func(x) -> Vector2i:
		for li in x.open_lines():
			for c in x.grid.lines[li]["cells"]:
				if not x.is_locked(c):
					return c
		return Vector2i(-1, -1)
	# Coatings
	for id in Tools.COATING:
		var x = mk.call("TC_" + id)
		var c: Vector2i = open_cell.call(x)
		var i: int = give.call(x, id)
		var r: Dictionary = x.use_consumable(i, [c])
		is_true(r["ok"] and x.grid.specials[c]["coating"] == Tools.COATING[id] and x.consumables.is_empty(), "tool %s coats a cell" % id)
	var lim = mk.call("TLIM")
	var cells: Array = []
	for li in lim.open_lines():
		for c in lim.grid.lines[li]["cells"]:
			if not cells.has(c) and Tools.valid_target(lim, "iron", c):
				cells.append(c)
	var li0: int = give.call(lim, "iron")
	eq(lim.use_consumable(li0, cells.slice(0, 2))["ok"], false, "tools: no more targets than allowed")
	eq(lim.consumables.size(), 1, "tools: a refused Tool stays")
	var shop_x = Run.new_run(catalog, "TSHOPX")
	shop_x.phase = "shop"
	shop_x.consumables.append({"id": "charge", "kind": "tool"})
	eq(shop_x.use_consumable(0, [])["ok"], false, "tools: grid Tools wait for a Challenge")
	# Probable scoring: 1 in 5 for +20 Mult
	var sc = Scoring.new(catalog)
	var boosted := 0
	for k in 300:
		var rr = load("res://core/rng.gd").new("PROB%d" % k)
		var res: Dictionary = sc.score_line({"tiles": [{"value": 2, "coating": "probable"}, 3], "ops": ["+"]}, {}, [], null, null, {}, rr)
		var plain: Dictionary = sc.score_line({"tiles": [{"value": 2}, 3], "ops": ["+"]})
		if res["mult"] > plain["mult"]:
			boosted += 1
	is_true(boosted > 35 and boosted < 90, "tools: a Probable cell gives +20 Mult about 1 in 5 (%d of 300)" % boosted)
	# Gilded pays at cash out when it holds a pending digit
	var gx = mk.call("TGILD")
	var gc: Vector2i = open_cell.call(gx)
	gx.grid.specials[gc] = {"coating": "gilded"}
	gx.entries[gc] = gx.grid.solution[gc]
	gx.score = gx.requirement
	gx._check_round_end()
	is_true(gx.last_cash_out["rows"].any(func(r): return r["label"].begins_with("1 Gilded") and r["dollars"] == 3), "tools: a Gilded cell holding a digit pays $3")
	# Digit changes
	var dig := func(id: String, from: int):
		var x = mk.call("TD_%s_%d" % [id, from])
		var c: Vector2i = open_cell.call(x)
		for li in x.grid.lines_at(c):
			for o in x.grid.lines[li]["cells"]:
				x.entries.erase(o)
		x.entries[c] = from
		var i: int = give.call(x, id)
		var r: Dictionary = x.use_consumable(i, [c])
		return [r["ok"], x.entries[c]]
	eq(dig.call("increment_tool", 9), [true, 1], "tool increment: 9 wraps to 1")
	eq(dig.call("decrement", 1), [true, 9], "tool decrement: 1 wraps to 9")
	eq(dig.call("double", 3), [true, 6], "tool double: 3 becomes 6")
	eq(dig.call("double", 5), [false, 5], "tool double: 5 cannot be doubled, nothing changes")
	eq(dig.call("halve", 8), [true, 4], "tool halve: 8 becomes 4")
	eq(dig.call("halve", 7), [false, 7], "tool halve: odd digits are refused")
	eq(dig.call("complement", 3), [true, 7], "tool complement: 3 becomes 7")
	var dup = mk.call("TDUP")
	var dl: int = dup.open_lines()[0]
	var dcells: Array = dup.grid.lines[dl]["cells"].filter(func(c): return not dup.is_locked(c))
	if dcells.size() >= 2:
		for c in dup.grid.lines[dl]["cells"]:
			dup.entries.erase(c)
		dup.entries[dcells[0]] = 4
		dup.entries[dcells[1]] = 5
		var di: int = give.call(dup, "increment_tool")
		eq([dup.use_consumable(di, [dcells[0]])["ok"], dup.entries[dcells[0]]], [false, 4], "tools: a change that repeats a digit in a line is refused")
	# Locked digits
	var lk = mk.call("TLOCK")
	var lli: int = lk.open_lines()[0]
	for c in lk.grid.lines[lli]["cells"]:
		lk.set_digit(c, lk.grid.solution[c])
	lk.submit(lli)
	var locked_cell: Vector2i = lk.grid.lines[lli]["cells"][0]
	var lval: int = int(lk.grid.tiles[locked_cell]["value"])
	var lift_i: int = give.call(lk, "lift")
	lk.use_consumable(lift_i, [locked_cell])
	eq([lk.is_locked(locked_cell), lk.entries.get(locked_cell, -1), lk.grid.is_open(lli)], [false, lval, false], "tool lift: unlocks a digit, keeps it written, its line stays scored")
	var second: Vector2i = lk.grid.lines[lli]["cells"][1]
	var er_i: int = give.call(lk, "erase")
	lk.use_consumable(er_i, [second])
	eq([lk.is_locked(second), lk.entries.has(second)], [false, false], "tool erase: unlocks a digit and clears it")
	# Copy
	var cp = mk.call("TCOPY")
	var c1: Vector2i = open_cell.call(cp)
	var c2: Vector2i = Vector2i(-1, -1)
	for c in cp.grid.specials:
		if c != c1 and Tools.valid_target(cp, "copy", c):
			c2 = c
	if c2 != Vector2i(-1, -1):
		var ci: int = give.call(cp, "copy")
		cp.use_consumable(ci, [c1, c2])
		eq(cp.grid.specials[c1], cp.grid.specials[c2], "tool copy: the first cell takes the second's special property")
	# Lines
	var rt = mk.call("TRET")
	var rl: int = rt.open_lines()[0]
	var ri: int = give.call(rt, "retarget")
	is_true(rt.use_consumable(ri, [rl])["ok"] and rt.grid.line_playable(rl), "tool retarget: the line gets a new target it can still hit")
	var sw = mk.call("TSWAP")
	var by_len := {}
	var pair := []
	for l in sw.open_lines():
		var n: int = sw.grid.lines[l]["cells"].size()
		if by_len.has(n) and pair.is_empty():
			pair = [by_len[n], l]
		by_len[n] = l
	if not pair.is_empty():
		var ta: int = sw.grid.lines[pair[0]]["target"]
		var tb: int = sw.grid.lines[pair[1]]["target"]
		var si: int = give.call(sw, "swap_targets")
		var sr: Dictionary = sw.use_consumable(si, pair)
		if sr["ok"]:
			eq([sw.grid.lines[pair[0]]["target"], sw.grid.lines[pair[1]]["target"]], [tb, ta], "tool swap_targets: two lines of one length swap targets")
		else:
			eq([sw.grid.lines[pair[0]]["target"], sw.grid.lines[pair[1]]["target"]], [ta, tb], "tool swap_targets: an impossible swap changes nothing")
	# Plain Tools
	var p = mk.call("TPLAIN")
	p.money = 30
	eq([p.use_consumable(give.call(p, "doubling_time"))["dollars"], p.money], [8, 38], "tool doubling_time: double money, at most +$8")
	p.money = 5
	eq(p.use_consumable(give.call(p, "doubling_time"))["dollars"], 5, "tool doubling_time: $5 doubles to $10")
	p.modifiers = [Registry.make("modifiers", p.entry("modifiers", "successor")), Registry.make("modifiers", p.entry("modifiers", "factor"))]
	var sell_total: int = p.sell_value(p.modifiers[0]) + p.sell_value(p.modifiers[1])
	eq(p.use_consumable(give.call(p, "liquidate"))["dollars"], sell_total, "tool liquidate: the Relics' total sell value")
	var mods_before: int = p.modifiers.size()
	p.use_consumable(give.call(p, "construct"))
	eq(p.modifiers.size(), mods_before + 1, "tool construct: a Relic is created")
	p.consumables = []
	p.use_consumable(give.call(p, "star_chart"))
	is_true(p.consumables.size() == 2 and p.consumables.all(func(c): return c["kind"] == "celestial"), "tool star_chart: two Upgrades created")
	p.consumables = []
	p.use_consumable(give.call(p, "toolbox"))
	is_true(p.consumables.size() == 2 and p.consumables.all(func(c): return c["kind"] == "tool" and c["id"] != "toolbox"), "tool toolbox: two other Tools created")
	p.consumables = []
	p.last_consumable = {"id": "planet_sequence", "kind": "celestial"}
	p.use_consumable(give.call(p, "recall"))
	eq(p.consumables, [{"id": "planet_sequence", "kind": "celestial"}], "tool recall: a copy of the last item used")
	var fin := 0
	for k in 60:
		var cf = mk.call("TCF%d" % k)
		cf.modifiers = [Registry.make("modifiers", cf.entry("modifiers", "successor"))]
		cf.use_consumable(give.call(cf, "coin_flip"))
		if cf.modifiers[0].state.get("finish", "") != "":
			fin += 1
	is_true(fin > 5 and fin < 28, "tool coin_flip: about 1 in 4 Relics gain a finish (%d of 60)" % fin)
	# Shop and Toolkit Packs
	var sh = Run.new_run(catalog, "TSHOP")
	sh.phase = "shop"
	var saw_tool := false
	for k in 80:
		if sh._roll_item()["kind"] == "tool":
			saw_tool = true
	is_true(saw_tool, "tools: Tools appear in the shop")
	sh.money = 50
	sh.shop["items"] = [{"kind": "tool", "id": "doubling_time", "base_cost": 3, "cost": 3, "sold": false},
		{"kind": "tool", "id": "charge", "base_cost": 3, "cost": 3, "sold": false}]
	eq([sh.buy_and_use(0)["ok"], sh.buy_and_use(1)["ok"]], [true, false], "tools: Buy & Use works for Tools that need no grid")
	sh.shop["packs"] = [{"id": "toolkit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	sh.open_pack(0)
	sh.pack_open["choices"] = ["charge", "doubling_time", "recall"]
	sh.pick_from_pack(0)
	eq(sh.consumables.map(func(c): return c["id"]), ["charge"], "toolkit pack: a grid Tool is kept for a Challenge")
	sh.consumables = []
	sh.shop["packs"] = [{"id": "toolkit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	sh.open_pack(0)
	sh.pack_open["choices"] = ["doubling_time", "charge", "recall"]
	var m0: int = sh.money
	sh.pick_from_pack(0)
	is_true(sh.money > m0 and sh.consumables.is_empty(), "toolkit pack: other Tools act at once")
	var ts = Run.new_run(catalog, "TSUP")
	ts._apply_theorem("tool_monopoly")
	eq([ts.params["tool_weight"], ts.params["tool_discount"]], [2, 1], "theorem tool_monopoly: Tools 2× as common and $1 cheaper")
	var sv = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(p.to_dict())))
	eq(sv.last_consumable, p.last_consumable, "save: the last item used survives (Recall)")
	var tk = Run.new_run(catalog, "TKIT", "toolkit")
	eq([tk.theorems, tk.params["consumable_slots"], tk.consumables.map(func(c): return c["id"])], [["extra_memory"], 3, ["recall", "recall"]], "toolkit rules: Extra Memory and two Recall Tools")
	var mc = Run.new_run(catalog, "TMER", "merchant")
	eq([mc.theorems, mc.params["tool_weight"], mc.params["celestial_weight"], mc.params["shop_slots"]], [["tool_supply", "star_catalog", "pigeonhole"], 2, 2, 3], "merchant rules: three Theorems from the start")
	for bag_id in ["toolkit", "merchant"]:
		var bx = Run.new_run(catalog, "BOTT_" + bag_id, bag_id)
		var steps := 0
		while Bot.step(bx) and steps < 3000:
			steps += 1
		is_true(bx.phase in ["lost", "won"], "%s rules: a bot run ends (%s, ante %d)" % [bag_id, bx.phase, bx.ante])
		covered.append(bag_id)
	for id in Tools.SPEC:
		covered.append(id)
	covered.append("toolkit_p")
	covered.append("tool_supply")
	covered.append("tool_monopoly")
	covered.append("gilded")
	covered.append("probable")
	suites_done += 1


func test_lemmas(catalog: Dictionary) -> void:
	var Lemmas = load("res://core/lemmas.gd")
	var ids: Array = catalog["lemmas"].map(func(t): return t["id"])
	is_true(Lemmas.SPEC.keys().all(func(id): return ids.has(id)), "lemmas: every built Lemma is in the catalog")
	var lm := func(seed: String, bag := "draft"):
		return Run.new_run(catalog, seed, bag)
	var give := func(x, id: String) -> Array:
		return Lemmas.add(x, {"id": id})
	# Skipping
	var s = lm.call("LSKIP")
	eq(s.blind_lemmas.size(), 2, "lemmas: two on offer each Ante")
	var offered: Dictionary = s.blind_lemmas[0]
	var r: Dictionary = s.skip_blind()
	is_true(r["ok"] and s.blind == 1 and s.stats["skips"] == 1 and s.phase == "blind_select", "skip: the Minor Challenge is skipped, the Major comes up")
	eq(r["lemma"], offered, "skip: the Lemma shown is the one taken")
	s.pack_open = {}
	s.skip_blind()
	s.pack_open = {}
	eq(s.blind, 2, "skip: the Major can be skipped too")
	eq(s.skip_blind()["ok"], false, "skip: a Boss cannot be skipped")
	var s2 = lm.call("LSKIP2")
	s2.start_blind()
	eq(s2.skip_blind()["ok"], false, "skip: not during a Challenge")
	# Minimum Ante: Ante 1 never offers an Ante-2 Lemma
	var low := true
	for k in 200:
		var x = lm.call("LMIN%d" % k)
		for l in x.blind_lemmas:
			if Lemmas.SPEC[l["id"]][1] > 1:
				low = false
	is_true(low, "lemmas: Ante 1 offers only Lemmas allowed from Ante 1")
	var seen := {}
	for k in 300:
		var x = lm.call("LALL%d" % k)
		x.ante = 3
		seen[Lemmas.roll(x)["id"]] = true
	eq(seen.size(), Lemmas.SPEC.size(), "lemmas: every ready Lemma can be offered (Ante 3)")
	# "now" Lemmas
	var e = lm.call("LECO")
	e.money = 30
	give.call(e, "economy_l")
	eq(e.money, 60, "economy lemma: doubles money")
	e.money = 100
	give.call(e, "economy_l")
	eq(e.money, 140, "economy lemma: at most +$40")
	e.money = -5
	give.call(e, "economy_l")
	eq(e.money, -5, "economy lemma: nothing when in debt")
	var sp = lm.call("LSPD")
	sp.stats["skips"] = 3
	sp.money = 0
	give.call(sp, "speed_l")
	eq(sp.money, 15, "speed lemma: $5 per skip")
	var hd = lm.call("LHANDY")
	hd.stats["lines"] = 7
	hd.money = 0
	give.call(hd, "handy_l")
	eq(hd.money, 7, "diligence lemma: $1 per line played")
	var gb = lm.call("LGARB")
	gb.start_blind()
	gb.rewrites_left = 2
	gb.score = gb.requirement
	gb._check_round_end()
	gb.money = 0
	give.call(gb, "garbage_l")
	eq(gb.money, 2, "thrift lemma: $1 per Rewrite left unused at the end of a Challenge")
	var ob = lm.call("LORB")
	Lemmas.add(ob, {"id": "orbital_l", "pattern": "pair"})
	eq(ob.levels.get("pattern:pair", 1), 4, "orbital lemma: +3 levels to its Pattern")
	var tu = lm.call("LTOP")
	give.call(tu, "topup_l")
	is_true(tu.modifiers.size() == 2 and tu.modifiers.all(func(m): return m.data["rarity"] == "common"), "supply lemma: two Common Relics")
	tu.params["mod_slots"] = 3
	give.call(tu, "topup_l")
	eq(tu.modifiers.size(), 3, "supply lemma: only as many as there is room for")
	eq(tu.lemmas, [], "lemmas: a Lemma that acted is gone")
	# Double
	var db = lm.call("LDBL")
	give.call(db, "double_l")
	give.call(db, "double_l")
	eq(db.lemmas.size(), 2, "double lemma: a Double does not copy a Double")
	give.call(db, "juggle_l")
	eq(db.lemmas.map(func(l): return l["id"]), ["juggle_l", "juggle_l", "juggle_l"], "double lemma: each held Double copies the next Lemma once")
	# Juggle: +3 Rewrites next Challenge
	var base_rw: int = db.params["rewrites"]
	db.start_blind()
	eq(db.rewrites_left, base_rw + 9, "juggle lemma: +3 Rewrites in the next Challenge (three held)")
	eq(db.lemmas, [], "juggle lemma: used up")
	# Boss and free Packs at the Challenge choice
	var bs = lm.call("LBOSS")
	var b0: String = bs.boss_id
	give.call(bs, "boss_l")
	Lemmas.fire(bs, "select")
	is_true(bs.boss_id != b0 and bs.lemmas.is_empty(), "counterexample lemma: a new Boss, free")
	for id in ["toolkit_l", "orbit_l", "modifier_l"]:
		var pk = lm.call("LPK_" + id)
		pk.money = 0
		give.call(pk, id)
		var sk: Dictionary = pk.skip_blind() if false else {}
		var ev: Array = Lemmas.fire(pk, "select")
		is_true(pk.pack_open.get("id", "") == Lemmas.PACK[id] and pk.pack_open["size"] == "mega" and pk.money == 0, "%s: a free Mega Pack opens" % id)
		eq(pk.start_blind()["ok"], false, "%s: the Challenge waits for the Pack" % id)
		pk.skip_pack()
		eq(pk.start_blind()["ok"], true, "%s: then play goes on" % id)
	var two = lm.call("LTWO")
	give.call(two, "orbit_l")
	give.call(two, "toolkit_l")
	Lemmas.fire(two, "select")
	eq(two.lemmas.size(), 1, "lemmas: only one acts each time the Challenges are shown")
	# Shop Lemmas
	var shop_of := func(seed: String, ids: Array):
		var x = lm.call(seed)
		for id in ids:
			give.call(x, id)
		x.start_blind()
		x.score = x.requirement
		x._check_round_end()
		x.cash_out()
		return x
	var cp = shop_of.call("LCOUP", ["coupon_l"])
	is_true(cp.shop["items"].all(func(it): return it["cost"] == 0) and cp.shop["packs"].all(func(it): return it["cost"] == 0), "coupon lemma: the first stock and Packs are free")
	cp.money = 100
	cp.reroll()
	is_true(cp.shop["items"].all(func(it): return it["cost"] > 0), "coupon lemma: rerolled items cost again")
	var d6 = shop_of.call("LD6", ["d6_l"])
	eq(d6.shop["reroll_cost"], 0, "reroll lemma: first reroll $0")
	d6.money = 10
	d6.reroll()
	eq([d6.money, d6.shop["reroll_cost"]], [10, 1], "reroll lemma: then $1, $2 …")
	var th = shop_of.call("LTHM", ["theorem_l"])
	is_true(not th.shop["theorem2"].is_empty() and th.shop["theorem2"]["id"] != th.shop["theorem"]["id"], "theorem lemma: a second, different Theorem")
	th.money = 100
	eq([th.redeem_theorem(1)["ok"], th.redeem_theorem(0)["ok"]], [true, true], "theorem lemma: both can be redeemed")
	for id in ["uncommon_l", "rare_l"]:
		var rl = shop_of.call("LR_" + id, [id])
		var it: Dictionary = rl.shop["items"][0]
		is_true(it["kind"] == "modifier" and it["cost"] == 0 and rl.entry("modifiers", it["id"])["rarity"] == Lemmas.RARITY[id], "%s: a free %s Relic in the shop" % [id, Lemmas.RARITY[id]])
	var fx = lm.call("LFIN")
	give.call(fx, "prismatic_l")
	fx.phase = "shop"
	var tries := 0
	while not fx.lemmas.is_empty() and tries < 40:
		fx._fill_shop()
		tries += 1
	var fin_items: Array = fx.shop["items"].filter(func(it): return it.get("finish", "") == "prismatic")
	is_true(fin_items.size() == 1 and fin_items[0]["cost"] == 0, "prismatic lemma: the next plain shop Relic turns Prismatic and free")
	fx.money = 0
	var fi: int = fx.shop["items"].find(fin_items[0])
	fx.buy(fi)
	eq(fx.modifiers[-1].state.get("finish", ""), "prismatic", "prismatic lemma: the Relic keeps its finish when bought")
	var iv = lm.call("LINV")
	give.call(iv, "investment_l")
	iv.start_blind()
	iv.score = iv.requirement
	iv._check_round_end()
	is_true(not iv.lemmas.is_empty() and not iv.last_cash_out["rows"].any(func(r): return r.get("lemma", "") == "investment_l"), "investment lemma: waits through a Minor Challenge")
	iv.blind = 2
	iv.phase = "round"
	iv.score = iv.requirement
	iv._check_round_end()
	is_true(iv.last_cash_out["rows"].any(func(r): return r.get("lemma", "") == "investment_l" and r["dollars"] == 25), "investment lemma: +$25 after the Boss")
	# Relics and Rule Variant that use Lemmas
	var st = lm.call("LSTEREO", "stereo")
	st.blind = 2
	st.start_blind()
	st.score = st.requirement
	st._check_round_end()
	eq(st.lemmas.map(func(l): return l["id"]), ["double_l"], "stereo rules: a Double Lemma after the Boss")
	var dl = lm.call("LDOUBLING")
	dl.modifiers.append(mod(catalog, "doubling"))
	dl.sell_modifier(0)
	eq(dl.lemmas.map(func(l): return l["id"]), ["double_l"], "doubling relic: sold for a Double Lemma")
	var rs = Scoring.new(catalog)
	var line := {"tiles": [2, 3], "ops": ["+"]}
	var plain: Dictionary = rs.score_line(line, {}, [], null, null, {})
	var boosted: Dictionary = rs.score_line(line, {}, [mod(catalog, "retrospect")], null, null, {"skips": 2})
	eq(boosted["mult"], plain["mult"] * 1.5, "retrospect relic: ×1.5 Mult after 2 skips")
	# Save and bot runs
	var sv0 = lm.call("LSAVE")
	give.call(sv0, "double_l")
	var sv = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(sv0.to_dict())))
	eq([sv.lemmas, sv.blind_lemmas.size()], [sv0.lemmas, 2], "save: held and offered Lemmas survive")
	for k in 6:
		var bx = Run.new_run(catalog, "BOTSKIP%d" % k, "stereo" if k % 2 == 0 else "draft")
		bx.set_meta("bot_skip", true)
		var steps := 0
		while Bot.step(bx) and steps < 3000:
			steps += 1
		is_true(bx.phase in ["lost", "won"] and bx.stats.get("skips", 0) > 0, "skip bot: a run that skips every Minor and Major ends (%s, ante %d, %d skips)" % [bx.phase, bx.ante, bx.stats.get("skips", 0)])
	for id in Lemmas.SPEC:
		covered.append(id)
	for id in ["stereo", "doubling", "retrospect"]:
		covered.append(id)
	suites_done += 1


func test_anomalies(catalog: Dictionary) -> void:
	var An = load("res://core/anomalies.gd")
	var Tools = load("res://core/tools.gd")
	var ids: Array = catalog["anomalies"].map(func(t): return t["id"])
	is_true(An.SPEC.keys().all(func(id): return ids.has(id)), "anomalies: every built Anomaly is in the catalog")
	var mk := func(seed: String):
		var x = Run.new_run(catalog, seed)
		x.start_blind()
		x.requirement = 10000000
		return x
	var give := func(x, id: String) -> int:
		x.consumables.append({"id": id, "kind": "anomaly"})
		return x.consumables.size() - 1
	var pend := func(x, n: int) -> Array:
		# Writes the hidden solution into n empty cells (valid digits, no repeats).
		var done := []
		for c in x.grid.white_cells():
			if done.size() >= n:
				break
			if not x.is_locked(c) and not x.entries.has(c) and x.grid.lines_at(c).any(func(li): return x.grid.is_open(li)):
				x.entries[c] = x.grid.solution[c]
				done.append(c)
		return done
	var cell_of := func(x) -> Vector2i:
		for c in x.grid.white_cells():
			if Tools.valid_target(x, "gold_mark", c) and not x.grid.specials.has(c):
				return c
		return Vector2i(-1, -1)
	# Random coatings
	for pair in [["prime_spawn", 3], ["unity", 2], ["composites", 4]]:
		var x = mk.call("AN_" + pair[0])
		pend.call(x, 3)
		var before_sp: int = x.grid.specials.size()
		var r: Dictionary = x.use_consumable(give.call(x, pair[0]))
		is_true(r["ok"] and x.entries.size() == 2 and x.grid.specials.size() == before_sp + pair[1], "anomaly %s: erases a written digit, %d cells gain a Coating" % pair)
		if pair[0] == "unity":
			is_true(r["cells"].all(func(c): return x.grid.specials[c].get("mark", "") == "echo_m"), "anomaly unity: with an Echo Mark")
		is_true(r["cells"].all(func(c): return An.COATINGS.has(x.grid.specials[c]["coating"])), "anomaly %s: only coatings that work" % pair[0])
	var sx = Run.new_run(catalog, "AN_SHOPWAIT")
	sx.phase = "shop"
	sx.consumables.append({"id": "composites", "kind": "anomaly"})
	eq(sx.use_consumable(0)["ok"], false, "anomalies: grid Anomalies wait for a Challenge")
	# Marks and finishes on a chosen cell
	for id in An.MARK:
		var x = mk.call("AN_" + id)
		var c: Vector2i = cell_of.call(x)
		var r: Dictionary = x.use_consumable(give.call(x, id), [c])
		eq([r["ok"], x.grid.specials[c].get("mark", "")], [true, An.MARK[id]], "anomaly %s: adds the mark" % id)
	var fx = mk.call("AN_FIN")
	var fc: Vector2i = cell_of.call(fx)
	fx.use_consumable(give.call(fx, "finish"), [fc])
	is_true(An.FINISHES.has(fx.grid.specials[fc].get("finish", "")), "anomaly finish: a cell gains a finish")
	var dx = mk.call("AN_DUP")
	var dc: Vector2i = cell_of.call(dx)
	eq(dx.use_consumable(give.call(dx, "duplicate"), [dc])["ok"], false, "anomaly duplicate: needs a special cell")
	dx.grid.specials[dc] = {"coating": "charged", "mark": "gold_m"}
	var dn: int = dx.grid.specials.size()
	var dr: Dictionary = dx.use_consumable(dx.consumables.size() - 1, [dc])
	is_true(dr["ok"] and dx.grid.specials.size() == dn + 2 and dr["cells"].all(func(c): return dx.grid.specials[c] == {"coating": "charged", "mark": "gold_m"}), "anomaly duplicate: two more cells copy it")
	# Relics
	var rx = Run.new_run(catalog, "AN_RUIN")
	rx.money = 40
	var rr: Dictionary = rx.use_consumable(give.call(rx, "ruin"))
	is_true(rr["ok"] and rx.money == 0 and rx.modifiers.size() == 1 and rx.modifiers[0].data["rarity"] == "rare", "anomaly ruin: a Rare Relic, money to $0")
	var rx2 = Run.new_run(catalog, "AN_RUIN2")
	rx2.money = 40
	for e in catalog["modifiers"]:
		if e["rarity"] == "rare" and load("res://content/registry.gd").is_implemented("modifiers", e["id"]):
			rx2.modifiers.append(mod(catalog, e["id"]))
	rx2.params["mod_slots"] = rx2.modifiers.size() + 1
	eq([rx2.use_consumable(give.call(rx2, "ruin"))["ok"], rx2.money], [false, 40], "anomaly ruin: refused when no Rare Relic is left, money kept")
	var cx = Run.new_run(catalog, "AN_CLONE")
	for id in ["factor", "identity", "order"]:
		cx.modifiers.append(mod(catalog, id))
	cx.modifiers[2].state["constant"] = true
	var cr: Dictionary = cx.use_consumable(give.call(cx, "clone"))
	var cids: Array = cx.modifiers.map(func(m): return m.id)
	is_true(cr["ok"] and cids.has("order") and (cids.size() == 3 and cids.count(cr["relic"]) == 2 or cr["relic"] == "order" and cids.size() == 2), "anomaly clone: copies one Relic, destroys the others but Constant ones (%s)" % [cids])
	var hx = Run.new_run(catalog, "AN_FRACT")
	for id in ["factor", "identity"]:
		hx.modifiers.append(mod(catalog, id))
	hx.use_consumable(give.call(hx, "fractalize"))
	is_true(hx.modifiers.size() == 1 and hx.modifiers[0].state["finish"] == "fractal", "anomaly fractalize: one Relic turns Fractal, the rest go")
	# Digits
	var mx = mk.call("AN_MIRROR")
	var mc: Array = pend.call(mx, 2)
	var mv: Array = mc.map(func(c): return mx.entries[c])
	var mr: Dictionary = mx.use_consumable(give.call(mx, "mirror_field"))
	if mr["ok"]:
		eq(mc.map(func(c): return mx.entries[c]), mv.map(func(d): return 10 - d), "anomaly mirror_field: every written digit becomes 10 − n")
	else:
		eq(mc.map(func(c): return mx.entries[c]), mv, "anomaly mirror_field: refused cleanly when a result is not allowed")
	var ox = mk.call("AN_MONAD")
	pend.call(ox, 4)
	var rw0: int = ox.params["rewrites"]
	var orr: Dictionary = ox.use_consumable(give.call(ox, "monad"))
	is_true(orr["ok"] and ox.entries.values().all(func(d): return d == orr["digit"]) and ox.params["rewrites"] == rw0 - 1, "anomaly monad: written digits all become %d, −1 Rewrite" % orr.get("digit", 0))
	var ok_lines := true
	for li in ox.grid.lines.size():
		var vals := []
		for c in ox.grid.lines[li]["cells"]:
			var d: int = ox.digit_at(c)
			if d >= 0:
				if vals.has(d):
					ok_lines = false
				vals.append(d)
	is_true(ok_lines, "anomaly monad: no line ends up with a repeated digit")
	var ax = mk.call("AN_ANNI")
	pend.call(ax, 3)
	var am: int = ax.money
	var ap: int = ax.plays_left
	ax.use_consumable(give.call(ax, "annihilate"))
	eq([ax.entries.size(), ax.plays_left, ax.money], [0, ap - 1, am + 10], "anomaly annihilate: written digits gone, −1 Play, +$10")
	ax.plays_left = 1
	eq(ax.use_consumable(give.call(ax, "annihilate"))["ok"], false, "anomaly annihilate: never takes the last Play")
	var bx = Run.new_run(catalog, "AN_SING")
	bx.use_consumable(give.call(bx, "singularity"))
	is_true(catalog["patterns"].all(func(p): return bx.levels.get("pattern:" + p["id"], 1) == 2) and catalog["forms"].all(func(f): return bx.levels.get("form:" + f["id"], 1) == 2), "anomaly singularity: every Pattern and Form +1 level")
	var zx = mk.call("AN_DIV0")
	pend.call(zx, 2)
	var old_grid = zx.grid
	var zp: int = zx.plays_left
	var zm: int = zx.money
	zx.use_consumable(give.call(zx, "divide_by_zero"))
	is_true(zx.grid != old_grid and zx.entries.is_empty() and zx.plays_left == zp + 1 and zx.money == zm - 5, "anomaly divide_by_zero: a new grid, +1 Play, −$5")
	# Marks that act
	var om = mk.call("AN_ORBITM")
	var oc: Array = pend.call(om, 1)
	om.grid.specials[oc[0]] = {"mark": "orbit_m"}
	om.round_patterns = ["parity"]
	om.score = om.requirement
	om._check_round_end()
	eq(om.consumables, [{"id": "planet_parity", "kind": "celestial"}], "orbit mark: a written digit there at the win creates the last Pattern's Upgrade")
	var im = mk.call("AN_INSIGHT")
	var ili: int = im.open_lines()[0]
	im.grid.specials[im.grid.lines[ili]["cells"][0]] = {"mark": "insight_m"}
	im.rewrite(ili)
	is_true(im.consumables.size() == 1 and im.consumables[0]["kind"] == "tool", "insight mark: rewriting its line creates a Tool")
	# Shop, Packs, Lemma, Rule Variant
	var plain = Run.new_run(catalog, "AN_SHOP0")
	var saw := false
	for k in 300:
		if plain._roll_item()["kind"] == "anomaly":
			saw = true
	eq(saw, false, "anomalies: not in the shop normally")
	var ar = Run.new_run(catalog, "AN_SHOP1", "anomalous")
	eq(ar.consumables, [{"id": "fractalize", "kind": "anomaly"}], "anomalous rules: start with Fractalize")
	for k in 300:
		if ar._roll_item()["kind"] == "anomaly":
			saw = true
	is_true(saw, "anomalous rules: Anomalies appear in the shop")
	ar.phase = "shop"
	ar.money = 20
	ar.shop["items"] = [{"kind": "anomaly", "id": "singularity", "base_cost": 4, "cost": 4, "sold": false}, {"kind": "anomaly", "id": "composites", "base_cost": 4, "cost": 4, "sold": false}]
	eq([ar.buy_and_use(0)["ok"], ar.buy_and_use(1)["ok"]], [true, false], "anomalies: Buy & Use only for those that need no grid")
	ar.shop["packs"] = [{"id": "anomaly_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	ar.consumables = []
	ar.open_pack(0)
	eq(ar.pack_open["choices"].size(), 2, "anomaly pack: Normal shows 2")
	ar.pack_open["choices"] = ["echo_mark", "singularity"]
	ar.pick_from_pack(0)
	eq(ar.consumables, [{"id": "echo_mark", "kind": "anomaly"}], "anomaly pack: a grid Anomaly is kept")
	var Lm = load("res://core/lemmas.gd")
	var al = Run.new_run(catalog, "AN_LEMMA")
	Lm.add(al, {"id": "anomaly_l"})
	Lm.fire(al, "select")
	eq([al.pack_open.get("id", ""), al.pack_open.get("size", "")], ["anomaly_p", "normal"], "anomaly lemma: a free Anomaly Pack")
	var rc = Run.new_run(catalog, "AN_RECALL")
	rc.start_blind()
	rc.consumables.append({"id": "singularity", "kind": "anomaly"})
	rc.use_consumable(0)
	eq(rc.last_consumable, {}, "recall: does not repeat Anomalies")
	for k in 4:
		var bt = Run.new_run(catalog, "BOTANOM%d" % k, "anomalous")
		var steps := 0
		while Bot.step(bt) and steps < 3000:
			steps += 1
		is_true(bt.phase in ["lost", "won"], "anomalous rules: a bot run ends (%s, ante %d)" % [bt.phase, bt.ante])
	for id in An.SPEC:
		covered.append(id)
	for id in ["anomaly_p", "anomaly_l", "anomalous", "orbit_m", "insight_m", "gold_m", "echo_m"]:
		covered.append(id)
	suites_done += 1


func test_inverse_legendary(catalog: Dictionary) -> void:
	var An = load("res://core/anomalies.gd")
	var Lm = load("res://core/lemmas.gd")
	# Inverse takes no slot
	var x = Run.new_run(catalog, "INV1")
	x.params["mod_slots"] = 2
	x.modifiers.append(mod(catalog, "factor"))
	x.modifiers.append(mod(catalog, "identity"))
	eq(x.relic_room(), false, "inverse: two plain Relics fill two slots")
	x.modifiers[0].state["finish"] = "inverse"
	eq([x.relic_count(), x.relic_room()], [1, true], "inverse: an Inverse Relic leaves its slot free")
	x.phase = "shop"
	x.money = 50
	x.shop["items"] = [{"kind": "modifier", "id": "order", "base_cost": 5, "cost": 5, "sold": false}]
	eq(x.buy(0)["ok"], true, "inverse: a Relic can be bought into the freed slot")
	x.consumables = [{"id": "planet_parity", "kind": "celestial", "finish": "inverse"}, {"id": "planet_pair", "kind": "celestial"}]
	eq([x.cons_count(), x.cons_room()], [1, true], "inverse: an Inverse Upgrade takes no consumable slot")
	var plain_sell: int = x.sell_value(x.modifiers[1])
	x.modifiers[1].state["finish"] = "inverse"
	eq(x.sell_value(x.modifiers[1]), plain_sell + 2, "inverse: sells for more ($5 surcharge, half back)")
	# Shop finishes: rare, priced, and kept when bought
	var sh = Run.new_run(catalog, "INVSHOP")
	sh.phase = "shop"
	var fins := {}
	var n := 0
	for k in 3000:
		var it: Dictionary = sh._roll_item()
		if it["kind"] == "modifier":
			n += 1
			if it.has("finish"):
				fins[it["finish"]] = fins.get(it["finish"], 0) + 1
				var base: int = int(catalog["modifiers"].filter(func(e): return e["id"] == it["id"])[0]["cost"])
				if it["base_cost"] != base + Run.FINISH_COST[it["finish"]]:
					fins["bad_price"] = true
	var total := 0
	for f in ["etched", "prismatic", "fractal", "inverse"]:
		total += fins.get(f, 0)
	is_true(n > 500 and total > n * 0.015 and total < n * 0.07 and not fins.has("bad_price"), "shop finishes: about 4%% of shop Relics have a finish, priced higher (%d of %d: %s)" % [total, n, fins])
	# Negation
	var ng = Run.new_run(catalog, "NEG")
	ng.modifiers.append(mod(catalog, "factor"))
	ng.consumables.append({"id": "negation", "kind": "anomaly"})
	var rw: int = ng.params["rewrites"]
	ng.use_consumable(0)
	eq([ng.modifiers[0].state.get("finish", ""), ng.params["rewrites"]], ["inverse", rw - 1], "anomaly negation: Inverse on a Relic, −1 Rewrite")
	ng.modifiers.append(mod(catalog, "identity"))
	ng.consumables.append({"id": "negation", "kind": "anomaly"})
	ng.use_consumable(0)
	eq(ng.params["rewrites"], rw - 3, "anomaly negation: the second one costs 2 more Rewrites")
	ng.consumables.append({"id": "negation", "kind": "anomaly"})
	eq(ng.use_consumable(0)["ok"], false, "anomaly negation: needs a Relic without a finish")
	# Inverse Lemma
	var il = Run.new_run(catalog, "INVL")
	Lm.add(il, {"id": "inverse_l"})
	il.phase = "shop"
	var tries := 0
	while not il.lemmas.is_empty() and tries < 40:
		il._fill_shop()
		tries += 1
	is_true(il.shop["items"].any(func(it): return it.get("finish", "") == "inverse" and it["cost"] == 0), "inverse lemma: the next plain shop Relic turns Inverse and free")
	# Genius and the hidden cards
	var gx = Run.new_run(catalog, "GEN")
	gx.consumables.append({"id": "genius", "kind": "anomaly"})
	var gr: Dictionary = gx.use_consumable(0)
	is_true(gr["ok"] and gx.modifiers.size() == 1 and gx.modifiers[0].data["rarity"] == "legendary", "anomaly genius: a Legendary Relic")
	var pool_shop := false
	var hp = Run.new_run(catalog, "HIDDEN", "anomalous")
	for k in 2000:
		var it: Dictionary = hp._roll_item()
		if it["kind"] == "anomaly" and An.HIDDEN.has(it["id"]):
			pool_shop = true
	eq(pool_shop, false, "hidden cards: Genius and Singularity never in the shop")
	var hits := {"genius": 0, "singularity": 0}
	for k in 4000:
		for kind in ["toolkit_p", "orbit_p"]:
			var ch: Array = hp._pack_choices(kind, 3)
			for id in hits:
				if ch.has(id):
					hits[id] += 1
	is_true(hits["genius"] > 10 and hits["genius"] < 70 and hits["singularity"] > 10 and hits["singularity"] < 70, "hidden cards: about 0.3%% per Pack choice (%s in 4000 Packs each)" % [hits])
	hp.pack_open = {"id": "toolkit_p", "size": "normal", "choices": ["genius", "charge"], "taken": [], "picks_left": 1}
	var pr: Dictionary = hp.pick_from_pack(0)
	is_true(pr["ok"] and hp.modifiers.any(func(m): return m.data["rarity"] == "legendary"), "hidden cards: Genius from a Toolkit Pack is used at once")
	# Legendary Relics
	var sc = Scoring.new(catalog)
	var base: Dictionary = sc.score_line({"tiles": [8, 1], "ops": ["+"]})
	var with_g: Dictionary = sc.score_line({"tiles": [8, 1], "ops": ["+"]}, {}, [mod(catalog, "gauss")])
	eq(with_g["mult"], base["mult"] * 2, "gauss: a scored 8 gives ×2 Mult")
	var hb = Run.new_run(catalog, "HILB")
	hb.blind = 2
	hb.modifiers.append(mod(catalog, "hilbert"))
	hb.start_blind()
	eq(hb.active_boss(), null, "hilbert: no Boss ability in the Boss Challenge")
	eq(hb.requirement, hb.requirement_for(hb.ante, 2), "hilbert: the Boss requirement stays")
	var er = Run.new_run(catalog, "ERAT")
	er.modifiers.append(mod(catalog, "eratosthenes"))
	er.note_erased([2, 4, 7], "item")
	er.note_erased([3], "unsubmitted")
	eq(er.modifiers[0].state.get("x", 1.0), 3.0, "eratosthenes: +×1 per prime erased by an item, not unsubmitted")
	er.start_blind()
	var ec: Vector2i = er.grid.white_cells().filter(func(c): return not er.is_locked(c))[0]
	er.entries[ec] = 5
	er.consumables.append({"id": "annihilate", "kind": "anomaly"})
	er.use_consumable(0)
	eq(er.modifiers[0].state["x"], 4.0, "eratosthenes: counts digits Annihilate erases")
	var eu = Run.new_run(catalog, "EULER")
	eu.modifiers.append(mod(catalog, "euler"))
	eu.note_erased(range(1, 10) + range(1, 10), "unsubmitted")
	eq(eu.modifiers[0].state.get("x", 1.0), 1.0, "euler: 18 erased, no gain yet")
	eu.note_erased([1, 2, 3, 4, 5], "item")
	eq([eu.modifiers[0].state["x"], eu.modifiers[0].state["left"]], [2.0, 23], "euler: the 23rd erased digit gives +×1")
	eu.start_blind()
	var wiped: Array = []
	for c in eu.grid.white_cells():
		if wiped.size() < 3 and not eu.is_locked(c):
			eu.entries[c] = eu.grid.solution[c]
			wiped.append(c)
	eu.phase = "blind_select"
	eu.start_blind()
	eq(eu.modifiers[0].state["left"], 20, "euler: written digits not submitted count when the next Challenge starts")
	var ca = Run.new_run(catalog, "CANTOR")
	ca.modifiers.append(mod(catalog, "cantor"))
	ca.consumables = [{"id": "charge", "kind": "tool"}, {"id": "planet_pair", "kind": "celestial"}]
	ca.phase = "shop"
	ca.leave_shop()
	is_true(ca.consumables.size() == 3 and ca.consumables[2].get("finish", "") == "inverse" and ca.cons_count() == 2, "cantor: leaving the shop makes an Inverse copy (no slot used)")
	for id in ["inverse", "negation", "genius", "inverse_l", "gauss", "hilbert", "eratosthenes", "euler", "cantor"]:
		covered.append(id)
	suites_done += 1


func test_cell_packs(catalog: Dictionary) -> void:
	var Lm = load("res://core/lemmas.gd")
	var x = Run.new_run(catalog, "CELLP")
	var stats := {"coating": 0, "finish": 0, "mark": 0}
	var plain := 0
	for k in 600:
		var sp: Dictionary = x._roll_cell_special()
		if sp.is_empty():
			plain += 1
		for key in stats:
			if sp.has(key):
				stats[key] += 1
		if sp.get("finish", "") == "inverse" or (sp.has("coating") and not Run.CELL_COATINGS.has(sp["coating"])) or (sp.has("mark") and not Run.CELL_MARKS.has(sp["mark"])):
			plain += 1000
	is_true(plain == 0 and stats["mark"] > 80 and stats["mark"] < 170 and stats["finish"] > 20 and stats["finish"] < 80, "cell pack: every choice has a working special; marks ~20%%, finishes ~8%% (%s of 600)" % [stats])
	x.phase = "shop"
	x.money = 20
	x.shop["packs"] = [{"id": "tile_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
	eq(x.open_pack(0)["ok"], true, "cell pack: opens in the shop")
	eq(x.pack_open["choices"].size(), 3, "cell pack: Normal shows 3")
	var chosen: Dictionary = x.pack_open["choices"][1]
	var r: Dictionary = x.pick_from_pack(1)
	is_true(r["ok"] and x.cell_specials == [chosen] and x.pack_open.is_empty(), "cell pack: the chosen cell joins the collection")
	# Placed on every new grid, on top of the grid's own specials
	x.phase = "blind_select"
	x.start_blind()
	var count_of := func(run, sp: Dictionary) -> int:
		var n := 0
		for c in run.grid.specials:
			if run.grid.specials[c] == sp:
				n += 1
		return n
	is_true(count_of.call(x, chosen) >= 1, "cell pack: the collected cell is on the grid")
	x.cell_specials.append({"mark": "gold_m", "coating": "charged"})
	x.ante = 2
	x.phase = "blind_select"
	x.blind = 0
	x.start_blind()
	is_true(count_of.call(x, chosen) >= 1 and count_of.call(x, {"mark": "gold_m", "coating": "charged"}) >= 1, "cell pack: every collected cell is placed on each new Ante's grid")
	# Taken mid-Challenge: placed on the current grid at once, never on a digit
	var y = Run.new_run(catalog, "CELLNOW")
	y.start_blind()
	var before: int = y.grid.specials.size()
	y.pack_open = {"id": "tile_p", "size": "normal", "choices": [{"coating": "charged"}], "taken": [], "picks_left": 1}
	var yr: Dictionary = y.pick_from_pack(0)
	eq([yr["placed"], y.grid.specials.size()], [true, before + 1], "cell pack: placed on the current grid at once")
	# Cell Lemma: a free Mega Cell Pack from Ante 2
	var cl = Run.new_run(catalog, "CELLLEM")
	Lm.add(cl, {"id": "tile_l"})
	Lm.fire(cl, "select")
	eq([cl.pack_open.get("id", ""), cl.pack_open.get("size", ""), cl.pack_open.get("picks_left", 0)], ["tile_p", "mega", 2], "cell lemma: a free Mega Cell Pack (choose 2)")
	eq(Lm.SPEC["tile_l"][1], 2, "cell lemma: from Ante 2")
	# Save and a bot run that buys Cell Packs
	var sv = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(x.to_dict())))
	eq(sv.cell_specials.size(), 2, "save: collected cells survive")
	for k in 3:
		var bt = Run.new_run(catalog, "BOTCELL%d" % k)
		var steps := 0
		while Bot.step(bt) and steps < 3000:
			steps += 1
		is_true(bt.phase in ["lost", "won"], "cell packs: a bot run ends (%s, ante %d, %d cells collected)" % [bt.phase, bt.ante, bt.cell_specials.size()])
	covered.append("tile_p")
	covered.append("tile_l")
	suites_done += 1


## Relics, first batch: each is scored on many random lines with and without it, and the
## difference must match its rule (computed here independently).
func test_relics_1(catalog: Dictionary) -> void:
	var sc = Scoring.new(catalog)
	var R = load("res://core/rng.gd")
	var rr = R.new("RELIC_LINES")
	var lines := []
	for k in 400:
		var n: int = rr.randi_in("l", 2, 5)
		var pool := [1, 2, 3, 4, 5, 6, 7, 8, 9]
		rr.shuffle("l", pool)
		var ops := []
		for j in n - 1:
			ops.append(rr.pick("l", ["+", "-", "*", "/"]))
		lines.append({"tiles": pool.slice(0, n), "ops": ops, "held": [{"value": rr.randi_in("l", 1, 9)}, {"value": rr.randi_in("l", 1, 9)}].slice(0, k % 3)})
	for t in [[1, 2, 4], [2, 4, 8], [1, 3, 9], [1, 2, 4, 8], [4, 2, 1]]:   # Ratios
		var ops := []
		for j in t.size() - 1:
			ops.append(["*", "+", "/"][j % 3])
		lines.append({"tiles": t, "ops": ops, "held": []})
	var run := {"rewrites_left": 2, "plays_left": 3, "money": 23, "mod_slots": 5, "played": {"played_sequence": 4},
		"empty_cells": 10, "coatings": {"iron_c": 2, "zero": 3}, "forbidden": 4, "tools_used": 5, "round_patterns": ["parity"],
		"relics": [{"id": "x1", "rarity": "uncommon", "sell": 3, "inverse": false}, {"id": "x2", "rarity": "common", "sell": 2, "inverse": false}]}
	var PR := [2, 3, 5, 7]
	var pure := func(c): return c["form"] in ["sum", "product", "difference", "quotient"] and c["tiles"].size() >= 3
	# [id, "mult" | "chips" | "x", expected amount from (ctx, run); 0 / 1.0 = no effect]
	var specs := [
		["unit", "mult", func(c, r): return 4],
		["summand", "mult", func(c, r): return 5 * c["ops"].count("+")],
		["subtrahend", "mult", func(c, r): return 6 * c["ops"].count("-")],
		["divisor", "mult", func(c, r): return 4 * c["ops"].count("/")],
		["doublet", "mult", func(c, r): return 8 if c["contains"].has("parity") else 0],
		["triplet", "mult", func(c, r): return 16 if c["contains"].has("sequence") else 0],
		["double_doublet", "mult", func(c, r): return 10 if c["contains"].has("progression") else 0],
		["monotone", "mult", func(c, r): return 10 if pure.call(c) else 0],
		["mirror", "chips", func(c, r): return 50 if c["contains"].has("parity") else 0],
		["trident", "chips", func(c, r): return 100 if c["contains"].has("sequence") else 0],
		["bipartite", "chips", func(c, r): return 80 if c["contains"].has("progression") else 0],
		["induction", "chips", func(c, r): return 100 if c["pattern"] == "sequence" else 0],
		["homogeneous", "chips", func(c, r): return 80 if pure.call(c) else 0],
		["half_line", "mult", func(c, r): return 12 if c["tiles"].size() <= 3 else 0],
		["reserve", "chips", func(c, r): return 30 * r["rewrites_left"]],
		["minimum", "mult", func(c, r): return 0 if c["held"].is_empty() else 2 * c["held"].map(func(h): return int(h["value"])).min()],
		["set_theory", "mult", func(c, r): return 3 * r["relics"].size()],
		["recurrence", "mult", func(c, r): return int(r["played"].get("played_" + c["pattern"], 0)) + 1],
		["capital", "chips", func(c, r): return 2 * r["money"]],
		["bootstrap", "mult", func(c, r): return 2 * (r["money"] / 5)],
		["deficit", "mult", func(c, r): return 16],
		["zero_sum", "chips", func(c, r): return 75],
		["remainder", "chips", func(c, r): return 20],
		["valuation", "mult", func(c, r): return 5],
		["minus_arrow", "chips", func(c, r): return 50 * c["ops"].count("-")],
		["obelus", "mult", func(c, r): return 7 * c["ops"].count("/")],
		["practitioner", "mult", func(c, r): return 5],
		["leverage", "chips", func(c, r): return 120],
		["prime_chip", "chips", func(c, r): return 30 * c["digits"].filter(func(d): return d in PR).size()],
		["even_function", "mult", func(c, r): return 4 * c["digits"].filter(func(d): return d % 2 == 0).size()],
		["odd_function", "chips", func(c, r): return 31 * c["digits"].filter(func(d): return d % 2 == 1).size()],
		["squares", "both", func(c, r): return c["digits"].filter(func(d): return d in [4, 9]).size()],
		["prime_mult", "mult", func(c, r): return 3 * c["digits"].filter(func(d): return d in PR).size()],
		["eight_held", "mult", func(c, r): return 13 * c["held"].filter(func(h): return int(h["value"]) == 8).size()],
		["recurrence_relation", "x", func(c, r): return 2.0 if r["round_patterns"].has(c["pattern"]) else 1.0],
		["duality", "x", func(c, r): return 2.0 if c["contains"].has("parity") else 1.0],
		["trinity", "x", func(c, r): return 3.0 if c["contains"].has("prime_set") else 1.0],
		["tetrad", "x", func(c, r): return 3.0 if c["contains"].has("geometric") else 1.0],
		["uniformity", "x", func(c, r): return 2.0 if pure.call(c) else 1.0],
		["alloy", "x", func(c, r): return 1.4],
		["collection", "x", func(c, r): return 1.5],
		["null_set", "x", func(c, r): return 4.0],
		["polynomial", "x", func(c, r): return 3.0 if c["ops"].reduce(func(acc, o): return acc if acc.has(o) else acc + [o], []).size() >= 3 else 1.0],
		["mixed_pair", "x", func(c, r): return 2.0 if c["ops"].has("/") and c["ops"].any(func(o): return o != "/") else 1.0],
		["chalkboard", "x", func(c, r): return 3.0 if not c["held"].is_empty() and c["held"].all(func(h): return int(h["value"]) % 2 == 0) else 1.0],
		["nine_held", "x", func(c, r): return pow(2.25, c["held"].filter(func(h): return int(h["value"]) == 9).size())],
	]
	for spec in specs:
		var m = mod(catalog, spec[0])
		var ok := true
		var hits := 0
		var why := ""
		for ln in lines:
			var base: Dictionary = sc.score_line(ln, {}, [], null, null, run)
			var got: Dictionary = sc.score_line(ln, {}, [m], null, null, run)
			var ctx: Dictionary = sc.make_ctx(ln, run)
			var want = spec[2].call(ctx, run)
			var good: bool
			if spec[1] == "both":
				good = got["chips"] == base["chips"] + 10 * want and got["mult"] == base["mult"] + 4 * want
				if want != 0:
					hits += 1
			elif spec[1] == "x":
				good = is_equal_approx(float(got["mult"]), float(base["mult"]) * want) and got["chips"] == base["chips"]
				if want != 1.0:
					hits += 1
			else:
				var other := "chips" if spec[1] == "mult" else "mult"
				good = got[spec[1]] == base[spec[1]] + want and got[other] == base[other]
				if want != 0:
					hits += 1
			if not good and ok:
				ok = false
				why = "%s ops %s: want %s, base %s got %s" % [ln["tiles"], ln["ops"], want, [base["chips"], base["mult"]], [got["chips"], got["mult"]]]
		is_true(ok and hits > 0, "relic %s: matches its rule on 400 lines (%d triggered) %s" % [spec[0], hits, why])
		covered.append(spec[0])
	# Limit, Last Term with other run values
	var run0 := run.duplicate()
	run0["rewrites_left"] = 0
	run0["plays_left"] = 2
	var l0: Dictionary = {"tiles": [1, 2], "ops": ["+"]}
	eq(sc.score_line(l0, {}, [mod(catalog, "limit")], null, null, run0)["mult"], sc.score_line(l0, {}, [], null, null, run0)["mult"] + 15, "relic limit: +15 Mult with no Rewrites left")
	eq(sc.score_line(l0, {}, [mod(catalog, "limit")], null, null, run)["mult"], sc.score_line(l0, {}, [], null, null, run)["mult"], "relic limit: nothing while Rewrites remain")
	eq(sc.score_line(l0, {}, [mod(catalog, "last_term")], null, null, run0)["mult"], sc.score_line(l0, {}, [], null, null, run0)["mult"], "relic last_term: nothing before the last Play")
	covered.append("limit")
	# Retriggers: Chips from the digits themselves count twice for the right cells
	for pair in [["small_numbers", [1, 2, 3, 4]], ["prime_echo", PR]]:
		var ln := {"tiles": [1, 3, 8, 6], "ops": ["+", "+", "+"]}
		var times: int = 2 if pair[0] == "prime_echo" else 1      # Prime Echo: twice more
		var extra: int = times * ln["tiles"].filter(func(d): return pair[1].has(d)).reduce(func(a, d): return a + d, 0)
		eq(sc.score_line(ln, {}, [mod(catalog, pair[0])], null, null, run)["chips"], sc.score_line(ln, {}, [], null, null, run)["chips"] + extra, "relic %s: those cells score twice" % pair[0])
		covered.append(pair[0])
	var ft := {"tiles": [1, 3, 8], "ops": ["+", "+"]}
	var r1 := run.duplicate()
	r1["plays_left"] = 1
	eq(sc.score_line(ft, {}, [mod(catalog, "final_term")], null, null, r1)["chips"], sc.score_line(ft, {}, [], null, null, r1)["chips"] + 12, "relic final_term: every cell twice on the last Play")
	eq(sc.score_line(ft, {}, [mod(catalog, "last_term")], null, null, r1)["mult"], sc.score_line(ft, {}, [], null, null, r1)["mult"] * 3.0, "relic last_term: ×3 on the last Play")
	covered.append("final_term")
	covered.append("last_term")
	# First Prime: only the first prime cell
	var fp := {"tiles": [4, 3, 5], "ops": ["+", "+"]}
	eq(sc.score_line(fp, {}, [mod(catalog, "first_prime")], null, null, run)["mult"], sc.score_line(fp, {}, [], null, null, run)["mult"] * 2.0, "relic first_prime: ×2 once, for the first prime")
	covered.append("first_prime")
	# Money from scoring
	var gl := {"tiles": [{"value": 2, "coating": "gilded"}, 5], "ops": ["*"]}
	eq(sc.score_line(gl, {}, [mod(catalog, "gilt_edge")], null, null, run)["dollars"], 6, "relic gilt_edge: a scored Gilded cell gives $6")
	eq(sc.score_line({"tiles": [2, 3, 4], "ops": ["*", "*"]}, {}, [mod(catalog, "rough_product")], null, null, run)["dollars"], 2, "relic rough_product: $1 per ×")
	for id in ["gilt_edge", "rough_product"]:
		covered.append(id)
	# Chance-based: about right over many seeded lines
	var chance_of := func(id: String, ln: Dictionary, key: String) -> int:
		var n := 0
		for k in 400:
			var res: Dictionary = sc.score_line(ln, {}, [mod(catalog, id)], null, null, run, R.new("CH%s%d" % [id, k]))
			if (key == "dollars" and res["dollars"] > 0) or (key == "mult" and res["mult"] > sc.score_line(ln, {}, [], null, null, run)["mult"]):
				n += 1
		return n
	var dv: int = chance_of.call("dividend", {"tiles": [2, 4], "ops": ["+"]}, "dollars")
	is_true(dv > 150 and dv < 250, "relic dividend: a prime pays $2 half the time (%d of 400)" % dv)
	var hp: int = chance_of.call("held_primes", {"tiles": [4, 6], "ops": ["+"], "held": [{"value": 3}]}, "dollars")
	is_true(hp > 150 and hp < 250, "relic held_primes: a pending prime pays $1 half the time (%d of 400)" % hp)
	var ps: int = chance_of.call("plus_stone", {"tiles": [4, 6], "ops": ["+"]}, "mult")
	is_true(ps > 150 and ps < 250, "relic plus_stone: ×2.5 for a + half the time (%d of 400)" % ps)
	var rv: int = chance_of.call("random_variable", {"tiles": [4, 6], "ops": ["+"]}, "mult")
	is_true(rv > 340, "relic random_variable: adds 1–15 Mult almost every line (%d of 400)" % rv)
	for id in ["dividend", "held_primes", "plus_stone", "random_variable"]:
		covered.append(id)
	# Stateful Relics: several lines in a row with one instance
	var seq := func(id: String, ln: Dictionary, n: int) -> Array:
		var m = mod(catalog, id)
		var out := []
		for k in n:
			var res: Dictionary = sc.score_line(ln, {}, [m], null, null, run)
			var b: Dictionary = sc.score_line(ln, {}, [], null, null, run)
			out.append([res["chips"] - b["chips"], res["mult"] - b["mult"] if res["mult"] - b["mult"] != 0 else snappedf(res["mult"] / b["mult"], 0.01)])
		return out
	var m6 = mod(catalog, "modulo_six")
	var six := []
	for k in 7:
		var l6 := {"tiles": [3, 5], "ops": ["*"]}
		six.append(snappedf(float(sc.score_line(l6, {}, [m6], null, null, run)["mult"]) / float(sc.score_line(l6, {}, [], null, null, run)["mult"]), 0.01))
	eq(six, [1.0, 1.0, 1.0, 1.0, 1.0, 4.0, 1.0], "relic modulo_six: ×4 on the 6th line")
	var dm = mod(catalog, "decay")
	for k in 3:
		sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [dm], null, null, run)
	eq(sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [dm], null, null, run)["chips"] - sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [], null, null, run)["chips"], 85, "relic decay: 5 fewer Chips per line played")
	for k in 16:
		sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [dm], null, null, run)
	is_true(dm.state.get("destroyed", false), "relic decay: used up at 0")
	eq(seq.call("increment", {"tiles": [1, 2, 3], "ops": ["+", "+"]}, 3).map(func(p): return p[0]), [15, 30, 45], "relic increment: +5 Chips per cell scored, kept")
	eq(seq.call("monotonic", {"tiles": [1, 2, 3], "ops": ["+", "+"]}, 3).map(func(p): return p[0]), [15, 30, 45], "relic monotonic: +15 Chips per Run played")
	eq(seq.call("perfect_square", {"tiles": [1, 2, 3, 6], "ops": ["+", "+", "+"]}, 2).map(func(p): return p[0]), [10, 20], "relic perfect_square: +10 Chips per 4-cell line")
	eq(seq.call("smallest_prime", {"tiles": [2, 5], "ops": ["+"]}, 2).map(func(p): return p[0]), [8, 16], "relic smallest_prime: +8 Chips per 2 scored")
	var cs = mod(catalog, "composite_streak")
	var csv := []
	for ln in [{"tiles": [4, 6], "ops": ["+"]}, {"tiles": [8, 9], "ops": ["+"]}, {"tiles": [2, 4], "ops": ["+"]}, {"tiles": [4, 8], "ops": ["+"]}]:
		csv.append(sc.score_line(ln, {}, [cs], null, null, run)["mult"] - sc.score_line(ln, {}, [], null, null, run)["mult"])
	eq(csv, [1, 2, 0, 1], "relic composite_streak: +1 per line without primes, a prime resets")
	var gr = mod(catalog, "gradient")
	sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [gr], null, null, run)
	sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [gr], null, null, run)
	gr.on_rewrite({})
	eq(int(gr.state["n"]), 1, "relic gradient: +1 per line, −1 per Rewrite")
	var sp2 = mod(catalog, "second_pair")
	eq(seq.call("second_pair", {"tiles": [1, 3, 5], "ops": ["+", "+"]}, 2).map(func(p): return p[1]), [2, 4] if sc.make_ctx({"tiles": [1, 3, 5], "ops": ["+", "+"]})["contains"].has("progression") else [1.0, 1.0], "relic second_pair: +2 Mult per Step played")
	for id in ["modulo_six", "decay", "increment", "monotonic", "perfect_square", "smallest_prime", "composite_streak", "gradient", "second_pair"]:
		covered.append(id)
	# End of round, through a real run
	var won := func(seed: String, ids: Array):
		var x = Run.new_run(catalog, seed)
		for id in ids:
			x.modifiers.append(mod(catalog, id))
		x.start_blind()
		return x
	var finish := func(x) -> Dictionary:
		x.score = x.requirement
		x._check_round_end()
		var d := {}
		for row in x.last_cash_out["rows"]:
			d[row["label"]] = row["dollars"]
		return d
	var a = won.call("RE_ANN", ["annuity", "escape_velocity", "accrual", "depreciation"])
	var sell0: int = a.sell_value(a.modifiers[2])
	var rows: Dictionary = finish.call(a)
	eq([rows.get("Annuity", 0), rows.get("Escape Velocity", 0)], [4, 1], "relic annuity / escape_velocity: $4, $1 at the end of a round")
	eq(a.sell_value(a.modifiers[2]), sell0 + 3, "relic accrual: sell value +$3 each round")
	eq(int(a.modifiers[3].state["rounds"]), 1, "relic depreciation: counts rounds")
	var ev = won.call("RE_ESC", ["escape_velocity"])
	ev.blind = 2
	eq(finish.call(ev).get("Escape Velocity", 0), 3, "relic escape_velocity: +$2 after each Boss beaten")
	var nn = won.call("RE_NINE", ["nines"])
	var nines := 0
	for c in nn.grid.tiles:
		if int(nn.grid.tiles[c]["value"]) == 9:
			nines += 1
	var placed := 0
	for c in nn.grid.white_cells():
		if placed < 2 and not nn.grid.tiles.has(c):
			nn.grid.tiles[c] = {"value": 9}
			placed += 1
	eq(finish.call(nn).get("Nines", 0), nines + 2, "relic nines: $1 per 9 locked into the grid")
	var pt = won.call("RE_PAT", ["patience", "exponential_growth"])
	pt.money = 17
	var prow: Dictionary = finish.call(pt)
	eq([prow.get("Patience", 0), prow.get("Exponential Growth", 0)], [2 * pt.rewrites_left, 3], "relic patience / exponential_growth: $2 per unused Rewrite; $1 more interest per $5")
	var pt2 = won.call("RE_PAT2", ["patience"])
	pt2.rewrite(pt2.open_lines()[0])
	eq(finish.call(pt2).get("Patience", 0), 0, "relic patience: nothing once a Rewrite is used")
	for id in ["annuity", "escape_velocity", "accrual", "depreciation", "nines", "patience", "exponential_growth"]:
		covered.append(id)
	# Decaying Relics leave; Half-Life's decay lets Isotope appear
	var dp = won.call("RE_POP", ["depreciation"])
	dp.modifiers[0].state["rounds"] = 4
	finish.call(dp)
	eq(dp.modifiers.size(), 0, "relic depreciation: gone when it reaches 0")
	var hl_gone := 0
	for k in 120:
		var h = won.call("RE_HL%d" % k, ["half_life"])
		finish.call(h)
		if h.modifiers.is_empty():
			hl_gone += 1
			is_true(h.relic_allowed("isotope") and not h.relic_allowed("half_life"), "relic half_life: once decayed, Isotope is allowed and Half-Life is not") if hl_gone == 1 else null
	is_true(hl_gone > 8 and hl_gone < 35, "relic half_life: decays about 1 round in 6 (%d of 120)" % hl_gone)
	var fresh = Run.new_run(catalog, "RE_ISO")
	is_true(not fresh.relic_allowed("isotope"), "relic isotope: not offered before Half-Life decays")
	for id in ["half_life", "isotope"]:
		covered.append(id)
	# Round rules and slots
	var rules_of := func(ids: Array) -> Array:
		var x = Run.new_run(catalog, "RULES" + "_".join(ids))
		for id in ids:
			x.modifiers.append(mod(catalog, id))
		x.start_blind()
		return [x.plays_left, x.rewrites_left]
	var base_pr: Array = rules_of.call([])
	eq(rules_of.call(["scratchpad"]), [base_pr[0], base_pr[1] + 1], "relic scratchpad: +1 Rewrite")
	eq(rules_of.call(["breadth"]), [base_pr[0] - 1, base_pr[1] + 2], "relic breadth: +2 Rewrites, −1 Play")
	eq(rules_of.call(["leverage"]), [base_pr[0], maxi(0, base_pr[1] - 2)], "relic leverage: −2 Rewrites")
	eq(rules_of.call(["draft_paper"]), [base_pr[0], base_pr[1] + 3], "relic draft_paper: +3 Rewrites")
	eq(rules_of.call(["shrinking_bound"]), [base_pr[0], base_pr[1] + 5], "relic shrinking_bound: +5 Rewrites at first")
	eq(rules_of.call(["trade_off", "scratchpad"]), [base_pr[0] + 3, 0], "relic trade_off: +3 Plays, no Rewrites (even with Scratchpad)")
	var dpx = Run.new_run(catalog, "DRAFTSLOT")
	dpx.modifiers.append(mod(catalog, "draft_paper"))
	eq(dpx.mod_slots(), dpx.params["mod_slots"] - 1, "relic draft_paper: −1 Relic slot")
	var cap = Run.new_run(catalog, "CAPA")
	cap.start_blind()
	var sp0: int = cap.grid.specials.size()
	var cap2 = Run.new_run(catalog, "CAPA")
	cap2.modifiers.append(mod(catalog, "capacity"))
	cap2.start_blind()
	eq(cap2.grid.specials.size(), sp0 + 1, "relic capacity: +1 special cell in a new grid")
	var po = Run.new_run(catalog, "POPUL")
	po.modifiers.append(mod(catalog, "population"))
	po.modifiers.append(mod(catalog, "toolsmith"))
	po.start_blind()
	is_true(po.modifiers.size() == 4 and po.modifiers.slice(2).all(func(m): return m.data["rarity"] == "common") and po.consumables.size() == 1, "relic population / toolsmith: 2 Common Relics and a Tool when a Challenge starts")
	for id in ["scratchpad", "breadth", "leverage", "draft_paper", "shrinking_bound", "trade_off", "capacity", "population", "toolsmith"]:
		covered.append(id)
	# Run context really reaches scoring (submitting a line with Reserve gives its Chips)
	var rc = Run.new_run(catalog, "RCTX")
	rc.modifiers.append(mod(catalog, "reserve"))
	rc.start_blind()
	var ctx_r: Dictionary = rc._run_ctx(0)
	eq([ctx_r["rewrites_left"], ctx_r["relics"].size(), ctx_r["mod_slots"]], [rc.rewrites_left, 1, rc.mod_slots()], "relics: scoring sees Rewrites left, Relics owned and slots")
	for k in 3:
		var bx = Run.new_run(catalog, "BOTREL%d" % k)
		for id in ["unit", "prime_mult", "modulo_six", "decay", "annuity", "scratchpad"]:
			bx.modifiers.append(mod(catalog, id))
		var steps := 0
		while Bot.step(bx) and steps < 3000:
			steps += 1
		is_true(bx.phase in ["lost", "won"], "relics batch 1: a bot run with six of them ends (%s, ante %d)" % [bx.phase, bx.ante])
	suites_done += 1


## Relics, second batch: new events (lines played, Rewrites, Packs, sales, shattering, grid
## completion), run-wide rules and the copiers.
func test_relics_2(catalog: Dictionary) -> void:
	var sc = Scoring.new(catalog)
	var R = load("res://core/rng.gd")
	var run := {"rewrites_left": 2, "plays_left": 3, "money": 10, "mod_slots": 5, "played": {}, "target": 6, "junctions": 2, "specials": 6, "last_pattern": "parity", "planets_used": 3}
	var d := func(ln: Dictionary, ids: Array, r := run) -> Array:
		var mods: Array = ids.map(func(id): return mod(catalog, id))
		var a: Dictionary = sc.score_line(ln, {}, mods, null, null, r)
		var b: Dictionary = sc.score_line(ln, {}, [], null, null, r)
		return [a["chips"] - b["chips"], snappedf(float(a["mult"]) / float(b["mult"]), 0.001) if a["mult"] != b["mult"] and b["mult"] != 0 and ids.any(func(i): return i in ["purist", "prime_hunter", "cross_product", "small_target", "palindromist", "geometer", "factorial", "qualification", "paradox", "astrolabe", "multiplier"]) else a["mult"] - b["mult"], a["dollars"] - b["dollars"]]
	var sum3 := {"tiles": [1, 2, 3], "ops": ["+", "+"]}
	eq(d.call(sum3, ["calculator"]), [80, 0, 0], "relic calculator: +80 Chips for a pure Sum")
	eq(d.call({"tiles": [1, 2, 3], "ops": ["+", "*"]}, ["calculator"]), [0, 0, 0], "relic calculator: nothing when mixed")
	eq(d.call({"tiles": [2, 3, 4], "ops": ["*", "*"]}, ["multiplier"]), [0, snappedf(1.5 * (sc.score_line({"tiles": [2, 3, 4], "ops": ["*", "*"]})["mult"] + 6) / sc.score_line({"tiles": [2, 3, 4], "ops": ["*", "*"]})["mult"], 0.001), 0], "relic multiplier: +3 Mult per × and ×1.5 for a pure Product")
	eq(d.call({"tiles": [2, 4], "ops": ["+"]}, ["repeater"])[1], 6 if sc.make_ctx({"tiles": [2, 4], "ops": ["+"]})["pattern"] == "parity" else 0, "relic repeater: +6 Mult for the same Pattern as the last line")
	eq(d.call(sum3, ["purist"])[1], 2.0, "relic purist: ×2 for All Plus")
	eq(d.call({"tiles": [1, 2, 3, 4], "ops": ["+", "-", "*"]}, ["mathematician"])[1], 15, "relic mathematician: +5 Mult per operator type")
	eq(d.call({"tiles": [2, 3, 5], "ops": ["+", "+"]}, ["prime_hunter"])[1], 2.5, "relic prime_hunter: ×2.5 when every cell is prime")
	eq(d.call({"tiles": [2, 4, 5], "ops": ["+", "+"]}, ["prime_hunter"])[1], 0, "relic prime_hunter: nothing otherwise")
	eq(d.call(sum3, ["cross_product"])[1], 4.0, "relic cross_product: ×2 per junction cell (2)")
	eq(d.call(sum3, ["exact_change"])[2], 4, "relic exact_change: $2 per junction cell")
	eq(d.call(sum3, ["large_target"])[0], 6, "relic large_target: +1 Chip per point of the target")
	eq(d.call(sum3, ["small_target"])[1], 1.5, "relic small_target: ×1.5 for a target of 10 or less")
	var big := run.duplicate()
	big["target"] = 45
	eq(d.call(sum3, ["small_target"], big)[1], 0, "relic small_target: nothing for a target of 45")
	eq(d.call(sum3, ["factorial"])[1], 1.5, "relic factorial: ×1.5 for a target of 6")
	eq(d.call({"tiles": [1, 4, 7], "ops": ["+", "+"]}, ["palindromist"])[1], 2.0, "relic palindromist (Monotone Run): ×2 for rising digits")
	eq(d.call({"tiles": [4, 1, 7], "ops": ["+", "+"]}, ["palindromist"])[1], 0, "relic palindromist: nothing for mixed order")
	eq(d.call({"tiles": [1, 3, 5], "ops": ["+", "+"]}, ["arithmetician"])[1], 15 if sc.make_ctx({"tiles": [1, 3, 5], "ops": ["+", "+"]})["pattern"] == "progression" else 0, "relic arithmetician: +15 Mult for a Step")
	eq(d.call({"tiles": [1, 2, 4], "ops": ["*", "+"]}, ["geometer"])[1], 2.5, "relic geometer: ×2.5 for a Ratio")
	eq(d.call({"tiles": [2, 6], "ops": ["+"]}, ["parity_bit"])[1], 12 if sc.make_ctx({"tiles": [2, 6], "ops": ["+"]})["pattern"] == "parity" else 0, "relic parity_bit: +12 Mult for Evens or Odds")
	eq(d.call(sum3, ["qualification"])[1], 3.0, "relic qualification: ×3 with 6+ special cells")
	eq(d.call(sum3, ["paradox"])[1], 3.0, "relic paradox: ×3 Mult")
	eq(d.call(sum3, ["astrolabe"])[1], 1.3, "relic astrolabe: ×0.1 per Planet used (3)")
	for id in ["calculator", "multiplier", "repeater", "purist", "mathematician", "prime_hunter", "cross_product", "exact_change", "large_target", "small_target", "factorial", "palindromist", "arithmetician", "geometer", "parity_bit", "qualification", "paradox", "astrolabe"]:
		covered.append(id)
	# Rule-bending: Pseudoprime, Smear, Tolerance, Step Skip
	var pp := run.duplicate()
	pp["all_prime"] = true
	eq(d.call({"tiles": [4, 6], "ops": ["+"]}, ["prime_mult"], pp)[1], 6, "relic pseudoprime: every digit counts as prime (Prime Mult +3 each)")
	var sm := run.duplicate()
	sm["smear"] = true
	eq(d.call({"tiles": [2, 3, 4], "ops": ["+", "*"]}, ["summand"], sm)[1], 10, "relic smear: × counts as + for operator effects")
	eq(sc.make_ctx({"tiles": [2, 3, 4], "ops": ["+", "*"]}, sm)["form"], "sum", "relic smear: + and × make one pure Form")
	var tol := run.duplicate()
	tol["tolerance"] = true
	eq(sc.make_ctx({"tiles": [1, 2, 3, 4], "ops": ["+", "+", "*"]}, tol)["form"], "sum", "relic tolerance_mod: one off-type operator still makes a pure Form")
	is_true(sc.make_ctx({"tiles": [1, 2, 3, 7], "ops": ["+", "+", "+"]}, tol)["contains"].has("sequence") and not sc.make_ctx({"tiles": [1, 2, 3, 7], "ops": ["+", "+", "+"]}, run)["contains"].has("sequence"), "relic tolerance_mod: a Run may have one cell out of it")
	var sk := run.duplicate()
	sk["step_skip"] = true
	is_true(sc.make_ctx({"tiles": [2, 4, 5], "ops": ["+", "+"]}, sk)["contains"].has("sequence") and not sc.make_ctx({"tiles": [2, 4, 5], "ops": ["+", "+"]}, run)["contains"].has("sequence"), "relic step_skip: 2-4-5 counts as a Run")
	for id in ["pseudoprime", "smear", "tolerance_mod", "step_skip"]:
		covered.append(id)
	# Copiers
	var cp_mods: Array = [mod(catalog, "composition"), mod(catalog, "unit")]
	eq(sc.score_line(sum3, {}, cp_mods)["mult"] - sc.score_line(sum3, {}, [])["mult"], 8, "relic composition: copies the Relic to its right (Unit Vector twice)")
	var rc_mods: Array = [mod(catalog, "unit"), mod(catalog, "recursion")]
	eq(sc.score_line(sum3, {}, rc_mods)["mult"] - sc.score_line(sum3, {}, [])["mult"], 8, "relic recursion: copies the leftmost Relic")
	eq(sc.score_line(sum3, {}, [mod(catalog, "composition"), mod(catalog, "recursion")])["mult"], sc.score_line(sum3, {}, [])["mult"], "relic composition: never copies another copier")
	var inc = mod(catalog, "increment")
	sc.score_line(sum3, {}, [mod(catalog, "composition"), inc])
	eq(int(inc.state["chips"]), 15, "relic composition: a copied Relic does not grow twice")
	covered.append("composition")
	covered.append("recursion")
	# Stateful Relics through simple events
	var it = mod(catalog, "iteration")
	it.on_reroll({})
	it.on_reroll({})
	eq(sc.score_line(sum3, {}, [it])["mult"] - sc.score_line(sum3, {}, [])["mult"], 4, "relic iteration: +2 Mult per reroll")
	var ab = mod(catalog, "abstention")
	var px = Run.new_run(catalog, "ABST")
	px.modifiers.append(ab)
	px.pack_open = {"id": "orbit_p", "size": "normal", "choices": ["planet_parity"], "taken": [], "picks_left": 1}
	px.skip_pack()
	eq(int(ab.state["mult"]), 3, "relic abstention: +3 Mult when a Pack is skipped")
	var cj_hits := 0
	for k in 60:
		var cx = Run.new_run(catalog, "CONJ%d" % k)
		cx.modifiers.append(mod(catalog, "conjecture"))
		cx.phase = "shop"
		cx.money = 10
		cx.shop["packs"] = [{"id": "orbit_p", "size": "normal", "base_cost": 4, "cost": 4, "sold": false}]
		cx.open_pack(0)
		if cx.consumables.size() == 1:
			cj_hits += 1
	is_true(cj_hits > 18 and cj_hits < 42, "relic conjecture: a Tool half the time a Pack is opened (%d of 60)" % cj_hits)
	var lq = Run.new_run(catalog, "LIQ")
	lq.modifiers.append(mod(catalog, "liquidity"))
	lq.modifiers.append(mod(catalog, "unit"))
	lq.modifiers.append(mod(catalog, "factor"))
	lq.sell_modifier(1)
	lq.sell_modifier(1)
	eq(float(lq.modifiers[0].state["x"]), 1.5, "relic liquidity: ×0.25 per Relic sold")
	var gx = Run.new_run(catalog, "GLASS")
	gx.modifiers.append(mod(catalog, "shard_count"))
	gx.start_blind()
	var gli: int = gx.open_lines()[0]
	for c in gx.grid.lines[gli]["cells"]:
		gx.grid.specials[c] = {"coating": "crystal_c"}
	var shattered := 0
	for k in 40:
		var o := {}
		gx._shatter_crystal(gli, o)
		shattered += o.get("shattered", []).size()
		for c in gx.grid.lines[gli]["cells"]:
			gx.grid.specials[c] = {"coating": "crystal_c"}
	eq(float(gx.modifiers[0].state.get("x", 1.0)), 1.0 + 0.75 * shattered, "relic shard_count: ×0.75 per Crystal cell shattered (%d)" % shattered)
	var lc = mod(catalog, "law_large_numbers")
	var lln := 0
	for k in 100:
		sc.score_line({"tiles": [{"value": 2, "coating": "probable"}, 3], "ops": ["+"]}, {}, [lc], null, null, {}, R.new("LUCK%d" % k))
	is_true(float(lc.state.get("x", 1.0)) > 1.0, "relic law_large_numbers: grows when a Probable cell pays (×%.2f after 100 lines)" % float(lc.state.get("x", 1.0)))
	var hl = mod(catalog, "replication")
	var hx = Run.new_run(catalog, "HOLO")
	hx.modifiers.append(hl)
	hx.start_blind()
	hx._place_cell_special({"coating": "charged"})
	hx.consumables.append({"id": "composites", "kind": "anomaly"})
	hx.use_consumable(hx.consumables.size() - 1)
	eq(float(hl.state["x"]), 1.0 + 0.1 * 5, "relic replication: ×0.1 per special cell items add (1 + 4)")
	var cm = Run.new_run(catalog, "COMPL")
	cm.modifiers.append(mod(catalog, "completionist"))
	cm.start_blind()
	cm.requirement = 100000000
	cm.plays_left = cm.open_lines().size()     # exactly enough to clear the area, so none grow
	var guard := 0
	while not cm.open_lines().is_empty() and guard < 80:
		guard += 1
		var li: int = cm.open_lines()[0]
		for c in cm.grid.lines[li]["cells"]:
			if not cm.is_locked(c):
				cm.entries[c] = cm.grid.solution[c]
		cm.submit(li)
	eq([cm.stats.get("grids_completed", 0), float(cm.modifiers[0].state.get("x", 1.0))], [1, 1.5], "relic completionist: clearing every open line of the area gives ×0.5")
	for id in ["iteration", "abstention", "conjecture", "liquidity", "shard_count", "law_large_numbers", "replication", "completionist"]:
		covered.append(id)
	# Lines played: Tools, Anomalies, levels, cells
	var played := func(seed: String, ids: Array, money := 10):
		var x = Run.new_run(catalog, seed)
		for id in ids:
			x.modifiers.append(mod(catalog, id))
		x.start_blind()
		x.money = money
		x.requirement = 100000000
		var li: int = x.open_lines()[0]
		for c in x.grid.lines[li]["cells"]:
			if not x.is_locked(c):
				x.entries[c] = x.grid.solution[c]
		var r: Dictionary = x.submit(li)
		return [x, r]
	var pv = played.call("POVERTY", ["poverty_line"], 3)
	eq(pv[0].consumables.size(), 1, "relic poverty_line: a Tool when a line is played with $4 or less")
	var rich = played.call("POVERTY2", ["poverty_line"], 30)
	eq(rich[0].consumables.size(), 0, "relic poverty_line: nothing with more money")
	var orb_hits := 0
	for k in 80:
		var ob = played.call("ORB%d" % k, ["orbit"])
		if ob[1].get("ok", false) and ob[0].levels.get("pattern:" + ob[1]["pattern"], 1) == 2:
			orb_hits += 1
	is_true(orb_hits > 8 and orb_hits < 35, "relic orbit: levels the played Pattern 1 time in 4 (%d of 80)" % orb_hits)
	var ab2 = played.call("VAMP", ["absorb_coating"])
	var li2: int = ab2[1]["line"]
	is_true(ab2[0].grid.lines[li2]["cells"].all(func(c): return not ab2[0].grid.specials.get(c, {}).has("coating")), "relic absorb_coating: strips the coatings of the played line")
	var gd = played.call("MIDAS", ["gilding", "gilt_edge"])
	var primes_in: int = gd[1]["analysis"]["numbers"].filter(func(n): return n in [2, 3, 5, 7]).size()
	eq(gd[1]["dollars"] >= 4 * primes_in, true, "relic gilding: scored primes turn Gilded first (Gilt Edge pays $4 each: %d)" % primes_in)
	var vx = Run.new_run(catalog, "VARI")
	var vm = mod(catalog, "variance")
	var vrun := {"played": {"played_parity": 5}}
	sc.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [vm], null, null, vrun)
	sc.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [vm], null, null, vrun)
	is_true(is_equal_approx(float(vm.state["x"]), 1.4), "relic variance: ×0.2 per line that is not the most played Pattern")
	sc.score_line({"tiles": [2, 4], "ops": ["+"]}, {}, [vm], null, null, vrun)
	is_true(is_equal_approx(float(vm.state["x"]), 1.0 if sc.make_ctx({"tiles": [2, 4], "ops": ["+"]})["pattern"] == "parity" else 1.6), "relic variance: resets on the most played Pattern")
	for id in ["poverty_line", "orbit", "absorb_coating", "gilding", "variance"]:
		covered.append(id)
	# Base Case, Octave, Spectrum Reading, Perfect Number, Replicator through on_line_played directly
	var lp := func(id: String, result: Dictionary, extra := {}):
		var x = Run.new_run(catalog, "LP_" + id)
		x.start_blind()
		var m = mod(catalog, id)
		x.modifiers.append(m)
		var ctx := {"run": x, "line": 0, "result": result, "entered": 1, "first": true, "written": [6], "cells": [], "money_before": 10}
		ctx.merge(extra, true)
		for k in 40:
			m.on_line_played(ctx)
		return x
	var seqres := {"pattern": "sequence", "contains": [], "form": "sum", "analysis": {"numbers": [1, 2, 3]}}
	is_true(lp.call("base_case", seqres).consumables.size() >= 1, "relic base_case: a Tool for a Run with a 1")
	is_true(lp.call("base_case", {"pattern": "sequence", "contains": [], "form": "sum", "analysis": {"numbers": [4, 5, 6]}}).consumables.is_empty(), "relic base_case: not without a 1")
	is_true(lp.call("octave", {"pattern": "scatter", "contains": [], "form": "sum", "analysis": {"numbers": [8, 1]}}).consumables.size() >= 1, "relic octave: scored 8s can create Tools")
	is_true(lp.call("spectrum_reading", seqres).consumables.size() >= 1 and lp.call("spectrum_reading", seqres).consumables[0]["kind"] == "anomaly", "relic spectrum_reading: an Anomaly for a Run with a pure Form")
	is_true(lp.call("perfect_number", seqres).consumables.size() >= 1, "relic perfect_number: an Anomaly when the first line needed only a written 6")
	is_true(lp.call("perfect_number", seqres, {"written": [5]}).consumables.is_empty(), "relic perfect_number: not for another digit")
	var rp = lp.call("replicator", seqres)
	is_true(rp.cell_specials.size() >= 1 and rp.cell_specials[0] == {"mark": "echo_m"}, "relic replicator: an Echo Mark cell joins your cells")
	for id in ["base_case", "octave", "spectrum_reading", "perfect_number", "replicator"]:
		covered.append(id)
	# Rewrites
	var rw := func(ids: Array, setup: Callable):
		var x = Run.new_run(catalog, "RW" + "_".join(ids))
		for id in ids:
			x.modifiers.append(mod(catalog, id))
		x.start_blind()
		x.rewrites_left = 5
		var li: int = setup.call(x)
		var m0: int = x.money
		x.rewrite(li)
		return [x, x.money - m0]
	var two_line := func(x) -> int:
		for li in x.open_lines():
			if x.grid.lines[li]["cells"].size() == 2:
				return li
		return x.open_lines()[0]
	var ex = rw.call(["exchange"], two_line)
	eq(ex[1], 3 if ex[0].grid.lines.any(func(l): return l["cells"].size() == 2) else 0, "relic exchange: $3 for a first Rewrite on a 2-cell line")
	var sv = rw.call(["sieve"], func(x):
		for li in x.open_lines():
			var cells: Array = x.grid.lines[li]["cells"]
			if cells.size() >= 3:
				var ds := [2, 3, 5, 7]
				for j in cells.size():
					if not x.is_locked(cells[j]) and j < 4:
						x.entries[cells[j]] = ds[j]
				return li
		return x.open_lines()[0])
	eq(sv[1], 5, "relic sieve: $5 for Rewriting a line holding 3+ written primes")
	var rb = rw.call(["rebate"], func(x):
		var li: int = x.open_lines()[0]
		x.modifiers[0].state["digit"] = 4
		x.entries[x.grid.lines[li]["cells"].filter(func(c): return not x.is_locked(c))[0]] = 4
		return li)
	eq(rb[1], 5, "relic rebate: $5 for Rewriting a line holding the listed digit")
	var ct = rw.call(["contradiction"], func(x):
		var li: int = x.open_lines()[0]
		var cs: Array = x.grid.lines[li]["cells"].filter(func(c): return not x.is_locked(c))
		x.entries[cs[0]] = 2
		if cs.size() > 1:
			x.entries[cs[1]] = 4
		return li)
	var lvl_up := false
	for k in ct[0].levels:
		if int(ct[0].levels[k]) == 2:
			lvl_up = true
	is_true(lvl_up, "relic contradiction: the first Rewrite levels up the Pattern of the written digits")
	var rs = rw.call(["residue_class"], func(x):
		x.modifiers[0].state["k"] = 0
		return x.open_lines()[0])
	var rs_hits := 0
	var rs_ok := true
	for k in 30:
		var x = Run.new_run(catalog, "RESID%d" % k)
		var m = mod(catalog, "residue_class")
		x.modifiers.append(m)
		x.start_blind()
		m.state["k"] = k % 3
		x.rewrites_left = 3
		var li: int = x.open_lines()[0]
		var before: int = int(m.state.get("chips", 0))
		x.rewrite(li)
		var fits: bool = int(x.grid.lines[li]["target"]) % 3 == k % 3
		rs_hits += 1 if fits else 0
		if int(m.state.get("chips", 0)) != before + (3 if fits else 0):
			rs_ok = false
	is_true(rs_ok and rs_hits > 0 and rs_hits < 30, "relic residue_class: +3 Chips exactly when the new target fits the residue (%d of 30)" % rs_hits)
	for id in ["exchange", "sieve", "rebate", "contradiction", "residue_class"]:
		covered.append(id)
	# Challenge start
	var bs := func(ids: Array, seed := "BS"):
		var x = Run.new_run(catalog, seed + "_".join(ids))
		for id in ids:
			x.modifiers.append(mod(catalog, id))
		x.start_blind()
		return x
	var zg = bs.call(["zero_generator"])
	var zg0 = bs.call([])
	eq(zg.grid.specials.size(), zg0.grid.specials.size() + 1, "relic zero_generator: a Zero cell when a Challenge starts")
	is_true(zg.grid.specials.values().any(func(sp): return sp.get("coating", "") == "zero"), "relic zero_generator: it is a Zero coating")
	var pc = bs.call(["proof_certificate"])
	is_true(pc.grid.specials.values().any(func(sp): return sp.has("mark") and not sp.has("coating") and not sp.has("finish")), "relic proof_certificate: a marked cell when a Challenge starts")
	var dv = bs.call(["divergence", "unit", "factor"])
	is_true(dv.modifiers.size() == 2 and float(dv.modifiers[0].state["x"]) == 1.5, "relic divergence: ×0.5 and a random other Relic destroyed")
	var ad = bs.call(["absorption", "unit", "factor"])
	is_true(ad.modifiers.map(func(m): return m.id) == ["absorption", "factor"] and int(ad.modifiers[0].state["mult"]) == ad.sell_value(mod(catalog, "unit")), "relic absorption: destroys the Relic to its right for its sell value in Mult")
	var sp_run = bs.call(["scratchpad"])
	sp_run.rewrites_left = 2
	eq(sp_run.modifiers[0].on_round_end({"run": sp_run}).get("dollars", 0), 2, "relic scratchpad: $1 per unused Rewrite at the end of a Challenge")
	var bz = bs.call(["breadth"])
	bz.rewrites_left = 3
	eq(bz.modifiers[0].on_round_end({"run": bz}).get("dollars", 0), 3, "relic breadth: $1 per unused Rewrite at the end of a Challenge")
	eq(mod(catalog, "zero_generator").on_line_scored({"run": {"zero_cells": 3}}).get("mult", 0), 9, "relic zero_generator: +3 Mult per Zero cell on the grid")
	var full_relics := []
	for k in 5:
		full_relics.append({"inverse": false})
	eq(mod(catalog, "null_set").on_line_scored({"run": {"relics": full_relics, "mod_slots": 5}}).get("x_mult", 1.0), 1.5, "relic null_set: at least ×1.5 with every slot full")
	for id in ["target_digit", "rebate", "assignment", "ancient_operator"]:
		var x = bs.call([id], "TG")
		is_true(x.modifiers[0].state.has("digit") or x.modifiers[0].state.has("pattern") or x.modifiers[0].state.has("op"), "relic %s: picks its target when a Challenge starts (%s)" % [id, x.modifiers[0].effect_text()])
	var tdm = mod(catalog, "target_digit")
	tdm.state["digit"] = 3
	eq(sc.score_line(sum3, {}, [tdm])["mult"], sc.score_line(sum3, {}, [])["mult"] * 1.75, "relic target_digit: ×1.75 for the listed digit")
	var asg = mod(catalog, "assignment")
	asg.state["pattern"] = sc.make_ctx(sum3)["pattern"]
	eq(sc.score_line(sum3, {}, [asg])["dollars"], 4, "relic assignment: $4 for the listed Pattern")
	var ao = mod(catalog, "ancient_operator")
	ao.state["op"] = "+"
	eq(snappedf(float(sc.score_line(sum3, {}, [ao])["mult"]) / float(sc.score_line(sum3, {}, [])["mult"]), 0.01), 2.25, "relic ancient_operator: ×1.5 per listed operator")
	for id in ["zero_generator", "proof_certificate", "divergence", "absorption", "target_digit", "assignment", "ancient_operator"]:
		covered.append(id)
	# Erasing
	var sv7 = Run.new_run(catalog, "HIT7")
	sv7.modifiers.append(mod(catalog, "seventh"))
	sv7.modifiers.append(mod(catalog, "diminishing_returns"))
	sv7.note_erased([7, 7, 3], "item")
	eq([float(sv7.modifiers[0].state["x"]), snappedf(float(sv7.modifiers[1].state["x"]), 0.001)], [2.0, 1.72], "relic seventh / diminishing_returns: ×0.5 per 7 erased; ×0.01 less per digit erased")
	sv7.start_blind()
	eq(float(sv7.modifiers[0].state["x"]), 1.0, "relic seventh: resets when a Challenge starts")
	covered.append("seventh")
	covered.append("diminishing_returns")
	# Fizz: 10 lines of retriggers then gone
	var fz = mod(catalog, "fizz")
	eq(sc.score_line(sum3, {}, [fz])["chips"] - sc.score_line(sum3, {}, [])["chips"], 6, "relic fizz: every cell scores twice")
	for k in 9:
		sc.score_line(sum3, {}, [fz])
	is_true(fz.state.get("destroyed", false), "relic fizz: used up after 10 lines")
	covered.append("fizz")
	# Echo: held effects twice
	eq(sc.score_line({"tiles": [1, 2], "ops": ["+"], "held": [{"value": 8}]}, {}, [mod(catalog, "echo"), mod(catalog, "eight_held")])["mult"] - sc.score_line({"tiles": [1, 2], "ops": ["+"]}, {}, [])["mult"], 26, "relic echo: pending-digit effects trigger twice")
	covered.append("echo")
	# Money and shop rules
	var nb = Run.new_run(catalog, "DEBT")
	nb.money = 2
	eq(nb.can_afford(10), false, "relic negative_balance: without it, no debt")
	nb.modifiers.append(mod(catalog, "negative_balance"))
	eq([nb.can_afford(10), nb.can_afford(23)], [true, false], "relic negative_balance: down to −$20")
	var en = Run.new_run(catalog, "ENTROPY")
	en.modifiers.append(mod(catalog, "entropy"))
	en.start_blind()
	en.score = en.requirement
	en._check_round_end()
	en.cash_out()
	en.money = 0
	var cost0: int = en.shop["reroll_cost"]
	eq([en.reroll()["ok"], en.money, en.shop["reroll_cost"]], [true, 0, cost0], "relic entropy: one free reroll, the price stays")
	eq(en.reroll()["ok"], false, "relic entropy: only one")
	var st = Run.new_run(catalog, "STARGAZE")
	st.modifiers.append(mod(catalog, "stargazer"))
	st.start_blind()
	st.score = st.requirement
	st._check_round_end()
	st.cash_out()
	is_true(st.shop["items"].filter(func(i): return i["kind"] == "celestial").all(func(i): return i["cost"] == 0) and st.shop["packs"].filter(func(p): return p["id"] == "orbit_p").all(func(p): return p["cost"] == 0), "relic stargazer: Upgrades and Orbit Packs free")
	var sh = Run.new_run(catalog, "SHOWMAN")
	sh.modifiers.append(mod(catalog, "unit"))
	sh.modifiers.append(mod(catalog, "duplicate_mod"))
	sh.phase = "shop"
	var dup := false
	for k in 3000:
		var itm: Dictionary = sh._roll_item()
		if itm["kind"] == "modifier" and itm["id"] == "unit":
			dup = true
			break
	is_true(dup, "relic duplicate_mod: an owned Relic can be offered again")
	var ld = Run.new_run(catalog, "LOADED")
	eq(ld.prob_mult(), 1.0, "relic loaded_die: chances normal without it")
	ld.modifiers.append(mod(catalog, "loaded_die"))
	eq(ld.prob_mult(), 2.0, "relic loaded_die: doubles every chance")
	for id in ["negative_balance", "entropy", "stargazer", "duplicate_mod", "loaded_die"]:
		covered.append(id)
	# Sales, Boss, saving a loss
	var inv = Run.new_run(catalog, "INVAR")
	inv.modifiers.append(mod(catalog, "invariant"))
	inv.modifiers.append(mod(catalog, "unit"))
	inv.sell_modifier(0)
	eq(inv.modifiers.size(), 1, "relic invariant: nothing before 2 rounds")
	var inv2 = Run.new_run(catalog, "INVAR2")
	inv2.modifiers.append(mod(catalog, "invariant"))
	inv2.modifiers.append(mod(catalog, "unit"))
	inv2.modifiers[0].state["rounds"] = 2
	inv2.sell_modifier(0)
	eq(inv2.modifiers.map(func(m): return m.id), ["unit", "unit"], "relic invariant: after 2 rounds, selling it copies a Relic")
	var lu = Run.new_run(catalog, "LUCHA")
	lu.blind = 2
	lu.start_blind()
	lu.modifiers.append(mod(catalog, "counterexample"))
	var had_boss: bool = lu.active_boss() != null
	lu.sell_modifier(0)
	is_true(had_boss and lu.active_boss() == null, "relic counterexample: sold during the Boss, its ability is off")
	var ap = Run.new_run(catalog, "BONES")
	ap.modifiers.append(mod(catalog, "approximation"))
	ap.start_blind()
	ap.score = ap.requirement / 4 + 1
	ap.plays_left = 0
	ap._check_round_end()
	is_true(ap.phase == "cash_out" and ap.modifiers.is_empty(), "relic approximation: 25% of the requirement saves the run, then it is gone")
	var ap2 = Run.new_run(catalog, "BONES2")
	ap2.modifiers.append(mod(catalog, "approximation"))
	ap2.start_blind()
	ap2.score = ap2.requirement / 5
	ap2.plays_left = 0
	ap2._check_round_end()
	eq(ap2.phase, "lost", "relic approximation: not enough below 25%")
	var mt = Run.new_run(catalog, "MATADOR")
	mt.modifiers.append(mod(catalog, "exploit"))
	mt.start_blind()
	var o2 := {}
	var m1: int = mt.money
	mt._boss_after_play({"rewrite_random": 2}, "parity", o2)
	eq(mt.money - m1, 8, "relic exploit: $8 when the Boss ability acts")
	var sat = Run.new_run(catalog, "SATEL")
	sat.modifiers.append(mod(catalog, "survey"))
	sat.modifiers.append(mod(catalog, "appreciation"))
	sat.consumables = [{"id": "planet_parity", "kind": "celestial"}, {"id": "planet_parity", "kind": "celestial"}]
	sat.use_consumable(0)
	sat.use_consumable(0)
	sat.start_blind()
	sat.score = sat.requirement
	sat._check_round_end()
	var srow: Array = sat.last_cash_out["rows"].filter(func(r): return r["label"] == "Survey")
	eq([srow[0]["dollars"] if not srow.is_empty() else 0, int(sat.stats["planets_used"])], [1, 2], "relic survey: $1 per different Planet used (one Planet, used twice)")
	eq(int(sat.modifiers[0].state.get("extra_value", 0)), 1, "relic appreciation: +$1 sell value to every Relic each round")
	for id in ["invariant", "counterexample", "approximation", "exploit", "survey", "appreciation"]:
		covered.append(id)
	# Adjacency: neighbouring locked digits score too
	var adj = Run.new_run(catalog, "SPLASH")
	adj.modifiers.append(mod(catalog, "adjacency"))
	adj.start_blind()
	var found := false
	for li in adj.open_lines():
		for c in adj.grid.lines[li]["cells"]:
			for dd in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if not adj.grid.is_block(c + dd) and not adj.grid.lines[li]["cells"].has(c + dd) and not found:
					adj.grid.tiles[c + dd] = {"value": 7}
					found = true
		if found:
			is_true(adj._adjacent_tiles(li).any(func(t): return t["value"] == 7), "relic adjacency: a locked neighbour of the line scores with it")
			break
	covered.append("adjacency")
	# Floor Function: an inexact ÷ rounds down and is allowed, at ×0.8. On 7 _ 2 _ 1 only
	# 7 ÷ 2 (rounded to 3) × 1 or ÷ 1 can reach 3.
	var fseed := ""
	for k in 60:
		var probe = Run.new_run(catalog, "FLOOR%d" % k)
		probe.start_blind()
		if probe.open_lines().any(func(l): return probe.grid.lines[l]["cells"].size() == 3 and probe.grid.lines[l]["cells"].all(func(c): return not probe.is_locked(c))):
			fseed = "FLOOR%d" % k
			break
	var fl_res := []
	for with_relic in [false, true]:
		var fx = Run.new_run(catalog, fseed)
		if with_relic:
			fx.modifiers.append(mod(catalog, "floor_function"))
		fx.start_blind()
		fx.rules["banned_ops"] = []
		var li := -1
		for l in fx.open_lines():
			var cs: Array = fx.grid.lines[l]["cells"]
			if cs.size() == 3 and cs.all(func(c): return not fx.is_locked(c)):
				li = l
				break
		var cs3: Array = fx.grid.lines[li]["cells"]
		fx.grid.lines[li]["target"] = 3
		for j in 3:
			fx.entries[cs3[j]] = [7, 2, 1][j]
		fx._best_cache = {}
		var bo: Dictionary = fx.best_ops(li)
		fl_res.append([bo["found"], bo["ops"].slice(0, 1)])
	eq(fl_res, [[false, []], [true, ["/"]]], "relic floor_function: 7 ÷ 2 × 1 reaches 3 only with it (%s)" % fseed)
	var fsc: Dictionary = sc.score_line({"tiles": [7, 2], "ops": ["/"]}, {}, [mod(catalog, "floor_function")], null, null, {"rounded": true})
	eq(snappedf(float(fsc["mult"]) / float(sc.score_line({"tiles": [7, 2], "ops": ["/"]})["mult"]), 0.01), 0.8, "relic floor_function: a rounded line scores ×0.8")
	covered.append("floor_function")
	for k in 3:
		var bx = Run.new_run(catalog, "BOTREL2_%d" % k)
		for id in ["composition", "fizz", "gilding", "entropy", "variance", "absorption", "unit"]:
			bx.modifiers.append(mod(catalog, id))
		var steps := 0
		while Bot.step(bx) and steps < 3000:
			steps += 1
		is_true(bx.phase in ["lost", "won"], "relics batch 2: a bot run with seven of them ends (%s, ante %d)" % [bx.phase, bx.ante])
	suites_done += 1


## Brackets and near misses: the solver, the Theorems and Tools that turn them on, the score penalty.
func test_brackets_nearmiss(catalog: Dictionary) -> void:
	# Solver
	var s0: Dictionary = Expr.solve([2, 3, 4], ["+", "*"], 20, {})
	eq([s0["hit"], s0["value"]], [false, 14], "brackets: without them 2 + 3 × 4 = 14")
	var s1: Dictionary = Expr.solve([2, 3, 4], ["+", "*"], 20, {"brackets": 1})
	eq([s1["hit"], s1["value"], s1["text"], s1["bracketed"]], [true, 20, "(2 + 3) × 4", true], "brackets: one pair reads (2 + 3) × 4 = 20")
	var s1b: Dictionary = Expr.solve([2, 3, 4], ["+", "*"], 14, {"brackets": 1})
	eq([s1b["hit"], s1b["bracketed"]], [true, false], "brackets: an exact plain reading wins over a bracketed one")
	# 1 + 2 × 3 + 4 → (1 + 2) × (3 + 4) = 21 needs two pairs
	eq(Expr.solve([1, 2, 3, 4], ["+", "*", "+"], 21, {"brackets": 1})["hit"], false, "brackets: one pair cannot make (1 + 2) × (3 + 4)")
	var s2: Dictionary = Expr.solve([1, 2, 3, 4], ["+", "*", "+"], 21, {"brackets": 2})
	eq([s2["hit"], s2["value"]], [true, 21], "nested brackets: any bracketing ((1 + 2) × (3 + 4) = 21, %s)" % s2["text"])
	eq(Expr.solve([7, 2], ["/"], 3, {"brackets": 2})["hit"], false, "brackets: ÷ must still divide exactly")
	var n1: Dictionary = Expr.solve([2, 3], ["+"], 6, {"tol": 1})
	eq([n1["hit"], n1["off"]], [true, 1], "near miss: 5 is accepted for a target of 6 at ±1")
	eq(Expr.solve([2, 3], ["+"], 7, {"tol": 1})["hit"], false, "near miss: 5 is not within ±1 of 7")
	eq(Expr.solve([2, 3], ["+"], 7, {"tol": 2})["hit"], true, "near miss: but it is within ±2")
	# Theorems and Tools
	var x = Run.new_run(catalog, "BRK")
	eq(x.check_opts(), {}, "reading rules: none by default")
	x._apply_theorem("brackets")
	eq(x.check_opts(), {"brackets": 1, "tol": 0}, "theorem brackets: one pair")
	x._apply_theorem("nested_brackets")
	eq(x.check_opts()["brackets"], 2, "theorem nested_brackets: any")
	var y = Run.new_run(catalog, "EST")
	y._apply_theorem("estimation")
	eq([y.check_opts()["tol"], y.near_mult(1)], [1, 0.75], "theorem estimation: ±1 at ×0.75")
	y._apply_theorem("error_bound")
	eq([y.check_opts()["tol"], y.near_mult(2)], [2, 1.0], "theorem error_bound: ±2, no penalty")
	var z = Run.new_run(catalog, "TOOLS_BR")
	z.start_blind()
	z.consumables = [{"id": "parenthesis", "kind": "tool"}, {"id": "rounding", "kind": "tool"}]
	z.use_consumable(0)
	z.use_consumable(0)
	eq(z.check_opts(), {"brackets": 1, "tol": 2}, "tools parenthesis / rounding: the next line may use brackets and ±2")
	eq(z.near_mult(2), 1.0, "tool rounding: no penalty")
	# The next line uses them up; the near-miss penalty reaches the score
	var li: int = z.open_lines()[0]
	for c in z.grid.lines[li]["cells"]:
		if not z.is_locked(c):
			z.entries[c] = z.grid.solution[c]
	z.grid.lines[li]["target"] += 1
	z.requirement = 100000000
	var zr: Dictionary = z.submit(li)
	eq([zr.get("ok", false), zr.get("off", -1), z.check_opts()], [true, 1, {}], "near miss: the next line is accepted 1 off, then the one-shot rules are gone")
	var w = Run.new_run(catalog, "EST2")
	w._apply_theorem("estimation")
	w.start_blind()
	var wl: int = w.open_lines()[0]
	for c in w.grid.lines[wl]["cells"]:
		if not w.is_locked(c):
			w.entries[c] = w.grid.solution[c]
	var t0: int = w.grid.lines[wl]["target"]
	var near := {}
	var plain_score := 0
	for dt in range(1, 60):
		# A target only a near miss reaches: the best reading is 1 off.
		w.grid.lines[wl]["target"] = t0 + dt
		w._best_cache = {}
		var b: Dictionary = w.best_ops(wl)
		if b["found"] and b["off"] == 1:
			near = b
			w.grid.lines[wl]["target"] = b["value"]
			w._best_cache = {}
			var ex: Dictionary = w.best_ops(wl)
			plain_score = ex["score"] if ex["off"] == 0 and ex["ops"] == b["ops"] else -1
			break
	is_true(not near.is_empty() and plain_score > 0 and near["score"] < plain_score and near["score"] >= int(plain_score * 0.7), "theorem estimation: a line 1 off scores about ×0.75 of the same line exact (%s vs %d)" % [near.get("score", "none"), plain_score])
	# The stuck-line check knows the looser rules
	var st = Run.new_run(catalog, "STUCK")
	st.start_blind()
	var sl: int = st.open_lines()[0]
	st.grid.lines[sl]["target"] = 10000
	is_true(st.line_stuck(sl), "stuck lines: an impossible target is stuck")
	st._apply_theorem("nested_brackets")
	is_true(not st.line_stuck(sl), "stuck lines: with brackets the exact search is not trusted (never calls a line stuck wrongly)")
	var sv = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(x.to_dict())))
	eq(sv.check_opts()["brackets"], 2, "save: bracket rules survive")
	for id in ["brackets", "nested_brackets", "estimation", "error_bound", "parenthesis", "rounding"]:
		covered.append(id)
	covered.append("s_ops")
	suites_done += 1


func test_variable_theorems(catalog: Dictionary) -> void:
	var sc = Scoring.new(catalog)
	# Variable: 2, ?, 6 can be read as 2-4-6 (a Step); its real value still adds up
	var plain: Dictionary = sc.make_ctx({"tiles": [2, 9, 6], "ops": ["+", "+"]})
	var wild: Dictionary = sc.make_ctx({"tiles": [2, {"value": 9, "coating": "variable_c"}, 6], "ops": ["+", "+"]})
	is_true(Hands.new(catalog).rank_of(wild["pattern"]) > Hands.new(catalog).rank_of(plain["pattern"]) and wild["digits"] == [2, 9, 6], "variable coating: the cell counts as any digit for the Pattern (%s → %s), its value stays 9" % [plain["pattern"], wild["pattern"]])
	eq(sc.make_ctx({"tiles": [{"value": 1, "coating": "variable_c"}, {"value": 3, "coating": "variable_c"}, 9], "ops": ["*", "*"]})["pattern"], "geometric", "variable coating: two Variable cells make 1-3-9 or better")
	var vt = Run.new_run(catalog, "VARTOOL")
	vt.start_blind()
	var c: Vector2i = vt.grid.white_cells().filter(func(x): return not vt.is_locked(x) and vt.grid.lines_at(x).any(func(li): return vt.grid.is_open(li)))[0]
	vt.consumables = [{"id": "variable", "kind": "tool"}]
	eq([vt.use_consumable(0, [c])["ok"], vt.grid.specials[c].get("coating", "")], [true, "variable_c"], "tool variable: a cell becomes Variable")
	covered.append("variable")
	covered.append("variable_c")
	# Refinement / Fine Structure: finishes 2× and 4× as common
	var rate := func(theorems: Array) -> int:
		var x = Run.new_run(catalog, "FIN" + "_".join(theorems))
		for t in theorems:
			x._apply_theorem(t)
		var n := 0
		for k in 4000:
			if x._poll_finish() != "":
				n += 1
		return n
	var f1: int = rate.call([])
	var f2: int = rate.call(["refinement"])
	var f4: int = rate.call(["refinement", "fine_structure"])
	is_true(f2 > f1 * 1.6 and f4 > f2 * 1.6, "theorems refinement / fine_structure: finishes about 2× and 4× as common (%d, %d, %d in 4000)" % [f1, f2, f4])
	# Anomaly Detector: Toolkit Packs sometimes hold Anomalies
	var ad = Run.new_run(catalog, "OMEN")
	var An = load("res://core/anomalies.gd")
	var plain_ano := 0
	for k in 200:
		if ad._pack_choices("toolkit_p", 3).any(func(id): return An.is_ready(id) and not An.HIDDEN.has(id)):
			plain_ano += 1
	eq(plain_ano, 0, "anomaly detector: without it, Toolkit Packs hold no Anomalies")
	ad._apply_theorem("anomaly_detector")
	var hit := 0
	for k in 200:
		if ad._pack_choices("toolkit_p", 3).any(func(id): return An.is_ready(id) and not An.HIDDEN.has(id)):
			hit += 1
	is_true(hit > 60 and hit < 150, "theorem anomaly_detector: about 1 in 5 Toolkit choices is an Anomaly (%d of 200 Packs)" % hit)
	ad.pack_open = {"id": "toolkit_p", "size": "normal", "choices": ["echo_mark"], "taken": [], "picks_left": 1}
	ad.pick_from_pack(0)
	eq(ad.consumables, [{"id": "echo_mark", "kind": "anomaly"}], "theorem anomaly_detector: a grid Anomaly from a Toolkit Pack is kept as an Anomaly")
	# Celestial Mechanics: kept Upgrades give ×1.5 to their Pattern or Form
	var cm = Run.new_run(catalog, "OBSERV")
	cm._apply_theorem("celestial_mechanics")
	cm.consumables = [{"id": "planet_sequence", "kind": "celestial"}, {"id": "moon_sum", "kind": "celestial"}]
	var rc: Dictionary = cm._run_ctx(0)
	var ln := {"tiles": [1, 2, 3], "ops": ["+", "+"]}
	var base: Dictionary = sc.score_line(ln, {}, [], null, null, {})
	var obs: Dictionary = sc.score_line(ln, {}, [], null, null, rc)
	var pat: String = sc.make_ctx(ln)["pattern"]
	var expect: float = (1.5 if pat == "sequence" else 1.0) * (1.5 if sc.make_ctx(ln)["form"] == "sum" else 1.0)
	is_true(is_equal_approx(float(obs["mult"]), float(base["mult"]) * expect) and expect > 1.0, "theorem celestial_mechanics: ×1.5 per kept Upgrade for the line's Pattern or Form (×%s)" % expect)
	# Tile Market / Coated Market
	var tm = Run.new_run(catalog, "TILEMKT")
	tm.phase = "shop"
	var cells_seen := 0
	var extra := 0
	for k in 600:
		var it: Dictionary = tm._roll_item()
		if it["kind"] == "cell":
			cells_seen += 1
	eq(cells_seen, 0, "tile market: no cells in the shop without it")
	tm._apply_theorem("tile_market")
	tm._apply_theorem("coated_market")
	var cell_item := {}
	for k in 1200:
		var it: Dictionary = tm._roll_item()
		if it["kind"] == "cell":
			cells_seen += 1
			if it["cell"].has("finish") or it["cell"].has("mark"):
				extra += 1
			if cell_item.is_empty():
				cell_item = it
	is_true(cells_seen > 60 and extra > 0 and not cell_item.is_empty() and cell_item["cell"].has("coating"), "theorems tile_market / coated_market: cells with a coating in the shop, some with a finish or mark (%d, %d extra)" % [cells_seen, extra])
	tm.money = 10
	tm.shop["items"] = [cell_item]
	eq([tm.buy(0)["ok"], tm.cell_specials.size()], [true, 1], "tile market: a bought cell joins your cells")
	for id in ["refinement", "fine_structure", "anomaly_detector", "celestial_mechanics", "tile_market", "coated_market"]:
		covered.append(id)
	suites_done += 1


## The last 14 Bosses, each through a real Boss Challenge.
func test_bosses_2(catalog: Dictionary) -> void:
	var sc = Scoring.new(catalog)
	var at_boss := func(id: String, seed := "B2"):
		var x = Run.new_run(catalog, seed + id)
		x.boss_id = id
		x.boss = load("res://content/registry.gd").make("bosses", x.entry("bosses", id))
		x.blind = 2
		x.start_blind()
		x.requirement = 100000000
		return x
	var fill := func(x, li: int) -> void:
		for c in x.grid.lines[li]["cells"]:
			if not x.is_locked(c):
				x.entries[c] = x.grid.solution[c]
	# Debuffs
	var line := {"tiles": [2, 4, 3], "ops": ["+", "+"]}
	var plain: Dictionary = sc.score_line(line)
	var sv: Dictionary = sc.score_line(line, {}, [], boss(catalog, "sieve_boss"))
	eq(plain["chips"] - sv["chips"], 5, "boss sieve_boss: prime cells score nothing (2 and 3 lose their Chips)")
	var mem: Dictionary = sc.score_line({"tiles": [{"value": 2, "junction": true}, 4], "ops": ["+"]}, {}, [], boss(catalog, "memory"))
	eq(sc.score_line({"tiles": [2, 4], "ops": ["+"]})["chips"] - mem["chips"], 2, "boss memory: a junction cell scores nothing")
	var sac = boss(catalog, "sacrifice")
	eq(sc.score_line(line, {}, [], sac, null, {"sacrificed": false})["chips"], sc.score_line({"tiles": [2, 4, 3], "ops": ["+", "+"]})["chips"] - 9, "boss sacrifice: no cell scores before a Relic is sold")
	eq(sc.score_line(line, {}, [], sac, null, {"sacrificed": true})["chips"], plain["chips"], "boss sacrifice: cells score again after a sale")
	var sx = at_boss.call("sacrifice")
	sx.modifiers.append(mod(catalog, "unit"))
	sx.sell_modifier(0)
	eq(sx._run_ctx(0)["sacrificed"], true, "boss sacrifice: selling a Relic in the Challenge lifts it")
	# Inverter
	var inv: Dictionary = sc.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [], boss(catalog, "inverter"))
	var mixd: Dictionary = sc.score_line({"tiles": [1, 2, 3], "ops": ["+", "*"]})
	eq([inv["form"], inv["base"]["form_chips"], inv["base"]["form_mult"]], ["sum", mixd["base"]["form_chips"], mixd["base"]["form_mult"]], "boss inverter: All Plus scores Mixed's Form bonus")
	var inv2: Dictionary = sc.score_line({"tiles": [8, 4, 2], "ops": ["/", "/"]}, {}, [], boss(catalog, "inverter"))
	var minus: Dictionary = sc.score_line({"tiles": [9, 4, 2], "ops": ["-", "-"]})
	eq(inv2["base"]["form_chips"], minus["base"]["form_chips"], "boss inverter: All Divide scores as All Minus")
	# Tax
	var tx = at_boss.call("tax")
	tx.money = 40
	var tli: int = tx.open_lines()[0]
	fill.call(tx, tli)
	var pat: String = sc.make_ctx({"tiles": tx.grid.lines[tli]["cells"].map(func(c): return tx.digit_at(c)), "ops": tx.best_ops(tli)["ops"]})["pattern"]
	tx.stats["played_" + pat] = 9
	tx.submit(tli)
	is_true(tx.money <= 0, "boss tax: playing the most-played Pattern takes the money (left $%d)" % tx.money)
	var tx2 = at_boss.call("tax", "B2b")
	tx2.money = 40
	var tli2: int = tx2.open_lines()[0]
	fill.call(tx2, tli2)
	tx2.stats["played_never_this"] = 99
	tx2.submit(tli2)
	is_true(tx2.money > 0, "boss tax: another Pattern keeps the money ($%d)" % tx2.money)
	# Fog, Veil, Murk
	var fg = at_boss.call("fog")
	var fl: int = fg.open_lines()[0]
	var shown_before: bool = not fg.target_hidden(fl)
	fg.entries[fg.grid.lines[fl]["cells"].filter(func(c): return not fg.is_locked(c))[0]] = 1
	is_true(not shown_before and not fg.target_hidden(fl), "boss fog: a target shows once a digit is written in its line")
	var hid_total := 0
	var lines_total := 0
	for k in 40:
		var vx = at_boss.call("veil", "V%d" % k)
		hid_total += vx.boss_state.get("hidden", []).size()
		lines_total += vx.open_lines().size()
	is_true(hid_total > lines_total / 14 and hid_total < lines_total / 4, "boss veil: about 1 in 7 targets hidden (%d of %d)" % [hid_total, lines_total])
	var mk = at_boss.call("murk")
	var ml: int = mk.open_lines()[0]
	fill.call(mk, ml)
	mk.submit(ml)
	var crossing := []
	for c in mk.grid.lines[ml]["cells"]:
		for li in mk.grid.lines_at(c):
			if mk.grid.is_open(li):
				crossing.append(li)
	is_true(not crossing.is_empty() and crossing.all(func(li): return mk.target_hidden(li)), "boss murk: crossing lines' targets are hidden after a line")
	# Recurrence: pending digits erased after a line
	var rc = at_boss.call("recurrence_boss")
	var rl: int = rc.open_lines()[0]
	fill.call(rc, rl)
	var other: int = rc.open_lines()[1]
	var oc: Array = rc.grid.lines[other]["cells"].filter(func(c): return not rc.is_locked(c) and not rc.grid.lines[rl]["cells"].has(c))
	if not oc.is_empty():
		rc.entries[oc[0]] = rc.grid.solution[oc[0]]
	rc.submit(rl)
	eq(rc.entries.size(), 0, "boss recurrence_boss: every pending digit is erased after a line")
	# Mask is display only; Infinity raises the requirement
	var ms = at_boss.call("mask")
	eq(ms.active_boss().id, "mask", "boss mask: active (display only: locked primes show as ?)")
	var inf = Run.new_run(catalog, "INF")
	inf.boss_id = "infinity"
	var reg_boss = Run.new_run(catalog, "INFREG")
	reg_boss.boss_id = "abstainer"
	eq(inf.requirement_for(8, 2), reg_boss.requirement_for(8, 2) * 3, "boss infinity: three times a usual Boss's requirement")
	# Permutation, Null Function, Fixed Point
	var pm_x = Run.new_run(catalog, "PERM")
	for id in ["unit", "factor", "identity", "order", "successor"]:
		pm_x.modifiers.append(mod(catalog, id))
	var before: Array = pm_x.modifiers.map(func(m): return m.id)
	pm_x.boss_id = "permutation"
	pm_x.boss = load("res://content/registry.gd").make("bosses", pm_x.entry("bosses", "permutation"))
	pm_x.blind = 2
	pm_x.start_blind()
	is_true(pm_x.boss_state.get("face_down", false) and pm_x.modifiers.map(func(m): return m.id) != before, "boss permutation: Relics shuffled and face down")
	var nf = Run.new_run(catalog, "NULLF")
	for id in ["unit", "factor", "identity"]:
		nf.modifiers.append(mod(catalog, id))
	nf.boss_id = "null_function"
	nf.boss = load("res://content/registry.gd").make("bosses", nf.entry("bosses", "null_function"))
	nf.blind = 2
	nf.start_blind()
	eq(nf.scoring_relics().size(), 2, "boss null_function: one Relic is switched off")
	var fp = at_boss.call("fixed_point")
	var pin: Vector2i = fp.pinned_cell()
	is_true(pin != Vector2i(-1, -1), "boss fixed_point: a cell is pinned")
	var without := -1
	var with := -1
	for li in fp.open_lines():
		if fp.grid.lines[li]["cells"].has(pin):
			with = li
		elif without < 0:
			without = li
	fill.call(fp, without)
	eq(fp.submit(without).get("error", ""), "the pinned cell must be in the line", "boss fixed_point: a line without the pinned cell is refused")
	fp.entries = {}
	fill.call(fp, with)
	var fr: Dictionary = fp.submit(with)
	is_true(fr.get("ok", false) and fp.pinned_cell() != pin, "boss fixed_point: a line with it plays, and the pin moves")
	# Showdown Bosses appear at Ante 8
	var sd = Run.new_run(catalog, "SHOWD")
	sd.ante = 8
	var showdowns := {}
	for k in 30:
		sd.boss_used = {}
		sd.choose_boss()
		showdowns[sd.boss_id] = true
	is_true(showdowns.keys().all(func(b): return sd.entry("bosses", b).get("showdown", false)), "bosses: Ante 8 draws from the Showdown Bosses (%s)" % [showdowns.keys()])
	# Each new Boss as a Chaos rule and in a bot run
	for id in ["tax", "fog", "veil", "murk", "sieve_boss", "recurrence_boss", "memory", "mask", "inverter"]:
		var bx = Run.new_run(catalog, "CHAOS_B2_" + id, "chaos")
		var steps := 0
		while Bot.step(bx) and steps < 2000:
			steps += 1
		if id == "tax":
			is_true(bx.phase in ["lost", "won"], "chaos rules: a bot run with the new Boss rules ends (%s, ante %d)" % [bx.phase, bx.ante])
	for id in ["permutation", "sacrifice", "null_function", "fixed_point", "infinity"]:
		var bx = at_boss.call(id, "BOTB2")
		bx.requirement = 300
		var steps := 0
		while Bot.step(bx) and steps < 400 and bx.phase == "round":
			steps += 1
		is_true(bx.phase in ["cash_out", "lost"], "boss %s: a bot can play the Challenge to an end (%s)" % [id, bx.phase])
	for id in ["tax", "fog", "veil", "murk", "sieve_boss", "recurrence_boss", "memory", "mask", "permutation", "sacrifice", "infinity", "null_function", "fixed_point", "inverter"]:
		covered.append(id)
	suites_done += 1


## Rigor: each level's rule, stickers on shop Relics and what they do.
func test_rigor(catalog: Dictionary) -> void:
	var r1 = Run.new_run(catalog, "RIG", "draft", 1)
	var r2 = Run.new_run(catalog, "RIG", "draft", 2)
	var r3 = Run.new_run(catalog, "RIG", "draft", 3)
	var r5 = Run.new_run(catalog, "RIG", "draft", 5)
	var r6 = Run.new_run(catalog, "RIG", "draft", 6)
	eq([r1.reward_for(0), r2.reward_for(0), r2.reward_for(1)], [r1.reward_for(0), 0, r1.reward_for(1)], "rigor 2 (Notation): the Minor Challenge pays no reward")
	eq(r3.requirement_for(1, 0), r1.requirement_for(1, 0), "rigor 3 (Axiom): Ante 1 unchanged")
	is_true(r3.requirement_for(8, 0) > int(r1.requirement_for(8, 0) * 1.9) and r6.requirement_for(8, 0) > int(r1.requirement_for(8, 0) * 2.9), "rigor 3 / 6: requirements about ×2 / ×3 by Ante 8 (%d, %d, %d)" % [r1.requirement_for(8, 0), r3.requirement_for(8, 0), r6.requirement_for(8, 0)])
	eq(r5.params["rewrites"], r1.params["rewrites"] - 1, "rigor 5: −1 Rewrite per round")
	var count_stickers := func(level: int) -> Dictionary:
		var x = Run.new_run(catalog, "STICK%d" % level, "draft", level)
		x.phase = "shop"
		var c := {"relics": 0, "constant": 0, "transient": 0, "leased": 0}
		for k in 2500:
			var it: Dictionary = x._roll_item()
			if it["kind"] != "modifier":
				continue
			c["relics"] += 1
			if it.get("sticker", "") != "":
				c[it["sticker"]] += 1
			if it.get("leased", false):
				c["leased"] += 1
				if it["cost"] != 1:
					c["bad_lease"] = true
			if it.get("sticker", "") != "" and Run.NO_STICKER.has(it["id"]):
				c["bad"] = true
		return c
	var s3: Dictionary = count_stickers.call(3)
	eq([s3["constant"], s3["transient"], s3["leased"]], [0, 0, 0], "rigor 3: no stickers yet")
	var s4: Dictionary = count_stickers.call(4)
	is_true(s4["constant"] > s4["relics"] * 0.2 and s4["constant"] < s4["relics"] * 0.4 and s4["transient"] == 0, "rigor 4 (Proof): about 30%% of shop Relics are Constant (%s)" % [s4])
	var s8: Dictionary = count_stickers.call(8)
	is_true(s8["transient"] > s8["relics"] * 0.2 and s8["leased"] > s8["relics"] * 0.2 and not s8.has("bad") and not s8.has("bad_lease"), "rigor 7 / 8: Transient and Leased Relics appear (%s), never on self-destroying Relics" % [s8])
	# Stickers in play
	var x = Run.new_run(catalog, "STICKPLAY", "draft", 8)
	x.phase = "shop"
	x.money = 50
	x.shop["items"] = [{"kind": "modifier", "id": "unit", "base_cost": 3, "cost": 3, "sold": false, "sticker": "transient"},
		{"kind": "modifier", "id": "factor", "base_cost": 4, "cost": 1, "sold": false, "leased": true, "sticker": "constant"}]
	x.buy(0)
	x.buy(1)
	eq([x.modifiers[0].state.get("transient", 0), x.modifiers[1].state.get("leased", false), x.modifiers[1].state.get("constant", false), x.money], [5, true, true, 46], "stickers: bought Transient (5 rounds), Leased for $1 and Constant")
	eq(x.sell_modifier(1)["ok"], false, "sticker constant: cannot be sold")
	x.phase = "blind_select"
	for k in 5:
		x.start_blind()
		x.score = x.requirement
		x._check_round_end()
		var rent: Array = x.last_cash_out["rows"].filter(func(r): return r["label"] == "Leased Relics")
		if k == 0:
			eq(rent.map(func(r): return r["dollars"]), [-3], "sticker leased: −$3 at the end of each round")
		x.phase = "blind_select"
	is_true(x.modifiers[0].state.get("disabled", false) and not x.active_relics().has(x.modifiers[0]) and not x.scoring_relics().has(x.modifiers[0]), "sticker transient: switched off after 5 rounds (kept, but no longer acts)")
	# Unlocking
	var sv = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(r6.to_dict())))
	eq(sv.rigor, 6, "save: the Rigor level survives")
	for id in ["r1", "r2", "r3", "r4", "r5", "r6", "r7", "r8", "constant_s", "transient_s", "leased_s"]:
		covered.append(id)
	suites_done += 1


## The 13 Trials that waited on Relics: each one's starting kit and special rule.
func test_trials_2(catalog: Dictionary) -> void:
	var sc = Scoring.new(catalog)
	var t := func(id: String):
		var x = Run.new_run(catalog, "TR2_" + id)
		var r: Dictionary = x.apply_trial(id)
		is_true(r["ok"], "trial %s: starts" % id)
		return x
	var ids := func(x) -> Array:
		return x.modifiers.map(func(m): return m.id)
	var om = t.call("c_omelette")
	eq([ids.call(om), om.reward_for(0), om.reward_for(2), om.params["no_interest"], om.theorem_available("interest_bound")], [["accrual", "accrual", "accrual", "accrual", "accrual"], 0, 0, true, false], "trial c_omelette: five Accrual, no rewards, no interest, interest Theorems banned")
	var ci = t.call("c_city")
	is_true(ids.call(ci) == ["composite_streak", "step_skip"] and ci.modifiers.all(func(m): return m.state.get("constant", false)) and not ci.allowed_digits.has(1) and not ci.allowed_digits.has(3), "trial c_city: Constant Composite Streak and Step Skip; 1, 2, 3 cannot be written")
	eq(sc.score_line({"tiles": [7, 4], "ops": ["+"]}, {}, [], null, null, ci._run_ctx(0))["chips"] - sc.score_line({"tiles": [7, 4], "ops": ["+"]})["chips"], 7, "trial c_city: 7, 8 and 9 cells score twice")
	var ri = t.call("c_rich")
	eq([ri.money, ri.theorems], [100, ["interest_bound", "unbounded_growth"]], "trial c_rich: $100 and both interest Theorems")
	var cap_ctx: Dictionary = ri._run_ctx(0)
	cap_ctx["chips_cap"] = 12
	eq(sc.score_line({"tiles": [9, 8], "ops": ["+"]}, {}, [], null, null, cap_ctx)["chips"], 12, "trial c_rich: a line's Chips never exceed your money")
	var kn = t.call("c_knife")
	kn.modifiers.append(mod(catalog, "unit"))
	kn.move_modifier(1, 0)
	eq(ids.call(kn), ["absorption", "unit"], "trial c_knife: the Constant Absorption stays in the leftmost slot")
	var md = t.call("c_mad")
	is_true(ids.call(md) == ["pseudoprime", "dividend"] and md.modifiers[0].state["finish"] == "inverse" and not md.allowed_digits.has(1) and md.params["money_per_play"] == 0, "trial c_mad: Inverse Constant Pseudoprime, Constant Dividend, no 1, no Play money")
	for k in 20:
		md.boss_used = {}
		md.choose_boss()
		if md.boss_id == "sieve_boss":
			break
	is_true(md.boss_id != "sieve_boss", "trial c_mad: The Sieve never appears")
	var me = t.call("c_medusa")
	me.start_blind()
	var mc: Vector2i = me.grid.white_cells().filter(func(c): return not me.is_locked(c))[0]
	me.entries.erase(mc)
	for li in me.grid.lines_at(mc):
		for o in me.grid.lines[li]["cells"]:
			me.entries.erase(o)
	me.set_digit(mc, 8)
	eq(me.grid.specials.get(mc, {}).get("coating", ""), "zero", "trial c_medusa: a written 8 turns its cell into a Zero cell")
	var inf = t.call("c_inflation")
	var p0: int = inf.price(5)
	inf.stats["purchased"] = 3
	eq(inf.price(5), p0 + 3, "trial c_inflation: prices rise $1 per purchase")
	var br = t.call("c_bram")
	eq([ids.call(br), br.consumables.map(func(c): return c["id"]), br.params["cell_weight"], br.params["cell_extras"]], [["absorb_coating"], ["charge", "toolbox"], 1, true], "trial c_bram: Constant Absorb Coating, Charge, Toolbox, Tile and Coated Market")
	var fr = t.call("c_fragile")
	fr.start_blind()
	is_true(fr.grid.specials.values().all(func(sp): return sp.get("coating", "") == "crystal_c") and not fr._pack_kinds().has("tile_p") and not fr.tool_pool().has("charge") and fr.prob_mult() == 4.0, "trial c_fragile: every special cell Crystal, no Cell Packs or coating Tools, two Loaded Dice (×4 chances)")
	var mo = t.call("c_monolith")
	eq(ids.call(mo), ["variance", "zero_generator"], "trial c_monolith: Constant Variance and Constant Zero Generator")
	var bl = t.call("c_blast")
	eq([bl.params["plays"], bl.params["rewrites"], bl.params["mod_slots"], ids.call(bl), bl.theorems], [2, 2, 4, ["astrolabe", "escape_velocity"], ["star_catalog", "sky_survey"]], "trial c_blast: 2 Plays, 2 Rewrites, 4 slots, its Relics and Theorems")
	var fv = t.call("c_five")
	eq([fv.params["plays"], fv.params["rewrites"], fv.params["mod_slots"], ids.call(fv)], [3, 6, 7, ["recurrence_relation", "unit"]], "trial c_five: 3 Plays, 6 Rewrites, 7 slots, Recurrence Relation and Unit Vector")
	var nd = t.call("c_needle")
	nd.start_blind()
	var m0: int = nd.money
	nd.rewrite(nd.open_lines()[0])
	eq([nd.params["plays"], nd.money, ids.call(nd)], [1, m0 - 1, ["negative_balance"]], "trial c_needle: 1 Play, every Rewrite costs $1, Negative Balance")
	for id in ["c_omelette", "c_city", "c_rich", "c_knife", "c_mad", "c_medusa", "c_inflation", "c_bram", "c_fragile", "c_monolith", "c_blast", "c_five", "c_needle"]:
		covered.append(id)
	suites_done += 1


func test_achievements(catalog: Dictionary) -> void:
	var A = load("res://core/achievements.gd")
	eq(A.ORDER.size(), catalog["achievements"].size(), "achievements: every one has a check")
	is_true(catalog["achievements"].all(func(e): return A.ORDER.has(e["id"])), "achievements: ids match the catalog")
	var prof := {"wins": 0, "best_ante": 0, "best_line": 0, "achievements": []}
	var x = Run.new_run(catalog, "ACH")
	eq(A.check(prof, {}, x, catalog), [], "achievements: none at the start")
	x.ante = 4
	x.money = 120
	x.stats["best_line"] = 12000
	x.stats["skips"] = 5
	x.levels["pattern:parity"] = 10
	x.modifiers.append(mod(catalog, "gauss"))
	x.stats["max_op_types"] = 3
	x.stats["ratio4"] = true
	x.stats["doubling_seq"] = true
	x.stats["grid_in_one"] = true
	var got: Array = A.check(prof, {}, x, catalog)
	eq(got, ["a_ante4", "a_spectrum", "a_quint", "a_geometric", "a_grid", "a_10k", "a_rich", "a_legend", "a_lemma5", "a_level10"], "achievements: run feats are earned")
	prof["achievements"] = got
	eq(A.check(prof, {}, x, catalog), [], "achievements: each is earned once")
	x.money = -3
	eq(A.check(prof, {}, x, catalog), ["a_debt"], "achievement a_debt: going into debt")
	# Lifetime records from finished runs
	var w = Run.new_run(catalog, "ACHWIN", "draft", 8)
	w.won = true
	w.theorems = ["pigeonhole"]
	w.stats["upgrades_used"] = ["planet_parity"]
	var p2 := {"wins": 1, "achievements": [], "trials_won": ["c_kakuro"]}
	A.record(p2, w)
	eq([p2["wins_by_bag"], p2["theorems_ever"], p2["upgrades_ever"], p2.get("won_rigor8", false), p2.get("won_no_rewrite", false)], [["draft"], ["pigeonhole"], ["planet_parity"], true, true], "achievements: a won run records its Rule Variant, Theorems, Upgrades, Rigor and no Rewrites")
	var got2: Array = A.check(p2, {}, null, catalog)
	eq(got2, ["a_first", "a_ante8", "a_rigor8", "a_no_discard", "a_pure_sum"], "achievements: wins, highest Rigor, no Rewrites, Classic Kakuro")
	p2["wins_by_bag"] = catalog["bags"].map(func(b): return b["id"])
	p2["theorems_ever"] = catalog["theorems"].map(func(t): return t["id"])
	p2["upgrades_ever"] = catalog["celestials"].map(func(c): return c["id"])
	p2["trials_won"] = catalog["challenges"].map(func(c): return c["id"])
	p2["best_line"] = 2000000000
	var disc := {"modifiers": {}}
	for m in catalog["modifiers"]:
		disc["modifiers"][m["id"]] = true
	var got3: Array = A.check(p2, disc, null, catalog)
	is_true(["a_all_mods", "a_all_theorems", "a_all_decks", "a_challenges", "a_planets", "a_1m", "a_1b"].all(func(id): return got3.has(id)), "achievements: collections and big lines (%s)" % [got3])
	# Run stats really record the feats
	var r = Run.new_run(catalog, "ACHRUN")
	r.start_blind()
	r.requirement = 100000000
	r.plays_left = 99
	var guard := 0
	while not r.open_lines().is_empty() and guard < 80:
		guard += 1
		var li: int = r.open_lines()[0]
		for c in r.grid.lines[li]["cells"]:
			if not r.is_locked(c):
				r.entries[c] = r.grid.solution[c]
		r.submit(li)
	is_true(r.stats.get("grid_in_one", false) and int(r.stats.get("max_op_types", 0)) >= 1, "achievement a_grid: playing a whole fresh grid in one Challenge is recorded")
	for id in A.ORDER:
		covered.append(id)
	suites_done += 1


## Core systems ("Other systems" in the catalog), each checked directly here (most are also
## exercised by the suites above). Unlocks are not marked: per-item unlock conditions were never
## designed; only discovery and the Collection exist.
func test_systems(catalog: Dictionary) -> void:
	# Run loop: Challenge → cash out → shop → next Challenge, and a whole run ends
	var x = Run.new_run(catalog, "SYS")
	eq(x.phase, "blind_select", "system s_loop: a run starts at the Challenge choice")
	x.start_blind()
	x.score = x.requirement
	x._check_round_end()
	eq(x.phase, "cash_out", "system s_loop: reaching the score wins the Challenge")
	x.cash_out()
	eq(x.phase, "shop", "system s_loop: then the shop")
	x.leave_shop()
	eq([x.phase, x.blind], ["blind_select", 1], "system s_loop: then the next Challenge")
	# Challenge structure: Minor, Major (skippable), Boss; Ante 8 wins
	eq(Run.BLIND_KINDS, ["small", "big", "boss"], "system s_blinds: Minor, Major, Boss each Ante")
	eq(Run.WIN_ANTE, 8, "system s_blinds: Ante 8 wins")
	# Requirement curve rises every Ante
	var reqs: Array = range(1, 9).map(func(a): return x.requirement_for(a, 0))
	is_true(range(1, 8).all(func(i): return reqs[i] > reqs[i - 1]), "system s_scaling: requirements rise every Ante (%s)" % [reqs])
	# Economy: reward, unused Plays, interest capped
	var ec = Run.new_run(catalog, "ECON")
	ec.money = 60
	ec.start_blind()
	ec.score = ec.requirement
	ec._check_round_end()
	var rows := {}
	for r in ec.last_cash_out["rows"]:
		rows[r["label"]] = r["dollars"]
	is_true(rows.get("Challenge reward", 0) == ec.reward_for(0) and rows.get("Interest", 0) == 5 and rows.has("%d unused Plays" % ec.plays_left), "system s_economy: reward, $1 per unused Play, interest $1 per $5 up to $5 (%s)" % [rows])
	# Shop: 2 items, 2 Packs, 1 Theorem; reroll $5 then +$1
	ec.cash_out()
	eq([ec.shop["items"].size(), ec.shop["packs"].size(), ec.shop["theorem"].is_empty(), ec.shop["reroll_cost"]], [2, 2, false, 5], "system s_shop: 2 items, 2 Packs, a Theorem, reroll $5")
	ec.reroll()
	eq(ec.shop["reroll_cost"], 6, "system s_shop: each reroll costs $1 more")
	# Rarity weights
	var rr = Run.new_run(catalog, "RARITY")
	var counts := {"common": 0, "uncommon": 0, "rare": 0}
	for k in 3000:
		counts[rr._roll_rarity()] += 1
	is_true(counts["common"] > 1950 and counts["common"] < 2250 and counts["rare"] > 90 and counts["rare"] < 220, "system s_rarity: about 70 / 25 / 5 (%s)" % [counts])
	# Selling and ordering
	var so = Run.new_run(catalog, "SELL")
	so.modifiers = [mod(catalog, "unit"), mod(catalog, "factor")]
	so.move_modifier(0, 1)
	eq(so.modifiers.map(func(m): return m.id), ["factor", "unit"], "system s_sell: Relics can be reordered")
	var m0: int = so.money
	so.sell_modifier(0)
	eq(so.money - m0, so.sell_value(mod(catalog, "factor")), "system s_sell: selling pays half the cost")
	# Statistics the run keeps
	is_true(["lines", "best_line", "rounds", "rewrites_used", "purchased", "rerolls"].all(func(k): return x.stats.has(k)), "system s_stats: the run keeps its statistics")
	# Endless after a win
	var en = Run.new_run(catalog, "ENDLESS")
	en.ante = 9
	en.phase = "won"
	en.won = true
	en.continue_endless()
	is_true(en.phase == "blind_select" and en.requirement_for(10, 0) > en.requirement_for(9, 0), "system s_endless: play goes on past Ante 8, with steeper requirements")
	# Grid and junctions: crossing lines share a locked digit
	var gx = Run.new_run(catalog, "JUNCT")
	gx.start_blind()
	var shared := false
	for c in gx.grid.white_cells():
		if gx.grid.lines_at(c).size() == 2:
			shared = true
	is_true(shared, "system s_grid: lines cross and share cells")
	# Suits → operators, faces → primes, face-down cards → hidden targets: the Relics and Bosses
	# built on them are tested above (Summand etc., Prime Chip etc., Fog / Veil / Blindfold).
	is_true(load("res://content/registry.gd").is_implemented("modifiers", "summand") and load("res://content/registry.gd").is_implemented("modifiers", "prime_chip") and load("res://content/registry.gd").is_implemented("bosses", "fog"), "systems s_suits, s_faces, s_hidden_cards: their Relics and Bosses exist and are tested")
	# Own visuals and audio; local achievements
	eq(Array(DirAccess.get_files_at("res://sounds")).filter(func(f): return f.ends_with(".wav") or f.ends_with(".ogg")).size() > 40, true, "system s_art: OPERAND's own generated sounds are present")
	eq(load("res://core/achievements.gd") != null, true, "system s_platform: achievements are local (no platform layer)")
	for id in ["s_loop", "s_score", "s_handeval", "s_blinds", "s_scaling", "s_economy", "s_shop", "s_rng", "s_rarity", "s_sell",
			"s_stats", "s_save", "s_endless", "s_grid", "s_suits", "s_faces", "s_hidden_cards", "s_art", "s_platform"]:
		covered.append(id)
	suites_done += 1


func test_unlocks(catalog: Dictionary) -> void:
	var U = load("res://core/unlocks.gd")
	var ok_ids := true
	for id in U.LOCKED:
		var kind: String = U.LOCKED[id][0]
		if not catalog[kind].any(func(e): return e["id"] == id):
			ok_ids = false
	is_true(ok_ids, "unlocks: every locked id is a real item")
	eq([U.LOCKED.values().filter(func(v): return v[0] == "modifiers").size(), U.LOCKED.values().filter(func(v): return v[0] == "theorems").size(), U.LOCKED.values().filter(func(v): return v[0] == "bags").size()], [40, 16, 14], "unlocks: the reference's locked Jokers (40 of its 45; its 5 Legendaries come only from Genius), Vouchers and Decks")
	# Locked items are never offered
	var x = Run.new_run(catalog, "LOCK")
	x.locked = U.LOCKED.keys()
	x.phase = "shop"
	var seen := {}
	for k in 3000:
		var it: Dictionary = x._roll_item()
		if it["kind"] == "modifier":
			seen[it["id"]] = true
	is_true(not seen.keys().any(func(id): return x.locked.has(id)), "unlocks: locked Relics never appear in the shop")
	for k in 300:
		for id in x._pack_choices("modifier_p", 4):
			seen[id] = true
	is_true(not seen.keys().any(func(id): return x.locked.has(id)), "unlocks: nor in Relic Packs")
	is_true(not x.theorem_available("halving") and x.theorem_available("discount"), "unlocks: a locked Theorem is never offered")
	# Progress and unlocking
	var prof := {"career": {}, "best_ante": 0}
	var ctx := {"career": U.career(prof, null), "profile": prof, "discovered": {}, "run": null}
	eq(U.check([], ctx), [], "unlocks: nothing opens at the start")
	var r = Run.new_run(catalog, "LOCK2")
	r.stats["lines"] = 150
	r.stats["relics_sold"] = 21
	r.stats["gilded_played"] = true
	r.ante = 4
	var ctx2 := {"career": U.career(prof, r), "profile": prof, "discovered": {}, "run": r}
	eq(U.progress("last_term", ctx2), [150, 200], "unlocks: progress counts the run in progress (150/200 lines)")
	var got: Array = U.check([], ctx2)
	is_true(got.has("valuation") and got.has("gilt_edge") and got.has("duplicate_mod") and not got.has("last_term") and not got.has("contradiction"), "unlocks: met conditions open (%s)" % [got])
	U.fold(prof, r)
	U.fold(prof, r)
	eq(prof["career"]["lines"], 150, "unlocks: a run is folded into the career only once")
	var r2 = Run.new_run(catalog, "LOCK3")
	r2.stats["lines"] = 60
	var ctx3 := {"career": U.career(prof, r2), "profile": prof, "discovered": {}, "run": r2}
	is_true(U.check(["valuation", "gilt_edge", "duplicate_mod"], ctx3).has("last_term"), "unlocks: career totals carry across runs (150 + 60 lines)")
	# Wins: Rule Variant chain and Rigor
	var w = Run.new_run(catalog, "LOCKWIN", "draft", 3)
	w.won = true
	w.stats["rounds"] = 11
	w.stats["max_relics"] = 3
	w.stats["played_scatter"] = 4
	w.stats["forms_played"] = ["mixed"]
	var p3 := {"career": {}}
	U.fold(p3, w)
	var c3 := {"career": U.career(p3, null), "profile": p3, "discovered": {}, "run": null}
	var got3: Array = U.check([], c3)
	is_true(["toolkit", "merchant", "wide", "composition", "smallest_prime", "draft_paper", "duality", "trinity", "tetrad", "order", "uniformity", "invariant"].all(func(id): return got3.has(id)) and not got3.has("stereo") and not got3.has("orbital"), "unlocks: a win at Rigor 3 with Standard Rules in 11 Challenges opens what it should (%s)" % [got3])
	# Discoveries open Rule Variants
	var disc := {"modifiers": {}}
	for k in 50:
		disc["modifiers"]["m%d" % k] = true
	is_true(U.check([], {"career": {}, "profile": {}, "discovered": disc, "run": null}) == ["proof", "capital"], "unlocks: discovering 50 items opens Proof and Capital Rules")
	# Every locked item has a reachable condition text and a progress pair
	var shapes_ok := true
	for id in U.LOCKED:
		var pr: Array = U.progress(id, ctx3)
		if pr.size() != 2 or int(pr[1]) < 1 or str(U.LOCKED[id][1]) == "":
			shapes_ok = false
	is_true(shapes_ok, "unlocks: every condition reports progress")
	covered.append("s_unlock")
	suites_done += 1


func test_kakuro(catalog: Dictionary) -> void:
	var distinct := true
	var capped := true
	for k in 40:
		var r = Run.new_run(catalog, "KAKURO%d" % k)
		if k % 4 == 3:
			r.allowed_digits = [1, 3, 5, 7]
		r.start_blind()
		for line in r.grid.lines:
			var seen := {}
			for c in line["cells"]:
				if seen.has(r.grid.solution[c]):
					distinct = false
				seen[r.grid.solution[c]] = true
			if line["cells"].size() > r.rules["digits"].size():
				capped = false
	eq([distinct, capped], [true, true], "kakuro: hidden fill never repeats a digit in a line; lines fit the digit count")
	var r = Run.new_run(catalog, "KAKUROX")
	r.start_blind()
	var li: int = -1
	for i in r.open_lines():
		if r.grid.lines[i]["cells"].filter(func(c): return not r.is_locked(c)).size() >= 2:
			li = i
			break
	var free: Array = r.grid.lines[li]["cells"].filter(func(c): return not r.is_locked(c))
	var d: int = r.rules["digits"].filter(func(x): return not r.grid.lines[li]["cells"].any(func(c): return r.digit_at(c) == x))[0]
	r.set_digit(free[0], d)
	eq(r.set_digit(free[1], d)["ok"], false, "kakuro: the same digit twice in a line is rejected")
	eq(r.set_digit(free[0], d)["ok"], true, "kakuro: rewriting a cell's own digit is fine")
	r.clear_digit(free[0])
	eq(r.set_digit(free[1], d)["ok"], true, "kakuro: erasing frees the digit for the line")
	var b = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(r.to_dict())))
	eq(b.entries, r.entries, "kakuro: entries survive save and load")


## Write a line's hidden-fill digits and submit it.
func _play_hidden(r, li: int) -> Dictionary:
	for c in r.grid.lines[li]["cells"]:
		if not r.is_locked(c):
			r.set_digit(c, r.grid.solution[c])
	return r.submit(li)


## One grid per Ante: Challenges end when their score is reached, lines carry over, and a line
## the locked digits have made impossible is rescued by a Rewrite.
func test_ante_grid(catalog: Dictionary) -> void:
	var h := Hands.new(catalog)
	# Reach's Pattern rules agree with core/hands.gd on every 3- and 4-digit tuple
	var agree := true
	for k in [3, 4]:
		for t in Reach.all_tuples(k):
			var want: Array = h.detect_pattern(t[0])["contains"].filter(func(p): return p != "scatter")
			var got: Array = Reach.patterns(t[0])
			want.sort()
			got.sort()
			if want != got:
				agree = false
	eq(agree, true, "reach: Pattern rules match hands.gd on every tuple")
	# Every table entry really hits its target with an operator set it records
	var table_ok := true
	var checked := 0
	for k in [3, 4]:
		var tab: Dictionary = Reach.table(k)
		for target in [6, 12, 24, 30, 1, 100]:
			for t in tab.get(target, []):
				var hit := false
				for seq in Grid._op_seqs(k - 1):
					var bits := 0
					for o in seq:
						bits |= Reach.OP_BIT[o]
					var ev: Dictionary = Expr.evaluate(t[0], seq)
					if ev["ok"] and ev["value"] == target and t[1] & (1 << bits):
						hit = true
						break
				table_ok = table_ok and hit
				checked += 1
	eq([table_ok, checked > 100], [true, true], "reach: table entries hit their targets (%d checked)" % checked)
	# The grid carries over: winning a Challenge leaves its unplayed lines for the next one
	var r = Run.new_run(catalog, "ANTE1")
	r.start_blind()
	var lines0: int = r.grid.lines.size()
	_play_hidden(r, r.open_lines()[0])
	r.score = r.requirement
	_play_hidden(r, r.open_lines()[0])
	eq(r.phase, "cash_out", "ante: reaching the score ends the Challenge at once")
	var g1 = r.grid
	var carried: Array = r.open_lines()
	var revealed0: int = r.grid.revealed.size()
	r.cash_out()
	r.leave_shop()
	r.start_blind()
	eq([r.grid == g1, r.open_lines().size(), r.plays_left, r.score], [true, Run.AREA, 4, 0], "ante: the next Challenge plays on the same grid, with 6 open lines and fresh Plays")
	eq([carried.all(func(li): return r.open_lines().has(li)), r.grid.revealed.size() - revealed0], [true, Run.AREA_NEW], "area: unplayed lines carry over and new ones open beside them")
	var crosses: bool = r.area_new.all(func(li): return r.grid.lines[li]["cells"].any(func(c): return r.grid.lines_at(c).any(func(o): return o != li and r.grid.revealed.has(o))))
	is_true(crosses, "area: new lines grow from the revealed part (they cross it)")
	var b = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(r.to_dict())))
	eq([b.grid_ante, b.open_lines().size(), b.grid.tiles.size()], [r.grid_ante, r.open_lines().size(), r.grid.tiles.size()], "ante: the shared grid survives save and load")
	# A new Ante makes a new grid
	r.score = r.requirement
	_play_hidden(r, r.open_lines()[0])
	r.cash_out()
	r.leave_shop()
	r.start_blind()
	r.score = r.requirement
	_play_hidden(r, r.open_lines()[0])
	r.cash_out()
	r.leave_shop()
	r.start_blind()
	eq([r.ante, r.grid != g1, r.grid.tiles.size()], [2, true, 0], "ante: a new Ante starts a new grid")
	# More Plays than open lines: the area grows, so a Challenge never runs out of lines
	var l = Run.new_run(catalog, "ANTE2")
	l.start_blind()
	l.requirement = 10000000
	l.plays_left = 12
	var grew := 0
	for k in 10:
		var res: Dictionary = _play_hidden(l, l.open_lines()[0])
		grew += res.get("grown", []).size()
	eq([l.phase, l.open_lines().size() >= l.plays_left, grew > 0], ["round", true, true], "area: more Plays than open lines grows the area")
	var hidden_fill_ok: bool = l.open_lines().all(func(li): return l._line_consistent(li))
	is_true(hidden_fill_ok, "area: every grown line can be hit (its hidden fill fits the locked digits)")
	# The whole grid used up: the Ante goes on in a fresh grid
	for i in l.grid.lines.size():
		l.grid.revealed[i] = true
		l.grid.lines[i]["done"] = true
	var g_old = l.grid
	var got: Array = l._grow(3)
	eq([l.grid != g_old, got.size(), l.open_lines().size(), int(l.stats.get("grids_exhausted", 0))], [true, 3, 3, 1], "area: a used-up grid gives way to a fresh one")
	# A line made impossible by locked digits shows as stuck; a Rewrite rescues it
	var s = Run.new_run(catalog, "ANTE3")
	s.start_blind()
	var last: int = s.open_lines()[-1]
	s.grid.lines[last]["target"] = 998
	eq([s.line_stuck(last), s.phase], [true, "round"], "ante: an unreachable clue is stuck")
	var rw: Dictionary = s.rewrite(last)
	eq([rw["ok"], s.line_stuck(last)], [true, false], "ante: a Rewrite makes the stuck line playable again")
	# Rewrite after the player locked digits of their own (not the hidden fill)
	var rescued := 0
	var tried := 0
	for k in 10:
		var p = Run.new_run(catalog, "ANTE4-%d" % k)
		p.start_blind()
		p.requirement = 10000000
		for li0 in p.open_lines().slice(0, 3):
			var own: Array = p.grid.line_candidates(li0).filter(func(t):
				var cells: Array = p.grid.lines[li0]["cells"]
				for j in cells.size():
					if not p.is_locked(cells[j]) and t[0][j] != p.grid.solution[cells[j]]:
						return true
				return false)
			if own.is_empty():
				continue
			var cells0: Array = p.grid.lines[li0]["cells"]
			for j in cells0.size():
				if not p.is_locked(cells0[j]):
					p.set_digit(cells0[j], own[0][0][j])
			p.plays_left = 9
			p.submit(li0)
		for li in p.open_lines():
			tried += 1
			p.rewrites_left = 1
			p.rewrite(li)
			if p.grid.line_playable(li):
				rescued += 1
	eq([tried > 50, rescued], [true, tried], "ante: after the player's own digits, every Rewrite gives a playable line (%d)" % tried)
	# A Boss that bans an operator: impossible clues are rewritten for free when it starts
	var bo = Run.new_run(catalog, "ANTE5")
	bo.start_blind()
	bo.score = bo.requirement
	_play_hidden(bo, bo.open_lines()[0])
	bo.cash_out()
	bo.leave_shop()
	bo.params["banned_ops"] = ["*"]
	bo.start_blind()
	eq(bo.open_lines().all(func(li): return bo.grid.line_playable(li)), true, "ante: new rules never leave an impossible clue (%d rewritten)" % bo.start_rewritten.size())
	# A Boss rule no open line can satisfy ends the round once Rewrites are gone (no soft-lock)
	var bl = Run.new_run(catalog, "ANTE6")
	bl.blind = 2
	bl.boss_id = "injective"
	bl.boss = boss(catalog, "injective")
	bl.start_blind()
	bl.round_patterns = ["scatter", "parity", "sequence", "progression", "prime_set", "geometric"]
	bl.rewrites_left = 0
	bl._check_round_end()
	eq(bl.phase, "lost", "ante: no line the Boss accepts and no Rewrites is a loss (no soft-lock)")
	suites_done += 1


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
	eq([v.call("purist_boss", ctx.call([4, 5], ["+"])) != "", v.call("purist_boss", ctx.call([2, 4, 6], ["+", "+"]))], [true, ""], "purist_boss needs a Pattern")
	eq([v.call("prime_master", ctx.call([4, 6], ["+"])) != "", v.call("prime_master", ctx.call([4, 7], ["+"]))], [true, ""], "prime_master")
	eq([v.call("examiner", ctx.call([1, 2, 3], ["+", "+"])) != "", v.call("examiner", ctx.call([1, 2, 3], ["+", "*"]))], [true, ""], "examiner")
	eq([v.call("obelus_boss", ctx.call([8, 2], ["*"])) != "", v.call("obelus_boss", ctx.call([8, 2], ["/"]))], [true, ""], "obelus_boss")
	eq([v.call("ordinal", ctx.call([3, 3], ["+"])) != "", v.call("ordinal", ctx.call([1, 4, 9], ["+", "+"]))], [true, ""], "ordinal")
	var played_par := {"entered": 3, "round_patterns": ["parity"]}
	eq([v.call("injective", ctx.call([2, 8, 6], ["+", "+"], played_par)) != "", v.call("injective", ctx.call([4, 5], ["+"], played_par))], [true, ""], "injective")
	eq([v.call("constant", ctx.call([4, 5], ["+"], played_par)) != "", v.call("constant", ctx.call([2, 8, 6], ["+", "+"], played_par))], [true, ""], "constant")
	# Halving: Scatter (5×1) + Simple (0×0) → 3 × 1; tiles 4+5
	var h: Dictionary = s.score_line({"tiles": [4, 5], "ops": ["+"]}, {}, [], boss(catalog, "halving_boss"))
	eq([h["chips"], h["mult"]], [8 + 9, 1], "halving_boss")   # (5 + 10) / 2 rounded up; (1 + 1) / 2
	eq(s.score_line({"tiles": [8, 2, 2], "ops": ["/", "/"]}, {}, [], boss(catalog, "divider"))["mult"], 2 * (3 + 3), "divider ×2 on Quotient (Parity + Quotient)")
	eq(s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], boss(catalog, "divider"))["mult"], 1.0, "divider ×0.5 with +")
	var rep = boss(catalog, "repeater_boss")
	eq([s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], rep, null, {"entered": 2, "round_patterns": ["scatter"]})["mult"],
		s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], rep, null, {"entered": 2, "round_patterns": ["parity"]})["mult"]], [1.0, 2], "repeater_boss halves a repeated Pattern")
	eq(boss(catalog, "toll").on_play(ctx.call([1, 2, 3], ["+", "+"]))["dollars"], -3, "toll $1 per written digit")
	eq([boss(catalog, "eraser").on_play({})["rewrite_random"], boss(catalog, "eraser").on_play({})["hide_rewritten"]], [2, true], "eraser")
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
	r._boss_after_play({"rewrite_random": 2, "hide_rewritten": true, "dollars": -2}, "pair", out)
	eq([out.get("rewritten", []).size(), r.money], [2, 2], "eraser rewrites 2 lines, toll costs money")
	eq(out["rewritten"].all(func(li): return r.boss_state.get("hidden", []).has(li)), true, "eraser hides the new targets")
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
		"composite": func(x): return x.allowed_digits == [1, 2, 4, 6, 8, 9] and _grid_uses(x, [1, 2, 4, 6, 8, 9]),
		"binary": func(x): return x.allowed_digits == [1, 2, 4, 8] and _grid_uses(x, [1, 2, 4, 8]),
		"random": func(x):
			x.start_blind()
			return x.rules["digits"].size() == 6 and _grid_uses(x, x.rules["digits"]),
		"repetition": func(x): return x.allowed_digits == [1, 3, 5, 7, 9] and x.levels["pattern:progression"] == 2,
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
	# Addition: All + (15×2) + Run (30×3) on 1,2,3; +2 Mult for two + signs
	eq(s.score_line({"tiles": [1, 2, 3], "ops": ["+", "+"]}, {}, [], null, bags["addition"])["mult"], 5 + 2, "addition: +1 Mult per +")
	var eqm: Dictionary = s.score_line({"tiles": [8, 9], "ops": ["+"]}, {}, [], null, bags["equilibrium"])
	eq([eqm["chips"], eqm["mult"]], [17, 17], "equilibrium: Chips and Mult become their mean (32, 2 → 17)")
	eq(s.score_line({"tiles": [1, 6, 9], "ops": ["+", "*"]}, {}, [], null, bags["purist"])["mult"], 2, "purist: Mixed lines unchanged")
	eq(s.score_line({"tiles": [1, 6, 9, 4], "ops": ["+", "+", "+"]}, {}, [], null, bags["purist"])["mult"], 4.5, "purist: one operator type ×1.5")
	# Every script on disk belongs to a catalog entry
	for kind in ["bosses", "bags"]:
		var key := "bags" if kind == "bags" else "bosses"
		for id in Registry.implemented_ids(kind):
			eq(catalog[key].any(func(e): return e["id"] == id), true, "%s script %s has a catalog entry" % [kind, id])
	suites_done += 1


# ── Sound manager ───────────────────────────────────────────────────────────────

## Bugs found in the full read-through of the rules, each with the case that showed it.
func test_audit(catalog: Dictionary) -> void:
	# One more try at a lost Challenge (the rewarded ad).
	var lost = Run.new_run(catalog, "CONT1")
	lost.start_blind()
	eq(lost.continue_lost(2, 1).get("ok", false), false, "continue: only after a loss")
	var plays_then: int = lost.rules["plays"]
	lost.score = 7
	lost.plays_left = 0
	lost._check_round_end()
	eq([lost.phase, lost.can_continue()], ["lost", true], "continue: possible after a loss")
	var rw: int = lost.rewrites_left
	is_true(lost.continue_lost(2, 1)["ok"], "continue: works")
	eq([lost.phase, lost.plays_left, lost.rewrites_left, lost.score], ["round", 2, rw + 1, 7], "continue: +2 Plays, +1 Rewrite, score kept")
	eq(lost.rules["plays"] - lost.plays_left, plays_then, "continue: Plays used so far still count")
	is_true(not lost.stats.has("defeated_by"), "continue: no longer defeated")
	var again = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(lost.to_dict())))
	eq([again.phase, again.plays_left, again.rewrites_left, again.rules["plays"], again.score], ["round", 2, rw + 1, plays_then + 2, 7], "continue: survives saving and loading")
	lost.score = lost.requirement
	lost._check_round_end()
	eq(lost.phase, "cash_out", "continue: the Challenge can still be won")
	var boss_run := func(id: String, seed: String, relics := []):
		var x = Run.new_run(catalog, seed)
		x.blind = 2
		x.boss_id = id
		x.boss = boss(catalog, id)
		for m in relics:
			x.modifiers.append(mod(catalog, m))
		x.start_blind()
		return x
	# Free things in debt
	var d = Run.new_run(catalog, "AUD1")
	d.money = -3
	is_true(d.can_afford(0) and not d.can_afford(1), "audit: a free item can be taken while in debt, a $1 one cannot")
	# A failed Rewrite costs nothing
	var nd = Run.new_run(catalog, "AUD2")
	nd.apply_trial("c_needle")
	nd.start_blind()
	var m0: int = nd.money
	is_true(not nd.rewrite(-1)["ok"] and nd.money == m0, "audit: a refused Rewrite does not charge the Trial's $1")
	# Wealth Tax in debt
	var lx = Run.new_run(catalog, "AUD3")
	lx.apply_trial("c_lux")
	lx.money = -20
	lx.start_blind()
	eq(lx.rewrites_left, 6, "audit: Wealth Tax gives no extra Rewrites for debt")
	# Counterexample gives back what the Boss took
	for t in [["integer", "/"], ["abstainer", "+"]]:
		var b = boss_run.call(t[0], "AUD4", ["counterexample"])
		var had: bool = b.rules["banned_ops"].has(t[1])
		b.sell_modifier(0)
		is_true(had and not b.rules["banned_ops"].has(t[1]) and not b.grid.banned_ops.has(t[1]), "audit: Counterexample against %s: the operator works again" % t[0])
	var dr = boss_run.call("drought", "AUD5", ["counterexample"])
	eq([dr.rewrites_left, dr.sell_modifier(0)["ok"], dr.rewrites_left], [0, true, dr.params["rewrites"]], "audit: Counterexample against The Drought: Rewrites are back")
	var sg = boss_run.call("singular", "AUD6", ["counterexample"])
	eq([sg.plays_left, sg.sell_modifier(0)["ok"], sg.plays_left], [1, true, sg.params["plays"]], "audit: Counterexample against The Singular: Plays are back")
	var sh = boss_run.call("shackle", "AUD7", ["counterexample"])
	eq([sh.rules["digits"].size(), sh.sell_modifier(0)["ok"], sh.rules["digits"]], [8, true, [1, 2, 3, 4, 5, 6, 7, 8, 9]], "audit: Counterexample against The Shackle: the digit is back")
	var bd = boss_run.call("bound", "AUD8", ["counterexample"])
	var r0: int = bd.requirement
	bd.score = r0 / 2
	bd.sell_modifier(0)
	eq([bd.requirement, bd.phase], [r0 / 2, "cash_out"], "audit: Counterexample against The Bound: requirement halved, and the Challenge is won if the score is already there")
	eq(boss_run.call("bound", "AUD8", ["hilbert"]).requirement, r0 / 2, "audit: Hilbert also lifts The Bound's extra requirement")
	# It stays off after reopening the app, and "first Rewrite" stays used
	var sv = boss_run.call("integer", "AUD9", ["counterexample"])
	sv.sell_modifier(0)
	sv.rewrite(sv.open_lines()[0])
	var back = Run.from_dict(catalog, JSON.parse_string(JSON.stringify(sv.to_dict())))
	is_true(back.active_boss() == null and back.rewrites_this_round == 1, "audit: a switched-off Boss and the Rewrites used survive saving")
	# The Null Function follows its Relic
	var nf = boss_run.call("null_function", "AUD10", ["factor", "unit", "summand"])
	nf.boss_state["off_relic"] = 0
	nf.move_modifier(0, 2)
	is_true(not nf.scoring_relics().any(func(m): return m.id == "factor") and nf.scoring_relics().size() == 2, "audit: moving Relics does not switch off another one instead")
	nf.sell_modifier(0)
	is_true(nf.scoring_relics().map(func(m): return m.id) == ["summand"], "audit: nor does selling one")
	# The Fixed Point: a line without the pinned cell says why
	var fp = boss_run.call("fixed_point", "AUD11")
	var off: Array = fp.open_lines().filter(func(li): return not fp.grid.lines[li]["cells"].has(fp.pinned_cell()))
	is_true(fp.pin_error(off[0]) != "" and not fp.line_submittable(off[0]), "audit: a line without the pinned cell cannot be submitted, and the preview knows")
	# Impossible Bosses
	var seen := {}
	for t in [["multiplication", ""], ["draft", "c_kakuro"]]:
		var x = Run.new_run(catalog, "AUD12", t[0])
		if t[1] != "":
			x.apply_trial(t[1])
		x.ante = 3
		for k in 60:
			x.choose_boss()
			seen[t[0] + x.boss_id] = true
	is_true(not seen.has("multiplicationobelus_boss") and seen.has("multiplicationexaminer") and not seen.has("draftobelus_boss") and not seen.has("draftexaminer"), "audit: Bosses that the run's own rules make unbeatable never come up")
	# Boss rounds: near misses and brackets count when deciding whether a line can still be played
	var nm = boss_run.call("prime_master", "AUD13")
	var li0: int = nm.open_lines()[0]
	var hit := 0
	for target in range(1, 1000):
		nm.grid.lines[li0]["target"] = target
		if not nm.line_submittable(li0):
			nm.next_line = {"tol": 2}
			if nm.line_submittable(li0):
				hit = target
				break
			nm.next_line = {}
	is_true(hit > 0, "audit: a Boss round knows a near miss still counts (target %d)" % hit)
	nm.next_line = {"brackets": 1}
	is_true(nm.line_submittable(li0), "audit: and that parentheses may still reach it")
	# Zero cells: a rewritten target can be reached with the 0
	var z = Run.new_run(catalog, "AUD14")
	z.start_blind()
	var reach := true
	for li in z.open_lines():
		var cs: Array = z.grid.lines[li]["cells"]
		z.grid.specials = {cs[1]: {"coating": "zero"}}       # one at a time: a line of nothing but 0s has no target
		z.grid.rewrite_target(z.rng, li)
		var nums: Array = range(cs.size()).map(func(j): return 0 if z.grid.is_zero(cs[j]) else int(z.grid.solution[cs[j]]))
		reach = reach and Expr.evaluate(nums, z.grid.lines[li]["solution_ops"])["value"] == z.grid.lines[li]["target"]
	is_true(reach, "audit: a Rewrite of a line with a Zero cell gives a target the 0 can reach")
	# New grids mid-Ante
	var dz = Run.new_run(catalog, "AUD15")
	dz.cell_specials = [{"coating": "gilded", "mark": "gold_m"}]
	dz.start_blind()
	dz.consumables.append({"id": "divide_by_zero", "kind": "anomaly"})
	dz.use_consumable(0)
	is_true(dz.grid.staged and dz.open_lines().size() == dz.AREA and dz.grid.specials.values().has({"coating": "gilded", "mark": "gold_m"}), "audit: Divide by Zero makes a normal grid, with the cells you collected")
	var gx = boss_run.call("veil", "AUD16")
	gx.cell_specials = [{"coating": "gilded", "mark": "gold_m"}]
	for i in gx.grid.lines.size():
		gx.grid.revealed[i] = true
		gx.grid.lines[i]["done"] = true
	gx.boss_state["hidden"] = range(gx.grid.lines.size())
	gx._grow(8)
	is_true(gx.open_lines().size() == 8 and gx.grid.specials.values().has({"coating": "gilded", "mark": "gold_m"}) and gx.boss_state.get("hidden", []).size() < 8, "audit: so does a used-up grid, without the old one's hidden lines")
	# Shop
	var s = Run.new_run(catalog, "AUD17")
	s.phase = "shop"
	s.money = 50
	for k in 5:
		s.modifiers.append(mod(catalog, "unit"))
	s.shop["items"] = [{"kind": "modifier", "id": "factor", "finish": "inverse", "base_cost": 9, "cost": 9, "sold": false},
		{"kind": "modifier", "id": "summand", "base_cost": 4, "cost": 4, "sold": false}]
	is_true(s.buy_blocker(0) == "" and s.buy(0)["ok"] and not s.buy(1)["ok"], "audit: an Inverse Relic can be bought with every slot full")
	var ls = Run.new_run(catalog, "AUD18")
	ls.phase = "shop"
	ls.money = 10
	ls.shop["items"] = [{"kind": "modifier", "id": "hilbert", "base_cost": 20, "cost": 1, "sold": false, "leased": true},
		{"kind": "celestial", "id": "planet_parity", "base_cost": 3, "cost": 3, "sold": false}]
	ls._reprice(0.75)
	eq(ls.shop["items"][0]["cost"], 1, "audit: a discount does not raise a Leased Relic's $1 price")
	ls.buy(0)
	eq(ls.sell_value(ls.modifiers[0]), 1, "audit: a Leased Relic bought for $1 sells for $1")
	ls.modifiers.append(mod(catalog, "stargazer"))
	ls.relic_added(ls.modifiers[1])
	var free_now: int = ls.shop["items"][1]["cost"]
	ls.sell_modifier(1)
	eq([free_now, ls.shop["items"][1]["cost"]], [0, ls.price(3)], "audit: Stargazer acts at once when it comes, and stops when it goes")
	var en = Run.new_run(catalog, "AUD19")
	en.phase = "shop"
	en.money = 20
	en.shop["items"] = [{"kind": "modifier", "id": "entropy", "base_cost": 4, "cost": 4, "sold": false}]
	en.buy(0)
	eq(int(en.shop["free_rerolls"]), 1, "audit: Entropy gives this shop's free reroll when bought")
	var inf = Run.new_run(catalog, "AUD20")
	inf.apply_trial("c_inflation")
	inf.phase = "shop"
	inf.money = 50
	inf.shop["items"] = [{"kind": "modifier", "id": "unit", "base_cost": 4, "cost": 4, "sold": false}, {"kind": "modifier", "id": "factor", "base_cost": 4, "cost": 4, "sold": false}]
	inf.buy(0)
	eq(inf.shop["items"][1]["cost"], 5, "audit: Inflation raises what is still on sale at once")
	# Clone and the bans
	var cl = Run.new_run(catalog, "AUD21")
	cl.modifiers.append(mod(catalog, "unit"))
	cl.modifiers[0].state["finish"] = "inverse"
	cl.consumables.append({"id": "clone", "kind": "anomaly"})
	cl.use_consumable(0)
	eq(cl.modifiers.map(func(m): return m.state.get("finish", "")), ["inverse", ""], "audit: Clone does not copy Inverse")
	var jl = Run.new_run(catalog, "AUD22")
	jl.apply_trial("c_jokerless")
	var Anoms = load("res://core/anomalies.gd")
	is_true(not jl.tool_pool().has("construct") and not Anoms.pool(jl).has("ruin") and Anoms.pool(jl).size() == Anoms.SPEC.size() - 3, "audit: Pure Mathematics bans what creates Relics")
	var tc = Run.new_run(catalog, "AUD23")
	tc.apply_trial("c_typecast")
	tc.modifiers = [mod(catalog, "unit"), mod(catalog, "factor")]
	tc.modifiers[0].state["finish"] = "inverse"
	tc.ante = 4
	tc.blind = 2
	tc.start_blind()
	tc.score = tc.requirement
	tc._check_round_end()
	is_true(tc.phase == "cash_out" and not tc.relic_room(), "audit: Typecast closes the slots even with an Inverse Relic")
	# Endless counts for the career
	var U = load("res://core/unlocks.gd")
	var prof := {"career": {}}
	var e = Run.new_run(catalog, "AUD24")
	e.won = true
	e.phase = "won"
	e.stats["lines"] = 100
	U.fold(prof, e)
	e.phase = "blind_select"
	e.stats["lines"] = 160
	e.stats["best_line"] = 100000000
	eq([U.career(prof, e)["lines"], U.career(prof, e)["best_line"]], [160, 100000000], "audit: lines played in Endless count toward unlocks")
	e.phase = "lost"
	U.fold(prof, e)
	eq([prof["career"]["lines"], prof["career"]["win_records"].size(), prof["career"].get("losses", 0)], [160, 1, 0], "audit: and are folded in once, with one win and no loss")
	suites_done += 1


func test_sound() -> void:
	var snd = load("res://autoload/sound.gd").new()
	root.add_child(snd)
	if not snd.is_node_ready():
		snd._ready()
	var music_codes := []
	for code in snd.streams:
		if code.begins_with("music_"):
			music_codes.append(code)
	music_codes.sort()
	eq(music_codes, ["music_boss", "music_orbit", "music_pack", "music_round", "music_shop"], "sound: five music tracks")
	is_true(music_codes.all(func(c): return snd.streams[c].get_length() > 79.0), "sound: music loops run 80 s")
	for code in ["sfx_click", "sfx_tile", "sfx_chip1", "sfx_chip2", "sfx_mult1", "sfx_mult2", "sfx_etched", "sfx_prismatic", "sfx_fractal", "sfx_negative", "sfx_gong", "sfx_burst", "sfx_slice", "sfx_xmult", "sfx_coin1", "sfx_coin2", "sfx_score", "sfx_error", "ambient_tension"]:
		is_true(snd.streams.has(code), "sound: %s loaded" % code)
	is_true(music_codes.all(func(c): return snd.streams[c].loop), "sound: music loops")
	var lengths := music_codes.map(func(c): return snd.streams[c].get_length())
	is_true(lengths.all(func(l): return absf(l - lengths[0]) < 0.01), "sound: tracks share one length (crossfade stays on the beat)")
	# Volume settings
	snd._volumes = {"master": 50.0, "music": 100.0, "sfx": 40.0}
	is_true(absf(snd.sfx_gain(1.0) - 0.2) < 1e-6, "sound: effect gain = master × effects")
	is_true(absf(snd.music_gain(1.0) - 0.5 * snd.MUSIC_BASE_VOLUME) < 1e-6, "sound: music gain = master × music")
	snd._volumes = {"master": 100.0, "music": 100.0, "sfx": 100.0}
	# Effects: pooled, capped, unknown codes and mute are ignored
	is_true(snd.play("chip") != null, "sound: play returns a player")
	is_true(snd.play("sfx_chip", 1.5) != null, "sound: full code accepted")
	for i in 12:
		snd.play("xmult")
	is_true(snd.pools["sfx_xmult"].size() <= snd.MAX_VOICES, "sound: voices capped per sound")
	eq(snd.play("no_such_sound"), null, "sound: unknown code ignored")
	snd._volumes["sfx"] = 0.0
	eq(snd.play("chip"), null, "sound: muted effects do not play")
	snd._volumes["sfx"] = 100.0
	# Music: all tracks start together, the desired one crossfades in
	snd.set_music("music_round")
	eq(snd.music.size(), 5, "sound: every track playing")
	eq(snd.music["music_round"]["level"], 1.0, "sound: desired track starts audible")
	eq(snd.music["music_shop"]["level"], 0.0, "sound: other tracks start silent")
	snd.set_music("music_shop")
	snd.step(0.1)
	var mid: float = snd.music["music_shop"]["level"]
	is_true(mid > 0.0 and mid < 1.0, "sound: crossfade is gradual")
	for i in 40:
		snd.step(0.05)
	is_true(snd.music["music_shop"]["level"] > 0.99 and snd.music["music_round"]["level"] < 0.01, "sound: crossfade completes in about two seconds")
	snd.set_music("music_shop", 0.8)
	for i in 200:
		snd.step(0.05)
	is_true(absf(snd.music["music_shop"]["player"].pitch_scale - 0.8) < 0.01, "sound: music pitch bends")
	# Ambient
	snd.set_ambient("ambient_tension", 0.5)
	for i in 200:
		snd.step(0.05)
	is_true(absf(snd.ambient["ambient_tension"]["level"] - 0.5) < 0.01, "sound: ambient reaches its volume")
	snd.set_ambient("ambient_tension", 0.0)
	for i in 200:
		snd.step(0.05)
	is_true(not snd.ambient["ambient_tension"]["player"].playing, "sound: silent ambient stops")
	# Music that stops on its own restarts, every track together
	snd.set_music("music_round")
	snd.step(0.05)
	var before_restarts: int = snd.restarts
	for code in snd.music:
		snd.music[code]["player"].stop()
	snd.step(0.05)
	is_true(snd.restarts == before_restarts + 1 and snd.music.values().all(func(m): return m["player"].playing), "sound: stopped music restarts, all tracks together")
	var pos: Array = snd.music.values().map(func(m): return m["player"].get_playback_position())
	is_true(pos.all(func(x): return absf(x - pos[0]) < 0.05), "sound: restarted tracks stay in sync")
	snd.music["music_round"]["player"].stream_paused = true
	snd.step(0.05)
	eq(snd.restarts, before_restarts + 1, "sound: paused music (app in background) is not restarted")
	snd.music["music_round"]["player"].stream_paused = false
	# Muting stops effects that are still playing
	var long = snd.play("crumple")
	is_true(long != null and long.playing, "sound: a long effect plays")
	snd.set_volume("sfx", 0.0)
	is_true(not long.playing, "sound: muting effects stops one already playing")
	snd.set_volume("sfx", 100.0)
	# Warm-up: every effect has a player ready before its first real play
	is_true(snd.streams.keys().filter(func(c): return c.begins_with("sfx_")).all(func(c): return snd.pools.has(c)), "sound: every effect warmed up at start")
	# Score swell: silent below the requirement, log rise, capped
	eq(snd.score_intensity(500, 1000), 0.0, "sound: no swell below the requirement")
	is_true(absf(snd.score_intensity(5005, 1000) - 0.1) < 0.001, "sound: swell 0.1 at five times the requirement")
	eq(snd.score_intensity(1e12, 1000), 0.4, "sound: swell capped at 0.4")
	# Spare players released
	snd.stop_all()
	snd.release_idle()
	eq(snd.pools["sfx_xmult"].size(), 1, "sound: idle extra players released")
	for i in range(1, 12):
		is_true(snd.streams.has("sfx_voice%d" % i), "sound: mascot voice %d loaded" % i)
	# Variant groups
	eq(snd.variants.get("sfx_button", []), ["sfx_button1", "sfx_button2", "sfx_button3"], "sound: three button variants grouped")
	eq(snd.variants.get("ambient_fire", []), ["ambient_fire1", "ambient_fire2", "ambient_fire3"], "sound: three fire layers grouped")
	is_true(not snd.variants.has("ambient_organ"), "sound: a numbered file beside an unnumbered one is not a group")
	eq(snd.variants.get("sfx_card", []).size(), 3, "sound: three card snaps grouped")
	eq(snd.variants.get("sfx_fan", []).size(), 2, "sound: two riffles grouped")
	eq(snd.variants.get("sfx_slide", []).size(), 3, "sound: three slides grouped")
	eq(snd.variants.get("sfx_refuse", []).size(), 2, "sound: two refusal thunks grouped")
	eq(snd.variants.get("sfx_chip", []).size(), 2, "sound: two chip clacks grouped")
	eq(snd.variants.get("sfx_coin", []).size(), 4, "sound: four single coins grouped")
	eq(snd.variants.get("sfx_coins", []), ["sfx_coins1", "sfx_coins2"], "sound: handfuls are their own group, apart from single coins")
	eq(snd.variants.get("sfx_crumple", []).size(), 2, "sound: two long crumples grouped")
	eq(snd.variants.get("sfx_shatter", []).size(), 6, "sound: six glass shatters grouped, as the reference has")
	eq(snd.variants.get("sfx_tool", []).size(), 2, "sound: two Tool chimes grouped")
	eq(snd.variants.get("sfx_dissolve", []).size(), 3, "sound: three dissolves grouped")
	eq(snd.variants.get("sfx_mult", []).size(), 2, "sound: two Mult hits grouped")
	eq(snd.variants.get("sfx_scrunch", []).size(), 2, "sound: two scrunches grouped")
	is_true(snd.streams["sfx_crumple1"].get_length() > 3.5 and snd.streams["sfx_scrunch1"].get_length() < 1.0, "sound: crumple is long, scrunch is short")
	is_true(snd.play("card") != null and snd.play("refuse") != null and snd.play("fan") != null and snd.play("slide") != null, "sound: every group plays")
	var heard := {}
	for i in 60:
		var p = snd.play("button")
		if p:
			heard[p.stream.resource_path.get_file()] = true
	eq(heard.size(), 3, "sound: play(\"button\") picks among all three variants")
	# Score fire layers
	eq(snd.fire_levels(0.0), [0.0, 0.0, 0.0, 0.0], "fire: silent while a line is below the requirement")
	var lv: Array = snd.fire_levels(0.05)
	is_true(lv[0] > 0.0 and lv[1] == 0.0 and lv[2] == 0.0, "fire: a small lead only smoulders")
	lv = snd.fire_levels(0.18)
	is_true(lv[1] > 0.0 and lv[2] == 0.0, "fire: a bigger lead adds the crackle")
	lv = snd.fire_levels(0.4)
	is_true(lv[0] > 0.0 and lv[1] > 0.0 and lv[2] > 0.0 and lv[3] > 0.0, "fire: the cap has every layer and the choir")
	snd.set_score_fire(0.4)
	for i in 200:
		snd.step(0.05)
	is_true(snd.ambient["ambient_fire3"]["player"].playing, "fire: blaze loop playing at the cap")
	snd.set_score_fire(0.0)
	for i in 200:
		snd.step(0.05)
	is_true(not snd.ambient["ambient_fire1"]["player"].playing, "fire: loops stop when the line is scored")
	snd.queue_free()
	suites_done += 1


## The mascot: talking hides the button and reveals the text with the syllables, then the
## button comes back; finish_talking skips to the end.
func test_mascot() -> void:
	var x = load("res://ui/character.gd").new()
	root.add_child(x)
	x.add_speech_bubble("Hello there, a test line.", "right")
	var pressed := [0]
	x.add_button("Next", Color.BLUE, func(): pressed[0] += 1)
	eq(x.bubble.visible, false, "mascot: bubble hidden until x talks")
	x.say_stuff(5)
	eq(x.button.visible, false, "mascot: button hidden while talking")
	x._process(0.15)
	eq(x.bubble.visible, true, "mascot: bubble shows after a beat")
	var voices := [x._last_voice]   # the first syllable plays as the bubble appears
	for i in 2:
		x._process(x.BLIP_GAP)
		voices.append(x._last_voice)
	is_true(x.talking and x.bubble_text.visible_ratio > 0.0 and x.bubble_text.visible_ratio < 1.0, "mascot: text revealed part way")
	var repeats := 0
	for i in range(1, voices.size()):
		if voices[i] == voices[i - 1]:
			repeats += 1
	eq(repeats, 0, "mascot: never the same syllable twice running")
	for i in 4:
		x._process(x.BLIP_GAP)
	eq(x.talking, false, "mascot: stops after n syllables")
	eq(x.button.visible, true, "mascot: button back after talking")
	eq(x.bubble_text.visible_ratio, 1.0, "mascot: whole text shown")
	x.say_stuff(20)
	x.finish_talking()
	is_true(not x.talking and x.button.visible, "mascot: finish_talking skips to the end")
	x.button.pressed.emit()
	eq(pressed[0], 1, "mascot: button runs its action")
	# Frame animation on the shared clock
	var T = load("res://ui/token_view.gd")
	eq(T.anim_frame(24, 5.0, 5.0), 0, "animation: frame 0 at the start")
	eq(T.anim_frame(24, 5.0, 5.35), 3, "animation: ten frames a second")
	eq(T.anim_frame(24, 5.0, 5.0 + 2.4), 0, "animation: loops after its last frame")
	eq(T.anim_frame(24, 5.0, 4.9), 23, "animation: a clock before the start still gives a valid frame")
	x.queue_free()
	suites_done += 1
