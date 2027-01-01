class_name PuzzleScreen
extends Bench
## Playing a pane: tools and Undo under the left thumb, Check and the rules on the right.

signal next_wanted(id: String)
signal solved(id: String)

const STAMPS: Array[String] = ["×", "?", "1", "2", "3", "4", "5", "6", "7", "8"]
const HELP := "Drag along the grid to lay lead. Tap a line to add or lift one."
const START := "Drag across cells to paint a piece, or along a line to lay lead."
## The colours in the order of the rainbow round the middle, then the eraser below it.
const RING: Array[int] = [2, 7, 3, 6, BoardView.AUTO, 5, 0, 4, 1, -9, BoardView.ERASER, -9]
const PATIENCE := 0.45  # seconds without a touch before mistakes show

var pane: Pane
var state: BoardState
var custom := false
var heading := ""
var fresh := false  # restored for the first time, and its results not left yet
var place := ""

var _plate: NamePlate
var _rules: VBoxContainer
var _rule_scroll: ScrollContainer
var _status: Label
var _check: Tag
var _hint: Tag  # a piece for a rewarded ad, there only while an ad is ready
var _asked: Control  # the row of both
var _shelf: Control  # swatches, stamps or help, depending on the tool
var _tools := {}
var _undo: Tag
var _redo: Tag
var _view: IconButton
var _acts: Container
var _done: PanelContainer
var _seal: Seal
var _glasses: GlassStrip  # null for a home-made pane
var _tally: Label  # what the strip shows, in words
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
	_view.tile = true
	_view.button_pressed = true
	_view.toggled.connect(func(on: bool) -> void: board.set_shade(on))
	corner.add_child(_view)
	var grid := tool_plate()
	var group := ButtonGroup.new()
	for t: Array in [["both", "Both"], ["cut", "Lead"], ["brush", "Brush"], ["note", "Note"]]:
		var b := IconButton.make(t[0], t[1], true, true)
		b.button_group = group
		b.grows = true
		b.tile = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_pick_tool.bind(t[0]))
		_tools[t[0]] = b
		grid.add_child(b)
	_shelf = Control.new()
	_shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chest.add_child(_shelf)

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

	_hint = Tag.make("ad", "Ad: place a piece")
	_hint.visible = false
	_hint.pressed.connect(_on_hint)
	Ads.changed.connect(_offer_hint)
	_check = Tag.make("eye", _ask())
	_check.pressed.connect(_on_check)
	_undo = Tag.make("undo", "Undo")
	_redo = Tag.make("redo", "Redo")
	_undo.turns = -1.1
	_redo.turns = 1.1
	_undo.pressed.connect(Sound.play.bind("join", 0.85))
	_redo.pressed.connect(Sound.play.bind("cut", 0.9, -4.0))
	_undo.pressed.connect(_step.bind(false))
	_redo.pressed.connect(_step.bind(true))

	_rule_scroll = ScrollContainer.new()
	_rule_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rule_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rule_scroll.follow_focus = true
	_rule_scroll.resized.connect(_share_height)
	_rules = VBoxContainer.new()
	_rules.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rules.mouse_filter = Control.MOUSE_FILTER_PASS
	_rules.add_theme_constant_override("separation", 8)
	_status = Kit.paragraph("", 28, Kit.IVORY)
	_plate = NamePlate.make()
	_plate.pressed.connect(_open_more)

	_done = PanelContainer.new()
	_done.add_theme_stylebox_override("panel", ScrollBox.make(Vector2(12, 22)))
	_done.visible = false
	_done.offset_transform_enabled = true
	_done.offset_transform_visual_only = true
	_bits = Splinters.new()
	add_child(_bits)
	_arrange()


func _ask() -> String:
	return "Check" if Kit.big() or _hint.visible else "Check progress"


func _name_check(word: String) -> void:
	_check.set_word(word)
	if Kit.big():
		fit()


## Undo and Redo lie below the tools, the name of the pane below the rules. Large text leaves
## no room for that, so there all buttons share one row and the rest scrolls together.
func _arrange() -> void:
	var outer := Control.SIZE_SHRINK_BEGIN if Save.settings.left_handed else Control.SIZE_SHRINK_END
	if Kit.big():
		var all := VBoxContainer.new()
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.add_theme_constant_override("separation", 10)
		Kit.wrapped(_hint)
		for part: Control in [_plate, _rules, _status, _hint, _done]:
			all.add_child(part)
		_rule_scroll.add_child(all)
		_acts = Kit.flow(6)
		for b: Tag in [_undo, _redo, _check]:
			_acts.add_child(b)
		words.add_child(_rule_scroll)
		words.add_child(_acts)
		return
	_acts = HBoxContainer.new()
	_acts.add_theme_constant_override("separation", 8)
	_acts.add_child(_undo)
	_acts.add_child(_redo)
	tools.add_child(_acts)
	_rule_scroll.add_child(_rules)
	_plate.size_flags_horizontal = outer
	_asked = Kit.flow(8)
	_asked.alignment = FlowContainer.ALIGNMENT_BEGIN if Save.settings.left_handed else FlowContainer.ALIGNMENT_END
	for b: Tag in [_check, _hint] if Save.settings.left_handed else [_hint, _check]:
		_asked.add_child(b)
	for part: Control in [_asked, _rule_scroll, _status, _done, _plate]:
		words.add_child(part)


func fit() -> void:
	super.fit()
	if pane == null:
		return
	_plate.widen(words.custom_minimum_size.x)
	for b: Tag in [_undo, _redo, _check] if Kit.big() else [_undo, _redo]:
		b.fit_in((words.custom_minimum_size.x - 12) / 3 if Kit.big() else (_tools_wide() - 8) / 2)
	_shelf.custom_minimum_size = Kit.RING if beside() else Vector2.ZERO
	_shelf.size_flags_vertical = Control.SIZE_SHRINK_CENTER if beside() else Control.SIZE_EXPAND_FILL
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Scrolls show a picture and a name while they all fit, and less before the list has to move.
func _share_height() -> void:
	var need := 0.0
	for r: RuleRow in _rules.get_children():
		r.close = false
		r.size.x = _rule_scroll.size.x  # its height follows from its width
		need += r.custom_minimum_size.y + 8
	if need > _rule_scroll.size.y + 8 and not Kit.big():
		for r: RuleRow in _rules.get_children():
			r.close = true
	_rules.queue_sort()  # rows that opened and folded in one frame have kept the larger size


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
	_plate.show_pane(title, p.difficulty)
	_check.visible = Save.settings.show_check
	Kit.clear(_rules)
	for t in p.active_types():
		var r := RuleRow.make(t, p)
		r.pressed.connect(func() -> void: RuleCard.open(self, t, p.rule(t)))
		_rules.add_child(r)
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


## The pane is laid down between the tools and the words, and its rules unroll one by one.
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
	var rows := _rules.get_children()
	Motion.play(self, "scrolls", func(k: float) -> void:
		for i in rows.size():
			if not is_instance_valid(rows[i]):
				continue
			if Motion.still():
				rows[i].modulate.a = k
			else:
				rows[i].open = clampf(k * (1.0 + 0.16 * i) - 0.16 * i, 0.0, 1.0))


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
	grid.columns = 3
	var spread := func() -> void: grid.size = Vector2(_shelf.size.x, minf(_shelf.size.y, _shelf.size.x * 1.4))
	_shelf.resized.connect(spread)
	grid.tree_exiting.connect(func() -> void: _shelf.resized.disconnect(spread))
	spread.call()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_shelf.add_child(grid)
	var group := ButtonGroup.new()
	if t == "note":
		for text in STAMPS:
			var b := _swatch(grid, group, Words.fill("Mark {mark}", {"mark": text}), text == board.stamp, func() -> void: board.stamp = text)
			b.text_mark = text
		return
	for c: int in RING:
		if c == -9:
			var gap := Kit.spacer()
			gap.custom_minimum_size = Vector2(60, 60)
			grid.add_child(gap)
			continue
		var text: String = {BoardView.AUTO: "New colour for each piece", BoardView.ERASER: "Eraser"}.get(c, "")
		var b := _swatch(grid, group, Words.of(text) if text else Kit.glass_name(c), c == board.colour, func() -> void:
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
		var wet := Kit.glass(board.colour) if board.colour >= 0 else Color.TRANSPARENT
		if _tools[t].dip != wet and _tools[t].button_pressed:
			_tools[t].nod()
		_tools[t].dip = wet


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
	var now := board.tally()
	if not state.can_undo() and not state.cuts.has(1) and state.brushed.is_empty():
		# After a few panes everybody knows how, and the rules need the room more.
		_status.text = ((Words.of(START) if Save.solved.size() < 8 else "") + (" " + Words.of("Pinch to zoom.") if board.cell_size() < 80 else "")).strip_edges()
	elif Save.settings.live_check and now.all > 1:
		_status.text = Words.count("{have} of {n} piece fits so far.|{have} of {n} pieces fit so far.", now.all, {"have": now.fit})
	else:
		_status.text = ""
	_status.visible = _status.text != "" and not _was_solved
	if _status.visible and now.fit > _fit_before and state.can_undo():
		Motion.bump(_status, 0.05, Vector2(0, 0.5))
	_fit_before = now.fit
	_calm_rules()
	_offer_hint()


func _say(text: String) -> void:
	text = Words.of(text)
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
		_say("%s: %s" % [Words.of(RuleBook.NAMES[wrong[0].rule]), RuleBook.explain(wrong[0])])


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
	_name_check(_ask())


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
			_name_check("Show me")
			_say("Something is not right.")
			Sound.play("wrong")
			Sound.buzz(20)
			Motion.refuse(_check)
		1:
			_hunt = 2
			_name_check("Go back" if _wrong.step > 0 else _ask())
			_calm_rules()
			board.mark_edges(_wrong.edges)
			var what := "This lead does not belong here." if _wrong.edges.size() == 1 else "These leads do not belong here."
			if _wrong.joined:
				what = "These cells belong to different pieces."
			_say(Words.sentences([Words.of(what), Words.of("Go back undoes it and all that followed.") if _wrong.step > 0 else ""]))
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


## Shows the button only while its ad is loaded and there is a piece to give.
func _offer_hint() -> void:
	if state == null:
		return
	var offer := not custom and not _done.visible and Ads.offers("hint_piece", pane.id) and _hint_piece() >= 0
	if offer == _hint.visible:
		return
	_hint.visible = offer
	if _hunt == 0:
		_check.set_word(_ask())


func _hint_piece() -> int:
	if pane.solution.size() != pane.height:
		return -1
	return state.spare_piece(pane.regions(pane.solution_cuts()))


func _on_hint() -> void:
	AdOffer.ask(self, "Place one correct piece?", "Watch an ad, and one correct piece is set into the pane for you. Undo takes it out again.",
			"hint_piece", pane.id, _after_hint)


func _after_hint(result: int) -> void:
	var piece := _hint_piece()
	if result != Ads.EARNED or piece < 0:
		_say(AdOffer.excuse(result))
		return
	var answer := pane.regions(pane.solution_cuts())
	state.place_piece(answer, piece)
	board.clear_marks()
	board.refresh()
	board.remember()
	Sound.play("lay")
	Sound.shimmer(3)
	Sound.buzz(25)
	board.present(PackedInt32Array(range(answer.size()).filter(func(i: int) -> bool: return answer[i] == piece)))
	_on_changed()
	_say("One correct piece is in place.")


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
	fresh = first and not custom
	Save.solved[pane.id] = true
	_new_stage = first and not custom and Levels.stage(pane.island) > Levels.stage(pane.island, [pane.id])
	Reader.say(Words.sentences([Words.of("Pane restored"), _progress_note()]))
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
			# The blow goes through the paper into the bench.
			board.knock(Vector2(0, 6))
			Motion.bump(_done, 0.022, Vector2(0.5, 1.0))
			_bits.crumbs(_seal.get_global_rect().get_center() - global_position, 12, Seal.WAX)))
	if adds:
		t.tween_interval(0.0 if Motion.still() else 0.42)
		t.tween_callback(func() -> void:
			_glasses.set_in(func() -> void:
				Sound.clink(7)
				Sound.buzz(12)
				var at := _glasses.global_position + _glasses.newest() - global_position
				_bits.sparks(at, 7, 170)
				_bits.glints(at, 6, _glasses.newest_light(), 34)
				if _tally:
					Motion.bump(_tally, 0.05, Vector2(0, 0.5))
				if _glasses.has_reached():
					_glasses.parade()
					Sound.play("gate", 1.0, -2.0)
					Sound.buzz(40)))


func _reserved() -> Rect2:
	if _acts.visible and not Kit.big():
		return Rect2(_plate.global_position - Vector2(0, 130), Vector2(words.size.x, 130))
	return Rect2()


func _show_done(on: bool) -> void:
	_done.visible = on
	board.set_done(on)
	for part: Control in [chest, _acts, _rules if Kit.big() else _rule_scroll]:
		part.visible = not on
	_check.visible = not on and Save.settings.show_check
	_offer_hint()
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
	_tally = Kit.paragraph(note, 28) if note else null
	if note:
		col.add_child(_tally)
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
	order[0].ready.connect(func() -> void: Motion.breathe(order[0]), CONNECT_ONE_SHOT)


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
			return Words.count("The whole window is lit. One pane is still hidden on this island.|The whole window is lit. {n} panes are still hidden on this island.", secrets)
		return Words.of("The whole window is lit, hidden panes included.")
	var tally := Words.count("{have} of {n} pane|{have} of {n} panes", ids.size(), {"have": have})
	if have < need and i + 1 < Levels.ISLANDS.size():
		return Words.sentences([tally, Words.count("{n} more opens the bridge to {island}.|{n} more open the bridge to {island}.", need - have, {"island": Levels.island_name(i + 1)})])
	return Words.sentences([tally, Words.of("The great window shines again.") if _new_stage else ""])


func _open_more() -> void:
	var s := Sheet.open(self, heading)
	if not custom:
		s.body.add_child(Kit.paragraph(Words.sentences([Words.of(pane.nick) if pane.nick else place, Words.fill("Difficulty: {rating}", {"rating": Levels.rating_text(maxi(1, pane.difficulty))})]), 28))
	s.body.add_child(Kit.paragraph(Words.fill("Its number is {number}. Anyone with the same number has the same pane.", {"number": pane.number()}), 28, Kit.INK_SOFT))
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
	_check.visible = Save.settings.show_check and not _was_solved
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
