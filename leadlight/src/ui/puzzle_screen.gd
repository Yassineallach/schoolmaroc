class_name PuzzleScreen
extends Bench
## Playing a pane: tools under the left thumb, rules and Check on the right.

signal next_wanted(id: String)
signal solved(id: String)

const STAMPS: Array[String] = ["×", "?", "1", "2", "3", "4", "5", "6", "7", "8"]
const HELP := {
	"cut": "Drag along the grid to lay lead. Tap a line to add or lift one.",
	"join": "Drag across cells that belong together. Tap a line to join or free it.",
}

var pane: Pane
var state: BoardState
var custom := false

var _title: Label
var _place: Label
var _rules: VBoxContainer
var _rule_scroll: ScrollContainer
var _status: Label
var _check: Button
var _shelf: Control  # swatches, stamps or help, depending on the tool
var _plate: PanelContainer
var _tools := {}
var _undo: IconButton
var _redo: IconButton
var _view: IconButton
var _acts: HBoxContainer
var _done: PanelContainer
var _was_solved := false


func _init() -> void:
	build("Back to the island")
	_view = IconButton.make("view", "Show glass colours", false, true)
	_view.quiet = true
	_view.button_pressed = true
	_view.toggled.connect(func(on: bool) -> void: board.set_shade(on))
	corner.add_child(_view)
	var grid := tool_plate()
	_plate = grid.get_parent()
	var group := ButtonGroup.new()
	for t: Array in [["cut", "Cut"], ["join", "Join"], ["paint", "Paint"], ["note", "Note"]]:
		var b := IconButton.make(t[0], t[1], true, true)
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pick_tool.bind(t[0]))
		_tools[t[0]] = b
		grid.add_child(b)
	_shelf = Control.new()
	_shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tools.add_child(_shelf)

	board.changed.connect(_on_changed)

	var top := HBoxContainer.new()
	words.add_child(top)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", -2)
	top.add_child(names)
	_title = Kit.label("", 42, Kit.IVORY, Kit.display())
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(_title)
	_place = Kit.label("", 27, Kit.PALE)
	names.add_child(_place)
	var more := IconButton.make("more", "More", false)
	more.pressed.connect(_open_more)
	top.add_child(more)

	_rule_scroll = ScrollContainer.new()
	_rule_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rule_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rule_scroll.follow_focus = true
	words.add_child(_rule_scroll)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(10, 6)))
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_rule_scroll.add_child(strip)
	_rules = VBoxContainer.new()
	_rules.add_theme_constant_override("separation", 0)
	strip.add_child(_rules)

	_status = Kit.paragraph("", 28, Kit.IVORY)
	words.add_child(_status)
	_acts = HBoxContainer.new()
	_acts.add_theme_constant_override("separation", 6)
	words.add_child(_acts)
	_undo = IconButton.make("undo", "Undo")
	_redo = IconButton.make("redo", "Redo")
	for b: IconButton in [_undo, _redo]:
		b._fill = Kit.STONE_UP
		b.custom_minimum_size.x = 104
		_acts.add_child(b)
	_undo.pressed.connect(_step.bind(false))
	_redo.pressed.connect(_step.bind(true))
	_check = Kit.button("Check", "stone")
	_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_check.pressed.connect(_on_check)
	_acts.add_child(_check)

	_done = PanelContainer.new()
	_done.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(24, 20)))
	_done.visible = false
	words.add_child(_done)


func open(p: Pane, title: String, place := "", is_custom := false) -> void:
	pane = p
	custom = is_custom
	state = BoardState.new(p)
	state.auto_colour = Save.settings.auto_colour
	if Save.boards.has(p.id):
		state.load_dict(Save.boards[p.id])
	_title.text = title
	_place.text = place
	_place.visible = place != ""
	Kit.clear(_rules)
	for t in p.active_types():
		var r := RuleRow.make(t, p)
		r.pressed.connect(func() -> void: RuleCard.open(self, t, p.rule(t)))
		_rules.add_child(r)
	_rules.get_parent().visible = _rules.get_child_count() > 0
	board.live = Save.settings.live_check
	board.show_pane(p, state)
	fit()
	_tools["cut"].button_pressed = true
	_pick_tool("cut")
	_was_solved = Save.is_solved(p.id) and _is_solved()
	_show_done(_was_solved)
	_refresh_status()
	glow(1.0 if _was_solved else 0.0)
	_teach.call_deferred()


## New rules get their card the first time they appear.
func _teach() -> void:
	for t in pane.active_types():
		if not Save.rules_seen.has(t):
			Save.rules_seen[t] = true
			Save.write()
			var card := RuleCard.open(self, t, pane.rule(t), true)
			card.closed.connect(_teach)
			return


func _is_solved() -> bool:
	return Checker.problems(pane, state.cuts).is_empty()


func _pick_tool(t: String) -> void:
	board.tool = t
	Kit.clear(_shelf)
	if HELP.has(t):
		var h := Kit.paragraph(HELP[t], 27, Kit.PALE)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_top = 8
		_shelf.add_child(h)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_shelf.add_child(grid)
	var group := ButtonGroup.new()
	for i in (Kit.GLASS.size() if t == "paint" else STAMPS.size()):
		var b := Swatch.new()
		b.button_group = group
		if t == "paint":
			b.colour = Kit.GLASS[i]
			b.tooltip_text = Kit.GLASS_NAMES[i]
			b.button_pressed = i == board.colour
			b.pressed.connect(func() -> void: board.colour = i)
		else:
			b.text_mark = STAMPS[i]
			b.tooltip_text = "Mark " + STAMPS[i]
			b.button_pressed = STAMPS[i] == board.stamp
			b.pressed.connect(func() -> void: board.stamp = STAMPS[i])
		b.accessibility_name = b.tooltip_text
		grid.add_child(b)


func _step(forward: bool) -> void:
	if forward:
		state.redo()
	else:
		state.undo()
	board.clear_marks()
	board.refresh()
	_on_changed()


func _on_changed() -> void:
	Save.boards[pane.id] = state.to_dict()
	var now := _is_solved()
	if now and not _was_solved:
		_finish()
	_was_solved = now
	_refresh_status()
	Save.write()


func _refresh_status() -> void:
	_undo.disabled = not state.can_undo()
	_redo.disabled = not state.can_redo()
	_undo.queue_redraw()
	_redo.queue_redraw()
	var now := board.tally()
	if Save.settings.live_check and now.stuck:
		var fit := "%d of %d pieces fit. " % [now.fit, now.all] if now.all > 1 else ""
		_status.text = fit + "There is a mistake, and Check shows it."
	elif Save.settings.live_check and now.all > 1:
		_status.text = "%d of %d pieces fit so far." % [now.fit, now.all]
	else:
		_status.text = ""
	_status.visible = _status.text != "" and not _was_solved


func _say(text: String) -> void:
	_status.text = text
	_status.visible = true


## Mistakes come first. Without one, Check points at the piece closest to being done.
func _on_check() -> void:
	var problems := Checker.problems(pane, state.cuts, state.joined)
	if problems.is_empty():
		return
	var wrong := problems.filter(func(p: Dictionary) -> bool: return p.final)
	if wrong.is_empty() and board.tally().all == 1:
		_say("The pane is still one piece. Lay lead to divide it.")
		return
	var order := ["loose"] + pane.active_types()
	var show: Array = problems if wrong.is_empty() else wrong
	show.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if wrong.is_empty() and a.cells.size() != b.cells.size():
			return a.cells.size() < b.cells.size()
		return order.find(a.rule) < order.find(b.rule))
	board.mark_problem(show[0])
	var why := "%s: %s" % [RuleBook.NAMES[show[0].rule], RuleBook.explain(show[0])]
	_say("No mistakes so far. Not finished yet:\n%s" % why if wrong.is_empty() else why)
	Sound.play("tap" if wrong.is_empty() else "deny")


func _finish() -> void:
	state.fill_blanks()
	Save.boards[pane.id] = state.to_dict()
	board.clear_marks()
	board.celebrate()
	Sound.play("solve")
	Sound.buzz(40)
	var first := not Save.is_solved(pane.id)
	Save.solved[pane.id] = true
	glow(1.0, 0.6)
	_show_done(true)
	if first:
		solved.emit(pane.id)


func _show_done(on: bool) -> void:
	_done.visible = on
	for part: Control in [_plate, _shelf, _acts, _rule_scroll]:
		part.visible = not on
	_done.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	board.tool = "" if on else "cut"
	if not on:
		_tools["cut"].button_pressed = true
		_pick_tool("cut")
		return
	Kit.clear(_done)
	var col := VBoxContainer.new()
	_done.add_child(col)
	col.add_child(Kit.label("Pane restored", 48, Kit.INK, Kit.display()))
	var next := "" if custom else Levels.after(pane.id)
	var note := _progress_note()
	if note:
		col.add_child(Kit.paragraph(note, 28))
	if next:
		var b := Kit.button("Next pane", "main")
		b.pressed.connect(func() -> void: next_wanted.emit(next))
		col.add_child(b)
		b.grab_focus.call_deferred(true)
	var back := Kit.button("Back to the workshop" if custom else "Back to the island", "plain" if next else "main")
	back.pressed.connect(func() -> void: left.emit())
	col.add_child(back)


func _progress_note() -> String:
	if custom:
		return ""
	var i := pane.island
	var ids := Levels.visible_ids(i)
	var have := Levels.solved_count(ids)
	var need := Levels.gate_need(i)
	if have == ids.size():
		var secrets := Levels.hidden_ids(i).size() - Levels.solved_count(Levels.hidden_ids(i))
		if secrets > 0:
			return "The whole window is lit. %s still hidden on this island." % ("One pane is" if secrets == 1 else "%d panes are" % secrets)
		return "The whole window is lit, hidden panes included."
	if have < need and i + 1 < Levels.ISLANDS.size():
		return "%d of %d panes. %d more open the bridge to %s." % [have, ids.size(), need - have, Levels.ISLANDS[i + 1].name]
	return "%d of %d panes on this island." % [have, ids.size()]


func _open_more() -> void:
	var s := Sheet.open(self, "%s, %s" % [_title.text, _place.text.to_lower()] if _place.text else _title.text)
	var again := Kit.button("Start this pane over")
	again.pressed.connect(func() -> void:
		s.close()
		state.restart()
		_was_solved = false
		_show_done(false)
		board.clear_marks()
		board.refresh()
		glow(0.0)
		_on_changed())
	s.body.add_child(again)
	s.body.add_child(Kit.paragraph("You can undo this.", 28, Kit.INK_SOFT))
	var prefs := Kit.button("Settings")
	prefs.pressed.connect(func() -> void:
		s.close()
		SettingsSheet.open(self).closed.connect(_apply_settings))
	s.body.add_child(prefs)


func _apply_settings() -> void:
	state.auto_colour = Save.settings.auto_colour
	board.live = Save.settings.live_check
	board.refresh()
	_refresh_status()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or _was_solved or not get_tree().get_nodes_in_group("sheets").is_empty():
		return
	match event.keycode:
		KEY_Z:
			if state.can_undo():
				_step(false)
		KEY_Y:
			if state.can_redo():
				_step(true)
