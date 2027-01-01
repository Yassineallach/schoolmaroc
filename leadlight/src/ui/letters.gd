class_name Letters
## Everything the islanders have told so far, in order, and the names found in the lead.


## "again" plays the ending once more. The button for it is there only after the first time.
static func open(host: Control, again: Callable) -> Sheet:
	var s := Sheet.open(host, "Letters", 960)
	if Save.told < 1:
		s.body.add_child(Kit.paragraph("No letters yet."))
		return s
	var last: Control = _entry(s, Story.TITLE, Story.LETTER)
	if Save.told >= Story.FIRST_NOTE:
		s.body.add_child(Kit.paragraph(Story.GROUND))
	for i in mini(Save.told - Story.FIRST_NOTE, Story.NOTES.size()):
		var c := Isles.chapter(i)
		if i > 0 and Isles.CHAPTERS[c].from == i:
			last = _entry(s, Isles.CHAPTERS[c].name, [Story.CHAPTERS[c]], 44)
		last = _entry(s, Isles.LIST[i].name, [Story.NOTES[i]])
	if Story.ended():
		var b := Kit.wrapped(Kit.button("Watch the ferry come home", "main"))
		b.pressed.connect(func() -> void:
			s.close()
			again.call())
		s.body.add_child(b)
	var found := Story.names().filter(func(n: Array) -> bool: return n[1])
	if not found.is_empty():
		_entry(s, "Names in the lead", [", ".join(found.map(func(n: Array) -> String: return Words.of(n[0]))) + "."])
	_go_to(s, last)
	return s


static func _entry(s: Sheet, title: String, lines: Array, size := 34) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(Kit.wrapped_label(title, size, Kit.INK if size > 34 else Kit.INK_SOFT, Kit.display()))
	for l: String in lines:
		box.add_child(Kit.paragraph(l))
	s.body.add_child(box)
	return box


## Opens at the newest one.
static func _go_to(s: Sheet, entry: Control) -> void:
	for _i in 4:
		await s.get_tree().process_frame
		if not is_instance_valid(s):
			return
	s._scroll.scroll_vertical = int(entry.position.y) - 12
