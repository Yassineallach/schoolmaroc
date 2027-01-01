class_name SettingsSheet
## Every setting, in groups. It sits on the main scene, so a new text size can rebuild the
## page behind it.

# The licence of the motion capture asks for its makers, its licence and what was changed.
const CREDITS := "Island models by Quaternius. The hero's breathing is adapted from the 100STYLE motion capture by Ian Mason, Sebastian Starke and Taku Komura, licensed under CC BY 4.0 (doi.org/10.5281/zenodo.8127870). It was shortened and smoothed to loop."


static func open(from: Node, at := 0, at_once := false) -> Sheet:
	var main := from.get_tree().root.get_node("Main") as Control
	var s := Sheet.open(main, "Settings", 1160)
	s.set_meta("settings", true)
	s.at_once = at_once
	_group(s, "Language", [_language(main)])
	_group(s, "Sound", [
		_volume("Music", "music"), _volume("Sounds", "sounds"), _volume("Wind", "ambience"),
		_switch("Vibration", "A short tick as you draw.", "vibration")])
	_group(s, "Help", [
		_choice("Show mistakes", "After a short pause.", "errors", [["both", "On the pane"], ["cards", "Rules only"], ["off", "Off"]]),
		_switch("Light pieces that fit", "Good pieces glow and rules that hold get a tick.", "live_check"),
		_switch("Check button", "Tells you if you are still on track.", "show_check"),
		_switch("Count cells", "The size of a piece floats above your finger.", "count"),
		_switch("Colour new pieces", "Each piece you cut gets its own glass.", "auto_colour")])
	_group(s, "Glass", [
		_choice("Colours", "Clear suits colour-blind eyes.", "palette", Kit.PALETTES.keys().map(func(k: String) -> Array: return [k, Kit.PALETTES[k].name])),
		_switch("Patterns on glass", "Each colour gets a mark of its own.", "patterns")])
	_group(s, "Comfort", [
		_choice("Text size", "", "text_size", [[1.0, "100%"], [1.25, "125%"], [1.5, "150%"], [2.0, "200%"]]),
		_switch("Left-handed", "Swaps the two sides of every screen.", "left_handed"),
		_switch("Reduce motion", "Stops sliding, shimmer and drift.", "reduced_motion"),
		_switch("High contrast", "Brighter lines and a frame round every button.", "high_contrast"),
		_reader()])
	_group(s, "Performance", [
		_choice("Island quality", "Lower saves battery.", "quality", [["battery", "Battery"], ["balanced", "Balanced"], ["best", "Best"]]),
		_choice("Frames per second", "", "frame_rate", [[30.0, "30"], [60.0, "60"], [0.0, "Screen limit"]])])
	_group(s, "Your progress", [
		_action("Copy a backup", _copy.bind(main)), _action("Restore a backup", _paste.bind(main)),
		_action("Clear progress", _ask_clear.bind(main))])
	if Ads.privacy_required():
		_group(s, "Privacy", [_action("Privacy choices", Ads.show_privacy)])
	_group(s, "Credits", [])
	s.body.add_child(Kit.paragraph(CREDITS, 28))
	if at:
		s.scroll_to(at)
	return s


static func _group(s: Sheet, title: String, rows: Array) -> void:
	if s.body.get_child_count() > 0:
		s.body.add_child(Kit.spacer(12))
	s.body.add_child(Kit.label(title, 38, Kit.INK, Kit.display()))
	var grid := GridContainer.new()
	grid.columns = 1 if Save.settings.text_size > 1.0 else 2
	grid.add_theme_constant_override("h_separation", 56)
	grid.add_theme_constant_override("v_separation", 14)
	s.body.add_child(grid)
	for row: Control in rows:
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		grid.add_child(row)


static func _volume(text: String, key: String) -> Control:
	var row := HBoxContainer.new()
	var l := Kit.label(text, 30, Kit.INK, Kit.bold)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var value := Kit.label("", 30, Kit.INK)
	value.custom_minimum_size.x = Kit.fs(30) * 2.6
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show_value := func() -> void:
		value.text = "%d%%" % roundi(Save.settings[key] * 100) if Save.settings[key] > 0.01 else Words.of("Off")
	for step: Array in [["minus", -0.1, "Less"], ["plus", 0.1, "More"]]:
		var b := IconButton.make(step[0], "%s: %s" % [Words.of(text), Words.of(step[2])], false)
		b.ink = Kit.INK
		b.pressed.connect(func() -> void:
			var was: float = Save.settings[key]
			Save.set_setting(key, clampf(snappedf(was + step[1], 0.1), 0, 1))
			show_value.call()
			if is_equal_approx(was, Save.settings[key]):
				Motion.refuse(b)
			else:
				Motion.bump(value, 0.14)
			Reader.say("%s %s" % [Words.of(text), value.text]))
		row.add_child(b)
		if step[0] == "minus":
			row.add_child(value)
	show_value.call()
	return row


static func _switch(text: String, detail: String, key: String) -> Control:
	return Toggle.make(text, detail, Save.settings[key], func(on: bool) -> void: Save.set_setting(key, on))


static func _choice(text: String, detail: String, key: String, options: Array) -> Control:
	return Choice.make(text, detail, options, Save.settings[key], func(v: Variant) -> void:
		if Save.settings[key] != v:
			Save.set_setting(key, v))


static func _reader() -> Control:
	return Toggle.make("Read aloud", "The game speaks. Slide a finger to hear what is there, tap twice to use it.", Save.settings.read_aloud, func(on: bool) -> void:
		Save.set_setting("read_aloud", on)
		Reader.greet())


static func _language(main: Control) -> Control:
	var b := Kit.button("")
	b.text = Words.TONGUES[Words.tongue]
	b.accessibility_name = "%s: %s" % [Words.of("Language"), b.text]
	b.pressed.connect(_choose_language.bind(main))
	return b


## Every language under its own name, so that nobody has to read a wrong one to find theirs.
static func _choose_language(main: Control) -> void:
	var s := Sheet.open(main, "Language", 1160)
	var flow := Kit.flow(12)
	s.body.add_child(flow)
	for id: String in Words.TONGUES:
		var b := Kit.button("", "main" if id == Words.tongue else "plain")
		b.text = Words.TONGUES[id]
		b.add_theme_font_override("font", Kit.bold_in(id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 250
		b.pressed.connect(func() -> void:
			s.close()
			Save.set_setting("language", id))
		flow.add_child(b)


static func _action(text: String, act: Callable) -> Control:
	var b := Kit.button(text)
	b.pressed.connect(act)
	return b


static func _copy(main: Control) -> void:
	DisplayServer.clipboard_set(Save.backup())
	var s := Sheet.open(main, "Backup copied")
	s.body.add_child(Kit.paragraph("Paste it into a note or a message to yourself. It holds your panes and colours, not your settings."))


static func _paste(main: Control) -> void:
	var s := Sheet.open(main, "Restore a backup")
	s.body.add_child(Kit.paragraph("Copy your backup text first, then paste it here. It replaces the progress on this phone."))
	var box := LineEdit.new()
	box.accessibility_name = Words.of("Backup text")
	box.placeholder_text = Save.BACKUP + "..."
	box.custom_minimum_size.y = 96
	var clip := DisplayServer.clipboard_get().strip_edges()
	if clip.begins_with(Save.BACKUP):
		box.text = clip
	s.body.add_child(box)
	var error := Kit.paragraph("", 28)
	error.visible = false
	s.body.add_child(error)
	var go := Kit.button("Replace my progress", "main")
	go.pressed.connect(func() -> void:
		var data := Save.read_backup(box.text)
		if data.is_empty():
			error.text = Words.fill("That is not a whole backup. The text starts with {start} and has no gaps.", {"start": Save.BACKUP})
			error.visible = true
			Reader.say(error.text)
			return
		Save.restore(data)
		main.start_again())
	s.body.add_child(go)


static func _ask_clear(main: Control) -> void:
	var s := Sheet.open(main, "Clear progress?")
	s.body.add_child(Kit.paragraph("Every restored pane goes back to blank, and you start on the first island. Your own workshop panes and these settings stay. Copy a backup first if you may want it back."))
	var no := Kit.button("Keep it", "main")
	no.pressed.connect(s.close)
	var yes := Kit.button("Clear it")
	yes.pressed.connect(func() -> void:
		Save.clear_progress()
		Ads.log.forget_rewards()
		main.start_again())
	s.body.add_child(yes)
	s.body.add_child(no)
