class_name PuzzleScreen
extends Bench
## Playing a pane: tools under the left thumb, rules and Check on the right.

signal next_wanted(id: String)
signal solved(id: String)

const STAMPS: Array[String] = ["×", "?", "1", "2", "3", "4", "5", "6", "7", "8"]
const HELP := "Drag along the grid to lay lead. Tap a line to add or lift one."
const START := "Drag across cells to paint a piece, or along a line to lay lead."
const TITLE_SIZE := 42
const TITLE_LEAST := 28
const PATIENCE := 0.45  # seconds without a touch before mistakes show

var pane: Pane
var state: BoardState
var custom := false
var heading := ""
var place := ""

var _title: Label
var _place: Label
var _badge: Badge
var _top: Control
var _strip: Control
var _scroll_part: Control  # hidden with the rules once the pane is done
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
var _acts: HFlowContainer
var _done: PanelContainer
var _seal: Seal
var _glasses: GlassStrip  # null for a home-made pane
var _bits: Splinters  # over the paper
var _fit_before := 0
var _was_solved := false
var _new_stage := false  # this pane took its great window one stage further
var _pause: Timer
var _framing: Tween  # rules that still wait for their red frame
var _hunt := 0  # Check: 0 not asked, 1 said that something is wrong, 2 marked it
var _wrong := {}
var _answer: PackedInt32Array
var _solver: Solver
var _thread: Thread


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
	for t: Array in [["both", "Both"], ["cut", "Lead"], ["brush", "Brush"], ["note", "Note"]]:
		var b := IconButton.make(t[0], t[1], true, true)
		b.button_group = group
		b.grows = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pick_tool.bind(t[0]))
		_tools[t[0]] = b
		grid.add_child(b)
	_shelf = Control.new()
	_shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tools.add_child(_shelf)

	_pause = Timer.new()
	_pause.one_shot = true
	_pause.wait_time = PATIENCE
	_pause.timeout.connect(_show_marks)
	add_child(_pause)
	board.changed.connect(_on_changed)
	board.resized.connect(func() -> void:
		if pane and not state.can_undo():
			_refresh_status())
	board.touched.connect(func() -> void:
		_pause.stop()
		_calm_rules())
	Save.settings_changed.connect(_apply_settings)
	board.lifted.connect(func() -> void: _pause.start())

	var top := HBoxContainer.new()
	_top = top
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", -2)
	top.add_child(names)
	_title = Kit.label("", TITLE_SIZE, Kit.IVORY, Kit.display())
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.resized.connect(_fit_title)
	names.add_child(_title)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	names.add_child(line)
	_badge = Badge.make(1)
	line.add_child(_badge)
	_place = Kit.paragraph("", 27, Kit.PALE)
	line.add_child(_place)
	var more := IconButton.make("more", "More", false)
	more.pressed.connect(_open_more)
	top.add_child(more)

	_rule_scroll = ScrollContainer.new()
	_rule_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rule_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rule_scroll.follow_focus = true
	_rule_scroll.resized.connect(_share_height)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(10, 6)))
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip = strip
	_rules = VBoxContainer.new()
	_rules.add_theme_constant_override("separation", 0)
	strip.add_child(_rules)

	_status = Kit.paragraph("", 28, Kit.IVORY)
	_acts = Kit.flow(6)
	_undo = IconButton.make("undo", "Undo")
	_redo = IconButton.make("redo", "Redo")
	for b: IconButton in [_undo, _redo]:
		b._fill = Kit.STONE_UP
		b.widen(104)
		_acts.add_child(b)
	_undo.turns = -1.1
	_redo.turns = 1.1
	_undo.pressed.connect(_step.bind(false))
	_redo.pressed.connect(_step.bind(true))
	_check = Kit.button("Check", "stone")
	_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_check.pressed.connect(_on_check)
	_acts.add_child(_check)

	_done = PanelContainer.new()
	_done.add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(24, 20)))
	_done.visible = false
	_done.offset_transform_enabled = true
	_done.offset_transform_visual_only = true
	_strip.offset_transform_enabled = true
	_strip.offset_transform_visual_only = true
	_bits = Splinters.new()
	add_child(_bits)
	_arrange()


## Large text leaves no room for fixed rows, so all but the buttons scrolls together.
func _arrange() -> void:
	if Kit.big():
		var all := VBoxContainer.new()
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.add_theme_constant_override("separation", 10)
		for part: Control in [_top, _strip, _status, _done]:
			all.add_child(part)
		_rule_scroll.add_child(all)
		words.add_child(_rule_scroll)
		words.add_child(_acts)
		_scroll_part = _strip
		return
	_rule_scroll.add_child(_strip)
	for part: Control in [_top, _rule_scroll, _status, _acts, _done]:
		words.add_child(part)
	_scroll_part = _rule_scroll


## Rules get full-size rows while they all fit, and closer ones before the list has to scroll.
func _share_height() -> void:
	var n := _rules.get_child_count()
	if n:
		for r: RuleRow in _rules.get_children():
			r.tall = clampf((_rule_scroll.size.y - 14) / n, 58, 96)


## A long name gets smaller letters before it is cut.
func _fit_title() -> void:
	var s := Kit.fs(TITLE_SIZE)
	var least := Kit.fs(TITLE_LEAST)
	while s > least and Kit.display().get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > _title.size.x - 2.0:
		s -= 1
	if s != _title.get_theme_font_size("font_size"):
		_title.add_theme_font_size_override("font_size", s)


## "kept" carries the undo history over when the screen is built again.
func open(p: Pane, title: String, where := "", is_custom := false, kept: BoardState = null) -> void:
	pane = p
	custom = is_custom
	state = kept if kept else BoardState.new(p)
	state.auto_colour = Save.settings.auto_colour
	if kept == null and Save.boards.has(p.id):
		state.load_dict(Save.boards[p.id])
	heading = title
	place = where
	_title.text = title
	_fit_title()
	_place.text = ("%s, no.\u00a0%s" if place else "%sNo.\u00a0%s") % [p.nick if p.nick else place, p.number()]
	_badge.visible = p.difficulty > 0
	_badge.difficulty = p.difficulty
	_badge.accessibility_name = "Difficulty: " + Levels.rating_text(maxi(1, p.difficulty))
	_check.visible = Save.settings.show_check
	Kit.clear(_rules)
	for t in p.active_types():
		var r := RuleRow.make(t, p)
		r.pressed.connect(func() -> void: RuleCard.open(self, t, p.rule(t)))
		_rules.add_child(r)
	_strip.visible = _rules.get_child_count() > 0
	_share_height()
	board.live = Save.settings.live_check
	_bench.dress(-1 if custom else p.island)
	board.show_pane(p, state)
	fit()
	_take_tool()
	_was_solved = Save.is_solved(p.id) and _is_solved()
	_show_done(_was_solved)
	_refresh_status()
	glow(1.0 if _was_solved else 0.0)


## The page comes into sight. "from_altar" when the camera has brought the pane along.
func enter(fresh: bool, from_altar := false) -> void:
	if _pause.is_inside_tree():
		_pause.start()
	else:
		_pause.autostart = true
	_teach.call_deferred()
	if fresh:
		_lay_out(from_altar)


## The pane is laid down between the tools and the words, and the rules unroll beside it.
## All of it can be used at once.
func _lay_out(from_altar: bool) -> void:
	Sound.play("unroll")
	Sound.play("lay")
	board.arrive(from_altar)
	var side := -1.0 if Save.settings.left_handed else 1.0
	for column: Control in [tools, words]:
		column.offset_transform_enabled = true
		column.offset_transform_visual_only = true
	Motion.play(self, "columns", func(k: float) -> void:
		tools.offset_transform_position.x = -70 * side * (1.0 - k)
		words.offset_transform_position.x = 70 * side * (1.0 - k))
	Motion.play(self, "unroll", func(k: float) -> void:
		_strip.modulate.a = k
		if not Motion.still():
			_strip.offset_transform_scale = Vector2(1, maxf(0.02, k)))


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


func _take_tool() -> void:
	var t: String = Save.settings.tool if _tools.has(Save.settings.tool) else "both"
	_tools[t].button_pressed = true
	_pick_tool(t)


func _pick_tool(t: String) -> void:
	board.tool = t
	Save.settings.tool = t
	var on_shelf := "glass" if t in ["both", "brush"] else t
	if _shelf.get_child_count() > 0 and _shelf.get_meta("holds", "") == on_shelf:
		_dip()
		return
	_shelf.set_meta("holds", on_shelf)
	Kit.clear(_shelf)
	Motion.play(self, "shelf", func(k: float) -> void: _shelf.modulate.a = k)
	if t == "cut":
		_shelf.add_child(scrolled(Kit.paragraph(HELP, 27, Kit.PALE)))
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_shelf.add_child(grid)
	var group := ButtonGroup.new()
	if t == "note":
		for text in STAMPS:
			var b := _swatch(grid, group, "Mark " + text, text == board.stamp, func() -> void: board.stamp = text)
			b.text_mark = text
		return
	for c: int in [BoardView.AUTO, BoardView.ERASER] + range(Kit.GLASSES):
		var text: String = {BoardView.AUTO: "New colour for each piece", BoardView.ERASER: "Eraser"}.get(c, "")
		var b := _swatch(grid, group, text if text else Kit.glass_name(c), c == board.colour, func() -> void:
			board.colour = c
			_dip())
		if c >= 0:
			b.colour = c
		else:
			b.icon_name = "auto" if c == BoardView.AUTO else "eraser"
	_dip()


## The brush in hand carries the chosen colour.
func _dip() -> void:
	for t in ["both", "brush"]:
		_tools[t].dip = Kit.glass(board.colour) if board.colour >= 0 else Color.TRANSPARENT


func _swatch(grid: GridContainer, group: ButtonGroup, text: String, on: bool, chosen: Callable) -> Swatch:
	var b := Swatch.new()
	b.button_group = group
	b.tooltip_text = text
	b.accessibility_name = text
	b.button_pressed = on
	b.pressed.connect(chosen)
	grid.add_child(b)
	return b


func _step(forward: bool) -> void:
	if board.is_drawing():
		return
	if forward:
		state.redo()
	else:
		state.undo()
	board.clear_marks()
	board.refresh()
	board.remember()
	_on_changed()
	_pause.start()


func _on_changed() -> void:
	if board.tool == "tint":
		_keep()
		glow(1.0)
		Save.write_soon()
		return
	_drop_hunt()
	Save.boards[pane.id] = state.to_dict()
	var now := _is_solved()
	if now and not _was_solved:
		_finish()
	_was_solved = now
	_refresh_status()
	Save.write_soon()


func _refresh_status() -> void:
	_undo.disabled = not state.can_undo()
	_redo.disabled = not state.can_redo()
	_undo.queue_redraw()
	_redo.queue_redraw()
	var now := board.tally()
	if not state.can_undo() and not state.cuts.has(1) and state.brushed.is_empty():
		# After a few panes everybody knows how, and the rules need the room more.
		_status.text = ((START if Save.solved.size() < 8 else "") + (" Pinch to zoom." if board.cell_size() < 80 else "")).strip_edges()
	elif Save.settings.live_check and now.all > 1:
		_status.text = "%d of %d pieces fit so far." % [now.fit, now.all]
	else:
		_status.text = ""
	_status.visible = _status.text != "" and not _was_solved
	if _status.visible and now.fit > _fit_before and state.can_undo():
		Motion.bump(_status, 0.05, Vector2(0, 0.5))
	_fit_before = now.fit
	_calm_rules()


func _say(text: String) -> void:
	_status.text = text
	_status.visible = true
	if get_tree().get_nodes_in_group("sheets").is_empty():
		Reader.say(text)
	if Kit.big():
		await get_tree().process_frame
		_rule_scroll.ensure_control_visible(_status)


## Takes the mistakes off the rules. Those the board obeys as it stands keep a tick.
func _calm_rules() -> void:
	if _framing:
		_framing.kill()
		_framing = null
	var broken := {}
	var begun := state.cuts.count(1) > pane.locked.size()
	if Save.settings.live_check and begun:
		for p in Checker.problems(pane, state.cuts, state.joined):
			broken[p.rule] = true
	for r: RuleRow in _rules.get_children():
		r.set_state("held" if Save.settings.live_check and begun and not broken.has(r.type) else "")


## Runs once the player has paused. Lead that ends nowhere is left out, because the
## player may still be drawing it.
func _show_marks() -> void:
	if _was_solved:
		return
	if _hunt == 2:
		board.mark_edges(_wrong.edges)
		return
	if Save.settings.errors == "off":
		return
	var wrong := Checker.problems(pane, state.cuts, state.joined).filter(func(p: Dictionary) -> bool:
		return p.final and p.rule != "loose")
	if wrong.is_empty():
		return
	Sound.play("wrong")
	var order := pane.active_types()
	wrong.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order.find(a.rule) < order.find(b.rule))
	var turn := {}  # rule -> when its first mark comes, and its frame with it
	if Save.settings.errors == "both":
		turn = board.mark_problems(wrong)
	else:
		for p: Dictionary in wrong:
			if not turn.has(p.rule):
				turn[p.rule] = Corrections.wait_of(turn.size())
	for r: RuleRow in _rules.get_children():
		if turn.has(r.type):
			_frame_rule(r, turn[r.type])
	if _hunt == 0:
		_say("%s: %s" % [RuleBook.NAMES[wrong[0].rule], RuleBook.explain(wrong[0])])


func _frame_rule(r: RuleRow, wait: float) -> void:
	if wait <= 0:
		r.set_state("broken")
		return
	if _framing == null:
		_framing = create_tween().set_parallel()
	_framing.tween_callback(r.set_state.bind("broken")).set_delay(wait)


func _drop_hunt() -> void:
	_hunt = 0
	_wrong = {}
	_check.text = "Check"


## The first press answers yes or no, the second marks the earliest mistake, and the
## third goes back to just before it.
func _on_check() -> void:
	match _hunt:
		0:
			if not state.cuts.has(1) and state.joined.is_empty():
				_say("Nothing to check yet.")
				return
			if _answer.is_empty() and not await _find_answer():
				_say("This pane is too open to check. Mistakes against its rules still show.")
				return
			_wrong = state.first_wrong(_answer)
			if _wrong.is_empty():
				_say("Everything so far is right.")
				board.approve()
				return
			_hunt = 1
			_check.text = "Show me"
			_say("Something is not right.")
			Sound.play("wrong")
		1:
			_hunt = 2
			_check.text = "Go back" if _wrong.step > 0 else "Check"
			_calm_rules()
			board.mark_edges(_wrong.edges)
			var what := "This lead does not belong here." if _wrong.edges.size() == 1 else "These leads do not belong here."
			if _wrong.joined:
				what = "These cells belong to different pieces."
			_say(what + (" Go back undoes it and all that followed." if _wrong.step > 0 else ""))
		2:
			var step: int = _wrong.step
			_drop_hunt()
			if step == 0:
				_on_check()
				return
			state.go_back(step)
			board.clear_marks()
			board.refresh()
			board.remember()
			_on_changed()
			_say("Back to before the mistake. Redo brings it all back.")


## A pane from the islands knows its answer. A home-made one may have several, so it is
## solved first.
func _find_answer() -> bool:
	if not custom and pane.solution.size() == pane.height:
		_answer = pane.regions(pane.solution_cuts())
		return true
	if _thread:
		return false
	_say("Working out the answer.")
	_check.disabled = true
	_solver = Solver.new(pane, 6000)
	_thread = Thread.new()
	_thread.start(_solver.run)
	while _thread.is_alive():
		await get_tree().process_frame
	var result: Solver.Result = _thread.wait_to_finish()
	_thread = null
	_check.disabled = false
	if result == Solver.Result.UNIQUE:
		_answer = _solver.solution
	return not _answer.is_empty()


func _exit_tree() -> void:
	Save.settings_changed.disconnect(_apply_settings)
	if _thread:
		_solver.cancelled = true
		_thread.wait_to_finish()
		_thread = null


func _keep() -> void:
	Save.boards[pane.id] = state.to_dict() if custom else state.to_glass()


func _finish() -> void:
	state.fill_blanks()
	_keep()
	_pause.stop()
	_calm_rules()
	board.clear_marks()
	board.celebrate()
	Sound.hush()
	Sound.play("solve")
	var first := not Save.is_solved(pane.id)
	Save.solved[pane.id] = true
	_new_stage = first and not custom and Levels.stage(pane.island) > Levels.stage(pane.island, [pane.id])
	Reader.say("Pane restored. " + _progress_note())
	glow(1.0, true)
	_show_done(true)
	Motion.play(self, "rise", func(k: float) -> void:
		_done.modulate.a = minf(1.0, k if Motion.still() else k * 5.0)
		_done.offset_transform_position.y = 0.0 if Motion.still() else 90 * (1 - k))
	_seal_it(first)
	Save.write()
	if first:
		solved.emit(pane.id)


## The seal comes down on the paper, then the glass of this pane drops into the strip.
func _seal_it(first: bool) -> void:
	var adds := first and _glasses != null and not pane.hidden
	_seal.modulate.a = 0.0
	if adds:
		_glasses.hold()
	var t := create_tween()
	t.tween_interval(0.0 if Motion.still() else Motion.secs("rise") + 0.12)
	t.tween_callback(func() -> void:
		_seal.stamp(func() -> void:
			Sound.play("seal")
			Sound.buzz(25)
			_bits.crumbs(_seal.get_global_rect().get_center() - global_position, 12, Seal.WAX)))
	if adds:
		t.tween_interval(0.0 if Motion.still() else 0.42)
		t.tween_callback(func() -> void:
			_glasses.set_in(func() -> void:
				Sound.clink(7)
				Sound.buzz(12)
				_bits.sparks(_glasses.global_position + _glasses.newest() - global_position, 7, 170)))


func _reserved() -> Rect2:
	if _acts.visible and not Kit.big():
		return Rect2(_acts.global_position - Vector2(0, 130), Vector2(words.size.x, 130))
	return Rect2()


func _show_done(on: bool) -> void:
	_done.visible = on
	board.set_done(on)
	for part: Control in [_plate, _shelf, _acts, _scroll_part]:
		part.visible = not on
	_strip.visible = not on and _rules.get_child_count() > 0
	_done.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_light()
	if not on:
		_take_tool()
		return
	board.tool = "tint"
	_status.visible = false
	Kit.clear(_done)
	var col := VBoxContainer.new()
	_done.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(Kit.wrapped_label("Pane restored", 48, Kit.INK, Kit.display()))
	_seal = Seal.new()
	head.add_child(_seal)
	_glasses = null
	if not custom and not Kit.big():  # large text needs the room, and says the same
		var ids := Levels.visible_ids(pane.island)
		var closed := pane.island + 1 < Levels.ISLANDS.size()
		_glasses = GlassStrip.make(pane.island, Levels.solved_count(ids), ids.size(), Levels.gate_need(pane.island) if closed else 0)
		col.add_child(_glasses)
	var next := "" if custom else Levels.after(pane.id)
	var note := _progress_note()
	if note:
		col.add_child(Kit.paragraph(note, 28))
	col.add_child(Kit.paragraph("Tap a piece to change its glass.", 28, Kit.INK_SOFT))
	var onward := Kit.wrapped(Kit.button("Next pane"))
	onward.pressed.connect(func() -> void: next_wanted.emit(next))
	var back := Kit.wrapped(Kit.button("Back to the workshop" if custom else "Back to the island"))
	back.pressed.connect(func() -> void: left.emit())
	# A window that has just reached a new stage is worth the walk.
	var order: Array[Button] = [back]
	if next:
		order.insert(1 if _new_stage else 0, onward)
	else:
		onward.free()
	order[0].ready.connect(order[0].grab_focus.bind(true), CONNECT_ONE_SHOT)
	for b in order:
		col.add_child(b)
	Kit.paint(order[0], "main")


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
	return ("%d of %d panes. The great window shines again." if _new_stage else "%d of %d panes on this island.") % [have, ids.size()]


func _open_more() -> void:
	var s := Sheet.open(self, _title.text if custom else "%s, %s" % [_title.text, pane.title.to_lower()])
	s.body.add_child(Kit.paragraph("Its number is %s. Anyone with the same number has the same pane." % pane.number(), 28, Kit.INK_SOFT))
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
		SettingsSheet.open(self))
	s.body.add_child(prefs)


func _apply_settings() -> void:
	if state == null:
		return
	_check.visible = Save.settings.show_check
	state.auto_colour = Save.settings.auto_colour
	board.live = Save.settings.live_check
	board.clear_marks()
	board.refresh()
	_refresh_status()
	if not _was_solved:
		_pause.start()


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
