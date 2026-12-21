extends SceneTree
## Headless tests. Run all:   godot --headless -s tests/run_tests.gd
## Run one slice of the level checks: ... -- part=0/4   (part 0 also runs the unit tests)

var failed := 0
var passed := 0


func _initialize() -> void:
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.get_slice("=", 1).get_slice("/", 0))
			parts = int(a.get_slice("/", 1))
	if part == 0:
		shapes()
		examples()
		board()
		sharing()
		spec_solver()
		edges_of_rules()
	levels(part, parts)
	fixtures(part, parts)
	brute(part, parts)
	print("part %d: %d passed, %d failed" % [part, passed, failed])
	quit(1 if failed else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func shapes() -> void:
	check(Shapes.key(Shapes.parse("XX/X.")) == Shapes.key(Shapes.parse(".X/XX")), "turned L matches")
	check(Shapes.key(Shapes.parse("XXX/X..")) == Shapes.key(Shapes.parse("XXX/..X")), "flipped L matches")
	check(Shapes.key(Shapes.parse("XXXX")) != Shapes.key(Shapes.parse("XX/XX")), "bar is not a square")
	check(Shapes.joined_pairs(["XX"]).size() == 4, "two dominoes make I, L, S and O")


func examples() -> void:
	for type: String in RuleBook.ORDER:
		for good: bool in [true, false]:
			var p := RuleBook.example(type, good)
			var broken := Checker.problems(p, p.solution_cuts()).map(func(b: Dictionary) -> String: return b.rule)
			check(broken.is_empty() if good else broken.has(type), "example %s %s: %s" % [type, good, broken])
		check(RuleBook.NAMES.has(type) and RuleBook.TEXT.has(type) and RuleBook.BROKEN.has(type), "texts for " + type)


func board() -> void:
	var p := Pane.from_dict({"rows": ["...", "..."], "rules": [], "clues": [{"t": "gemini", "x": 0, "y": 1, "d": 0}]})
	var b := BoardState.new(p)
	var fixed: int = p.edge_index[Vector3i(0, 1, 0)]
	check(b.cuts[fixed] == 1, "clue lead starts cut")
	check(not b.set_cut(fixed, false), "clue lead cannot be joined")
	b.begin()
	b.set_cut(p.edge_index[Vector3i(0, 0, 0)], true)
	check(b.commit(), "stroke is recorded")
	check(b.colours[0] >= 0 and b.colours[0] == b.colours[3], "smaller part is coloured")
	check(b.colours[1] == -1, "larger part stays clear")
	var after := b.to_dict()
	b.undo()
	check(b.colours[0] == -1 and b.can_redo(), "undo clears it")
	b.redo()
	check(b.to_dict() == after, "redo brings it back")
	b.restart()
	b.undo()
	check(b.to_dict() == after, "restart can be undone")
	b.begin()
	check(not b.commit(), "empty stroke is not a step")
	var c := BoardState.new(p)
	c.load_dict(JSON.parse_string(JSON.stringify(after)))
	check(c.to_dict() == after, "board survives saving")
	c.load_dict({"cuts": "1", "colours": [1]})
	check(c.to_dict() == after, "misfit save is ignored")
	c.fill_blanks()
	check(not c.colours.has(-1), "blanks are filled")
	joining(p)
	var loose := Pane.from_dict({"rows": ["...", "..."], "rules": [], "clues": []})
	var cut := PackedByteArray()
	cut.resize(loose.edges.size())
	cut[0] = 1
	check(Checker.problems(loose, cut)[0].rule == "loose", "a lead to nowhere is a problem")


func joining(p: Pane) -> void:
	var b := BoardState.new(p)
	var e: int = p.edge_index[Vector3i(0, 0, 1)]
	check(not b.set_joined(p.edge_index[Vector3i(0, 1, 0)], true), "clue lead cannot be marked as joined")
	b.begin()
	b.set_cut(e, true)
	b.commit()
	b.begin()
	b.set_joined(e, true)
	check(b.cuts[e] == 0 and b.commit(), "joining lifts the lead")
	var after := b.to_dict()
	b.undo()
	check(b.cuts[e] == 1 and b.joined.is_empty(), "undo brings the lead back")
	b.redo()
	check(b.to_dict() == after and b.joined.has(e), "redo joins again")
	var c := BoardState.new(p)
	c.load_dict(JSON.parse_string(JSON.stringify(after)))
	check(c.to_dict() == after, "joined lines survive saving")
	var old: Dictionary = JSON.parse_string(JSON.stringify(after))
	old.erase("joined")
	old["edge_notes"] = [e]
	c = BoardState.new(p)
	c.load_dict(old)
	check(c.joined.has(e), "crosses from 0.1 saves load as joined")
	b.begin()
	b.set_cut(e, true)
	b.commit()
	check(not b.joined.has(e), "lead replaces a joined line")
	b.restart()
	check(b.joined.is_empty(), "restart clears joined lines")


## Boundary cases of the newer rules, and of the frame at inner corners.
func edges_of_rules() -> void:
	var flag := func(rows: Array, solution: Array, rule: Dictionary) -> Array:
		var p := Pane.from_dict({"rows": rows, "solution": solution, "rules": [rule], "clues": []})
		return Checker.problems(p, p.solution_cuts()).map(func(b: Dictionary) -> Variant: return b.get("corner", b.rule))
	check(flag.call(["..."], ["aab"], {"t": "minimum", "n": 2}) == ["minimum"], "one cell is under a minimum of 2")
	check(flag.call(["..."], ["aab"], {"t": "maximum", "n": 2}).is_empty(), "a maximum includes its number")
	check(flag.call(["..", ".."], ["ab", "bb"], {"t": "nonboxy"}) == ["nonboxy"], "a single cell is a rectangle")
	check(flag.call([".#", ".."], ["b#", "ac"], {"t": "bricky"}) == [Vector2i(1, 1)], "two leads and an inner corner make four")
	check(flag.call([".#", ".."], ["a#", "ab"], {"t": "bricky"}).is_empty(), "one lead at an inner corner is fine")
	check(flag.call([".#", ".."], ["a#", "ab"], {"t": "loopy"}).has(Vector2i(1, 1)), "one lead at an inner corner makes three")
	check(flag.call(["...", ".#.", "..."], ["aab", "a#b", "aab"], {"t": "bricky"}).is_empty(), "leads at a hole can stay apart")
	check(flag.call(["...", "...", "..."], ["aaa", "aba", "aaa"], {"t": "loopy"}).is_empty(), "a ring is a loop")
	check(flag.call(["..", ".."], ["aa", "bb"], {"t": "loopy"}).size() == 2, "lead that meets the frame is no loop")
	var compass := func(reach: Array, solution: Array) -> Array[Dictionary]:
		var p := Pane.from_dict({"rows": ["...", "...", "..."], "solution": solution, "rules": [],
				"clues": [{"t": "compass", "x": 1, "y": 1, "reach": reach}]})
		return Checker.problems(p, p.solution_cuts())
	check(compass.call([1, 1, 2, 3], ["aaa", "bab", "baa"]).size() == 1, "a wrong side breaks the compass")
	check(compass.call([2, 2, 1, 3], ["aaa", "bab", "baa"]).is_empty(), "compass counts whole rows and columns")
	check(compass.call([-1, 2, -1, -1], ["aaa", "bab", "baa"]).is_empty(), "a blank side holds any number")
	var bar := Pane.from_dict({"rows": ["......"], "rules": [{"t": "precision", "n": 2}], "clues": []})
	var joins := func(lines: Array) -> Dictionary:
		var none := PackedByteArray()
		none.resize(5)
		var on := {}
		for e: int in lines:
			on[e] = true
		return Checker.problems(bar, none, on)[0]
	check(not joins.call([0]).final, "an undivided piece is not a mistake")
	var over: Dictionary = joins.call([1, 2])
	check(over.final and over.cells == [1, 2, 3] and over.data.have == 3, "the joined cells are blamed, not the whole piece")
	var clean := func(reach: Variant) -> int:
		return PaneCheck.clean({"rows": ["..", ".."], "clues": [{"t": "compass", "x": 0, "y": 0, "reach": reach}]}).clues.size()
	check(clean.call([1, -1, 0, 2]) == 1, "compass survives cleaning")
	for bad: Variant in [null, 3, [1, 2], [-1, -1, -1, -1], ["a", null, {}, -5]]:
		check(clean.call(bad) == 0, "bad compass dropped: %s" % [bad])


func sharing() -> void:
	var p := Pane.from_dict({"title": "Mine", "rows": ["..#", "..."], "rules": [{"t": "precision", "n": 5}],
			"clues": [{"t": "watch", "x": 1, "y": 1, "n": 2}, {"t": "ineq", "x": 0, "y": 0, "d": 1, "n": -1}]})
	var q := Pane.from_code("  " + p.to_code() + "\n")
	check(q != null and q.rows == p.rows and q.title == "Mine" and q.clues.size() == 2, "share code round trip")
	for bad in ["", "hello", "LEAD1.", "LEAD1.!!!!", "LEAD1.AAAA", "LEAD1." + Marshalls.raw_to_base64("{}".to_utf8_buffer())]:
		check(Pane.from_code(bad) == null, "bad code rejected: " + bad)
	check(PaneCheck.clean({"rows": ["." .repeat(11)]}).is_empty(), "too wide")
	check(PaneCheck.clean({"rows": [".#."]}).is_empty(), "two islands of glass")
	check(PaneCheck.clean({"rows": ["..", "."]}).is_empty(), "ragged rows")
	var odd := PaneCheck.clean({"rows": ["...", "..."], "rules": [{"t": "range", "lo": 5, "hi": 2}, {"t": "nope"}, 7],
			"clues": [{"t": "area", "x": 9, "y": 0, "n": 2}, {"t": "area", "x": 0, "y": 0, "n": 1e99},
			{"t": "poly", "x": 0, "y": 0, "shape": 4}, {"t": "watch", "x": 0, "y": 0, "n": 2}]})
	check(odd.rules.is_empty() and odd.clues.is_empty(), "nonsense rules and clues dropped")


func spec_solver() -> void:
	var one := Solver.new(Pane.from_dict({"rows": ["..#", "...", "#.."], "rules": [{"t": "precision", "n": 7}], "clues": []}))
	check(one.run() == Solver.Result.UNIQUE, "one whole piece")
	check(Solver.new(Pane.from_dict({"rows": ["..", ".."], "rules": [{"t": "precision", "n": 2}], "clues": []})).run()
			== Solver.Result.MANY, "square splits two ways")
	check(Solver.new(Pane.from_dict({"rows": ["...", ".."  + "."], "rules": [{"t": "precision", "n": 4}], "clues": []})).run()
			== Solver.Result.NONE, "six cells never split into fours")
	var big: Array[String] = []
	for i in 8:
		big.append("........")
	var s := Solver.new(Pane.from_dict({"rows": big, "rules": [{"t": "rose"}], "clues": [
			{"t": "symbol", "x": 0, "y": 0, "n": 0}]}), 300)
	var t := Time.get_ticks_msec()
	check(s.run() == Solver.Result.TOO_BIG and Time.get_ticks_msec() - t < 1500, "gives up in time")


func levels(part: int, parts: int) -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	if part == 0:
		check(data.size() == 68, "68 levels")
	for n in data.size():
		if n % parts != part:
			continue
		var p := Pane.from_dict(data[n])
		var cuts := p.solution_cuts()
		check(p.cells.size() <= Pane.MAX_CELLS, p.id + " fits in 64 cells")
		check(Checker.problems(p, cuts).is_empty(), p.id + " solution obeys its rules")
		check(PaneCheck.clean(data[n]).get("clues", []).size() == p.clues.size(), p.id + " survives cleaning")
		var slack := 0
		for e in cuts.size():
			cuts[e] = 1 - cuts[e]
			slack += int(Checker.problems(p, cuts).is_empty())
			cuts[e] = 1 - cuts[e]
		check(slack == 0, p.id + " fails with any one lead changed")
		var s := Solver.new(p, 90000)
		var t := Time.get_ticks_msec()
		check(s.run() == Solver.Result.UNIQUE, "%s has one solution (result %d)" % [p.id, s.result])
		var same := s.solution.size() == p.cells.size()
		for e in cuts.size():
			if same:
				same = (s.solution[p.edges[e].x] != s.solution[p.edges[e].y]) == bool(cuts[e])
		check(same, p.id + " solver agrees with the stored solution")
		if Time.get_ticks_msec() - t > 8000:
			print("slow: %s %d ms" % [p.id, Time.get_ticks_msec() - t])


## Panes made by the C++ generator from tests/panes.txt, some of them 10 x 10.
func fixtures(part: int, parts: int) -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/panes.json"))
	for n in data.size():
		if n % parts != part:
			continue
		var p := Pane.from_dict(data[n])
		var cuts := p.solution_cuts()
		check(Checker.problems(p, cuts).is_empty(), "fixture %s obeys its rules" % p.id)
		var s := Solver.new(p, 60000)
		var t := Time.get_ticks_msec()
		check(s.run() == Solver.Result.UNIQUE, "fixture %s has one solution (result %d)" % [p.id, s.result])
		var same := s.solution.size() == p.cells.size()
		for e in cuts.size():
			if same:
				same = (s.solution[p.edges[e].x] != s.solution[p.edges[e].y]) == bool(cuts[e])
		check(same, "fixture %s: solver agrees with the generator" % p.id)
		if Time.get_ticks_msec() - t > 8000:
			print("slow: %s %d ms" % [p.id, Time.get_ticks_msec() - t])


## Small panes with random clues, tried with every possible set of leads. The solver has
## to count the same solutions, and a final finding must never rule out a real one.
func brute(part: int, parts: int) -> void:
	var outlines := [["...", "...", "..."], ["...", ".#.", "..."], ["..#", "...", "#.."], [".#", "..", "..", "#."], ["....", "...."]]
	var rules := [{"t": "precision", "n": 3}, {"t": "range", "lo": 2, "hi": 4}, {"t": "minimum", "n": 2},
			{"t": "maximum", "n": 4}, {"t": "boxy"}, {"t": "nonboxy"}, {"t": "bank", "shapes": ["XX", "XX/X."]},
			{"t": "mingle", "shapes": ["X", "XX"]}, {"t": "rose"}, {"t": "solitude"}, {"t": "match"}, {"t": "mismatch"},
			{"t": "sizesep"}, {"t": "bricky"}, {"t": "loopy"}]
	var signs := ["area", "poly", "compass", "palisade", "watch", "gemini", "delta", "ineq", "diff"]
	var made := 0
	var finals := 0
	var solvable := 0
	for n in 96:
		if n % parts != part:
			continue
		var dice := RandomNumberGenerator.new()
		dice.seed = 1000 + n
		var d := {"rows": outlines[dice.randi() % outlines.size()], "rules": [rules[n % rules.size()]], "clues": []}
		if n % 3 == 0:
			var extra: Dictionary = rules[dice.randi() % rules.size()]
			if extra.t != d.rules[0].t:
				d.rules.append(extra)
		var bare := Pane.from_dict(d)
		var truth := PackedByteArray()
		var owner: PackedInt32Array
		# Most panes start from an answer that obeys their rules, so they can be solved.
		for attempt in (400 if n % 5 else 1):
			truth.clear()
			for e in bare.edges.size():
				truth.append(int(dice.randf() < 0.5))
			owner = bare.regions(truth)
			for e in bare.edges.size():
				truth[e] = int(owner[bare.edges[e].x] != owner[bare.edges[e].y])
			if Checker.problems(bare, truth).is_empty():
				break
		for k in 3:
			var c := _true_clue(bare, owner, signs[(n + k * 4) % signs.size()], dice)
			if not c.is_empty():
				d.clues.append(c)
		if d.rules.any(func(r: Dictionary) -> bool: return r.t in ["rose", "solitude"]):
			var full := {}
			for i in bare.cells.size():
				var at := bare.cells[i]
				if full.get(owner[i], 0) < 1 + n % 2 and not d.clues.any(func(c: Dictionary) -> bool: return c.x == at.x and c.y == at.y):
					d.clues.append({"t": "symbol", "x": at.x, "y": at.y, "n": full.get(owner[i], 0)})
					full[owner[i]] = full.get(owner[i], 0) + 1
		var p := Pane.from_dict(d)
		var valid: Array[PackedByteArray] = []
		var free: Array[int] = []
		for e in p.edges.size():
			if not p.locked.has(e):
				free.append(e)
		for bits in 1 << free.size():
			var cuts := BoardState.new(p).cuts
			for k in free.size():
				cuts[free[k]] = (bits >> k) & 1
			var now := p.regions(cuts)
			var tidy := true
			for e in cuts.size():
				if cuts[e] and now[p.edges[e].x] == now[p.edges[e].y]:
					tidy = false
					break
			if tidy and Checker.problems(p, cuts).is_empty():
				valid.append(cuts)
		var want: Solver.Result = [Solver.Result.NONE, Solver.Result.UNIQUE, Solver.Result.MANY][mini(2, valid.size())]
		var s := Solver.new(p, 20000)
		check(s.run() == want, "brute %d: %d solutions, solver says %d for %s" % [n, valid.size(), s.result, d])
		solvable += int(not valid.is_empty())
		var wrong := ""
		for k in 60:
			var b := BoardState.new(p)
			var from: PackedByteArray = valid[dice.randi() % valid.size()] if not valid.is_empty() and k % 2 == 0 else truth
			for e in free:
				var roll := dice.randi() % 10
				if roll < 4:
					if from[e]:
						b.set_cut(e, true)
					else:
						b.set_joined(e, true)
			for f in Checker.problems(p, b.cuts, b.joined):
				if not f.final:
					continue
				finals += 1
				for v in valid:
					var fits := true
					for e in v.size():
						if (b.cuts[e] and not v[e]) or (b.joined.has(e) and v[e]):
							fits = false
							break
					if fits:
						wrong = "%s %s joined %s" % [f, b.cuts, b.joined.keys()]
		check(wrong == "", "brute %d: called final but still solvable: %s in %s" % [n, wrong, d])
		made += 1
	print("part %d brute: %d panes, %d solvable, %d final findings checked" % [part, made, solvable, finals])


func _true_clue(p: Pane, owner: PackedInt32Array, type: String, dice: RandomNumberGenerator) -> Dictionary:
	var i := dice.randi() % p.cells.size()
	var piece: Array[Vector2i] = []
	for j in owner.size():
		if owner[j] == owner[i]:
			piece.append(p.cells[j])
	var out := {"t": type, "x": p.cells[i].x, "y": p.cells[i].y}
	match type:
		"area":
			out["n"] = piece.size()
		"poly":
			out["shape"] = Shapes.to_text(piece)
		"compass":
			var reach := Shapes.reach(piece, p.cells[i])
			reach[dice.randi() % 4] = -1
			out["reach"] = reach
		"palisade":
			out["n"] = p.palisade_at(i, owner)
		"watch":
			for y in range(1, p.height):
				for x in range(1, p.width):
					var q := p.corner_cells(Vector2i(x, y))
					if not q.is_empty():
						var meeting := {}
						for j in q:
							meeting[owner[j]] = true
						return {"t": "watch", "x": x, "y": y, "n": meeting.size()}
			return {}
		_:
			var e := dice.randi() % p.edges.size()
			var other: Array[Vector2i] = []
			piece.clear()
			for j in owner.size():
				if owner[j] == owner[p.edges[e].x]:
					piece.append(p.cells[j])
				elif owner[j] == owner[p.edges[e].y]:
					other.append(p.cells[j])
			var gap := piece.size() - other.size()
			var same := Shapes.key(piece) == Shapes.key(other)
			if other.is_empty() or (type == "gemini" and not same) or (type == "delta" and same) or (type == "ineq" and gap == 0):
				return {}
			out.x = p.edge_pos[e].x
			out.y = p.edge_pos[e].y
			out["d"] = p.edge_pos[e].z
			out["n"] = signi(gap) if type == "ineq" else absi(gap)
	return out
