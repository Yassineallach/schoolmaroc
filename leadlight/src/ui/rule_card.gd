class_name RuleCard
## Opens the sheet that explains one rule with a pane that obeys it and one that does not.


static func open(host: Control, type: String, rule: Dictionary, fresh := false) -> Sheet:
	var s := Sheet.open(host, RuleBook.NAMES[type], 1120)
	var halves := BoxContainer.new()
	halves.vertical = Kit.big()
	halves.add_theme_constant_override("separation", 40)
	s.body.add_child(halves)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(text)
	if fresh:
		text.add_child(Kit.label("New rule", 28, Kit.INK_SOFT))
	text.add_child(Kit.paragraph(RuleBook.describe(type, rule), 34))
	if not rule.get("shapes", []).is_empty():
		text.add_child(_shape_row(rule.shapes))
	var pair := HBoxContainer.new()
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.add_theme_constant_override("separation", 24)
	for good: bool in [true, false]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var view := BoardView.new()
		view.custom_minimum_size = Vector2(200, 260)
		view.margin = 0.2
		view.live = false
		view.focus_mode = Control.FOCUS_NONE
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var p := RuleBook.example(type, good)
		var st := BoardState.new(p)
		st.cuts = p.solution_cuts()
		st.fill_blanks()
		col.add_child(view)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(36, 36)
		mark.draw.connect(func() -> void: Icons.draw(mark, "check" if good else "close", Vector2(18, 20), 30, Kit.INK))
		line.add_child(mark)
		line.add_child(Kit.label("Obeys it" if good else "Breaks it", 28, Kit.INK))
		col.add_child(line)
		pair.add_child(col)
		view.show_pane(p, st)
	halves.add_child(pair)
	if RuleBook.TIPS.has(type):
		text.add_child(Kit.paragraph(RuleBook.TIPS[type], 28, Kit.INK_SOFT))
	var push := Kit.spacer()
	text.add_child(push)
	var ok := Kit.button("Back to the pane", "main")
	ok.set_meta("first", true)
	ok.pressed.connect(s.close)
	text.add_child(ok)
	return s


static func _shape_row(shapes: Array) -> Control:
	var row := Control.new()
	row.custom_minimum_size.y = 84
	row.draw.connect(func() -> void:
		for i in shapes.size():
			Tokens.shape(row, Shapes.parse(shapes[i]), Vector2(44 + i * 96, 42), 78, Kit.INK))
	return row
