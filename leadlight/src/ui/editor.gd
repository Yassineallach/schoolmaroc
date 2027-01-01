class_name Editor
extends Bench
## Makes a pane. The player draws the finished lead first. Clues then take their
## values from it, so a clue can never contradict the intended solution.

signal play_wanted(d: Dictionary)

const CLUES := [["area", "Number"], ["palisade", "Palisade"], ["poly", "Shape"], ["compass", "Compass"],
	["watch", "Corner"], ["gemini", "Gemini"], ["delta", "Delta"], ["ineq", "Bigger"], ["diff", "Gap"],
	["symbol0", "Circle"], ["symbol1", "Square"], ["symbol2", "Triangle"], ["symbol3", "Diamond"]]
const FLAGS := ["boxy", "nonboxy", "rose", "solitude", "match", "mismatch", "mingle", "sizesep", "bricky", "loopy"]
const SHAPES := ["X", "XX", "XXX", "XX/X.", "XXXX", "XXX/X..", "XXX/.X.", "XX/XX", "XX./.XX",
	"XXXXX", "XXXX/X...", "XXX/XX.", "XXX/X.X", "XXX/X../X..", "XXX/.X./.X.", ".X./XXX/.X."]
const VERDICT := {
	Solver.Result.UNIQUE: "Exactly one solution. This pane is ready to share.",
	Solver.Result.MANY: "More than one solution. Add a clue or a rule.",
	Solver.Result.NONE: "No solution fits these rules.",
	Solver.Result.TOO_BIG: "Too many possibilities to test on this phone. Limit the piece size with Precision or Range.",
}

var data := {}
var _pane: Pane
var _changed := false  # a started board fits only the pane as it was
var _state: BoardState
var _name: LineEdit
var _shelf: VBoxContainer
var _help: Label
var _tab := "cut"
var _status: Label
var _test: Button
var _clue := "area"
var _solver: Solver
var _thread: Thread


func _init(d: Dictionary) -> void:
	build("Back to the workshop")
	data = d.duplicate(true)
	if data.is_empty():
		data = {"id": Save.new_custom_id(), "title": "", "rows": [".....", ".....", ".....", ".....", "....."],
				"rules": [], "clues": [], "solution": []}
	_name = LineEdit.new()
	_name.text = data.title
	_name.placeholder_text = Words.of("Name this pane")
	_name.max_length = 32
	_name.accessibility_name = Words.of("Pane name")
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.custom_minimum_size.y = 96
	_name.text_changed.connect(func(t: String) -> void: data.title = t)
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	words.add_child(_name)

	board.live = false
	board.changed.connect(_on_lead)
	board.picked.connect(_on_pick)

	var grid := tool_plate()
	var group := ButtonGroup.new()
	for t: Array in [["hole", "Outline"], ["cut", "Lead"], ["clue", "Clues"]]:
		var b := IconButton.make(t[0], t[1], true, true)
		b.button_group = group
		b.tile = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_mode.bind(t[0]))
		b.button_pressed = t[0] == "cut"
		grid.add_child(b)
	var rules := IconButton.make("settings", "Rules")
	rules.tile = true
	rules.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules.pressed.connect(_open_rules)
	grid.add_child(rules)
	_help = Kit.paragraph("", 27, Kit.PALE)
	var help_box := Control.new()
	help_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	help_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_box.add_child(scrolled(_help))
	chest.add_child(help_box)

	_shelf = VBoxContainer.new()
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status = Kit.paragraph("", 28, Kit.IVORY)
	var shelf_box := ScrollContainer.new()
	shelf_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf_box.follow_focus = true
	words.add_child(shelf_box)
	if Kit.big():
		var all := VBoxContainer.new()
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.add_child(_status)
		all.add_child(_shelf)
		shelf_box.add_child(all)
	else:
		shelf_box.add_child(_shelf)
		words.add_child(_status)
	var ends := Kit.flow()
	words.add_child(ends)
	_test = Kit.button("Test it")
	_test.custom_minimum_size.x = 140
	_test.pressed.connect(_run_test)
	var play := Kit.button("Save and play", "main")
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(func() -> void:
		if _ready_to_play():
			save_now()
			play_wanted.emit(data))
	for b: Button in [_test, play]:
		ends.add_child(b)
	_load_pane()
	_mode("cut")
	_status.text = Words.of("Draw the finished pane first. Clues read their values from it.")


func _load_pane() -> void:
	var cuts := {}
	if _pane:
		for e in _state.cuts.size():
			cuts[_pane.edge_pos[e]] = _state.cuts[e]
	_pane = Pane.from_dict(data)
	var fresh := BoardState.new(_pane)
	if cuts.is_empty() and _pane.solution.size() == _pane.height:
		fresh.cuts = _pane.solution_cuts()
	for e in fresh.cuts.size():
		if cuts.get(_pane.edge_pos[e], 0):
			fresh.cuts[e] = 1
	fresh.fill_blanks()
	_state = fresh
	board.show_pane(_pane, _state)
	fit()


func _mode(m: String) -> void:
	_tab = m
	Kit.clear(_shelf)
	match m:
		"cut":
			board.tool = "cut"
			_help.text = Words.of(PuzzleScreen.HELP)
		"hole":
			board.tool = "pick"
			board.pick_kind = "cell"
			_help.text = Words.of("Tap a cell to leave it out of the window.")
			var wide := HBoxContainer.new()
			_stepper(wide, "Wide", func() -> int: return _pane.width, func(v: int) -> void: _resize(v, _pane.height), 2, Pane.MAX_SIDE)
			var high := HBoxContainer.new()
			_stepper(high, "High", func() -> int: return _pane.height, func(v: int) -> void: _resize(_pane.width, v), 2, Pane.MAX_SIDE)
			for row: HBoxContainer in [wide, high]:
				_shelf.add_child(row)
		"clue":
			board.tool = "pick"
			_help.text = Words.of("Tap the pane to place a clue. Tap it again to take it away.")
			var plate := PanelContainer.new()
			plate.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(4, 4)))
			_shelf.add_child(plate)
			var row := GridContainer.new()
			row.columns = maxi(1, int((words.custom_minimum_size.x - 6) / (ClueButton.widest() + 2)))
			row.add_theme_constant_override("h_separation", 2)
			row.add_theme_constant_override("v_separation", 2)
			plate.add_child(row)
			var group := ButtonGroup.new()
			for c: Array in CLUES:
				var b := ClueButton.new()
				b.type = c[0]
				b.caption = Words.of(c[1])
				b.accessibility_name = b.caption
				b.button_group = group
				b.button_pressed = c[0] == _clue
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(_pick_clue.bind(c[0]))
				row.add_child(b)
			_pick_clue(_clue)


func _stepper(row: HBoxContainer, text: String, read: Callable, write: Callable, lo: int, hi: int, ink := Kit.IVORY) -> void:
	text = Words.of(text)
	var value := Kit.label("", 30, ink)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var update := func() -> void: value.text = "%s %d" % [text, read.call()]
	for k: Array in [["minus", -1, "Less"], ["plus", 1, "More"]]:
		var b := IconButton.make(k[0], "%s: %s" % [text, Words.of(k[2])], false)
		b.ink = ink
		b.pressed.connect(func() -> void:
			var v: int = clampi(read.call() + k[1], lo, hi)
			write.call(v)
			update.call())
		row.add_child(b)
		if k[1] < 0:
			row.add_child(value)
	update.call()


func _pick_clue(c: String) -> void:
	_clue = c
	board.pick_kind = "corner" if c == "watch" else ("edge" if Pane.EDGE_CLUES.has(c) else "cell")


func _resize(w: int, h: int) -> void:
	var rows: Array[String] = []
	var count := 0
	for y in h:
		var row := ""
		for x in w:
			row += _pane.rows[y][x] if y < _pane.height and x < _pane.width else "."
		count += row.count(".")
		rows.append(row)
	if count > Pane.MAX_CELLS:
		_status.text = Words.fill("A pane holds up to {n} cells.", {"n": Pane.MAX_CELLS})
		return
	_set_rows(rows)


func _set_rows(rows: Array[String]) -> void:
	var trial := Pane.from_dict({"rows": rows})
	if trial.cells.size() < 2 or not trial.is_connected_board():
		_status.text = Words.of("The window has to stay in one part.")
		return
	data.rows = rows
	data.clues = data.clues.filter(func(c: Dictionary) -> bool: return _fits_outline(c, trial))
	_edited()
	_load_pane()
	_follow_lead()


static func _fits_outline(c: Dictionary, p: Pane) -> bool:
	var at := Vector2i(int(c.x), int(c.y))
	if c.t == "watch":
		return not p.corner_cells(at).is_empty()
	if Pane.EDGE_CLUES.has(c.t):
		return p.edge_index.has(Vector3i(at.x, at.y, int(c.d)))
	return p.index.has(at)


func _edited() -> void:
	_changed = true
	data["verified"] = false
	_cancel_test()


func _on_lead() -> void:
	_edited()
	_follow_lead()


## Rereads every clue from the lead. Clues the lead has made untrue are removed.
func _follow_lead() -> void:
	var kept: Array = []
	var lost := 0
	for c: Dictionary in data.clues:
		var now := _read_clue(c.t, Vector3i(int(c.x), int(c.y), int(c.get("d", 0))), int(c.get("n", 0)))
		if now.is_empty():
			lost += 1
		else:
			for d in c.get("reach", []).size():  # a shared pane can leave sides blank
				if int(c.reach[d]) < 0:
					now.reach[d] = -1
			kept.append(now)
	data.clues = kept
	_load_pane()
	if lost:
		_status.text = Words.count("{n} clue was no longer true, so I took it away.|{n} clues were no longer true, so I took them away.", lost)


## The clue of this type at this spot that is true of the drawn lead, or empty.
func _read_clue(type: String, at: Vector3i, kind := 0) -> Dictionary:
	var owner := _pane.regions(_state.cuts)
	var out := {"t": type, "x": at.x, "y": at.y}
	if type == "watch":
		var q := _pane.corner_cells(Vector2i(at.x, at.y))
		if q.is_empty():
			return {}
		var meeting := {}
		for i in q:
			meeting[owner[i]] = true
		out["n"] = meeting.size()
		return out
	if Pane.EDGE_CLUES.has(type):
		var e: int = _pane.edge_index.get(at, -1)
		if e < 0 or owner[_pane.edges[e].x] == owner[_pane.edges[e].y]:
			return {}
		out["d"] = at.z
		var a := _piece(owner, _pane.edges[e].x)
		var b := _piece(owner, _pane.edges[e].y)
		var same := Shapes.key(a) == Shapes.key(b)
		if (type == "gemini" and not same) or (type == "delta" and same) or (type == "ineq" and a.size() == b.size()):
			return {}
		if type == "ineq":
			out["n"] = 1 if a.size() > b.size() else -1
		elif type == "diff":
			out["n"] = absi(a.size() - b.size())
		return out
	var i: int = _pane.index.get(Vector2i(at.x, at.y), -1)
	if i < 0:
		return {}
	var piece := _piece(owner, i)
	match type:
		"area":
			out["n"] = piece.size()
		"poly":
			if piece.size() > 8:
				return {}
			out["shape"] = Shapes.key(piece)
		"compass":
			out["reach"] = Shapes.reach(piece, _pane.cells[i])
		"palisade":
			out["n"] = _pane.palisade_at(i, owner)
		"symbol":
			out["n"] = kind
	return out


func _piece(owner: PackedInt32Array, cell: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in owner.size():
		if owner[i] == owner[cell]:
			out.append(_pane.cells[i])
	return out


func _on_pick(kind: String, at: Vector3i) -> void:
	if _tab == "hole":
		var rows: Array[String] = []
		rows.assign(_pane.rows)
		rows[at.y][at.x] = "." if rows[at.y][at.x] == "#" else "#"
		if "".join(rows).count(".") > Pane.MAX_CELLS:
			_status.text = Words.fill("A pane holds up to {n} cells.", {"n": Pane.MAX_CELLS})
			return
		Sound.play("note")
		_set_rows(rows)
		return
	var type := "symbol" if _clue.begins_with("symbol") else _clue
	for c: Dictionary in data.clues:
		var same_kind: bool = (c.t == "watch") == (type == "watch") and Pane.EDGE_CLUES.has(c.t) == Pane.EDGE_CLUES.has(type)
		if same_kind and int(c.x) == at.x and int(c.y) == at.y and int(c.get("d", 0)) == (at.z if kind == "edge" else 0):
			data.clues.erase(c)
			Sound.play("join")
			_edited()
			_load_pane()
			if c.t == type and (type != "symbol" or int(c.n) == int(_clue.right(1))):
				return
			break
	var made := _read_clue(type, at, int(_clue.right(1)) if type == "symbol" else 0)
	if made.is_empty():
		_status.text = Words.of({"gemini": "Gemini needs lead between two pieces of the same shape.", "delta": "Delta needs lead between two different shapes.",
				"ineq": "This sign needs lead between pieces of different sizes.", "diff": "This sign needs lead between two pieces.",
				"poly": "Shapes can show pieces of up to 8 cells."}.get(type, "A corner number needs glass on all four sides."))
		Sound.play("deny")
		return
	data.clues.append(made)
	_status.text = ""
	Sound.play("note")
	_edited()
	_load_pane()


func _rule(type: String) -> Dictionary:
	for r: Dictionary in data.rules:
		if r.t == type:
			return r
	return {}


func _set_rule(type: String, on: bool, start := {}) -> void:
	data.rules = data.rules.filter(func(r: Dictionary) -> bool: return r.t != type)
	if on:
		var r := {"t": type}
		r.merge(start)
		data.rules.append(r)
	_edited()


func _open_rules() -> void:
	var s := Sheet.open(self, "Rules", 900)
	_fill_rules(s)
	s.closed.connect(func() -> void:
		if _rule("bank") and _rule("bank").shapes.is_empty():
			_set_rule("bank", false)
		_load_pane()
		var names := PackedStringArray()
		for r: Dictionary in data.rules:
			names.append(Words.of(RuleBook.NAMES[r.t]))
		_status.text = Words.fill("Rules: {rules}.", {"rules": ", ".join(names)}) if names else Words.of("No rules set. Clues alone can be enough."))


func _fill_rules(s: Sheet) -> void:
	Kit.clear(s.body)
	for t: String in ["precision", "range", "minimum", "maximum", "bank"] + FLAGS:
		var start: Dictionary = {"precision": {"n": 4}, "range": {"lo": 2, "hi": 5}, "minimum": {"n": 3}, "maximum": {"n": 5}, "bank": {"shapes": []}}.get(t, {})
		var now := _rule(t)
		var words := RuleBook.describe(t, now if now else start)
		s.body.add_child(Toggle.make(RuleBook.NAMES[t], words, not now.is_empty(), func(on: bool) -> void:
			_set_rule(t, on, start.duplicate(true))
			if start:
				_fill_rules.call_deferred(s)))
		if now.is_empty() or start.is_empty():
			continue
		if start.has("shapes"):
			s.body.add_child(_shape_picker(now))
			continue
		var row := HBoxContainer.new()
		for k: String in start:
			_stepper(row, {"n": "Cells", "lo": "From", "hi": "To"}[k], func() -> int: return int(now[k]), func(v: int) -> void:
				if (k == "lo" and v > int(now.hi)) or (k == "hi" and v < int(now.lo)):
					return
				now[k] = v
				_edited(), 1, 16, Kit.INK)
		s.body.add_child(row)


func _shape_picker(rule: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for text: String in SHAPES:
		var b := ShapeButton.new()
		b.shape = text
		b.accessibility_name = Tokens.words({"t": "poly", "shape": text})
		b.button_pressed = rule.shapes.has(text)
		b.toggled.connect(func(on: bool) -> void:
			if on and rule.shapes.size() >= 8:
				b.set_pressed_no_signal(false)
				return
			rule.shapes.erase(text)
			if on:
				rule.shapes.append(text)
			_edited())
		flow.add_child(b)
	return flow


func _first_problem() -> String:
	if board.tally().all < 2:
		return Words.of("Draw lead first, so the pane has at least two pieces.")
	var problems := Checker.problems(_pane, _state.cuts)
	if problems.is_empty():
		return ""
	board.mark_problems([problems[0]])
	return "%s %s: %s" % [Words.of("Your lead breaks a rule."), Words.of(RuleBook.NAMES[problems[0].rule]), RuleBook.explain(problems[0])]


func _ready_to_play() -> bool:
	var wrong := _first_problem()
	if wrong:
		_status.text = wrong
		Sound.play("deny")
	return wrong == ""


func _store_solution() -> void:
	var owner := _pane.regions(_state.cuts)
	var rows: Array[String] = []
	for y in _pane.height:
		var row := ""
		for x in _pane.width:
			var i: int = _pane.index.get(Vector2i(x, y), -1)
			row += "#" if i < 0 else String.chr(97 + owner[i])
		rows.append(row)
	data.solution = rows


func save_now() -> void:
	_cancel_test()
	_store_solution()
	if _changed:
		Save.boards.erase(data.id)
	Save.put_custom(data.duplicate(true))


func has_work() -> bool:
	return _state.cuts.has(1) or not data.clues.is_empty() or not data.rules.is_empty()


func _run_test() -> void:
	if _thread or not _ready_to_play():
		return
	_test.disabled = true
	_test.text = Words.of("Testing")
	_status.text = Words.of("Looking for a second solution.")
	_solver = Solver.new(Pane.from_dict(data.duplicate(true)), 12000)
	_thread = Thread.new()
	_thread.start(_solver.run)


func _process(_dt: float) -> void:
	if _thread == null or _thread.is_alive():
		return
	var result: Solver.Result = _thread.wait_to_finish()
	_thread = null
	_test.disabled = false
	_test.text = Words.of("Test it")
	if not _solver.cancelled:
		data["verified"] = result == Solver.Result.UNIQUE
		_status.text = Words.of(VERDICT[result])
		Sound.play("solve" if data.verified else "deny")
		if data.verified:
			board.approve()
	else:
		_status.text = Words.of("The pane changed, so the test stopped.")


func _cancel_test() -> void:
	if _thread:
		_solver.cancelled = true


func _exit_tree() -> void:
	if _thread:
		_solver.cancelled = true
		_thread.wait_to_finish()
		_thread = null


class ClueButton:
	extends Button
	const TARGET := 96.0
	var type := ""
	var caption := ""

	func _init() -> void:
		toggle_mode = true
		custom_minimum_size = Vector2(widest(), 73 + Kit.fs(23))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		pressed.connect(func() -> void: Sound.play("tap"))

	static func widest() -> float:
		var wide := TARGET
		for c: Array in CLUES:
			wide = maxf(wide, Kit.bold.get_string_size(Words.of(c[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(23)).x + 4)
		return wide

	func _draw() -> void:
		if button_pressed:
			draw_style_box(Kit.box(Kit.AMBER), Rect2(Vector2.ZERO, size))
		var clue := {"t": type, "n": 3, "shape": "XX/X.", "d": 0, "reach": [2, 0, 1, 3]}
		if type.begins_with("symbol"):
			clue = {"t": "symbol", "n": int(type.right(1))}
		elif type in ["palisade", "diff"]:
			clue.n = 2
		elif type == "ineq":
			clue.n = 1
		Tokens.draw(self, clue, Vector2(size.x / 2, 36), 76 if type in ["area", "poly", "palisade", "compass"] or type.begins_with("symbol") else 104)
		var w := Kit.bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(23)).x
		draw_string(Kit.bold, Vector2((size.x - w) / 2, size.y - 8), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(23), Kit.INK)


class ShapeButton:
	extends Button
	var shape := ""

	func _init() -> void:
		toggle_mode = true
		custom_minimum_size = Vector2(96, 96)
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		pressed.connect(func() -> void: Sound.play("tap"))

	func _draw() -> void:
		draw_style_box(Kit.box(Kit.AMBER if button_pressed else Kit.IVORY_DOWN, Vector2.ZERO, Kit.INK, 4 if button_pressed else 0), Rect2(Vector2.ZERO, size))
		Tokens.shape(self, Shapes.parse(shape), size / 2, 72, Kit.INK)
