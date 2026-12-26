class_name Workshop
extends Screen
## The player's own panes: make, play, share, delete.

signal play_wanted(d: Dictionary)
signal edit_wanted(d: Dictionary)


func _init() -> void:
	widest = 1000
	build("Workshop", "Back to the island")
	_fill()


func _fill() -> void:
	Kit.clear(body)
	var row := HBoxContainer.new()
	var fresh := Kit.button("New pane", "main")
	fresh.pressed.connect(func() -> void: edit_wanted.emit({}))
	var paste := Kit.button("Paste a code", "stone")
	paste.pressed.connect(_paste)
	for b: Button in [fresh, paste]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	body.add_child(row)
	if Save.custom.is_empty():
		body.add_child(Kit.paragraph("No panes of your own yet. Make one, or paste a code that someone sent you.", 30, Kit.PALE))
	for d: Dictionary in Save.custom:
		body.add_child(_entry(d))


func _entry(d: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var view := BoardView.new()
	view.custom_minimum_size = Vector2(170, 170)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.focus_mode = Control.FOCUS_NONE
	view.live = false
	var pane := Pane.from_dict(d)
	view.show_pane(pane, BoardState.new(pane))
	row.add_child(view)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_label := Kit.label("", 38, Kit.INK, Kit.display())
	name_label.text = _title_of(d)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(name_label)
	var note := Words.of("One solution, tested." if d.get("verified", false) else "Not tested yet.")
	if Save.is_solved(d.id):
		note += " " + Words.of("You restored it.")
	col.add_child(Kit.paragraph(note, 27, Kit.INK_SOFT))
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 10)
	col.add_child(buttons)
	for b: Array in [["Play", play_wanted.emit.bind(d)], ["Edit", edit_wanted.emit.bind(d)], ["Share", _share.bind(d)], ["Delete", _ask_delete.bind(d)]]:
		var k := Kit.button(b[0])
		k.pressed.connect(b[1])
		buttons.add_child(k)
	return panel


static func _title_of(d: Dictionary) -> String:
	return d.title if d.title else Words.of("Untitled pane")


func _share(d: Dictionary) -> void:
	var code := Pane.from_dict(d).to_code()
	DisplayServer.clipboard_set(code)
	var s := Sheet.open(self, "Code copied")
	s.body.add_child(Kit.paragraph("Send it to a friend. They paste it in their own Workshop to get this pane.", 30))
	var box := LineEdit.new()
	box.text = code
	box.editable = false
	box.add_theme_color_override("font_uneditable_color", Kit.INK)
	box.custom_minimum_size.y = 80
	s.body.add_child(box)


func _paste() -> void:
	var s := Sheet.open(self, "Paste a code")
	s.body.add_child(Kit.label("Pane code", 28, Kit.INK))
	var box := LineEdit.new()
	box.placeholder_text = "LEAD1..."
	box.custom_minimum_size.y = 88
	box.max_length = 8000
	var clip := DisplayServer.clipboard_get()
	if clip.strip_edges().begins_with("LEAD1."):
		box.text = clip.strip_edges()
	s.body.add_child(box)
	var error := Kit.paragraph("", 28)
	s.body.add_child(error)
	var add := Kit.button("Add this pane", "main")
	add.pressed.connect(func() -> void:
		var pane := Pane.from_code(box.text)
		if pane == null:
			error.text = Words.of("That is not a complete pane code. Codes start with LEAD1. and have no gaps.")
			return
		var d := pane.to_dict()
		d["id"] = Save.new_custom_id()
		d["verified"] = false
		Save.put_custom(d)
		s.close()
		_fill())
	s.body.add_child(add)


func _ask_delete(d: Dictionary) -> void:
	var s := Sheet.open(self, "Delete this pane?")
	s.body.add_child(Kit.paragraph(Words.fill("\"{pane}\" will be gone from this phone. Copies you shared keep working.", {"pane": _title_of(d)})))
	var yes := Kit.button("Delete it")
	yes.pressed.connect(func() -> void:
		Save.remove_custom(d.id)
		s.close()
		_fill())
	var no := Kit.button("Keep it", "main")
	no.pressed.connect(s.close)
	for b: Button in [yes, no]:
		s.body.add_child(b)
