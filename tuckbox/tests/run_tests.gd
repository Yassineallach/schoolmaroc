extends SceneTree
## Rules tests. Run with tests/run.sh, which also builds the C++ trace.
##   godot --headless --path . --script tests/run_tests.gd -- [TRACE_FILE]

const PuzzleScript := preload("res://src/core/puzzle.gd")
const Reader := preload("res://src/core/level_file.gd")

var _checks := 0
var _failed := 0


func _initialize() -> void:
	var by_id := {}
	for file in DirAccess.get_files_at("res://levels"):
		if not file.ends_with(".txt"):
			continue
		var levels: Array[Dictionary] = Reader.load_all("res://levels/" + file)
		for level in levels:
			check(not by_id.has(level.id), "level id %s is used twice" % level.id)
			by_id[level.id] = level
			_check_shape(level)
			_check_solution(level)
	_check_undo(by_id)
	_check_swallowing()
	_check_heavy()
	_check_extras_last()
	_check_resume(by_id)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_check_trace(args[0], by_id)
	print("%d levels, %d checks, %d failed" % [by_id.size(), _checks, _failed])
	quit(1 if _failed > 0 or by_id.is_empty() else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FAIL: ", what)


## Boxes may only open at the middle of a side, because that is where you come in.
func _check_shape(level: Dictionary) -> void:
	var p: Puzzle = Reader.build(level)
	check(p.boxes[0].kind == PuzzleScript.Kind.PLAYER, level.id + ": has a player")
	var player_goals := 0
	for r in p.rooms.size():
		var room := p.rooms[r]
		for goal in room.goals:
			player_goals += 1 if goal.type == "@" else 0
			check(not room.is_wall(goal.cell.x, goal.cell.y), level.id + ": a goal is inside a wall")
			check(not room.hidden, level.id + ": a goal cannot be seen")
		if room.hidden:
			continue
		var boxed := p.box_of(r) >= 0
		if boxed:
			check(room.size % 2 == 1, "%s: room %s needs a middle" % [level.id, room.name])
		for i in room.size:
			for edge: Vector2i in [Vector2i(i, 0), Vector2i(i, room.size - 1), Vector2i(0, i), Vector2i(room.size - 1, i)]:
				if not room.is_wall(edge.x, edge.y):
					check(boxed and i == room.size / 2, "%s: room %s is open at %s" % [level.id, room.name, edge])
	check(player_goals == 1, level.id + ": needs exactly one player goal")
	check(not p.is_solved(), level.id + ": starts solved")


func _check_solution(level: Dictionary) -> void:
	var p: Puzzle = Reader.build(level)
	for i in level.solution.length():
		check(not p.is_solved(), "%s: solved before move %d" % [level.id, i])
		check(p.step(PuzzleScript.DIR_NAMES.find(level.solution[i])) != null, "%s: move %d is blocked" % [level.id, i])
	check(p.is_solved(), level.id + ": stored solution does not solve it")


func _check_undo(by_id: Dictionary) -> void:
	for id in by_id:
		var p: Puzzle = Reader.build(by_id[id])
		var seen := [p.pos.duplicate()]
		for c in by_id[id].solution:
			p.step(PuzzleScript.DIR_NAMES.find(c))
			seen.push_back(p.pos.duplicate())
		var end := p.pos.duplicate()
		for i in range(seen.size() - 2, -1, -1):
			p.undo()
			check(p.pos == seen[i], "%s: undo to move %d" % [id, i])
		check(not p.undo(), id + ": undo stops at the start")
		while p.redo():
			pass
		check(p.pos == end, id + ": redo returns to the end")
		p.restart()
		check(p.pos == seen[0], id + ": restart")
		p.undo()
		check(p.pos == end, id + ": a restart can be undone")


## One push to the right along the middle row, and where every box ends up.
## Room A opens east, B opens west, C opens on both sides and H is closed and heavy.
func _check_swallowing() -> void:
	var cases := [
		["a stuck crate is swallowed", "#.pAy#", {}, "p O3 A O4 y A4"],
		["a crate that can move is only pushed", "#pAy.#", {}, "p O2 A O3 y O4"],
		["no doorway on that side, so you walk in instead", "#.pBy#", {}, "p B0 B O3 y O4"],
		["crates do not swallow", "#.pyy#", {}, "blocked"],
		["going in comes before swallowing", "#.pAB#", {}, "p O3 A B0 B O4"],
		["a stuck room box is swallowed", "#.pAH#", {}, "p O3 A O4 H A4"],
		["a full heavy box can be swallowed", "#.pAH#", {"H": "#y#"}, "p O3 A O4 H A4 y H1"],
		["the box furthest away goes first", "#pBAy#", {}, "p O2 B O3 A O4 y A4"],
		["what is inside makes room", "#.pAy#", {"A": "#...y"}, "p O3 A O4 y A3 y A4"],
		["no room inside", "#.pAy#", {"A": "#yyyy"}, "blocked"],
		["a full row spills out behind", "#.pCy#", {"C": "yyyyy"}, "p O3 C O4 y O2 y C0 y C1 y C2 y C3 y C4"],
		["the infinity box cannot be entered", "#..pI#", {}, "blocked"],
		["the infinity box can be swallowed", "#.pAI#", {}, "p O3 A O4 I A4"],
	]
	for case in cases:
		var rows := {"A": "#....", "B": "....#", "C": ".....", "H": "#.#"}
		rows.merge(case[2], true)
		var text := "level t\ninf I A\nheavy H\nroom O\n######\n######\n%s\n######\n######\n######\n" % case[1]
		for name: String in ["A", "B", "C", "H"]:
			var n: int = rows[name].length()
			text += "room %s\n" % name
			for y in n:
				var row: String = "#".repeat(n)
				if y == n / 2:
					row = rows[name]
				text += row + "\n"
		var p: Puzzle = Reader.build(Reader.parse(text)[0])
		var got := "blocked"
		if p.step(1) != null:
			var all: Array[String] = []
			for b in p.boxes.size():
				if p.pos[b].x >= 0:
					all.push_back("%s %s%d" % [p.boxes[b].name, p.rooms[p.pos[b].x].name, p.pos[b].y])
			all.sort()
			got = " ".join(all)
		var want := "blocked"
		if case[3] != "blocked":
			var parts: PackedStringArray = case[3].split(" ")
			var all: Array[String] = []
			for i in range(0, parts.size(), 2):
				all.push_back(parts[i] + " " + parts[i + 1])
			all.sort()
			want = " ".join(all)
		check(got == want, "%s: got [%s], expected [%s]" % [case[0], got, want])


## Pushing right into box A on open floor: does it slide away, or do you walk in?
func _check_heavy() -> void:
	for case in [["heavy A", "y", "enters"], ["heavy A", ".", "pushes"], ["", "y", "pushes"], ["heavy A", "B", "enters"]]:
		var text := "level t\n%s\nroom O\n#######\n#######\n#######\n#.pA.@#\n#######\n#######\n#######\n" % case[0]
		text += "room A\n#####\n#.%s.#\n....#\n#...#\n#####\nroom B\n###\n#.#\n###\n" % case[1]
		var p: Puzzle = Reader.build(Reader.parse(text)[0])
		p.step(1)
		var did := "enters" if p.player_room() == 1 else "pushes"
		check(did == case[2], "[%s] with %s inside: %s, expected %s" % [case[0], case[1], did, case[2]])
		if did == "enters":
			var box := p.box_at(0, 3, 3)
			check(p.is_full(box), "the box reads as full")
	# Emptied, it moves again. The player inside does not count.
	var emptied: Puzzle = Reader.build(Reader.parse("level t\nheavy A\nroom O\n#######\n#######\n#######\n#.pA.@#\n#######\n#######\n#######\nroom A\n#####\n#...#\n....y\n#...#\n#####\n")[0])
	for i in 5:
		emptied.step(1)
	check(emptied.player_room() == 1 and not emptied.is_full(emptied.box_at(0, 3, 3)), "pushing the crate out empties the box")
	for i in 5:
		emptied.step(3)
	emptied.step(1)
	check(emptied.box_at(0, 3, 3) == 0, "the emptied box can be pushed")


## The menus number extras after the main path, so files must list them last.
func _check_extras_last() -> void:
	for file in DirAccess.get_files_at("res://levels"):
		if file.ends_with(".txt"):
			var extras := false
			for level in Reader.load_all("res://levels/" + file):
				check(level.side or not extras, level.id + ": a main level comes after an extra")
				extras = extras or level.side


func _check_resume(by_id: Dictionary) -> void:
	for id in by_id:
		var p: Puzzle = Reader.build(by_id[id])
		var half: int = by_id[id].solution.length() / 2
		for c in by_id[id].solution.substr(0, half):
			p.step(PuzzleScript.DIR_NAMES.find(c))
		var q: Puzzle = Reader.build(by_id[id])
		q.resume(p.pos)
		for c in by_id[id].solution.substr(half):
			q.step(PuzzleScript.DIR_NAMES.find(c))
		check(q.is_solved(), id + ": can be finished after resuming")


## Replay random play from the C++ rules and compare every position.
func _check_trace(path: String, by_id: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	var steps := 0
	while not file.eof_reached():
		var part := file.get_line().split(" ", false)
		if part.size() < 4:
			continue
		var p: Puzzle = Reader.build(by_id[part[0]])
		var marks := part[2].split(",", false)
		for i in part[1].length():
			var before := p.pos.duplicate()
			p.step(PuzzleScript.DIR_NAMES.find(part[1][i]))
			steps += 1
			if not _is_sound(p, before):
				check(false, "%s: a box was lost, doubled up or put in a wall after %s" % [part[0], part[1].substr(0, i + 1)])
				break
			if _digest(p) != marks[i].hex_to_int():
				check(false, "%s: the two rule engines differ after %s" % [part[0], part[1].substr(0, i + 1)])
				break
		check(p.is_solved() == (part[3] == "1"), part[0] + ": engines agree on solved")
	check(steps > 0, "trace file has content")
	print("compared %d random steps with the C++ rules" % steps)


## Nothing is ever destroyed, and no two boxes share a cell.
func _is_sound(p: Puzzle, before: Array[Vector3i]) -> bool:
	var seen := {}
	for b in p.pos.size():
		var at := p.pos[b]
		if at.x < 0:
			if before[b].x >= 0:
				return false
			continue
		if seen.has(at) or p.rooms[at.x].is_wall(at.y, at.z):
			return false
		seen[at] = true
	return true


func _digest(p: Puzzle) -> int:
	var h := 7
	for at in p.pos:
		h = (h * 31 + (at.x + 1) * 961 + at.y * 31 + at.z) & 0xFFFFFFFF
	return h
