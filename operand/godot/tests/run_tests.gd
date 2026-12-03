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
	suites_done += 1


func test_run(catalog: Dictionary) -> void:
	var r = Run.new_run(catalog, "RUN1")
	eq([r.phase, r.ante, r.money, r.tiles.size(), r.params["discards"]], ["blind_select", 1, 4, 36, 4], "run: new run with Draft Bag (+1 discard)")
	eq(r.requirement_for(1, 0), 300, "run: Ante 1 Small = 300")
	eq(r.requirement_for(2, 1), 1050, "run: Ante 2 Big = 700 × 1.5")
	eq(Registry.is_implemented("bosses", r.boss_id), true, "run: Boss is an implemented one")
	r.start_blind()
	eq([r.phase, r.hand.size(), r.plays_left, r.discards_left, r.draw_pile.size()], ["round", 8, 4, 4, 28], "run: blind starts with 8 tiles drawn")
	# Errors leave state unchanged
	eq(r.play(0, {}, [])["ok"], false, "run: empty line rejected")
	eq(r.discard([999])["ok"], false, "run: unknown tile rejected")
	var before: int = r.discards_left
	eq(r.discard([r.hand[0], r.hand[1]])["ok"], true, "run: discard 2")
	eq([r.discards_left, r.hand.size(), r.draw_pile.size()], [before - 1, 8, 26], "run: discard draws back to 8")
	# Miss: fill a line with whatever is in hand using + (unless that happens to hit)
	var li := 0
	var cells: Array = r.grid.lines[li]["cells"]
	var placement := {}
	for i in cells.size():
		placement[cells[i]] = r.hand[i]
	var ops := []
	for i in cells.size() - 1:
		ops.append("+")
	var res: Dictionary = r.play(li, placement, ops)
	if not res["ok"]:
		eq(res["error"].contains("forbidden"), true, "run: only a banned operator can refuse a full line")
	else:
		eq(r.plays_left, 3, "run: a Play is used")
		if not res["hit"]:
			eq([res["mult"], r.grid.is_open(li)], [1, true], "run: Miss scores ×1 and the line stays open")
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


func boss(catalog: Dictionary, id: String):
	for e in catalog["bosses"]:
		if e["id"] == id:
			return Registry.make("bosses", e)


func test_bosses_and_bags(catalog: Dictionary) -> void:
	var s = Scoring.new(catalog)
	var base := {"hand_size": 8, "plays": 4, "discards": 3, "banned_ops": []}
	var expect_rules := {"integer": ["banned_ops", ["/"]], "absolute": ["banned_ops", ["-"]], "prohibition": ["banned_ops", ["*"]],
		"abstainer": ["banned_ops", ["+"]], "shackle": ["hand_size", 7], "drought": ["discards", 0], "singular": ["plays", 1]}
	for id in expect_rules:
		var r := base.duplicate(true)
		boss(catalog, id).modify_rules(r)
		eq(r[expect_rules[id][0]], expect_rules[id][1], "boss %s rule" % id)
		covered.append(id)
	var ctx := func(tiles: Array, ops: Array, run := {"placed_from_hand": 3, "round_patterns": []}):
		return s.make_ctx({"tiles": tiles, "ops": ops}, run)
	var v := func(id, c): return boss(catalog, id).validate_line(c)
	eq(v.call("long_line", ctx.call([1, 2], ["+"], {"placed_from_hand": 2, "round_patterns": []})) != "", true, "long_line rejects 2 from hand")
	eq(v.call("long_line", ctx.call([1, 2, 3], ["+", "+"])), "", "long_line accepts 3")
	eq([v.call("purist_boss", ctx.call([4, 4], ["+"])) != "", v.call("purist_boss", ctx.call([4, 5], ["+"]))], [true, ""], "purist_boss")
	eq([v.call("prime_master", ctx.call([4, 6], ["+"])) != "", v.call("prime_master", ctx.call([4, 7], ["+"]))], [true, ""], "prime_master")
	eq([v.call("examiner", ctx.call([1, 2, 3], ["+", "+"])) != "", v.call("examiner", ctx.call([1, 2, 3], ["+", "*"]))], [true, ""], "examiner")
	eq([v.call("obelus_boss", ctx.call([8, 2], ["*"])) != "", v.call("obelus_boss", ctx.call([8, 2], ["/"]))], [true, ""], "obelus_boss")
	eq([v.call("ordinal", ctx.call([3, 3], ["+"])) != "", v.call("ordinal", ctx.call([1, 4, 9], ["+", "+"]))], [true, ""], "ordinal")
	var played_pair := {"placed_from_hand": 2, "round_patterns": ["pair"]}
	eq([v.call("injective", ctx.call([4, 4], ["+"], played_pair)) != "", v.call("injective", ctx.call([4, 5], ["+"], played_pair))], [true, ""], "injective")
	eq([v.call("constant", ctx.call([4, 5], ["+"], played_pair)) != "", v.call("constant", ctx.call([6, 6], ["+"], played_pair))], [true, ""], "constant")
	# Halving: Pair (10×2) + Simple (0×0) → 5 × 1; tiles 4+4
	var h: Dictionary = s.score_line({"tiles": [4, 4], "ops": ["+"]}, {}, [], boss(catalog, "halving_boss"))
	eq([h["chips"], h["mult"]], [5 + 8, 1], "halving_boss")
	eq(s.score_line({"tiles": [8, 2, 2], "ops": ["/", "/"]}, {}, [], boss(catalog, "divider"))["mult"], 2 * (3 + 3), "divider ×2 on Quotient (Parity + Quotient)")
	eq(s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], boss(catalog, "divider"))["mult"], 0.5, "divider ×0.5 with +")
	eq(s.score_line({"tiles": [2, 3], "ops": ["+"]}, {}, [], boss(catalog, "repeater_boss"))["mult"], 0.5, "repeater_boss halves distinct")
	eq(boss(catalog, "toll").on_play(ctx.call([1, 2, 3], ["+", "+"]))["dollars"], -3, "toll $1 per tile")
	eq(boss(catalog, "eraser").on_play({})["discard_random"], 2, "eraser")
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
	var n: int = r.hand.size()
	r._boss_after_play({"discard_random": 2, "dollars": -2}, "pair", out)
	eq([r.hand.size(), r.money], [n - 2, 2], "eraser discards 2, toll costs money")
	# Bound: requirement from its ×4 multiplier
	r.boss_id = "bound"
	eq(r.requirement_for(1, 2), 1200, "bound: Boss requirement ×4")
	covered.append("bound")

	# Bags
	var bag_check := {
		"draft": func(x): return x.params["discards"] == 4,
		"proof": func(x): return x.params["plays"] == 5,
		"capital": func(x): return x.money == 14,
		"abstract": func(x): return x.params["mod_slots"] == 6 and x.params["plays"] == 3,
		"wide": func(x): return x.params["hand_size"] == 10 and x.params["mod_slots"] == 4,
		"composite": func(x): return x.tiles.size() == 25 and x.tiles.values().all(func(t): return t["value"] in [1, 4, 6, 8, 9]),
		"binary": func(x): return x.tiles.size() == 36 and x.tiles.values().all(func(t): return t["value"] in [1, 2, 4, 8]),
		"random": func(x): return x.tiles.size() == 36 and x.tiles.values().all(func(t): return t["value"] >= 1 and t["value"] <= 9),
		"repetition": func(x): return x.tiles.size() == 35 and x.levels["pattern:pair"] == 2 and x.levels["pattern:quad"] == 2,
		"multiplication": func(x): return x.levels["form:product"] == 3 and x.params["banned_ops"] == ["/"],
		"addition": func(x): return x.levels["form:sum"] == 3,
		"equilibrium": func(x): return x.params["req_mult"] == 2.0 and x.requirement_for(1, 0) == 600,
		"efficiency": func(x): return x.params["money_per_play"] == 2 and x.params["no_interest"],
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
