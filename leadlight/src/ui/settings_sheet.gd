class_name SettingsSheet
## Sound, comfort and play settings.


static func open(host: Control) -> Sheet:
	var s := Sheet.open(host, "Settings", 1160)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 56)
	grid.add_theme_constant_override("v_separation", 14)
	s.body.add_child(grid)
	_volume(grid, "Music", "music")
	_volume(grid, "Sounds", "sounds")
	_switch(grid, "Light pieces that fit", "Good pieces glow while you work.", "live_check")
	_switch(grid, "Mark mistakes", "They show after a short pause.", "mark_mistakes")
	_switch(grid, "Colour new pieces", "Each piece you cut gets its own glass.", "auto_colour")
	_switch(grid, "Vibration", "A short tick as you draw.", "vibration")
	_switch(grid, "Reduce motion", "Stops sliding, shimmer and drift.", "reduced_motion")
	return s


static func _volume(host: Control, text: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Kit.label(text, 30, Kit.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var value := Kit.label("", 30, Kit.INK)
	value.custom_minimum_size.x = 90
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show_value := func() -> void:
		value.text = "%d%%" % roundi(Save.settings[key] * 100) if Save.settings[key] > 0.01 else "Off"
	for step: Array in [["minus", -0.1, "Lower "], ["plus", 0.1, "Raise "]]:
		var b := IconButton.make(step[0], step[2] + text.to_lower(), false)
		b.ink = Kit.INK
		b.pressed.connect(func() -> void:
			Save.set_setting(key, clampf(snappedf(Save.settings[key] + step[1], 0.1), 0, 1))
			show_value.call())
		row.add_child(b)
		if step[0] == "minus":
			row.add_child(value)
	show_value.call()
	host.add_child(row)


static func _switch(host: Control, text: String, detail: String, key: String) -> void:
	var t := Toggle.make(text, detail, Save.settings[key], func(on: bool) -> void: Save.set_setting(key, on))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.add_child(t)
