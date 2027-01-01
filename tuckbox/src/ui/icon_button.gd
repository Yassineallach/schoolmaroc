class_name IconButton
extends Button
## A block button with a glyph drawn in code, in the same heavy strokes as the toys.

@export var glyph := ""
## Set by the game screen, which reads touches itself so both thumbs can play.
var thumb_down := false:
	set(value):
		if thumb_down != value:
			thumb_down = value
			if value:
				add_theme_stylebox_override("normal", get_theme_stylebox("pressed"))
				Juice.down(self)
			else:
				remove_theme_stylebox_override("normal")
				Juice.up(self)
			queue_redraw()
var _repeat := false
var _turn := 0.0  # of the glyph, while it answers to a press
var _turning: Tween
var _held := 0.0

const FIRST_REPEAT := 0.26
const NEXT_REPEAT := 0.15


static func make(glyph_name: String, spoken: String, action: Callable, repeats := false) -> IconButton:
	var b := IconButton.new()
	b.glyph = glyph_name
	b.tooltip_text = spoken
	b.accessibility_name = spoken
	b.custom_minimum_size = Vector2(Kit.TOUCH, Kit.TOUCH)
	b._repeat = repeats
	if repeats:
		# Undo answers on touch-down and keeps going while held.
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	Juice.button(b)
	b.pressed.connect(b._answer)
	b.pressed.connect(action)
	return b


## The glyph does a little of what it stands for.
func _answer() -> void:
	if Progress.calm or not is_inside_tree():
		return
	var to: float = {"undo": -0.55, "redo": 0.55, "restart": TAU, "hint": 0.3, "menu": 0.0}.get(glyph, 0.0)
	if to == 0.0:
		return
	if _turning:
		_turning.kill()
	_turning = create_tween()
	if glyph == "restart":
		_turning.tween_method(_set_turn, 0.0, to, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_turning.tween_callback(_set_turn.bind(0.0))
	else:
		_turning.tween_method(_set_turn, to, 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _set_turn(a: float) -> void:
	_turn = a
	queue_redraw()


func _ready() -> void:
	set_process(_repeat)


func _process(delta: float) -> void:
	if not button_pressed or disabled:
		_held = 0.0
		return
	_held += delta
	if _held >= FIRST_REPEAT:
		_held -= NEXT_REPEAT
		pressed.emit()


func _draw() -> void:
	var color := get_theme_color("font_disabled_color") if disabled else get_theme_color("font_color")
	if disabled:
		color = Palette.PAPER_DEEP.lerp(color, 0.55)  # solid, so overlapping strokes stay even
	var down := button_pressed or disabled or thumb_down
	var c := size * 0.5 + Vector2(0, 2.0 if down else -5.0)
	var s := minf(size.x, size.y) * 0.5
	var w := s * 0.17
	if _turn != 0.0:
		draw_set_transform_matrix(Transform2D(_turn, c) * Transform2D(0.0, -c))
	match glyph:
		"up", "right", "down", "left":
			var a: float = {"up": 0.0, "right": PI * 0.5, "down": PI, "left": -PI * 0.5}[glyph]
			var tri := PackedVector2Array([Vector2(0, -0.42), Vector2(0.46, 0.3), Vector2(-0.46, 0.3)])
			_shape(tri, c, s, a, color, w)
		"undo", "redo":
			var m := -1.0 if glyph == "redo" else 1.0
			var arc := PackedVector2Array()
			for i in 17:
				var a := lerpf(-PI * 0.86, PI * 0.42, i / 16.0)
				arc.push_back(c + Vector2(cos(a) * m, sin(a)) * s * 0.4 + Vector2(0, s * 0.06))
			draw_polyline(arc, color, w, true)
			var tip := arc[0]
			_shape(PackedVector2Array([Vector2(-0.17, -0.2), Vector2(0.2, 0.06), Vector2(-0.17, 0.17)]), tip, s, 0.0, color, w * 0.4, m)
		"restart":
			var arc := PackedVector2Array()
			for i in 25:
				var a := lerpf(-PI * 0.36, PI * 1.36, i / 24.0)
				arc.push_back(c + Vector2(cos(a), sin(a)) * s * 0.42)
			draw_polyline(arc, color, w, true)
			_shape(PackedVector2Array([Vector2(-0.2, -0.12), Vector2(0.18, -0.12), Vector2(-0.02, 0.2)]), arc[0], s, -0.5, color, w * 0.4)
		"menu":
			for y in [-0.3, 0.0, 0.3]:
				draw_line(c + Vector2(-0.4, y) * s, c + Vector2(0.4, y) * s, color, w)
		"hint":
			var font_size := int(s * 1.25)
			var wide := Kit.DISPLAY.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(Kit.DISPLAY, c + Vector2(-wide.x * 0.5, font_size * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		"play":
			_shape(PackedVector2Array([Vector2(-0.28, -0.42), Vector2(0.44, 0), Vector2(-0.28, 0.42)]), c, s, 0.0, color, w)
		"smaller", "bigger":
			draw_line(c + Vector2(-0.4, 0) * s, c + Vector2(0.4, 0) * s, color, w * 1.15)
			if glyph == "bigger":
				draw_line(c + Vector2(0, -0.4) * s, c + Vector2(0, 0.4) * s, color, w * 1.15)
		"worlds":
			for y in [-0.24, 0.24]:
				for x in [-0.24, 0.24]:
					draw_rect(Rect2(c + Vector2(x - 0.17, y - 0.17) * s, Vector2.ONE * 0.34 * s), color)
		"more":
			for x in [-0.36, 0.0, 0.36]:
				draw_circle(c + Vector2(x, 0) * s, s * 0.12, color, true, -1.0, true)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(0.18, -0.4) * s, c + Vector2(-0.24, 0) * s, c + Vector2(0.18, 0.4) * s]), color, w, true)


func _shape(points: PackedVector2Array, at: Vector2, s: float, angle: float, color: Color, edge: float, mirror := 1.0) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.push_back(at + (Vector2(p.x * mirror, p.y) * s).rotated(angle))
	draw_colored_polygon(out, color)
	out.push_back(out[0])
	draw_polyline(out, color, edge, true)  # softens the corners
