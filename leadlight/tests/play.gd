extends Node
## Plays the real game beside the main scene: reading aloud by touch, new looks in the middle
## of a pane, animations that never hold up a touch, backups and clearing.
## Run: godot --headless -s tests/drive_main.gd -- node=play

const QUIET := Story.FIRST_NOTE + 39  # every note but the last was read

var passed := 0
var failed := 0
var heard: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _main() -> Control:
	return get_tree().root.get_node("Main")


func _puzzle() -> PuzzleScreen:
	return _main()._page as PuzzleScreen


func _frames(n := 4) -> void:
	for _i in n:
		await get_tree().process_frame


func _secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _run() -> void:
	await _frames()
	Save.path = "user://play_test_%d.json" % OS.get_process_id()
	Save.settings.merge({"reduced_motion": true, "sounds": 0.0, "music": 0.0, "ambience": 0.0}, true)
	for t in RuleBook.ORDER:
		Save.rules_seen[t] = true
	Reader.spoke.connect(func(text: String) -> void: heard.append(text))
	full()
	ratings()
	await reading()
	await looks()
	await glass()
	await benches()
	table()
	await quick_hands()
	await corrections()
	await answers()
	await rewards()
	await islands()
	await still()
	await story()
	await tracks()
	await sheets_hold()
	await own_panes()
	await data()
	spare()
	for ending in ["", ".old"]:
		DirAccess.remove_absolute(Save.path + ending)
	print("play: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _touch(at: Vector2, down: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)


func _slide(at: Vector2, by := Vector2.ZERO, id := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = at
	e.relative = by
	get_viewport().push_input(e, true)


func _hear(at: Vector2) -> String:
	heard.clear()
	_touch(at, true)
	await _secs(0.25)
	_touch(at, false)
	return heard[-1] if not heard.is_empty() else ""


func _twice(at: Vector2) -> void:
	for _i in 2:
		_touch(at, true)
		_touch(at, false)
	await _frames()


func _flick(way: Vector2) -> String:
	heard.clear()
	_touch(Vector2(600, 400), true)
	_slide(Vector2(600, 400) + way, way)
	_touch(Vector2(600, 400) + way, false)
	await _frames(2)
	return heard[-1] if not heard.is_empty() else ""


func _button(text: String) -> Control:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and text in [b.text, b.accessibility_name]:
			return b
	return null


func _spot(x: float, y: float) -> Vector2:
	var b := _puzzle().board
	return b.global_position + b.board_rect().position + Vector2(x, y) * b.cell_size()


## A thousand restored panes must not make saving slow, and a kept pane must come back whole.
func full() -> void:
	Save.boards = {}
	Save.solved = {}
	for id: String in Levels.panes:
		var p := Levels.pane(id)
		var s := BoardState.new(p)
		s.cuts = p.solution_cuts()
		s.fill_blanks()
		Save.solved[id] = true
		Save.boards[id] = s.to_glass()
		var again := BoardState.new(p)
		again.load_dict(JSON.parse_string(JSON.stringify(Save.boards[id])))
		check(again.cuts == s.cuts and again.colours == s.colours, id + " comes back as it was left")
	var t := Time.get_ticks_usec()
	Save.write()
	var spent := (Time.get_ticks_usec() - t) / 1000.0
	var size := FileAccess.get_file_as_bytes(Save.path).size()
	check(size < 160_000 and spent < 60, "a full save stays small: %d bytes, %.1f ms" % [size, spent])
	print("play: a full save takes %d kB and %.1f ms" % [size / 1024, spent])
	check(Save.read_backup(Save.backup()).boards.size() == Levels.panes.size(), "a full backup reads back")
	var seen := Save.rules_seen
	Save.clear_progress()
	Save.told = QUIET
	Save.rules_seen = seen


func ratings() -> void:
	var numbers := {}
	for id: String in Levels.panes:
		var p: Pane = Levels.panes[id]
		check(p.difficulty >= 1 and p.difficulty <= 7, id + " has a difficulty from 1 to 7")
		check(p.number().length() == 5 and not numbers.has(p.number()), id + " has a number of its own")
		numbers[p.number()] = true
	check(Levels.panes["1-1"].number() == "26256", "numbers stay the same between versions")
	check(Levels.tier(2) != Levels.tier(3) and Levels.tier(5) != Levels.tier(6), "tiers change after 2 and 5")


func reading() -> void:
	var go := _button("Restore the first pane").get_global_rect().get_center()
	await _hear(Vector2(200, 200))
	check(heard.is_empty(), "nothing is spoken until it is turned on")
	Save.set_setting("read_aloud", true)
	check(await _hear(go) == "Restore the first pane, button", "holding reads the button")
	check(_main()._title != null, "holding does not press it")
	await _twice(Vector2(1000, 600))
	check(_main()._title == null and _puzzle() != null, "two taps anywhere press the button read last")
	check(heard.any(func(t: String) -> bool: return "Every piece has exactly 3 cells" in t), "a new pane reads its rules")
	var s := _puzzle().state
	check("Row 1, column 1. Blank" in await _hear(_spot(.5, .5)), "a cell reads its place and paint")
	await _twice(_spot(.5, .5))
	check(s.colours[0] >= 0 and "piece of 1 cell" in heard[-1], "two taps paint the cell and say so")
	await _hear(_spot(1.5, .5))
	await _twice(_spot(1.5, .5))
	check(s.group_size(0) == 2 and "piece of 2 cells" in heard[-1], "the next cell joins the piece")
	await _twice(_spot(1.5, .5))
	check("Piece finished with 2 cells" in heard[-1], "two taps on the piece finish it")
	await _hear(_spot(2.5, .5))
	await _twice(_spot(2.5, .5))
	check(s.group_size(0) == 2, "the cell after that starts a new piece")
	await _hear(_button("Lead").get_global_rect().get_center())
	check(heard[-1] == "Lead, not chosen", "a tool says if it is chosen")
	await _twice(Vector2(1000, 600))
	check(_puzzle().board.tool == "cut" and heard[-1] == "Lead, chosen", "two taps choose the tool")
	var line := await _hear(_spot(2.5, 2.0))
	check("Line below row 2, column 3. No lead." == line, "the lead tool reads lines")
	await _twice(Vector2(1000, 600))
	check(heard[-1].ends_with(". Lead."), "two taps lay the lead")
	await _hear(_button("Undo").get_global_rect().get_center())
	var next := await _flick(Vector2(200, 0))
	check(next.begins_with("Redo"), "a flick right goes to the next thing")
	check((await _flick(Vector2(-200, 0))).begins_with("Undo"), "a flick left goes back")
	_puzzle()._pause.start()
	heard.clear()
	var sheet := SettingsSheet.open(_main())
	await _frames()
	await _secs(0.6)
	check(heard[-1].begins_with("Settings"), "a sheet reads its title and nothing behind it talks over it: %s" % [heard])
	var spot := sheet.get_global_rect().get_center()
	_touch(spot, true)
	_touch(spot + Vector2(80, 0), true, 1)
	for k in 6:
		_slide(spot - Vector2(0, 40 * k), Vector2(0, -40))
		_slide(spot + Vector2(80, -40 * k), Vector2(0, -40), 1)
	_touch(spot, false)
	_touch(spot, false, 1)
	check(sheet.scrolled() > 150, "two fingers scroll")
	sheet.close()
	Save.set_setting("read_aloud", false)
	await _secs(0.4)


func looks() -> void:
	_main().open_pane("1-2")
	await _frames()
	_puzzle().board.read_at(_spot(.5, .5))
	_puzzle()._pick_tool("brush")
	_puzzle().board.read_at(_spot(.5, .5))
	_puzzle().board.read_act()
	var old := _puzzle()
	check(old.state.can_undo(), "a painted cell can be undone")
	SettingsSheet.open(_main())
	Save.set_setting("text_size", 2.0)
	await _frames(6)
	check(_puzzle() != old and _puzzle().state.can_undo(), "undo survives a new text size")
	check(get_tree().get_nodes_in_group("sheets").size() == 1, "settings stay open")
	(get_tree().get_nodes_in_group("sheets")[0] as Sheet).close()
	RuleCard.open(_puzzle(), "precision", {"t": "precision", "n": 4}, true)
	await _frames(8)
	check((get_tree().get_nodes_in_group("sheets")[-1] as Sheet).scrolled() == 0, "a card opens at its top")
	(get_tree().get_nodes_in_group("sheets")[-1] as Sheet).close()
	await _frames()
	Save.set_setting("show_check", false)
	check(not _puzzle()._check.visible, "the check button can be hidden at once")
	Save.set_setting("show_check", true)
	Save.set_setting("text_size", 1.0)
	await _frames()
	var before := _puzzle().board.state
	SettingsSheet.open(_puzzle())
	Save.set_setting("language", "ja")
	await _frames(4)
	check(_puzzle().board.state == before, "another language keeps the pane as it was")
	check(_puzzle()._undo._word == "元に戻す", "and changes the words on the page")
	check(get_tree().get_nodes_in_group("sheets").size() == 1, "the settings stay open for another language")
	(get_tree().get_nodes_in_group("sheets")[0] as Sheet).close()
	Save.set_setting("language", "en")
	await _frames(4)
	check(_puzzle()._undo._word == "Undo", "English comes back")


## Linear RGB as an eye without one kind of cone sees it (Machado and others, 2009).
const SIGHT := {
	"full": [1, 0, 0, 0, 1, 0, 0, 0, 1],
	"no red": [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
	"no green": [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881],
	"no blue": [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900],
}


## The colour in OKLab, where distance follows the eye.
func _seen(c: Color, eye: Array) -> Vector3:
	var l := c.srgb_to_linear()
	var k: Array = []
	for r in 3:
		k.append(clampf(l.r * eye[r * 3] + l.g * eye[r * 3 + 1] + l.b * eye[r * 3 + 2], 0, 1))
	var a := pow(0.4122214708 * k[0] + 0.5363325363 * k[1] + 0.0514459929 * k[2], 1 / 3.0)
	var b := pow(0.2119034982 * k[0] + 0.6806995451 * k[1] + 0.1073969566 * k[2], 1 / 3.0)
	var d := pow(0.0883024619 * k[0] + 0.2817188376 * k[1] + 0.6299787005 * k[2], 1 / 3.0)
	return Vector3(0.2104542553 * a + 0.7936177850 * b - 0.0040720468 * d,
			1.9779984951 * a - 2.4285922050 * b + 0.4505937099 * d,
			0.0259040371 * a + 0.7827717662 * b - 0.8086757660 * d)


func _closest(palette: String, eye: Array) -> float:
	var least := INF
	for i in Kit.GLASSES:
		for j in i:
			least = minf(least, _seen(Kit.PALETTES[palette].glass[i], eye).distance_to(_seen(Kit.PALETTES[palette].glass[j], eye)))
	return least


func glass() -> void:
	check(Save.CHOICES.palette == Kit.PALETTES.keys(), "every palette can be chosen")
	for id: String in Kit.PALETTES:
		var p: Dictionary = Kit.PALETTES[id]
		check(p.glass.size() == Kit.GLASSES and p.names.size() == Kit.GLASSES, id + " has all its colours")
		check(_closest(id, SIGHT.full) > 0.06, id + " has no two colours alike")
	for eye: String in SIGHT:
		check(_closest("clear", SIGHT[eye]) > 0.12, "the clear palette stays apart: " + eye)
	_main().open_pane("3-9")
	await _frames()
	var board := _puzzle().board
	board.state.begin()
	board.state.paint(0, 0)
	board.state.commit()
	board.refresh()
	var jewel := board._shown[0]
	Save.set_setting("palette", "clear")
	await _frames()
	board = _puzzle().board
	check(board._shown[0] == Kit.PALETTES.clear.glass[0] and board._shown[0] != jewel, "a new palette recolours the open pane")
	check(_puzzle().state.can_undo(), "and keeps its undo history")
	check(board.cell_text(0).contains("Brick"), "the reader uses the names of the palette")
	Save.set_setting("patterns", true)
	await _frames()
	check(_puzzle().board._shader.get_shader_parameter("patterns") == true, "patterns reach the glass")
	Save.set_setting("patterns", false)
	Save.set_setting("palette", "jewel")
	await _frames()
	for id: String in Levels.panes:
		var pane: Pane = Levels.panes[id]
		var view := BoardView.new()
		view.show_pane(pane)
		var owner := pane.regions(view.state.cuts)
		var alike := 0
		for e in pane.edges.size():
			if owner[pane.edges[e].x] != owner[pane.edges[e].y] and view._tone[pane.edges[e].x] == view._tone[pane.edges[e].y]:
				alike += 1
		check(alike == 0, id + ": neighbouring pieces differ in shade")
		view.free()


## What lies on the bench keeps off cells, buttons and words.
func benches() -> void:
	var laid := 0
	var tools := 0
	for id: String in ["1-1", "2-5", "3-12", "4-1", "5-1", "6-1"]:
		_main().open_pane(id)
		await _frames(6)
		var page := _puzzle()
		check(page._bench.scene == BenchTop.SCENE_OF[Levels.panes[id].island], id + " has the bench of its island")
		var taken: Array[Rect2] = []
		page._gather(page.tools, taken, [] as Array[Rect2])
		page._gather(page.words, taken, [] as Array[Rect2])
		var u := page.board.cell_size()
		for c in page.board.pane.cells:
			taken.append(Rect2(page.board.global_position + page.board.board_rect().position + Vector2(c) * u, Vector2(u, u)))
		for prop: String in page._bench._spots:
			laid += 1
			var body := page._bench._body(prop, page._bench._spots[prop])
			check(not taken.any(func(r: Rect2) -> bool: return r.intersects(body)), "%s: the %s lies clear" % [id, prop])
		var slab := page.slab()
		var glass := page.board.board_rect()
		glass.position += page.board.global_position
		check(Rect2(Vector2.ZERO, page.size).encloses(slab) and slab.grow(-8).encloses(glass), id + " lies on a board that ends inside the page")
		for t: Array in page._bench._by_edge:
			tools += 1
			var wide: float = t[0].get_size().x / 2 * t[2] * 0.6
			check(absf(t[1].x - glass.get_center().x) - wide / 2 > glass.size.x / 2, id + " keeps its tools off the glass")
	check(laid >= 6 and tools >= 2, "the benches are not bare: %d props, %d tools" % [laid, tools])


## Every duration lives in one file and has a still version.
func table() -> void:
	for id: String in Motion.TABLE:
		var row: Array = Motion.TABLE[id]
		check(row.size() == 4 and row[0] > 0 and row[3] <= maxf(row[0], Motion.FADE), id + " has a still version no longer than the moving one")
	var dirs: Array[String] = ["res://src", "res://src/ui", "res://src/core", "res://src/world"]
	for dir in dirs:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd") or file == "motion.gd":
				continue
			var text := FileAccess.get_file_as_string(dir + "/" + file)
			for word: String in ["set_trans(", "set_ease(", "tween_property"]:
				check(not word in text, "%s leaves %s to the motion table" % [file, word])


func _press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _click(at: Vector2) -> void:
	_press(at, true)
	_press(at, false)


func _middle(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _lay_all_leads() -> void:
	var b := _puzzle().board
	var want := b.pane.solution_cuts()
	for e in want.size():
		if want[e] and not b.state.cuts[e]:
			var ends: Array[Vector2] = b._edge_ends(e)
			_click(b.global_position + (ends[0] + ends[1]) / 2)


## On a pane: whatever moves, the next touch counts in the same frame.
func quick_hands() -> void:
	Save.settings.merge({"reduced_motion": false, "tool": "both"}, true)
	Save.solved = {}
	Save.boards = {}
	_main().open_pane("1-1")
	await _frames(3)
	var page := _puzzle()
	var b := page.board
	check(page._rules.get_child(-1).open < 1.0, "the rules are still unrolling")
	_click(_spot(1, .5))
	_click(_spot(2, .5))
	check(b.state.cuts.count(1) == 2, "two quick taps lay two leads meanwhile")
	check(b._lead.count(1.0) < 2, "and the leads are still growing")
	_click(_spot(1, .5))
	check(b.state.cuts.count(1) == 1, "lead that is growing can be lifted")
	await _secs(0.3)
	check(b._lead.count(1.0) == 1 and b._lead.count(0.0) == b._lead.size() - 1, "in the end the picture is what the board holds")

	for e: int in b.pane.cell_edges[0]:
		if e >= 0 and not b.state.cuts[e]:
			b.state.begin()
			b.state.set_cut(e, true)
			b.state.commit()
	b.refresh()
	b.changed.emit()
	page._show_marks()
	var red := page._rules.get_children().filter(func(r: RuleRow) -> bool: return r.is_broken())
	check(red.size() > 0 and b._marked, "a finished piece of the wrong size is marked")
	check(red[0]._drawn < 1.0, "the pen is still drawing")
	check(b._ink.count() >= red.size() and b._ink.look(0).x < 1.0, "on the pane too")
	_press(_spot(.5, 1.5), true)
	check(not b._marked and not red[0].is_broken(), "the next touch takes the marks away at once")
	_press(_spot(.5, 1.5), false)
	await _secs(0.3)
	check(b._broken.is_empty() and b._ink.count() == 0 and red[0]._frame == 0.0, "and their ink fades out")

	page.state.restart()
	b.refresh()
	page._on_changed()
	_lay_all_leads()
	check(page._was_solved and b._since >= 0, "the last lead solves the pane and the seams glow")
	check(not page.state.colours.has(-1), "every piece has glass at once")
	check(range(b.pane.cells.size()).all(func(i: int) -> bool: return b._reveal(i) == 1.0 and b._shine(i) >= 0.7), "all of it whole and bright in that frame")
	check(b._shader.get_shader_parameter("swell") == 1.0, "and every seam at its brightest")
	var next := _button("Next pane")
	check(next != null and not next.disabled, "the way on is there in the same frame")
	var was := page.state.colours[0]
	_click(_spot(.5, .5))
	check(page.state.colours[0] != was, "a tap recolours a piece while the glow runs")
	var last := 0.0
	for i in b._wave.values():
		last = maxf(last, i)
	check(last <= 0.9 and b._wave.size() == _pieces(b), "the shimmer reaches every piece within a second")
	await _frames(2)
	_click(_middle(next))
	check(_puzzle() != page, "the next pane opens during the glow")

	await _frames(3)
	_puzzle()._open_more()
	await _secs(0.4)
	var paper: Sheet = get_tree().get_nodes_in_group("sheets")[0]
	check(paper._open == 1.0 and not paper._roll.visible, "a sheet unrolls to the end")
	paper.close()
	_click(_middle(_puzzle()._tools["note"]))
	check(_puzzle().board.tool == "note", "a button under a sheet that rolls up works at once")
	_puzzle()._tools["both"].button_pressed = true
	_puzzle()._pick_tool("both")


## Mistakes are marked one after another, and the bench lives a little meanwhile.
func corrections() -> void:
	var at: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	check(Corrections.outlines(at).size() == 1 and Corrections.outlines(at)[0].size() == 8, "one line goes round the six corners of an L")
	at = [Vector2i(0, 0), Vector2i(1, 1)]
	check(Corrections.outlines(at).size() == 2, "cells that touch by a corner get a line each")
	at = []
	for i in 9:
		if i != 4:
			at.append(Vector2i(i % 3, i / 3))
	var ring := Corrections.outlines(at)
	check(ring.size() == 2, "a hole gets its own line")
	for line in ring:
		for p in line:
			check(at.has(Vector2i(p.floor())), "which lies on the glass")

	Save.solved = {}
	Save.boards = {}
	_main().open_pane("1-4")
	await _frames(3)
	var page := _puzzle()
	var b := page.board
	for i: int in [b.pane.index[Vector2i(0, 1)], b.pane.index[Vector2i(4, 1)]]:
		b.state.begin()
		for e: int in b.pane.cell_edges[i]:
			if e >= 0:
				b.state.set_cut(e, true)
		b.state.commit()
	b.refresh()
	b.changed.emit()
	page._pause.stop()
	page._show_marks()
	check(b._ink.count() == 2, "two pieces are wrong")
	await _secs(0.3)
	check(b._ink.look(0).x == 1.0 and b._ink.look(1).x == 0.0, "the second mark waits for the first")
	await _secs(0.45)
	check(b._ink.look(1).x == 1.0 and b._ink.look(0) == Vector2.ONE, "then both are there and stay")
	_press(_spot(2.5, 2.5), true)
	check(b._ink.is_leaving(), "a touch wipes them")
	_press(_spot(2.5, 2.5), false)

	var was := page._bench._clock
	await _frames(3)
	check(page._bench._clock > was, "the branch sways over the bench")
	Save.settings.reduced_motion = true
	was = page._bench._clock
	await _frames(3)
	check(page._bench._clock == was, "but holds still with Reduce motion")
	Save.settings.reduced_motion = false


## What the bench does in answer to a touch, and that none of it is in the way.
func answers() -> void:
	Save.solved = {}
	Save.boards = {}
	_main().open_pane("2-7")
	await _frames(3)
	var b := _puzzle().board
	check(b._laid != INF and b._popped(Vector2(5, 5)) == 0.0, "the clues are still being put on")
	_press(_spot(2.5, .5), true)
	check(b._laid == INF and b._popped(Vector2(5, 5)) == 1.0, "the first touch finds every clue in its place")
	check(b.state.colours[b.pane.index[Vector2i(2, 0)]] >= 0, "and counts itself")
	_press(_spot(2.5, .5), false)

	_main().open_pane("1-4")
	await _frames(3)
	b = _puzzle().board
	_press(_spot(1, 1), true)
	for y in range(1, 13):
		var e := InputEventMouseMotion.new()
		e.position = _spot(1, 1 + y / 4.0)
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(e, true)
	check(b.state.cuts.count(1) == 3 and b._heat.count(INF) == b._heat.size() - 4, "three new leads are hot at their four corners")
	check(b.bits.count() == 18, "each throws a few sparks, and the one that closes a piece some more")
	_press(_spot(1, 4), false)
	var piece: Array[int] = [b.pane.index[Vector2i(0, 1)], b.pane.index[Vector2i(0, 2)], b.pane.index[Vector2i(0, 3)]]
	piece.sort_custom(func(x: int, y: int) -> bool: return b._poured[x] > b._poured[y])
	check(b._poured[piece[0]] > 0 and b._poured[piece[2]] < 0, "colour starts by the finger and runs on")
	check(is_equal_approx(b._poured[piece[0]] - b._poured[piece[1]], b._fill[piece[1]] * 0.79), "in one front")
	check(b._proud.size() == 1 and b._gleam[piece[0]] <= 0.0 and b._chimes.size() == 1, "a piece that fits gleams and sounds")
	await _secs(0.8)
	check(piece.all(func(i: int) -> bool: return b._reveal(i) == 1.0) and b._chimes.is_empty() and b.bits.count() == 0, "then all is quiet")
	_puzzle()._undo.pressed.emit()
	_puzzle()._redo.pressed.emit()
	check(b._chimes.is_empty(), "undo and redo earn no praise")
	for _i in 100:
		b.bits.sparks(Vector2.ZERO, 9)
	check(b.bits.count() == Splinters.MOST, "the bench never fills with sparks")
	_lay_all_leads()
	_press(_spot(.5, 1.5), true)
	_press(_spot(.5, 1.5), false)
	await _secs(1.3)
	var page := _puzzle()
	check(page._seal._by == 1.0 and page._seal.modulate.a == 1.0 and page._glasses._fall == 1.0, "the seal is down and the glass is in the strip")
	check(page._glasses._have == 1 and page._glasses._all == 5, "which shows one pane of five")
	check(b.offset_transform_scale == Vector2.ONE, "and the pane lies still")
	_click(_middle(_button("Next pane")))
	check(page.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED and _puzzle() != page, "a page that fades takes no touches")
	await _secs(0.5)
	check(not is_instance_valid(page), "and is gone soon after")


## Runs of pieces that fit, blows, and the feel of buttons.
func rewards() -> void:
	Save.solved = {}
	Save.boards = {}
	_main().open_pane("2-7")
	await _frames(3)
	var page := _puzzle()
	var b := page.board
	var answer := b.pane.regions(b.pane.solution_cuts())
	var runs: Array[int] = []
	for piece in 4:
		b.state.begin()
		b.state.place_piece(answer, piece)
		b.state.commit()
		b.refresh()
		b._praise()
		runs.append(b._run_of)
	check(runs[0] >= 1 and runs[3] >= 4 and runs[1] > runs[0] and runs[3] > runs[2], "pieces that fit make a run: %s" % [runs])
	check(b.praise._tag.run == b._run_of and b.praise.count() > 1 and b.bits.count() > 10, "which is counted and lights up")
	check(b.bits.count() <= Splinters.MOST and b.praise._seams.size() <= Praise.MOST, "within bounds")
	page._undo.pressed.emit()
	check(b._run_of == 0, "an undo ends the run")
	await _secs(1.1)
	check(b.praise.count() == 0 and b.bits.count() == 0 and not b.praise.is_processing() and not b.bits.is_processing(), "and the lights go out")
	check(b.bits._spare.size() > 10, "bits are kept to be thrown again")

	b.knock(Vector2(0, 6))
	await _frames(3)
	check(b.offset_transform_position.length() > 0.0 and b.offset_transform_position.length() < 8.0, "a blow moves the pane a little")
	await _secs(0.4)
	check(b.offset_transform_position == Vector2.ZERO, "and it comes back to its place")

	var go := page._check
	go.button_down.emit()
	await _secs(0.1)
	var s := go.offset_transform_scale
	check(s.y < s.x and s.y > 0.85 and s.x < 1.0, "a button is pressed flat: %s" % s)
	go.button_up.emit()
	await _secs(0.5)
	check(go.offset_transform_scale.is_equal_approx(Vector2.ONE), "and springs back to its shape")
	Feel.by_mouse = true
	go.mouse_entered.emit()
	await _secs(0.25)
	check(go.offset_transform_scale.x > 1.0, "it swells under a mouse")
	go.mouse_exited.emit()
	await _secs(0.25)
	Feel.by_mouse = false
	go.mouse_entered.emit()
	await _secs(0.1)
	check(go.offset_transform_scale.is_equal_approx(Vector2.ONE), "but not under a finger")
	check(page._redo.disabled == false, "there is something to redo")
	page._redo.disabled = true
	_click(_middle(page._redo))
	await _frames(3)
	check(page._redo.offset_transform_position.x != 0.0, "a button that is off shakes its head")
	await _secs(0.5)
	check(page._redo.offset_transform_position.x == 0.0, "once")


func _pieces(b: BoardView) -> int:
	var seen := {}
	for r in b._owner:
		seen[r] = true
	return seen.size()


## On the islands: celebrations run by themselves and end with any touch, which still counts.
func islands() -> void:
	Save.solved = {"1-1": true, "1-2": true, "1-3": true}
	Save.boards = {}
	Save.opened = 1
	_main()._won.clear()
	_main().open_pane("1-4")
	await _frames(3)
	_lay_all_leads()
	check(_puzzle()._new_stage, "the fourth pane restores the first window")
	check(Levels.stage(0) == 1 and Levels.stage(0, ["1-4"]) == 0, "and it was not restored before")
	_main()._leave_page()
	var world: World = _main().world
	var hud: Hud = _main().hud
	check(world.show_.busy() and world.active, "the pane flies and the islands can be used")
	check(hud._count.text == "3 of 5 panes", "the count waits for the pane")
	check(world._mist[1].visible and not world._bridges[0].visible, "the next island is still under mist")
	check(not world.altars_in_view().any(func(a: Dictionary) -> bool: return a.id.begins_with("2")), "and shows no badges")
	await _secs(0.1)
	check(hud._next.has_meta("feel") and (hud._next.get_meta("feel") as Feel)._runs.has("breath"), "the button that leads on breathes")
	_press(Vector2(640, 60), true)
	check(not world.show_.busy() and hud._count.text == "4 of 5 panes", "a touch ends the show and the pane counts")
	check(not world._mist[1].visible and world._bridges[0].visible and world._bridges[0].scale.y == 1.0, "the bridge stands")
	check(world._held.is_empty() and world._daylight[0] == 1.0, "the window is lit and daylight is back")
	check(world._builder.mats[0].ground.next_pass == null and not world.show_._halo.visible, "no light is left behind")
	check("shines again" in hud._toast_text.text and "Rose Garden" in hud._toast_text.text, "all the news is told")
	check(world.steady, "the picture holds still under the finger")
	_press(Vector2(640, 60), false)
	await _frames(2)
	check(not world.steady, "and moves on once it lifts")

	_click(_middle(_button("Journal")))
	await _frames(2)
	check(_main()._page is Journal, "buttons work right after")
	_main()._leave_page()
	check(not world.show_.busy(), "nothing is celebrated twice")

	_main()._dive_to("1-5")
	check(_main()._page == null and _main()._coming.modulate.a == 0.0, "the camera goes down first")
	await _frames(2)
	_press(Vector2(640, 360), true)
	check(_puzzle() != null and _puzzle().pane.id == "1-5", "a touch on the way opens the pane at once")
	_press(Vector2(640, 360), false)
	check(_puzzle().state.brushed.is_empty() and not _puzzle().state.cuts.has(1), "and does not paint")
	await _frames(2)
	var first: Vector2i = _puzzle().pane.cells[0]
	_click(_spot(first.x + .5, first.y + .5))
	check(not _puzzle().state.brushed.is_empty() or _puzzle().state.cuts.has(1), "the one after it does")
	_main()._leave_page()
	_main()._dive_to("1-5")
	for _i in 40:
		if _puzzle() == null:
			await _secs(0.02)
	check(_puzzle() != null and _puzzle().modulate.a < 1.0, "without a touch the pane opens before the camera is down")
	_click(_spot(first.x + .5, first.y + .5))
	check(_puzzle().state.can_undo(), "it takes touches while it fades in")
	await _secs(0.3)
	check(world.visible and world._resting, "a picture of the islands is still due")
	RenderingServer.frame_post_draw.emit()  # nothing is drawn without a screen
	check(get_viewport().disable_3d and not world.visible and _puzzle().modulate.a == 1.0, "then the islands rest")
	_meets()
	_round_the_bench()


## At the end of its way the camera shows the pane on the altar just as it lies on the bench.
func _meets() -> void:
	var world: World = _main().world
	var b := _puzzle().board
	check(b.offset_transform_scale.is_equal_approx(Vector2.ONE) and b.offset_transform_position.length() < 0.1, "the pane has come to rest")
	world._sink(1.0)
	world._look(1.0)
	var spot := world.pane_spot()
	var want := b.global_position + b.board_rect().get_center()
	check((spot[0] as Vector2).distance_to(want) < 1.0, "the pane on the altar meets the one on the bench: %s, %s" % [spot[0], want])
	check(absf(spot[1] / b.cell_size() - 1.0) < 0.01, "and is as large: %s, %s" % [spot[1], b.cell_size()])
	world._sink(0.0)


func _round_the_bench() -> void:
	var wood: ShaderMaterial = _puzzle()._bench._wood.material
	check(wood.get_shader_parameter("seen") == 1.0 and wood.get_shader_parameter("island") != null, "the island shows round the bench")
	_main().open_pane("30-1")
	wood = _puzzle()._bench._wood.material
	check(wood.get_shader_parameter("seen") == 0.0, "and the sky where the island is not built")
	check(_main().find_children("*", "Backdrop", true, false).size() <= 1, "a picture goes with its page")
	_main().open_pane("1-5")


## With "Reduce motion" every effect is over at once or only fades.
func still() -> void:
	Save.settings.reduced_motion = true
	Save.solved = {}
	for id: String in Levels.panes:
		Save.solved[id] = true
	Save.solved.erase("40-3")
	Save.boards = {}
	Save.told = QUIET + 1
	Save.opened = Isles.LIST.size()
	_main().open_pane("40-3")
	await _frames(3)
	_lay_all_leads()
	var b := _puzzle().board
	check(b._since >= 0 and b._shine(0) == 0.0, "the glow swells once and no shimmer runs")
	check(b.bits.count() == 0 and b.offset_transform_scale == Vector2.ONE and b._gleam[0] == INF and b._reveal(0) == 1.0, "nothing flies, swings or pours")
	b.knock(Vector2(0, 6))
	check(b.praise.count() == 0 and b._hit_for == INF, "the pane takes no blows and no seam lights up")
	check(b._lead == PackedFloat32Array(Array(b.state.cuts).map(func(c: int) -> float: return float(c))), "leads are whole at once")
	_main()._leave_page()
	await _frames(3)
	var world: World = _main().world
	check(not world.show_.busy() and world._held.is_empty() and world._dive == 0.0, "nothing flies and the window is lit")
	check("gold" in _main().hud._toast_text.text and "Every great window" in _main().hud._toast_text.text, "the news comes in words")
	check(Levels.window_state(39) == "gold", "the last window is gold")
	world.jolt(0.2)
	check(world._sagging == 0.0, "the camera takes no blows")


func _solve_island(i: int, most: int) -> Array[String]:
	var now: Array[String] = []
	for id in Levels.visible_ids(i).slice(0, most):
		if not Save.is_solved(id):
			Save.solved[id] = true
			now.append(id)
	return now


## The news on the islands has been read.
func _news_over() -> void:
	var hud: Hud = _main().hud
	if hud._toast.visible:
		hud._toast_tween.custom_step(60.0)
	await _frames(2)


## The letter, the notes, the names and the ending, each once and in its place.
func story() -> void:
	var main := _main()
	var hud: Hud = main.hud
	check(Story.NOTES.size() == Levels.ISLANDS.size() and Story.CHAPTERS.size() == Isles.CHAPTERS.size(), "a note for each island, a line for each chapter")
	var names := Story.names().map(func(n: Array) -> String: return n[0])
	check(names.size() == Story.ABOARD and Story.NAMES.reduce(func(sum: int, a: Array) -> int: return sum + a.size(), 0) == Story.ABOARD, "a name for each hidden pane: %d" % names.size())
	for n: String in names:
		check(names.count(n) == 1, "%s is on board once" % n)
	Save.solved = {}
	Save.boards = {}
	await _news_over()
	Save.told = 0
	Save.opened = 1
	main._won.clear()
	main.world.visit(0)
	main._show_world()
	await _frames(3)
	var sheets := get_tree().get_nodes_in_group("sheets")
	check(sheets.size() == 1 and not hud.card._open, "it starts with the letter alone")
	main._go_back()
	await _frames(3)
	check(Save.told == 2 and hud.card._open and hud.card._text.text == Story.GROUND, "then one looks at the ground")
	hud.card.turn()
	check(not hud.card._open, "a tap puts the card away")
	main._show_world()
	await _frames(3)
	check(not hud.card._open, "and it stays away")

	main._won.assign(_solve_island(0, Levels.gate_need(0)))
	main._show_world()
	await _frames(3)
	check(hud._toast.visible and not hud.card._open and Save.told == 2, "news comes before a note")
	await _news_over()
	check(hud.card._open and hud.card._text.text == Story.NOTES[0] and Save.told == 3, "the first window brings a note")
	main.open_pane("1-1")
	main._leave_page()
	await _frames(3)
	check(hud.card._open and hud.card._text.text == Story.NOTES[0], "it waits while a pane is open")
	hud.card.turn()
	var hidden := Levels.hidden_ids(0)[0]
	Save.solved[hidden] = true
	main._won.assign([hidden])
	main._show_world()
	await _frames(3)
	await _news_over()
	check(hud.card._open and hud.card._text.text == Story.NAMES[0][0], "a hidden pane has a name in its lead: %s" % hud.card._text.text)
	hud.card.turn()

	for i in range(1, 6):
		_solve_island(i, 99)
	main._show_world()
	await _frames(3)
	await _news_over()
	var read: Array[String] = []
	while hud.card._open and read.size() < 20:
		read.append(hud.card._text.text)
		hud.card.turn()
	check(read == Story.NOTES.slice(1, 6) + [Story.CHAPTERS[1]], "all notes come in order, and the line of the new chapter: %d" % read.size())
	check(Save.told == Story.FIRST_NOTE + 6, "and are kept as read")
	var code := Save.read_backup(Save.backup())
	check(int(code.told) == Save.told, "a backup knows them")

	for i in range(6, 40):
		_solve_island(i, 99)
	Save.solved.erase("40-3")
	Save.told = QUIET
	for i in 40:
		for id in Levels.hidden_ids(i):
			Save.solved.erase(id)
	check(Story.ends(), "with the last great window the ferry may come")
	for quiet: bool in [true, false]:
		Save.settings.reduced_motion = quiet
		if quiet:
			main.world.visit(39)
			main._show_world()
		else:
			main._open_journal()
			main._open_letters()
			await _frames(3)
			(_button("Watch the ferry come home") as Button).pressed.emit()
		await _frames(3)
		var ending: Ending = main._ending
		check(ending != null and not hud.visible and not main.world.active, "the ferry comes home")
		if ending == null:
			return
		check(ending._text.text == Story.ENDING[0], "the ending starts with the last pane")
		for n in range(1, Story.ENDING.size()):
			if n == 3:
				main._go_back()
			else:
				_click(Vector2(300, 200))
			await _frames(2)
			check(ending._text.text == Story.ENDING[n], "each tap goes on by one line, %d" % n)
			check(ending._names.visible == (n == Ending.NAMES_AT), "the names stand on their own page")
		var ferry: Ferry = main.world.ferry()
		check(ferry._way == 1.0 and ferry.visible and not ferry._lights.visible, "the ferry is at its mooring")
		_click(Vector2(300, 200))
		_click(Vector2(300, 200))
		await _frames(3)
		check(main._ending == null and hud.visible and main.world.active and main.world._shot == 0.0, "then the islands are back")
		await _news_over()
		check(Story.ended() and hud.card._open == quiet, "and the last note comes once")
		if quiet:
			check(hud.card._text.text == Story.NOTES[39], "from Kettle Ridge")
			hud.card.turn()
	Save.settings.reduced_motion = true
	main._show_world()
	await _frames(3)
	check(main._ending == null, "the ending plays by itself only once")


func tracks() -> void:
	var world: World = _main().world
	Save.settings.music = 0.02
	Save.settings_changed.emit()
	for c in Isles.CHAPTERS.size():
		world.visit(Isles.CHAPTERS[c].from)
		check(Sound._music.stream.resource_path.ends_with("music%d.ogg" % (c + 1)), "chapter %d has its own music" % (c + 1))
		check(Sound._music.playing and Sound._music.stream.loop, "and it goes round")
	var last := Sound._music
	world.visit(Isles.CHAPTERS[5].from + 1)
	check(Sound._music == last, "the music stays within a chapter")
	Sound._music.seek(30.0)
	await _frames()
	world.visit(0)
	check(Sound._old == last and Sound._music != last, "the old track fades under the new one")
	await _frames(3)
	check(Sound._music.volume_db < linear_to_db(0.014) - 6, "which starts softly")
	world.visit(Isles.CHAPTERS[5].from)
	check(Sound._music.get_playback_position() > 25.0 or Sound._places[5] >= 30.0, "a track goes on from where it was left")
	await _secs(Sound.TURN + 0.3)
	check(Sound._old == null and absf(Sound._music.volume_db - linear_to_db(0.014)) < 0.1, "one track is left at full strength")
	Sound.hush(0.05)
	check(Sound._music.volume_db < linear_to_db(0.014) - 5.9, "it steps back for a chord")
	await _secs(0.7)
	check(absf(Sound._music.volume_db - linear_to_db(0.014)) < 0.1, "and returns")
	world.visit(0)
	Save.settings.music = 0.0
	Save.settings_changed.emit()
	check(Sound._old == null and Sound._music.stream_paused, "switched off, nothing plays on")


func data() -> void:
	Save.solved = {"1-1": true, "1-2": true}
	var code := Save.backup()
	check(Save.read_backup(code).solved.size() == 2, "a backup reads back")
	for bad: String in ["", "LEADSAVE1.", "LEADSAVE1.abcd", code.left(-9), code.substr(4), "LEADSAVE1.W10="]:
		check(Save.read_backup(bad).is_empty(), "a damaged backup is refused: " + bad.left(16))
	Save.clear_progress()
	check(Save.solved.is_empty() and Save.boards.is_empty(), "clearing forgets the panes")
	Save.restore(Save.read_backup(code))
	check(Save.solved.size() == 2, "a backup brings them back")
	Save.restore({"solved": {}, "boards": {"1-1": {"colours": "x"}, "1-2": 4}, "player": {"x": "a"}, "custom": [3, {}]})
	check(Save.boards.is_empty() and Save.custom.is_empty(), "broken parts of a backup are dropped")
	var board := {"cuts": "", "colours": [], "brushed": [1]}
	var own := {"id": "my-1", "rows": ["....", "...."], "rules": [{"t": "mingle", "shapes": ["XX"]}], "clues": [], "verified": true}
	for version: int in range(1, Save.VERSION + 1):
		Save.restore({"version": version, "solved": {"5-8": true, "3-14": true}, "boards": {"1-3": board, "5-8": board, "3-14": board, "7-12": board}, "custom": [own]})
		check(Save.boards.has("1-3"), "a board of a pane that stayed is kept")
		check(Save.boards.has("5-8") == (version >= 9) and Save.boards.has("3-14") == (version >= 3), "a board of a remade pane goes only with an old save")
		check(Save.boards.has("7-12") == (version >= 9), "and one remade later goes with a later save too")
		check(Save.is_solved("5-8") and Save.is_solved("3-14") and Save.custom.size() == 1, "what was restored stays")
		check(Save.custom[0].verified == (version >= 2), "an old Mingle pane has to be tested again")
	_main().start_again()
	await _frames(6)
	check(_main()._title != null and not get_viewport().disable_3d, "the islands show again after starting over")
	var file := FileAccess.open(Save.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"settings": {"mark_mistakes": false, "text_size": 9.0, "quality": "best"}}))
	file.close()
	Save.load_file()
	check(Save.settings.errors == "off", "the old mistakes switch carries over")
	check(Save.settings.text_size == 1.0 and Save.settings.quality == "best", "settings out of range are ignored")


## The hero stops while a sheet is open, so no pane can open below it.
func sheets_hold() -> void:
	var main := _main()
	while main._page:
		main._leave_page()
		await _frames()
	if main._title:
		main._begin()
		await _frames(8)
	var w: World = main.world
	w.visit(0)
	await _frames()
	w.go_to("1-2")
	await _secs(0.2)
	check(not w._path.is_empty(), "the hero is on the way")
	var s := SettingsSheet.open(main)
	await _secs(2.5)
	check(main._page == null, "no pane opens under a sheet")
	s.close()
	for _i in 60:
		await _secs(0.1)
		if main._page:
			break
	check(main._page is PuzzleScreen, "with the sheet gone the hero goes on to the pane")
	main._leave_page()
	await _frames(6)
	Save.settings.reduced_motion = false
	w._dive_id = ""
	main._dive_to("1-3")
	check(main._diving == "1-3" and not w.dives_to("1-3"), "the camera waits for the page")
	main.open_pane("1-3")  # what a touch does on the way down
	await _secs(0.6)
	check(_puzzle() != null and _puzzle().pane.id == "1-3" and _puzzle().modulate.a == 1.0, "a second tap opens the pane at once")
	Save.settings.reduced_motion = true
	main._leave_page()
	await _frames(6)


func own_panes() -> void:
	var d := Levels.pane("1-2").to_dict()
	d["id"] = "my-look"
	d["verified"] = true
	Save.put_custom(d)
	Save.boards["my-look"] = {"cuts": "1"}
	_main()._open_workshop()
	_main()._open_editor(Save.custom[-1])
	await _frames()
	_main()._leave_page()
	check(Save.boards.has("my-look"), "a look in the editor keeps the started pane")
	_main()._open_editor(Save.custom[-1])
	await _frames()
	(_main()._page as Editor)._set_rule("boxy", true)
	_main()._leave_page()
	check(not Save.boards.has("my-look"), "a change starts it again")
	Save.remove_custom("my-look")
	_main()._leave_page()
	await _frames()
	var v := WindowView.new(0)
	add_child(v)
	for id in Levels.visible_ids(0):
		Save.solved[id] = true
	for id in Levels.visible_ids(1):
		Save.solved.erase(id)
	v._show(0)
	var lit: float = v._wall.material.get_shader_parameter("glow")
	v._show(1)
	check(lit > 1.3 and v._wall.material.get_shader_parameter("glow") == 0.0, "each window gives its own light")
	v.queue_free()


func spare() -> void:
	Save.solved["1-1"] = true
	Save.write()
	Save.load_file()
	var file := FileAccess.open(Save.path, FileAccess.WRITE)
	file.store_string("{\"solved\": {\"1-")
	file.close()
	Save.load_file()
	check(Save.is_solved("1-1"), "a damaged save falls back on the one of the last start")
