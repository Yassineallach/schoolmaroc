class_name Kit
extends RefCounted
## Shared look for buttons and text: painted blocks with a darker front edge.

const DISPLAY := preload("res://assets/fonts/BagelFatOne.ttf")
const BODY := preload("res://assets/fonts/Gabarito.ttf")
const TOUCH := 96.0  # 48 dp: two units to the dp

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	var text := FontVariation.new()
	text.base_font = BODY
	text.variation_opentype = {"wght": 600}
	_theme.default_font = text
	_theme.default_font_size = 32
	_theme.set_font("font", "Primary", DISPLAY)
	_theme.set_font_size("font_size", "Primary", 36)
	_theme.set_color("font_color", "Label", Palette.INK)
	paint(_theme, "Button", Palette.BONE, Palette.INK)
	_theme.set_type_variation("Primary", "Button")
	paint(_theme, "Primary", Palette.PLAYER, Palette.BONE)
	_theme.set_stylebox("panel", "PanelContainer", panel())
	var field := block(Palette.BONE, true)
	field.set_border_width_all(4)
	field.border_color = Palette.INK_SOFT
	field.expand_margin_top = 0.0
	_theme.set_stylebox("normal", "LineEdit", field)
	_theme.set_stylebox("focus", "LineEdit", focus_ring())
	_theme.set_color("font_color", "LineEdit", Palette.INK)
	_theme.set_color("caret_color", "LineEdit", Palette.INK)
	_theme.set_color("font_selected_color", "LineEdit", Palette.BONE)
	_theme.set_color("selection_color", "LineEdit", Palette.INK_SOFT)
	return _theme


static func paint(t: Theme, type: String, color: Color, text: Color) -> void:
	t.set_stylebox("normal", type, block(color, false))
	t.set_stylebox("hover", type, block(color.lightened(0.08), false))
	t.set_stylebox("pressed", type, block(color.darkened(0.06), true))
	t.set_stylebox("disabled", type, block(Palette.PAPER_DEEP, true))
	t.set_stylebox("focus", type, focus_ring())
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
		t.set_color(state, type, text)
	t.set_color("font_disabled_color", type, Palette.INK_SOFT)


static func block(color: Color, down: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(18)
	s.border_color = color.darkened(0.26)
	s.border_width_bottom = 3 if down else 10
	s.expand_margin_top = -7.0 if down else 0.0
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 18 if down else 11
	s.content_margin_bottom = 14 if down else 21
	return s


static func focus_ring() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Palette.INK
	s.set_border_width_all(5)
	s.set_corner_radius_all(22)
	s.set_expand_margin_all(6)
	return s


static func panel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Palette.PAPER
	s.set_corner_radius_all(26)
	s.border_color = Palette.INK
	s.set_border_width_all(5)
	s.set_content_margin_all(32)
	return s


## A paper plate that keeps words readable on top of the board.
static func plate(words: Array, gap := 2) -> PanelContainer:
	var box := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Palette.PAPER
	s.set_corner_radius_all(18)
	s.set_content_margin_all(14)
	s.content_margin_top = 8
	box.add_theme_stylebox_override("panel", s)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	box.add_child(column)
	for word: Control in words:
		column.add_child(word)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Wrapped text only knows its height once it has its width, and shrunk text settles late.
	box.minimum_size_changed.connect(func() -> void: box.size = Vector2(box.get_meta("wide", 0.0), 0.0))
	return box


static func set_wide(box: PanelContainer, wide: float) -> void:
	box.set_meta("wide", wide)
	box.size = Vector2(wide, 0.0)


static func label(text: String, font_size: int, display := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	if display:
		l.add_theme_font_override("font", DISPLAY)
	return l


## 0 when nobody knows how many.
static func solved_in(moves: int) -> String:
	return "Solved" if moves <= 0 else "Solved in 1 move" if moves == 1 else "Solved in %d moves" % moves


## The same while the number is still on its way up to `all`. Always the plural, so that nothing jumps.
static func counted(moves: int, all: int) -> String:
	return solved_in(all) if moves == all else "Solved in %d moves" % moves


## Shrink one line of text until it fits.
static func fit(control: Control, font_size: int, width: float) -> void:
	var font := control.get_theme_font("font")
	while font_size > 20 and font.get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	control.add_theme_font_size_override("font_size", font_size)


static func button(text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, TOUCH)
	if primary:
		b.theme_type_variation = "Primary"
	Juice.button(b)
	b.pressed.connect(func() -> void:
		Sound.play("tap", -4.0)
		action.call())
	return b


## Screen area clear of notches and rounded corners, in canvas units.
static func safe_rect(node: Control) -> Rect2:
	var full := node.get_viewport_rect()
	if not OS.has_feature("mobile"):
		return full
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0 or safe.size.x <= 0:
		return full
	var k := full.size / window
	return Rect2(safe.position * k, safe.size * k).intersection(full)
