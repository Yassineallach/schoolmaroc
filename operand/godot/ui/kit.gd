## Shared look: palette, theme, and small widget builders used by every screen.
## Original palette and shapes; the font is Pixelify Sans (SIL OFL, see fonts/OFL.txt).
extends RefCounted

const KitButton = preload("res://ui/kit_button.gd")

const BLUE := Color("2f8fe8")
const RED := Color("f0544a")
const GOLD := Color("f2b544")
const GREEN := Color("3dbb87")
const ORANGE := Color("f5971c")
const PURPLE := Color("8b64d6")
const WHITE := Color("ffffff")
const GREY := Color("a8b6bb")
const PANEL := Color("33444b")        # main panel, dark slate teal
const PANEL_DARK := Color("1f2b30")
const PANEL_INNER := Color("455a62")
const INK := Color("343a46")
const CARD_FACE := Color("f3efe4")
static var ODD := Color("2f5fc4")     # odd digits print blue, even digits red (Parity at a glance)
static var EVEN := Color("cf3f36")


## High contrast digits (Settings → Game), as the reference's high-contrast cards: a deeper
## blue and an orange that stay apart for colour-blind players.
static func set_high_contrast(on: bool) -> void:
	ODD = Color("1446c8") if on else Color("2f5fc4")
	EVEN = Color("e8730c") if on else Color("cf3f36")

static var _font: Font


static func font() -> Font:
	if _font == null:
		var f: FontFile = load("res://fonts/pixelify-sans-700.woff")
		f.fallbacks = [ThemeDB.fallback_font]
		# No joined letters: Pixelify's single "fi" shape reads as an A ("finds" → "Ands").
		var off := {}
		for tag in ["liga", "clig", "dlig"]:
			off[TextServerManager.get_primary_interface().name_to_tag(tag)] = 0
		f.opentype_feature_overrides = off
		# OPERAND's own digits first (tools/make-digits.py): Pixelify's 2, 5, 6, 8 and 9 look
		# too much alike for a number puzzle. B, C and c come from here too. Every other character falls through to it.
		var digits: FontFile = load("res://fonts/operand-digits.ttf")
		digits.fallbacks = [f]
		_font = digits
	return _font


## Operator signs use the engine's built-in font: in the pixel font ÷ reads too much like +.
static func op_font() -> Font:
	return ThemeDB.fallback_font


## A Label or Button showing an operator sign in the clear operator font.
static func use_op_font(c: Control) -> Control:
	c.add_theme_font_override("font", op_font())
	return c


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 22
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("font_color", "Label", WHITE)
	t.set_color("default_color", "RichTextLabel", WHITE)
	t.set_color("font_shadow_color", "RichTextLabel", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_offset_y", "RichTextLabel", 2)
	t.set_constant("shadow_offset_x", "RichTextLabel", 0)
	return t


static func label(text: String, size := 28, color := WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Wrapping, centred paragraph that fills its container's width.
static func para(text: String, size := 26, color := WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = align
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Rich text with colour tags; [wave] gives the floating title effect.
## width > 0 wraps at that width; width 0 fills the container; width < 0 never wraps (one line).
static func rich(bbcode: String, size := 28, center := true, width := 0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF if width < 0 else TextServer.AUTOWRAP_WORD_SMART
	if width > 0:
		r.custom_minimum_size.x = width
	r.text = ("[center]%s[/center]" % bbcode) if center else bbcode
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


## Effect text with number highlights: "+N Mult" red, "+N Chips" blue, "$N" gold, "×N" on red.
static func effect_bbcode(text: String) -> String:
	var re := RegEx.new()
	re.compile("(×\\s?[0-9.]+\\s?Mult|[+−-]?[0-9]+ Mult|[+−-]?[0-9]+ Chips|\\$[0-9]+|×[0-9.]+)")
	var out := ""
	var last := 0
	for m in re.search_all(text):
		out += text.substr(last, m.get_start() - last)
		var s: String = m.get_string()
		var col := RED if "Mult" in s or s.begins_with("×") else (BLUE if "Chips" in s else GOLD)
		if s.begins_with("×"):
			out += "[bgcolor=#%s][color=#ffffff] %s [/color][/bgcolor]" % [RED.to_html(false), s]
		else:
			out += "[color=#%s]%s[/color]" % [col.to_html(false), s]
		last = m.get_end()
	return out + text.substr(last)


static func sb(color: Color, radius := 12, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.anti_aliasing = true
	return s


## Panel with a lighter rim, as used for every box on the table.
static func panel(color := PANEL, margin := 14, rim := true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(color, 12, margin)
	if rim:
		s.set_border_width_all(2)
		s.border_color = color.lightened(0.18)
	p.add_theme_stylebox_override("panel", s)
	return p


static func box(c: Control, color: Color, margin := 8, radius := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(color, radius, margin))
	p.add_child(c)
	return p


## Embossed button: a darker lip under the face that disappears when pressed.
## Every button press: a quiet click (or the button's own "sfx" meta, "" for none) and
## on_press, which the main screen sets to give the table a small jiggle.
static var on_press := Callable()


static func button(text: String, color: Color, size := 24, min_size := Vector2(0, 58)) -> Button:
	var b: Button = KitButton.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	style_button(b, color, size)
	b.pressed.connect(func():
		var code: String = b.get_meta("sfx", "button")
		if code != "":
			Sound.play(code, randf_range(0.96, 1.04), 0.45 if code == "button" else 1.0)
		if on_press.is_valid():
			on_press.call())
	return b


## Shrinks a label's font until its widest line fits `max_w` pixels (never below `floor_size`),
## so long names and big numbers stay whole instead of pushing the layout or being cut.
static func fit(l: Label, max_w: float, floor_size := 12) -> Label:
	var size := l.get_theme_font_size("font_size") if l.has_theme_font_size_override("font_size") else 28
	var f := font()
	while size > floor_size:
		var widest := 0.0
		for line in l.text.split("\n"):
			widest = maxf(widest, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if widest <= max_w:
			break
		size -= 1
	l.add_theme_font_size_override("font_size", size)
	return l


static func style_button(b: Button, color: Color, size := 30, text_color := WHITE) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := sb(color, 10, 6)
		match state:
			"hover": s.bg_color = color.lightened(0.08)
			"pressed": s.bg_color = color.darkened(0.12)
			"disabled": s.bg_color = color.darkened(0.45).lerp(PANEL_DARK, 0.4)
		if state != "pressed":
			s.border_width_bottom = 5
			s.border_color = s.bg_color.darkened(0.38)
		else:
			s.content_margin_top = 11
		b.add_theme_stylebox_override(state, s)
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, text_color)
	b.add_theme_color_override("font_disabled_color", text_color.darkened(0.45))


static func grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func center(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc


static func spacer(w := 0, h := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func rarity_color(r: String) -> Color:
	return {"common": BLUE, "uncommon": GREEN, "rare": RED, "legendary": PURPLE}.get(r, GREY)


static func num(v) -> String:
	var n := int(round(float(v)))
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Colour tied to a Boss id, so each Boss tints the table its own way.
static func boss_color(id: String) -> Color:
	var h := float(abs(id.hash()) % 360) / 360.0
	return Color.from_hsv(h, 0.62, 0.78)
