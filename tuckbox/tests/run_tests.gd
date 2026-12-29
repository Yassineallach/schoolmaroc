extends SceneTree
## Rules tests. Run with tests/run.sh, which also builds the C++ trace.
##   godot --headless --path . --script tests/run_tests.gd -- [TRACE_FILE]

const PuzzleScript := preload("res://src/core/puzzle.gd")
const Reader := preload("res://src/core/level_file.gd")

var _checks := 0
var _failed := 0


func _initialize() -> void:
	var by_id := {}
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		for level in Reader.parse(FileAccess.get_file_as_string(args[1])):
			by_id[level.id] = level
	else:
		_check_levels(by_id)
	if args.size() > 0:
		_check_trace(args[0], by_id)
	print("%d levels, %d checks, %d failed" % [by_id.size(), _checks, _failed])
	quit(1 if _failed > 0 or by_id.is_empty() else 0)


func _check_levels(by_id: Dictionary) -> void:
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
	_check_new_rules()
	_check_goals()
	_check_extras_last()
	_check_resume(by_id)
	_check_paint()
	_check_styles()


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FAIL: ", what)


## Whatever a level is painted, everything stands out on every floor and nothing looks alike.
func _check_paint() -> void:
	for scheme in Palette.SCHEMES.size():
		for a in 7:
			var color := Palette.paint(scheme, Palette.PARTS[a])
			for room in 5:
				var ground := Palette.deep(Palette.paint(scheme, Palette.PARTS[room]))
				check(_contrast(color, ground) >= 3.0, "scheme %d: %s on the floor of %s has only %.1f" % [scheme, Palette.PARTS[a], Palette.PARTS[room], _contrast(color, ground)])
			for b in a:
				var other := Palette.paint(scheme, Palette.PARTS[b])
				var apart := Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length()
				check(apart > 0.2, "scheme %d: %s and %s look alike (%.2f)" % [scheme, Palette.PARTS[a], Palette.PARTS[b], apart])


## The Gallery's other ways of drawing keep to the same rule.
func _check_styles() -> void:
	var plain: Dictionary = load("res://src/game/plain_board.gd").PAINTS
	for room: String in ["O", "A", "B", "C", "D"]:
		var ground := Palette.deep(Color(plain[room] as String))
		for part: String in plain:
			var ratio := _contrast(Color(plain[part] as String), ground)
			check(ratio >= 3.0, "plain: %s on the floor of %s has only %.1f" % [part, room, ratio])
	var pencil: GDScript = load("res://src/game/pencil_board.gd")
	for scheme in Palette.SCHEMES.size():
		for part: String in Palette.PARTS:
			var paint := Palette.paint(scheme, part)
			for much: float in [0.1, 0.42]:  # floors, and the crayon on walls
				var ratio := _contrast(pencil.LEAD, (pencil.PAPER as Color).lerp(paint, much).darkened(0.045))
				check(ratio >= 3.0, "pencil: lead on %s has only %.1f" % [part, ratio])


func _contrast(a: Color, b: Color) -> float:
	var one := a.srgb_to_linear().get_luminance() + 0.05
	var two := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(one, two) / minf(one, two)


## Boxes may only open at the middle of a side, because that is where you come in.
func _check_shape(level: Dictionary) -> void:
	var p: Puzzle = Reader.build(level)
	var players := Array(p.who).filter(func(b: int) -> bool: return b >= 0).size()
	check(p.boxes[p.player()].kind == PuzzleScript.Kind.PLAYER or level.marks.player.size() > 0, level.id + ": has a player")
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
		# Doorways away from the middle are for crossing from box to box, in their own worlds.
		var wide: bool = level.id.get_slice("-", 0) in ["tray", "door", "next", "mirror", "deep", "open", "long", "nuts", "app", "gallery"]
		if room.area.size != Vector2i.ONE * room.size:
			_check_long(level.id, room, wide)
			continue
		if boxed:
			check(room.size % 2 == 1 or wide, "%s: room %s needs a middle" % [level.id, room.name])
		for i in room.size:
			for edge: Vector2i in [Vector2i(i, 0), Vector2i(i, room.size - 1), Vector2i(0, i), Vector2i(room.size - 1, i)]:
				if not room.is_wall(edge.x, edge.y):
					check(boxed and (wide or i == room.size / 2), "%s: room %s is open at %s" % [level.id, room.name, edge])
		if boxed and room.size % 2 == 0:
			for i in [room.size / 2 - 1, room.size / 2]:
				check(room.is_wall(i, 0) and room.is_wall(i, room.size - 1) and room.is_wall(0, i) and room.is_wall(room.size - 1, i), "%s: room %s is open where an even side has no middle" % [level.id, room.name])
	check(player_goals == players, level.id + ": needs one face goal for each player")
	check(not p.is_solved(), level.id + ": starts solved")


func _check_long(id: String, room: Object, wide: bool) -> void:
	var last: Vector2i = room.area.end - Vector2i.ONE
	var middle: Vector2i = room.area.position + room.area.size / 2
	check(room.area.size.x % 2 == 1 and room.area.size.y % 2 == 1, "%s: room %s needs a middle" % [id, room.name])
	check(room.area.position * 2 + room.area.size == Vector2i.ONE * room.size, "%s: room %s is off centre" % [id, room.name])
	for y in room.size:
		for x in room.size:
			var cell := Vector2i(x, y)
			if not room.area.has_point(cell):
				check(room.is_wall(x, y), "%s: room %s has a hole in its side at %s" % [id, room.name, cell])
			elif not wide and not room.is_wall(x, y):
				var on_x: bool = x == room.area.position.x or x == last.x
				var on_y: bool = y == room.area.position.y or y == last.y
				check(not on_x and not on_y or not on_y and y == middle.y or not on_x and x == middle.x or room.area.size.x == 1 or room.area.size.y == 1,
						"%s: room %s is open at %s" % [id, room.name, cell])


func _check_solution(level: Dictionary) -> void:
	var p: Puzzle = Reader.build(level)
	for i in level.solution.length():
		check(not p.is_solved(), "%s: solved before move %d" % [level.id, i])
		check(p.step(PuzzleScript.DIR_NAMES.find(level.solution[i])) != null, "%s: move %d is blocked" % [level.id, i])
	check(p.is_solved(), level.id + ": stored solution does not solve it")


func _check_undo(by_id: Dictionary) -> void:
	for id in by_id:
		var p: Puzzle = Reader.build(by_id[id])
		var seen := [p.snapshot()]
		for c in by_id[id].solution:
			p.step(PuzzleScript.DIR_NAMES.find(c))
			seen.push_back(p.snapshot())
		var end := p.snapshot()
		for i in range(seen.size() - 2, -1, -1):
			p.undo()
			check(p.snapshot() == seen[i], "%s: undo to move %d" % [id, i])
		check(not p.undo(), id + ": undo stops at the start")
		while p.redo():
			pass
		check(p.snapshot() == end, id + ": redo returns to the end")
		p.restart()
		check(p.snapshot() == seen[0], id + ": restart")
		p.undo()
		check(p.snapshot() == end, id + ": a restart can be undone")


## One push to the right along the middle row, and where every box ends up.
## Room A opens east, B opens west, C opens on both sides and H is closed.
func _check_swallowing() -> void:
	var cases := [
		["a stuck crate is swallowed", "#.pAy#", {}, "p O3 A O4 y A4"],
		["a crate that can move is only pushed", "#pAy.#", {}, "p O2 A O3 y O4"],
		["no doorway on that side, so you walk in instead", "#.pBy#", {}, "p B0 B O3 y O4"],
		["crates do not swallow", "#.pyy#", {}, "blocked"],
		["going in comes before swallowing", "#.pAB#", {}, "p O3 A B0 B O4"],
		["a stuck room box is swallowed", "#.pAH#", {}, "p O3 A O4 H A4"],
		["a full box can be swallowed", "#.pAH#", {"H": "#y#"}, "p O3 A O4 H A4 y H1"],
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
		var text := "level t\ninf I A\nroom O\n######\n######\n%s\n######\n######\n######\n" % case[1]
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


## Crossing, mirrors, players, taking over, deep loops and the appendix rules.
## Each case: a level, moves, and where everything ends up. "!" is a box the player is in
## charge of and "~" a mirrored one. The outer room shows only its middle row unless given.
## A plain goal takes any box the player is not in charge of, whatever is in it.
func _check_goals() -> void:
	var one := "room O\n#####\n#####\n%s\n#####\n#####\nover O 2 2 %s"
	var room := "\nroom A\n#####\n#...#\n#...#\n#...#\n#####"
	for case: Array in [
		["#py.#", "*", "", true], ["#pA.#", "*", room, true], ["#pT.#", "*", "\ntwin T A\nroom A\n#.A.#\n#...#\n#...#\n#...#\n#####", true],
		["#pI.#", "*", "\ninf I A\nroom A\n#.A.#\n#...#\n#...#\n#...#\n#####", true], ["#pz.#", "*", "", true], ["#pw.#", "*", "", false],
		["#.p.#", "*", "", false], ["#p..#", "*", "", false], ["#.p.#", "@", "", true], ["#py.#", "@", "", false], ["#pA.#", "@", room, false],
	]:
		var level: Array[Dictionary] = Reader.parse("level goal\n" + one % [case[0], case[1]] + case[2])
		check(Reader.build(level[0]).is_solved() == case[3], "goal %s under %s should be %s" % [case[1], case[0], "met" if case[3] else "open"])


func _check_new_rules() -> void:
	var plain := "#####\n#...#\n.....\n#...#\n#####"
	var cases := [
		["crossing keeps your place along the side", "room O\n#####\n#####\n##AB#\n#####\n#####\nroom A\n#####\n#..p.\n#...#\n#...#\n#####\nroom B\n#####\n....#\n#...#\n#...#\n#####",
			"rr", "p!B0,1 AO2,2 BO3,2"],
		["crossing needs a doorway at the same height", "room O\n#####\n#####\n##AB#\n#####\n#####\nroom A\n#####\n#..p.\n#...#\n#...#\n#####\nroom B\n#####\n#...#\n....#\n#...#\n#####",
			"rr", "p!A4,1 AO2,2 BO3,2"],
		["coming in from the open floor lands in the middle", "room O\n#####\n#####\n#.pB#\n#####\n#####\nroom B\n#####\n....#\n....#\n#...#\n#####",
			"r", "p!B0,2 BO3,2"],
		["a box that holds itself can be put in another", "room A\n#######\n#.....#\n#.....#\nBA...p.\n#.....#\n#.....#\n#######\nroom B\n#####\n#####\n#....\n#####\n#####",
			"rrl", "p!A1,3 AB4,2 BA0,3"],
		["and that one then holds itself instead", "room A\n#######\n#.....#\n#.....#\nBA...p.\n#.....#\n#.....#\n#######\nroom B\n#####\n#####\n#....\n#####\n#####",
			"rrll", "p!A0,3 AB4,2 BB3,2"],
		["a box with no walls is left from any cell of its edge", "room O\n#######\n#.....#\n#..A..#\n#.....#\n#.....#\n#.....#\n#######\nroom A\n...\np..\n...",
			"ull", "p!O1,2 AO3,2"],
		["it is still entered at the middle", "room O\n#######\n#.....#\n#pA####\n#.....#\n#.....#\n#.....#\n#######\nroom A\n...\n...\n...",
			"rrrd", "p!A2,2 AO2,2"],
		["and what is pushed in it falls out at the far side", "room O\n#######\n#.....#\n#..A..#\n#.....#\n#.....#\n#.....#\n#######\nroom A\np.y\n...\n...",
			"rr", "p!A2,0 AO3,2 yO4,2"],
		["a doorway off to one side lets you out", "room O\n#####\n#...#\n#.A.#\n#...#\n#####\nroom A\n#####\n#..p.\n#...#\n#...#\n#####",
			"rr", "p!O3,2 AO2,2"],
		["but not in, so the box is pushed", "room O\n#####\n#...#\n#.Ap#\n#...#\n#####\nroom A\n#####\n#....\n#...#\n#...#\n#####",
			"l", "p!O2,2 AO1,2"],
		["and a stuck box stays shut", "room O\n#####\n#...#\n#Ap.#\n#...#\n#####\nroom A\n#####\n#....\n#...#\n#...#\n#####",
			"l", "blocked"],
		["even sides cross too", "room O\n#####\n#####\n##AB#\n#####\n#####\nroom A\n####\n#..#\n#..#\n#.p.\nroom B\n####\n#..#\n#..#\n...#",
			"rr", "p!B0,3 AO2,2 BO3,2"],
		["a mirrored box is entered from its far side", "flip B\nroom O\n#####\n#####\n#.pB#\n#####\n#####\nroom B\n#####\n#...#\n#....\n#...#\n#####",
			"r", "p!~B4,2 B~O3,2"],
		["and right stays right on the way through", "flip B\nroom O\n#####\n#####\n#.pB#\n#####\n#####\nroom B\n#####\n#...#\n#....\n#...#\n#####",
			"rrr", "p!~B2,2 B~O3,2"],
		["coming out of a mirror turns you back", "flip B\nroom O\n#####\n#####\n#.pB#\n#####\n#####\nroom B\n#####\n#...#\n#....\n#...#\n#####",
			"rl", "p!O2,2 B~O3,2"],
		["a room pushed into a mirrored box is mirrored", "flip B\nroom O\n#####\n#####\n#pCB#\n#####\n#####\nroom B\n#####\n#...#\n#....\n#...#\n#####\nroom C\n###\n#.#\n###",
			"r", "p!O2,2 B~O3,2 C~B4,2"],
		["crossing down into a mirror swaps the sides", "flip B\nroom O\n#####\n#####\n##A##\n##B##\n#####\nroom A\n#####\n#...#\n#...#\n#p..#\n#.###\nroom B\n###.#\n#...#\n#...#\n#...#\n#####",
			"dd", "p!~B3,0 AO2,2 B~O2,3"],
		["a long box is entered past its thick sides", "room O\n#####\n#...#\n#.p.#\n#.B.#\n#####\nroom B\n=====\n##.##\n.....\n#####\n=====",
			"d", "p!B2,1 BO2,3"],
		["two players move together", "room O\n#####\n#p..#\n#...#\n#.p.#\n#####", "r", "p!O2,1 p!O3,3"],
		["one may be stuck", "room O\n#####\n#p..#\n#...#\n#..p#\n#####", "r", "p!O2,1 p!O3,3"],
		["one pushed by the other does not move twice", "room O\n#####\n#pp.#\n#...#\n#...#\n#####", "r", "p!O2,1 p!O3,1"],
		["a player that is a box swallows", "player A\nroom O\n#####\n#####\n#.Ay#\n#####\n#####\nroom A\n" + plain, "r", "A!O3,2 yA4,2"],
		["a player can go inside the other player", "player A\nroom O\n#####\n#####\n#.pA#\n#####\n#####\nroom A\n" + plain, "r", "A!O3,2 p!A0,2"],
		["you take over what you are stuck against", "room O\n#####\n#####\n#.pz#\n#####\n#####", "r", "pO2,2 z!O3,2"],
		["and can go back", "room O\n#####\n#####\n#.pz#\n#####\n#####", "rl", "pO1,2 z!O2,2"],
		["pushing comes before taking over", "room O\n#####\n#####\n#pz.#\n#####\n#####", "r", "p!O2,2 zO3,2"],
		["a crate in between takes over nothing", "room O\n#####\n#####\n#pyz#\n#####\n#####", "r", "blocked"],
		["going in comes before taking over", "eyes A\nroom O\n#####\n#####\n#.pA#\n#####\n#####\nroom A\n" + plain, "r", "AO3,2 p!A0,2"],
		["a wall with eyes is not pushed", "room O\n#####\n#####\n#pw.#\n#####\n#####", "r", "pO1,2 w!O2,2"],
		["but moves once you are in it", "room O\n#####\n#####\n#pw.#\n#####\n#####", "rr", "pO1,2 w!O3,2"],
		["a wall is not swallowed", "player A\nroom O\n#####\n#####\n#.Aw#\n#####\n#####\nroom A\n" + plain, "r", "AO2,2 w!O3,2"],
		["an endless way out", "inf I A\ninf J A 2\nroom A\n#pA.#\n#..I#\n#...#\n#.J.#\n#####", "u", "p!A3,0 AA2,0 IA3,1 JA2,3"],
		["and an endless way out of that one", "inf I A\ninf J A 2\nroom A\n#pAI#\n#...#\n#...#\n#.J.#\n#####", "u", "p!A2,2 AA2,0 IA3,0 JA2,3"],
		["the endless way out belongs to the room it comes back to", "inf I A\ninf J B\nroom A\n#pB.#\n#...#\n#..J#\n#I..#\n#####\nroom B\n#.A.#\n#...#\n#...#\n#...#\n#####", "u", "AB2,0 BA2,0 IA1,3 JA3,2 p!A1,2"],
		["and not to one it only passed through", "inf J B\nroom A\n#pB.#\n#...#\n#...#\n#.J.#\n#####\nroom B\n#.A.#\n#...#\n#...#\n#...#\n#####", "u", "AB2,0 BA2,0 JA2,3 p!v3,2 vv3,3"],
		["the endless way in belongs to the doorway it comes back to", "eps E A\neps F B\nroom O\n#####\n#EF.#\n#.pA#\n#..B#\n#####\nroom A\n#####\n#####\nT####\n#####\n#####\nroom B\n#####\n#####\nU####\n#####\n#####\nroom E\n#####\n#####\n...##\n#####\n#####\nroom F\n#####\n#####\n...##\n#####\n#####\ntwin T B\ntwin U A", "r", "AO3,2 BO3,3 EO1,1 FO2,1 TA0,2 UB0,2 p!E0,2"],
		["an endless way in", "twin T A\neps E A\nroom O\n#####\n#####\n#.pA#\n##E##\n#####\nroom A\n#####\n#####\nT####\n#####\n#####\nroom E\n#####\n#####\n...##\n#####\n#####", "r", "p!E0,2 AO3,2 TA0,2 EO2,3"],
		["and an endless way in to that one", "twin T A\ntwin U A\neps E A\neps F A 2\nroom O\n#####\n#####\n#.pA#\n##EF#\n#####\nroom A\n#####\n#####\nT####\n#####\n#####\nroom E\n#####\n#####\nU####\n#####\n#####\nroom F\n#####\n#####\n...##\n#####\n#####", "r", "p!F0,2 AO3,2 TA0,2 EO2,3 UE0,2 FO3,3"],
		["enter first: a loose box is entered", "rule enterfirst\nroom O\n#####\n#####\n#pA.#\n#####\n#####\nroom A\n" + plain, "r", "AO2,2 p!A0,2"],
		["enter first: a shut box is pushed", "rule enterfirst\nroom O\n#####\n#####\n#pA.#\n#####\n#####\nroom A\n#####\n#...#\n#...#\n#...#\n#####", "r", "AO3,2 p!O2,2"],
		["extrude: a wall outside pushes the box back", "rule extrude\nroom O\n#####\n#####\n#..A#\n#####\n#####\nroom A\n#####\n#...#\n#...p\n#...#\n#####", "r", "AO2,2 p!O3,2"],
		["without that rule nothing happens", "room O\n#####\n#####\n#..A#\n#####\n#####\nroom A\n#####\n#...#\n#...p\n#...#\n#####", "r", "blocked"],
		["extrude works for a pushed crate", "rule extrude\nroom O\n#####\n#####\n#..A#\n#####\n#####\nroom A\n#####\n#...#\n#..py\n#...#\n#####", "r", "AO2,2 p!A4,2 yO3,2"],
		["inner push: a wall inside moves the box", "rule innerpush\nroom O\n#####\n#####\n#A..#\n#####\n#####\nroom A\n#####\n#..p#\n#...#\n#...#\n#####", "r", "AO2,2 p!A3,1"],
		["inner push reaches through a crate", "rule innerpush\nroom O\n#####\n#####\n#A..#\n#####\n#####\nroom A\n#####\n#.py#\n#...#\n#...#\n#####", "r", "AO2,2 p!A2,1 yA3,1"],
	]
	for case in cases:
		var p: Puzzle = Reader.build(Reader.parse("level t\n" + case[1])[0])
		var ok := true
		for c: String in case[2]:
			ok = p.step(PuzzleScript.DIR_NAMES.find(c)) != null
		var got: Array[String] = []
		for b in p.boxes.size():
			if p.pos[b].x >= 0:
				var marks := ("!" if p.is_controlled(b) else "") + ("~" if p.is_flipped(b) else "")
				got.push_back("%s%s%s%d,%d" % [p.boxes[b].name, marks, p.rooms[p.pos[b].x].name, p.pos[b].y, p.pos[b].z])
		var want := Array((case[3] as String).split(" "))
		got.sort()
		want.sort()
		check(Array(got) == want if case[3] != "blocked" else not ok, "%s: got %s, expected %s" % [case[0], got, want])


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
		q.resume(p.snapshot())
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
			var before := p.snapshot()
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
	for extra: int in [p.flips, p.who[0] + 1, p.who[1] + 1]:
		h = (h * 31 + extra) & 0xFFFFFFFF
	return h
