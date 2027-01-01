class_name Kit
## Colours, type and small builders shared by every screen.

const STONE := Color("1d2329")
const STONE_UP := Color("2c353e")
const LEAD := Color("12161a")
const LEAD_SHINE := Color("6d7b87")
const IVORY := Color("f0e6d2")
const IVORY_DOWN := Color("dccfb4")
const INK := Color("2a241d")
const INK_SOFT := Color("5c5142")
const AMBER := Color("f2a93b")
const AMBER_DOWN := Color("d68f22")
const PALE := Color("cfd6da")  # secondary text on stone

## Measured by tools/bench/palettes.py. "Clear" keeps its colours apart for every kind of
## colour blindness.
const PALETTES := {
	"jewel": {"name": "Jewel", "glass": [Color("c23545"), Color("2f63bd"), Color("e59b2b"), Color("2f9460"),
			Color("7f4fb0"), Color("2aa5ab"), Color("dc7d9e"), Color("a3b53c")],
		"names": ["Ruby", "Sapphire", "Amber", "Emerald", "Amethyst", "Teal", "Rose", "Moss"]},
	"dusk": {"name": "Dusk", "glass": [Color("a5402f"), Color("34507f"), Color("d6a04c"), Color("4a7a55"),
			Color("64426f"), Color("4b98a6"), Color("cd8f8a"), Color("b3b57c")],
		"names": ["Rust", "Slate", "Honey", "Fern", "Plum", "Lagoon", "Clay", "Lichen"]},
	"meadow": {"name": "Meadow", "glass": [Color("dd6350"), Color("5688d8"), Color("f3c046"), Color("51a566"),
			Color("a57bd0"), Color("52c2c0"), Color("f2a4ba"), Color("bcd35c")],
		"names": ["Poppy", "Cornflower", "Buttercup", "Clover", "Lilac", "Mint", "Blossom", "Lime"]},
	"clear": {"name": "Clear", "glass": [Color("8d2519"), Color("3b3ca1"), Color("c97d00"), Color("397c72"),
			Color("382348"), Color("2fd2ff"), Color("f29eab"), Color("e5df53")],
		"names": ["Brick", "Cobalt", "Copper", "Pine", "Aubergine", "Sky", "Pink", "Lemon"]},
}
const RING := Vector2(252, 336)  # the colours round the middle, and one more below
const GLASSES := 8  # colours in every palette
const CLEAR := Color("e6dfd2")
const GRAIN: Texture2D = preload("res://assets/glass/glass.png")

static var body: Font = preload("res://assets/fonts/AlegreyaSans-Medium.ttf")
static var bold: Font = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
static var title_font: Font
const TITLE_LEAST := 22
static var _sheet_glass: ShaderMaterial


static func glass(i: int) -> Color:
	return PALETTES[Save.settings.palette].glass[i]


static func glass_name(i: int) -> String:
	return Words.of(PALETTES[Save.settings.palette].names[i])


## Mip level of the glass texture when a cell is this many pixels wide.
static func grain_level(cell: float) -> float:
	return maxf(0.0, log(1024 * 0.155 / maxf(cell, 1.0)) / log(2))


## The material shared by glass that is drawn as plain shapes.
static func glass_material() -> ShaderMaterial:
	if _sheet_glass == null:
		_sheet_glass = new_glass_material(56)
	_set_glass(_sheet_glass)
	return _sheet_glass


static func new_glass_material(cell: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/window.gdshader")
	m.set_shader_parameter("grain", GRAIN)
	m.set_shader_parameter("unit", cell)
	m.set_shader_parameter("level", grain_level(cell))
	_set_glass(m)
	return m


static func _set_glass(m: ShaderMaterial) -> void:
	m.set_shader_parameter("patterns", Save.settings.patterns)
	m.set_shader_parameter("tints", PackedColorArray(PALETTES[Save.settings.palette].glass))


## A control that draws glass with that material, on top of what its parent draws.
static func glass_layer(parent: Control, draw: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.material = glass_material()
	c.draw.connect(draw)
	parent.add_child(c)
	return c


static func display() -> Font:
	if title_font == null:
		var v := FontVariation.new()
		v.base_font = preload("res://assets/fonts/GrenzeGotisch.ttf")
		v.variation_opentype = {"wght": 500}
		title_font = v
	return title_font


## Adds the letters of the player's language to the fonts of the game.
static func dress() -> void:
	body.fallbacks = _letters(Words.tongue, "text")
	bold.fallbacks = _letters(Words.tongue, "bold")
	display().fallbacks = _letters(Words.tongue, "title")
	# The gap between words is cut for Latin letters and too thin for Cyrillic ones.
	var wide := ["ru", "uk"].has(Words.tongue)
	for f: FontFile in [body, bold]:
		f.set_extra_spacing(0, TextServer.SPACING_SPACE, 2 if wide else 0)
	title_font.spacing_space = 7 if wide else 0


## The bold font with the letters of one language, to write its name while the game speaks another.
static func bold_in(language: String) -> Font:
	var v := FontVariation.new()
	v.base_font = bold
	v.fallbacks = _letters(language, "bold")
	return v


static func _letters(language: String, use: String) -> Array[Font]:
	if use == "title" and ["ru", "uk"].has(language):
		return [load("res://assets/fonts/words/RuslanDisplay.ttf")]
	var path := "res://assets/fonts/words/%s-%s.ttf" % [language, use]
	return [load(path)] if ResourceLoader.exists(path) else []


## A type size at the player's text setting. Titles are large already, so they grow less.
static func fs(size: int) -> int:
	return maxi(size, int(minf(size, 30) * Save.settings.text_size + maxf(0, size - 30) * 0.25))


## Text so large that side-by-side layouts have to stack.
static func big() -> bool:
	return Save.settings.text_size >= 1.5


static func text_height(l: Label) -> float:
	return l.get_line_count() * l.get_line_height() + maxi(0, l.get_line_count() - 1) * l.get_theme_constant("line_spacing")


static func flow(gap := 12) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	return f


## A piece of paper, wax or slate, by its colour. See CutBox.
static func box(fill: Color, pad := Vector2(24, 16), border := Color.TRANSPARENT, width := 0) -> CutBox:
	var s := CutBox.new()
	s.fill = fill
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.rim = border
	s.rim_width = width
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = fs(30)
	t.set_color("font_color", "Label", IVORY)
	t.set_font("font", "Button", bold)
	t.set_font_size("font_size", "Button", fs(30))
	t.set_font_size("font_size", "LineEdit", fs(30))
	var focus := StyleBoxFlat.new()
	focus.border_color = Color.WHITE
	focus.set_border_width_all(4)
	focus.set_corner_radius_all(6)
	focus.draw_center = false
	focus.set_expand_margin_all(4)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("panel", "PanelContainer", box(IVORY, Vector2(28, 24)))
	t.set_stylebox("normal", "LineEdit", box(Color("faf5ea"), Vector2(18, 14), INK_SOFT, 2))
	t.set_stylebox("read_only", "LineEdit", box(IVORY_DOWN, Vector2(18, 14), INK_SOFT, 2))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, Vector2(18, 14), AMBER_DOWN, 4))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", INK_SOFT)
	t.set_constant("separation", "VBoxContainer", 16)
	t.set_constant("separation", "HBoxContainer", 12)
	return t


static func label(text: String, size := 30, colour := IVORY, font: Font = null) -> Label:
	var l := Label.new()
	l.text = Words.of(text)
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", colour)
	if font:
		l.add_theme_font_override("font", font)
	return l


## A label that wraps inside its container.
static func paragraph(text: String, size := 30, colour := INK) -> Label:
	return wrapped_label(text, size, colour)


static func wrapped_label(text: String, size := 30, colour := INK, font: Font = null) -> Label:
	var l := label(text, size, colour, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 10
	if font == display():
		l.resized.connect(func() -> void: fit_words(l, size, l.size.x))
	return l


## Sets a title smaller until its longest word fits, or all of it where it does not wrap.
static func fit_words(l: Label, size: int, room: float) -> void:
	var wraps := l.autowrap_mode != TextServer.AUTOWRAP_OFF
	if wraps and unspaced():
		return
	var s := fs(size)
	for part in l.text.split(" ") if wraps else PackedStringArray([l.text]):
		while s > TITLE_LEAST and l.get_theme_font("font").get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > room - 1:
			s -= 1
	if l.get_theme_font_size("font_size") != s:
		l.add_theme_font_size_override("font_size", s)


## Languages that write without spaces and may break a line at nearly any letter.
static func unspaced() -> bool:
	return Words.tongue in ["th", "ja", "zh_CN", "zh_TW"]


## "main" is the amber action, "plain" sits on ivory, "stone" on the dark wall.
static func button(text: String, kind := "plain") -> Button:
	var b := Button.new()
	b.text = Words.of(text)
	b.custom_minimum_size = Vector2(96, 96)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	paint(b, kind)
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # a drag that starts here still scrolls the page
	b.pressed.connect(func() -> void: Sound.play("go" if b.get_meta("kind") == "main" else "tap"))
	Motion.answer(b)
	return b


static func paint(b: Button, kind: String) -> void:
	var fills := {"main": [AMBER, AMBER_DOWN, INK], "plain": [IVORY_DOWN, IVORY_DOWN.darkened(0.14), INK],
			"stone": [STONE_UP, STONE_UP.lightened(0.12), IVORY]}
	var f: Array = fills[kind]
	b.set_meta("kind", kind)
	var rim := 3 if Save.settings.high_contrast else 0
	var looks := {"normal": f[0], "hover": (f[0] as Color).lightened(0.06), "pressed": f[1], "hover_pressed": f[1], "disabled": Color(f[0], 0.35)}
	for state: String in looks:
		b.add_theme_stylebox_override(state, box(looks[state], Vector2(24, 16), f[2], rim))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, f[2])
	b.add_theme_color_override("font_disabled_color", Color(f[2], 0.55))


## Lets a button in a column break its text over several lines.
static func wrapped(b: Button) -> Button:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


static func spacer(height := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if height == 0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


## Space taken by the camera cutout and system bars, in canvas units. Sides are
## never under 16, so nothing touches the glass edge.
static func safe_insets(view: Viewport) -> Dictionary:
	var out := {"left": 16.0, "top": 12.0, "right": 16.0, "bottom": 12.0}
	var window := Vector2(DisplayServer.window_get_size())
	if window.y <= 0 or not OS.has_feature("mobile"):
		return out
	var safe := DisplayServer.get_display_safe_area()
	var scale := view.get_visible_rect().size.y / window.y
	out.left = maxf(out.left, safe.position.x * scale)
	out.top = maxf(out.top, safe.position.y * scale)
	out.right = maxf(out.right, (window.x - safe.end.x) * scale)
	out.bottom = maxf(out.bottom, (window.y - safe.end.y) * scale)
	return out


## Keeps a page clear of the cutout, and centred once it reaches its widest.
## Returns the room that is left.
static func fit_margins(holder: MarginContainer, page: Control, widest := INF) -> Vector2:
	var inset := safe_insets(page.get_viewport())
	var spare := maxf(0, (page.size.x - inset.left - inset.right - widest) / 2)
	inset.left += spare
	inset.right += spare
	for side: String in inset:
		holder.add_theme_constant_override("margin_" + side, int(inset[side]))
	return page.size - Vector2(inset.left + inset.right, inset.top + inset.bottom)


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
