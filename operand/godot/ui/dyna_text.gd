## Animated text, as the reference animates its headline text: the letters pop in one after
## another, then float gently (each letter on its own phase) and can bump (a quick hop).
## Reduced motion keeps the letters still. Original implementation for OPERAND.
extends Control

const K = preload("res://ui/kit.gd")
const Token = preload("res://ui/token_view.gd")

var text := "":
	set(v):
		text = v
		_measure()
var font_size := 28:
	set(v):
		font_size = v
		_measure()
var colour := Color.WHITE
var pop_in := 0.0           # seconds before the first letter pops in (< 0: no pop)
var float_amp := 2.0        # pixels of gentle bob per letter (0: still)
var _t := 0.0
var _start := 0.0
var _bump := 0.0
var _widths := PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start = Time.get_ticks_msec() / 1000.0 + maxf(pop_in, 0.0)
	_measure()


func _measure() -> void:
	var f := K.font()
	_widths.resize(text.length())
	var total := 0.0
	for i in text.length():
		_widths[i] = f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		total += _widths[i]
	custom_minimum_size = Vector2(total, font_size * 1.3)
	queue_redraw()


## A quick hop of every letter, as the reference bumps text when it changes.
func bump() -> void:
	_bump = 1.0


func _process(delta: float) -> void:
	_t += delta
	_bump = maxf(0.0, _bump - delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var f := K.font()
	var now := Time.get_ticks_msec() / 1000.0
	var still: bool = Token.reduced_motion
	var x := (size.x - custom_minimum_size.x) / 2.0
	var base := size.y / 2.0 + font_size * 0.35
	for i in text.length():
		var ch := text[i]
		var sc := 1.0
		if pop_in >= 0.0 and not still:
			var at := _start + i * 0.03
			sc = clampf((now - at) / 0.18, 0.0, 1.0)
			sc = 1.0 + 0.25 * sin(sc * PI) if sc < 1.0 else 1.0   # overshoot, then settle
			if now < at:
				sc = 0.0
		var dy := 0.0
		if not still:
			dy = sin(_t * 2.2 + i * 0.6) * float_amp - _bump * 6.0 * sin(PI * clampf(1.0 - _bump + i * 0.02, 0.0, 1.0))
		if sc > 0.0:
			var c := Vector2(x + _widths[i] / 2.0, base - font_size * 0.35 + dy)
			draw_set_transform(c, 0.0, Vector2(sc, sc))
			draw_string(f, Vector2(-_widths[i] / 2.0, font_size * 0.35 + 2), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.5))
			draw_string(f, Vector2(-_widths[i] / 2.0, font_size * 0.35), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
		x += _widths[i]
	draw_set_transform(Vector2.ZERO)
