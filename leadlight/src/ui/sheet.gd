class_name Sheet
extends Control
## A panel that slides up from the bottom. Tapping outside, Back or Escape closes it.

signal closed

var body: VBoxContainer
var widest := 760.0
var _panel: PanelContainer
var _scroll: ScrollContainer
var _closing := false
var _drop := 0.0:  # how far below its resting place the panel is
	set(v):
		_drop = v
		_fit()


static func open(host: Control, title: String, wide := 760.0) -> Sheet:
	var s := Sheet.new()
	s.widest = wide
	s._build(title)
	host.add_child(s)
	s._enter.call_deferred()
	return s


func _build(title: String) -> void:
	add_to_group("sheets")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.06, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	_panel = PanelContainer.new()
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var name_label := Kit.label(title, 48, Kit.INK, Kit.display())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(name_label)
	var x := IconButton.make("close", "Close", false)
	x.ink = Kit.INK
	x.pressed.connect(close)
	head.add_child(x)
	if Save.settings.left_handed:
		head.move_child(x, 0)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.minimum_size_changed.connect(_fit)
	_scroll.add_child(body)
	resized.connect(_fit)


func scroll_to(at: int) -> void:
	for _i in 3:  # the page has no height before it is laid out
		await get_tree().process_frame
	_scroll.scroll_vertical = at


func scrolled() -> int:
	return _scroll.scroll_vertical


func _enter() -> void:
	_fit()
	Reader.enter(self)
	for b in find_children("*", "Button", true, false):
		if b.has_meta("first"):
			b.grab_focus(true)
			scroll_to(0)  # focus scrolls to the button, past the text above it
	var secs := Kit.motion(0.18)
	if secs > 0:
		_panel.modulate.a = 0
		_drop = 80
		var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(self, "_drop", 0.0, secs)
		t.tween_property(_panel, "modulate:a", 1.0, secs)


func _fit() -> void:
	if not is_inside_tree() or _panel == null:
		return
	var inset := Kit.safe_insets(get_viewport())
	var width: float = minf(size.x - inset.left - inset.right, widest)
	var keyboard := 0.0
	if OS.has_feature("mobile"):
		keyboard = DisplayServer.virtual_keyboard_get_height() * size.y / maxf(1, DisplayServer.window_get_size().y)
	var room: float = size.y - inset.top - 12 - keyboard
	var tall: float = minf(room, body.get_combined_minimum_size().y + 96 + 16 + 48 + inset.bottom)
	_panel.add_theme_stylebox_override("panel", _panel_box(inset.bottom))
	_panel.size = Vector2(width, tall)
	_panel.position = Vector2((size.x - width) / 2, size.y - tall - keyboard + _drop)


func _panel_box(bottom: float) -> StyleBoxFlat:
	var s := Kit.box(Kit.IVORY, Vector2(32, 24), Kit.LEAD, 0)
	s.border_width_top = 8
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	s.content_margin_bottom = 24 + bottom
	return s


func close() -> void:
	if _closing:
		return
	Reader.forget()
	_closing = true
	remove_from_group("sheets")
	closed.emit()
	var secs := Kit.motion(0.12)
	if secs == 0:
		queue_free()
		return
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 0.0, secs)
	t.tween_property(self, "_drop", 60.0, secs)
	t.chain().tween_callback(queue_free)


func _process(_dt: float) -> void:
	if OS.has_feature("mobile") and DisplayServer.virtual_keyboard_get_height() > 0:
		_fit()
