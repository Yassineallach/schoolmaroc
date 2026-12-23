class_name MenuOverlay
extends Control
## Settings, and the way out of a level when one is being played.

signal closed
signal levels_wanted
signal progress_cleared

var in_level := false
var _panel: PanelContainer
var _scroll: ScrollContainer
var _asking := false


func _ready() -> void:
	_panel = PanelContainer.new()
	add_child(_panel)
	_fill()
	resized.connect(_place)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, 0.55))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		closed.emit()


func _fill() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()  # one of its buttons may be the one being pressed
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_panel.add_child(_scroll)
	var halves := HBoxContainer.new()
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 48)
	_scroll.add_child(halves)
	var list := _column(halves)

	var first: Button
	if _asking:
		var ask := Kit.label("Forget every solved puzzle? This cannot be undone.", 32)
		ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(ask)
		first = Kit.button("Keep my progress", func() -> void: _ask(false))
		list.add_child(first)
		list.add_child(Kit.button("Forget it all", func() -> void:
			Progress.forget_everything()
			_ask(false)
			progress_cleared.emit(), true))
	else:
		first = Kit.button("Back to the puzzle" if in_level else "Close", func() -> void: closed.emit(), true)
		list.add_child(first)
		if in_level:
			list.add_child(Kit.button("Choose another level", func() -> void: levels_wanted.emit()))
		if not in_level:
			list.add_child(Kit.button("Forget my progress", func() -> void: _ask(true)))
		list.add_child(_switch("Arrow buttons", "arrows"))
		if OS.is_debug_build():
			list.add_child(_switch("Open all (test build)", "open_all", func() -> void: progress_cleared.emit()))
		if not Input.get_connected_joypads().is_empty() or WalkScreen.by_pad:
			var words := Kit.label("Controller: A choose, B undo, RB redo, Y start again, Start this menu", 26)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(words)
		var switches := _column(halves)
		switches.add_child(_volume("Music", "music", func() -> void: Sound.refresh_music(0.12)))
		switches.add_child(_volume("Sounds", "sounds", func() -> void: Sound.play("cover", -4.0)))
		switches.add_child(_switch("Vibration", "vibration"))
		switches.add_child(_switch("Marks on boxes", "shapes"))
		switches.add_child(_switch("Less movement", "calm"))
	_place.call_deferred()
	first.grab_focus.call_deferred(true)


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x = 420
	column.add_theme_constant_override("separation", 14)
	parent.add_child(column)
	return column


func _ask(on: bool) -> void:
	_asking = on
	_fill()


func _volume(text: String, key: String, after: Callable) -> Control:
	var row := HBoxContainer.new()
	var name_label := Kit.label(text, 32)
	name_label.custom_minimum_size.x = 150
	var bar := VolumeBar.make(Progress.get(key), text + " volume")
	bar.value_changed.connect(func(to: float) -> void:
		Progress.set(key, to)
		Progress.save()
		after.call())
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 12)
	inset.add_theme_constant_override("margin_right", 12)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(bar)
	inset.add_child(row)
	return inset


func _switch(text: String, key: String, after := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_pressed = Progress.get(key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = Kit.TOUCH
	var flat := StyleBoxEmpty.new()
	flat.content_margin_left = 12
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, flat)
	b.add_theme_color_override("font_pressed_color", Palette.INK)
	b.draw.connect(func() -> void:
		var track := Rect2(b.size.x - 118.0, b.size.y * 0.5 - 28.0, 106.0, 56.0)
		var on := b.button_pressed
		b.draw_style_box(_track_style(on), track)
		var knob := Rect2(track.position + Vector2(56.0 if on else 6.0, 5.0), Vector2(44, 46))
		b.draw_style_box(Kit.block(Palette.BONE, true), knob))
	b.toggled.connect(func(on: bool) -> void:
		Progress.set(key, on)
		Progress.save()
		Sound.play("tap", -4.0)
		if after.is_valid():
			after.call())
	return b


func _track_style(on: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Palette.GREEN if on else Palette.INK_SOFT
	s.set_corner_radius_all(14)
	return s


func _place() -> void:
	var safe := Kit.safe_rect(self).grow(-28.0)
	var width := minf(safe.size.x, 620.0 if _asking else 1060.0)
	var list: Control = _scroll.get_child(0)
	var height := minf(safe.size.y, list.get_combined_minimum_size().y + 74.0)
	_panel.size = Vector2(width, height)
	_panel.position = safe.position + (safe.size - _panel.size) * 0.5
	queue_redraw()
