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
	levels(part, parts)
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
	var loose := Pane.from_dict({"rows": ["...", "..."], "rules": [], "clues": []})
	var cut := PackedByteArray()
	cut.resize(loose.edges.size())
	cut[0] = 1
	check(Checker.problems(loose, cut)[0].rule == "loose", "a lead to nowhere is a problem")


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
