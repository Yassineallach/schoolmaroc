class_name UIKit
## Theme and small widget builders shared by every screen.

const INK := Color("1c1f4a")
const PURPLE := Color("5b3df2")
const PURPLE_D := Color("3f27bd")
const PINK := Color("ff3d85")
const YELLOW := Color("ffc91f")
const GREEN := Color("1fcb7d")
const RED := Color("ff3b52")
const SKY := Color("2eb0ff")
const PANEL := Color("ffffff")
const SOFT := Color("eaedfa")

const LEAN := 0.14                 # how far buttons and signs lean, like the letters of the headlines

static var title_font: FontFile
static var body_font: FontFile
static var medium_font: FontFile
static var theme: Theme
static var large := false          # Settings > Large text

## The size of a text for this player. Small texts grow the most, headlines are big enough already.
static func fs(size: int, most := 999) -> int:
	return mini(most, roundi(size + maxf(0.0, 60.0 - size) * 0.17)) if large else size

## Gives a text its size and remembers it, so that rewrite() can change it later. most: no larger than this with large text.
static func write(c: Control, size: int, most := 999) -> void:
	c.set_meta("text", [size, most])
	c.add_theme_font_size_override("font_size", fs(size, most))

## Large text was switched on or off.
static func rewrite(root: Node) -> void:
	for c: Control in root.find_children("*", "Control", true, false):
		if c.has_meta("text"):
			c.add_theme_font_size_override("font_size", fs(c.get_meta("text")[0], c.get_meta("text")[1]))

## One value for the usual size, one for large text.
static func pick(usual, roomy):
	return roomy if large else usual

static func load_fonts() -> void:
	if title_font:
		return
	title_font = load("res://assets/fonts/Kanit-ExtraBoldItalic.woff2")
	body_font = load("res://assets/fonts/Kanit-SemiBold.woff2")
	medium_font = load("res://assets/fonts/Kanit-Medium.woff2")

## Panels, cells and signs: tight corners and a thin line. A radius of 40 or more makes a slanted sign, a disc() stays round.
static func box(bg: Color, radius := 22, border := 0, border_col := INK, shadow := 0, pad := 14) -> StyleBoxFlat:
	var s := disc(bg, 7 if radius >= 40 else roundi(radius * 0.42), ceili(border * 0.5), border_col, shadow, pad)
	if radius >= 40:
		s.skew = Vector2(LEAN, 0)
	return s

## The face of a button: one flat colour, slanted, with a darker lower edge that gives way when pressed.
static func face(c: Color, down := false) -> StyleBoxFlat:
	var s := disc(c, 8, 0, INK, 0 if down else 4, 22)
	s.border_width_bottom = 2 if down else 6
	s.border_color = c.darkened(0.34)
	s.skew = Vector2(LEAN, 0)
	return s

static func disc(bg: Color, radius := 22, border := 0, border_col := INK, shadow := 0, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_col
	if shadow > 0:
		s.shadow_color = Color(0.06, 0.07, 0.2, 0.4)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.6)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = true
	return s

static func build_theme() -> Theme:
	if theme:
		return theme
	load_fonts()
	theme = Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	theme.set_font("font", "Button", title_font)
	theme.set_font_size("font_size", "Button", 28)
	theme.set_stylebox("normal", "Button", face(YELLOW))
	theme.set_stylebox("hover", "Button", face(YELLOW.lightened(0.15)))
	theme.set_stylebox("pressed", "Button", face(YELLOW.darkened(0.12), true))
	theme.set_stylebox("disabled", "Button", face(Color("c9cde2"), true))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, 30, 5, INK, 10, 26))
	theme.set_stylebox("panel", "Panel", box(PANEL, 30, 5, INK, 10, 26))
	# sliders
	var groove := box(SOFT, 12, 3, INK, 0, 0)
	groove.content_margin_top = 6
	groove.content_margin_bottom = 6
	theme.set_stylebox("slider", "HSlider", groove)
	var fill := box(PINK, 12, 3, INK, 0, 0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := _circle_tex(36, PINK.lightened(0.3), INK)
	theme.set_icon("grabber", "HSlider", knob)
	theme.set_icon("grabber_highlight", "HSlider", knob)
	# line edit
	theme.set_stylebox("normal", "LineEdit", box(SOFT, 18, 4, INK, 0, 16))
	theme.set_stylebox("focus", "LineEdit", box(Color.WHITE, 18, 4, PINK, 0, 16))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_font_size("font_size", "LineEdit", 26)
	# scroll bars thin and friendly
	theme.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.25), 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber", "VScrollBar", box(Color(PURPLE, 0.8), 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(PURPLE, 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(PURPLE_D, 8, 0, INK, 0, 4))
	theme.set_stylebox("scroll", "HScrollBar", box(Color(1, 1, 1, 0.25), 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber", "HScrollBar", box(Color(PURPLE, 0.8), 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber_highlight", "HScrollBar", box(PURPLE, 8, 0, INK, 0, 4))
	theme.set_stylebox("grabber_pressed", "HScrollBar", box(PURPLE_D, 8, 0, INK, 0, 4))
	theme.set_stylebox("panel", "TooltipPanel", box(INK, 12, 0, INK, 0, 10))
	return theme

static func _circle_tex(size: int, fill_c: Color, rim: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length()
			var col := Color(0, 0, 0, 0)
			if d < c - 0.5:
				col = rim if d > c - 4.5 else fill_c
			elif d < c + 0.5:
				col = Color(rim, c + 0.5 - d)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

static func label(text: String, size := 24, color := INK, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	write(l, size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## Big outlined title text.
static func title(text: String, size := 64, color := Color.WHITE, outline := INK, outline_size := 10) -> Label:
	load_fonts()
	var l := label(text, size, color, title_font, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", outline_size)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.2, 0.45))
	l.add_theme_constant_override("shadow_offset_y", int(size * 0.08))
	l.add_theme_constant_override("shadow_offset_x", 0)
	return l

static func button(text: String, cb: Callable, color := YELLOW, size := 28, min_size := Vector2(0, 72)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	write(b, size)
	if color != YELLOW:
		b.add_theme_stylebox_override("normal", face(color))
		b.add_theme_stylebox_override("hover", face(color.lightened(0.15)))
		b.add_theme_stylebox_override("pressed", face(color.darkened(0.12), true))
		var light := color.get_luminance() > 0.55
		var fc := INK if light else Color.WHITE
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, fc)
	b.pressed.connect(func() -> void:
		Sfx.play("click", null, 0.7, 0.05)
		if cb.is_valid():
			cb.call())
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size / 2
		b.scale = Vector2(0.97, 0.95))
	b.button_up.connect(func() -> void:
		if G.calm():
			b.scale = Vector2.ONE
		else:
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	b.mouse_entered.connect(func() -> void:
		if not DisplayServer.is_touchscreen_available():
			Sfx.play("tick", null, 0.35, 0.04, 1.3))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b

static func panel(bg := PANEL, radius := 30, border := 5, pad := 26) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, radius, border, INK, 10, pad))
	return p

static func pill(text: String, bg: Color, fg := Color.WHITE, size := 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, 40, 3, INK, 4, 18))
	var l := label(text, size, fg, title_font if size >= 22 else body_font, HORIZONTAL_ALIGNMENT_CENTER)
	l.name = "L"
	p.add_child(l)
	return p

static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0
	return c

static func center(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	full(cc)
	cc.add_child(c)
	return cc

static func spacer(h := 0, w := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	return c

static func expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

## Gradient backdrop texture (top to bottom).
static func gradient_tex(top: Color, bottom: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([top, bottom])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 8
	t.height = 256
	return t

static func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2.ONE if G.calm() else Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)

## Small picture of a skin or an emote, made by tools/portraits.tscn.
## A round spot of colour, for rewards that are colours.
static func swatch(c: Color) -> Texture2D:
	return _circle_tex(96, c, INK)

## Picture of something from the catalogue; kind is skin, emote, hat, extra, pattern or color.
static func picture(kind: String, id: String) -> Texture2D:
	return swatch(G.color(id)) if kind == "color" else portrait(kind + "_" + id)

static func bar(size: Vector2, fill := PINK) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = size
	b.show_percentage = false
	var r := int(size.y / 2)
	b.add_theme_stylebox_override("background", box(SOFT, r, 3, INK, 0, 0))
	b.add_theme_stylebox_override("fill", box(fill, r, 3, INK, 0, 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func portrait(what: String) -> Texture2D:
	var path := "res://assets/ui/portraits/%s.png" % what.to_lower()
	return load(path) if ResourceLoader.exists(path) else null
