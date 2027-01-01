class_name Sheet
extends Control
## A sheet of paper that unrolls from the bottom. Tapping outside, Back or Escape closes it,
## but one that asks a question ignores taps outside.

signal closed

var body: VBoxContainer
var widest := 760.0
var asks := false  # a tap outside is no answer
var _panel: PanelContainer
var _scroll: ScrollContainer
var at_once := false  # no unrolling, for a sheet that is built again
var _dim: ColorRect
var _window: Control  # shows as much of the paper as has unrolled
var _roll: Control
var _keys := 0  # height of the phone's keyboard
var _closing := false
var _open := 1.0:
	set(v):
		_open = v
		_fit()
const DIM := 0.66
const ROLL := 30.0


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
	_dim = ColorRect.new()
	_dim.color = Color(0.04, 0.05, 0.06, DIM)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and not asks:
			close())
	add_child(_dim)
	_window = Control.new()
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	_panel = PanelContainer.new()
	_window.add_child(_panel)
	_roll = Control.new()
	_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.draw.connect(_draw_roll)
	add_child(_roll)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var name_label := Kit.label(title, 48, Kit.INK, Kit.display())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.resized.connect(func() -> void: Kit.fit_words(name_label, 48, name_label.size.x))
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
	if _closing:
		return
	_fit()
	Reader.enter(self)
	for b in find_children("*", "Button", true, false):
		if b.has_meta("first"):
			b.grab_focus(true)
			scroll_to(0)  # focus scrolls to the button, past the text above it
	if not at_once:
		Sound.play("unroll")
		Motion.play(self, "unroll", _unroll)


func _unroll(k: float) -> void:
	if Motion.still():
		modulate.a = k
	else:
		_open = k
		_dim.color.a = DIM * k


## The part of the paper that is still rolled up, lit from above.
func _draw_roll() -> void:
	if _open >= 1.0:
		return
	var wide := _roll.size.x
	for k in 10:
		var turn := (k + 0.5) / 10.0
		var lit := 0.62 + 0.42 * sin(PI * minf(1.0, turn * 0.8 + 0.25))
		var c := Kit.IVORY * lit
		c.a = 1.0
		_roll.draw_rect(Rect2(-4, k * ROLL / 10, wide + 8, ROLL / 10 + 0.5), c)
	_roll.draw_rect(Rect2(-4, ROLL, wide + 8, 7), Color(0, 0, 0, 0.22))
	_roll.draw_rect(Rect2(-4, 0, wide + 8, ROLL), Color(Kit.INK, 0.7), false, 2)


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
	# The upper edge rises over paper that stays where it is.
	var top := size.y - tall - keyboard
	var edge := size.y if _open <= 0 else lerpf(size.y, top, _open)
	_window.clip_contents = _open < 1.0
	_window.position = Vector2(0, edge)
	_window.size = Vector2(size.x, maxf(1, size.y - edge))
	_panel.position = Vector2((size.x - width) / 2, top - edge)
	_roll.position = Vector2(_panel.position.x, edge - ROLL / 2)
	_roll.size = Vector2(width, ROLL)
	_roll.visible = _open < 1.0
	_roll.queue_redraw()


func _panel_box(bottom: float) -> StyleBox:
	var s := Kit.box(Kit.IVORY, Vector2(32, 24))
	s.lifted = true
	s.runs_off = true
	s.content_margin_bottom = 24 + bottom
	return s


## The next touch already goes to what lies under a sheet that is rolling up.
func close() -> void:
	if _closing:
		return
	Reader.forget()
	_closing = true
	remove_from_group("sheets")
	closed.emit()
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	Sound.play("roll_up")
	var t := Motion.play(self, "roll_up", func(k: float) -> void: _unroll(1.0 - k))
	if t:
		t.tween_callback(queue_free)
	else:
		queue_free()


func _process(_dt: float) -> void:
	var keys := DisplayServer.virtual_keyboard_get_height() if OS.has_feature("mobile") else 0
	if keys > 0 or keys != _keys:
		_keys = keys
		_fit()
